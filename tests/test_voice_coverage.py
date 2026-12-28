"""Check the same caption keys that the offline player consumes."""
import json
import unittest
from pathlib import Path

from tools import generate_sarvam_voice as voice

ROOT = Path(__file__).resolve().parents[1] / "game"
DATA = ROOT / "data"


class VoiceCoverage(unittest.TestCase):
    def test_all_story_routes_have_recordings(self):
        records = voice.load_data(DATA)
        captions = {(r["speaker"], r["text"]) for r in records}
        jobs = json.loads((DATA / "city_jobs.json").read_text())
        self.assertEqual(len({job["title"] for job in jobs}), 18)
        for job in jobs:
            self.assertIn((job["speaker"], job["offer"]), captions)
            self.assertIn(("Mira Sen", job["reply"]), captions)
            self.assertIn((job.get("finish_speaker", job["speaker"]), job["finish"]), captions)
        for shot in json.loads((DATA / "on_air.json").read_text())["intro"]:
            self.assertIn((shot["speaker"], shot["line"]), captions)
        for actor, text in captions:
            path = ROOT / "audio" / "voice" / (voice.cache_key(actor, text) + ".mp3")
            self.assertTrue(path.is_file() and path.stat().st_size > 512, (actor, text))
