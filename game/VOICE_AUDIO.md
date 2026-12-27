# Hindi and Hinglish voice audio

Semester Zero plays pre-generated MP3 clips. The radio panel highlights the matching dialogue card while a clip plays. Voice clips are cached as `game/audio/voice/<hash>.mp3`; the hash is the first 14 characters of the MD5 of `speaker|caption`, which keeps existing caption/audio matching intact.

The generator scans `game/data/*.json` and can also take an extra JSON manifest. It uses a Devanagari third item as the spoken version when an exchange includes one, while keeping the existing Roman-script caption as the cache identity. Otherwise it sends the caption text to Sarvam with Hindi language guidance. For new clips, Mira uses `simran_en_customer`; other characters use `shubh_enhi_ads`. Both are documented Bulbul v4 Flash personas. You can change the fallback model and voice using `SARVAM_TTS_MODEL` and `SARVAM_TTS_SPEAKER`.

## Replace the 62 scripted takes

The 62 dialogue turns have Hindi or Hinglish performance text. The Bulbul v3 cast assigns individual voices to Mira, Rex, Chotu, Motu and the other speakers. Set the authorized key locally as `SARVAM_API_KEY` and run this command from the project folder.

```sh
python3 tools/generate_sarvam_voice.py --model bulbul:v3 --generate --overwrite
```

The generator keeps completed takes in the local user cache. It installs the replacement clips after the full selected batch is ready. If the service runs out of credits partway through, the same command resumes with the remaining lines. Re-export the game after changing the MP3s.

Run without `--generate` for a free preview. Add `--limit 3` for a small batch. Additional exchange arrays can be provided with `--manifest path/to/file.json`. Players hear the bundled audio offline.
