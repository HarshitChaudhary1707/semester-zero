#!/usr/bin/env python3
"""Generate cached Hindi/Hinglish dialogue audio for Semester Zero.

Reads SARVAM_API_KEY from the environment and writes MP3 files using the exact
speaker|caption MD5 key that game/scripts/radio_audio.gd already loads.
"""
from __future__ import annotations

import argparse
import base64
import hashlib
import json
import os
import re
import sys
import tempfile
import time
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any

API_URL = "https://api.sarvam.ai/text-to-speech"
DEFAULT_MODEL = "bulbul:v3"
DEFAULT_SPEAKER = "shubh_enhi_ads"
CHARACTER_VOICES = {"Mira Sen": "simran_en_customer"}
CAST_V3 = {"Attendant": "ritu", "Father": "anand", "Driver": "rohan", "Operator": "amit",
           "Clerk": "dev", "Boatman": "vijay", "Child": "kavya",
           "Mira Sen": "priya", "Rex": "ratan", "Chotu": "rohan", "Motu": "amit",
           "Raju": "kabir", "Constable Pawar": "vijay", "Kabir Sethi": "aditya",
           "Tani Rao": "kavya", "Reel Raghav": "dev", "Pappu Bhaiya": "anand",
           "Prof. Iyer": "ashutosh", "Campus Radio": "ritu"}
DEVANAGARI = re.compile(r"[\u0900-\u097f]")


def cache_key(speaker: str, caption: str) -> str:
    return hashlib.md5(f"{speaker}|{caption}".encode("utf-8")).hexdigest()[:14]


def parse_manifest(value: Any) -> list[dict[str, str]]:
    """Collect speaker/caption(/Hindi speech) pairs from nested JSON data."""
    records: list[dict[str, str]] = []
    seen: set[str] = set()

    def walk(node: Any) -> None:
        if isinstance(node, list):
            if 2 <= len(node) <= 3 and all(isinstance(item, str) for item in node):
                speaker, caption = node[0].strip(), node[1].strip()
                if speaker and caption:
                    hindi = node[2].strip() if len(node) == 3 and isinstance(node[2], str) else ""
                    spoken = hindi if hindi and DEVANAGARI.search(hindi) else caption
                    key = cache_key(speaker, caption)
                    if key not in seen:
                        seen.add(key)
                        records.append({"speaker": speaker, "text": caption, "hindi": spoken})
                return
            for item in node:
                walk(item)
        elif isinstance(node, dict):
            if "speech" in node and "offer" in node:
                for part, actor in (("offer", node["speaker"]), ("reply", "Mira Sen"),
                                    ("finish", node.get("finish_speaker", node["speaker"]))):
                    walk([actor, node[part], node["speech"][part]])
            # Explicit one-line records are convenient for hand-authored dialogue.
            if isinstance(node.get("speaker"), str) and isinstance(node.get("text"), str):
                speaker, caption = node["speaker"].strip(), node["text"].strip()
                spoken = str(node.get("hindi") or caption).strip()
                key = cache_key(speaker, caption)
                if speaker and caption and key not in seen:
                    seen.add(key)
                    records.append({"speaker": speaker, "text": caption, "hindi": spoken})
            else:
                for item in node.values():
                    walk(item)

    walk(value)
    return records


def load_data(data_dir: Path) -> list[dict[str, str]]:
    records: list[dict[str, str]] = []
    seen: set[str] = set()
    for path in sorted(data_dir.glob("*.json")):
        for record in parse_manifest(json.loads(path.read_text(encoding="utf-8"))):
            key = cache_key(record["speaker"], record["text"])
            if key not in seen:
                seen.add(key)
                records.append(record)
    return records


def voice_for_character(character: str, fallback: str = DEFAULT_SPEAKER) -> str:
    return CHARACTER_VOICES.get(character, fallback)


def select_records(records: list[dict[str, str]], existing_keys: set[str], overwrite: bool = False) -> list[dict[str, str]]:
    return records if overwrite else [r for r in records if cache_key(r["speaker"], r["text"]) not in existing_keys]


def find_missing(records: list[dict[str, str]], existing_keys: set[str]) -> list[dict[str, str]]:
    return select_records(records, existing_keys)


def make_payload(text: str, speaker: str, model: str = DEFAULT_MODEL) -> dict[str, Any]:
    return {
        "text": text,
        "language_code": "hi-IN",
        "speaker": speaker,
        "model": model,
        "output_audio_codec": "mp3",
        "speech_sample_rate": 24000,
        "enable_preprocessing": True,
    }


def request_audio(text: str, speaker: str, model: str, api_key: str, timeout: int = 45) -> bytes:
    request = urllib.request.Request(
        API_URL,
        data=json.dumps(make_payload(text, speaker, model), ensure_ascii=False).encode("utf-8"),
        headers={"api-subscription-key": api_key, "Content-Type": "application/json", "Accept": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=timeout) as response:
            result = json.loads(response.read())
    except urllib.error.HTTPError as error:
        # Never print the request headers or secret key.
        detail = error.read().decode("utf-8", "replace")[:500]
        raise RuntimeError(f"Sarvam returned HTTP {error.code}: {detail}") from None
    audios = result.get("audios") or []
    if not audios:
        raise RuntimeError("Sarvam returned no audio data")
    audio = base64.b64decode(audios[0], validate=True)
    if not audio:
        raise RuntimeError("Sarvam returned an empty audio clip")
    return audio


def generate(records: list[dict[str, str]], voice_dir: Path, model: str, speaker: str,
             api_key: str, limit: int | None = None, overwrite: bool = False) -> tuple[int, int]:
    voice_dir.mkdir(parents=True, exist_ok=True)
    todo = select_records(records, {p.stem for p in voice_dir.glob("*.mp3")}, overwrite)
    if limit is not None:
        todo = todo[:max(0, limit)]
    staged = []
    for index, record in enumerate(todo, 1):
        key = cache_key(record["speaker"], record["text"])
        spoken = record["hindi"] or record["text"]
        voice = CAST_V3.get(record["speaker"], "shubh") if model == "bulbul:v3" else voice_for_character(record["speaker"], speaker)
        payload = json.dumps(make_payload(spoken, voice, model), sort_keys=True)
        fingerprint = hashlib.sha256(payload.encode()).hexdigest()
        cache = Path.home() / ".cache" / "semester-zero" / "sarvam"
        cache.mkdir(parents=True, exist_ok=True)
        take = cache / (fingerprint + ".mp3")
        if not take.exists():
            audio = request_audio(spoken, voice, model, api_key)
            if not (audio.startswith(b"ID3") or (len(audio) > 2 and audio[0] == 255 and audio[1] & 224 == 224)):
                raise RuntimeError("Sarvam returned a clip without an MP3 header")
            with tempfile.NamedTemporaryFile(dir=cache, delete=False) as temp:
                temp.write(audio)
            Path(temp.name).replace(take)
            time.sleep(0.15)
        staged.append((take, voice_dir / (key + ".mp3")))
        print(f"Ready {index}/{len(todo)}: {record['speaker']}", flush=True)
    # A service error leaves the installed cast intact. Finished takes are reused on retry.
    for take, destination in staged:
        with tempfile.NamedTemporaryFile(dir=voice_dir, delete=False) as temp:
            temp.write(take.read_bytes())
        Path(temp.name).replace(destination)
    return len(staged), len(todo)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data-dir", type=Path, default=Path("game/data"), help="JSON dialogue data directory")
    parser.add_argument("--voice-dir", type=Path, default=Path("game/audio/voice"))
    parser.add_argument("--manifest", type=Path, help="optional JSON file with additional dialogue pairs")
    parser.add_argument("--model", default=os.environ.get("SARVAM_TTS_MODEL", DEFAULT_MODEL))
    parser.add_argument("--speaker", default=os.environ.get("SARVAM_TTS_SPEAKER", DEFAULT_SPEAKER))
    parser.add_argument("--limit", type=int, help="maximum clips to generate in this run")
    parser.add_argument("--overwrite", action="store_true", help="regenerate existing clips (use with --limit for a small audition batch)")
    parser.add_argument("--generate", action="store_true", help="make API calls; without this, only show counts")
    args = parser.parse_args()

    records = load_data(args.data_dir)
    if args.manifest:
        records.extend(parse_manifest(json.loads(args.manifest.read_text(encoding="utf-8"))))
        unique: dict[str, dict[str, str]] = {}
        for record in records:
            unique.setdefault(cache_key(record["speaker"], record["text"]), record)
        records = list(unique.values())
    cached = {p.stem for p in args.voice_dir.glob("*.mp3")}
    missing = find_missing(records, cached)
    selected = select_records(records, cached, args.overwrite)
    print(f"Dialogue lines found: {len(records)}; missing cached clips: {len(missing)}")
    if args.overwrite:
        print(f"Overwrite audition batch: {min(len(selected), args.limit) if args.limit is not None else len(selected)} clips")
    if not args.generate:
        print("Preview only. Add --generate to create MP3s.")
        return 0
    api_key = os.environ.get("SARVAM_API_KEY", "").strip()
    if not api_key:
        print("Set SARVAM_API_KEY in your local environment first.", file=sys.stderr)
        return 2
    try:
        made, attempted = generate(records, args.voice_dir, args.model, args.speaker, api_key, args.limit, args.overwrite)
    except (OSError, RuntimeError, ValueError) as error:
        print(f"Voice generation stopped: {error}", file=sys.stderr)
        return 1
    print(f"Saved {made} cached clips.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
