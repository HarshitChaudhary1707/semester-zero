import importlib.util
import unittest
from pathlib import Path

MODULE_PATH = Path(__file__).resolve().parents[1] / "tools" / "generate_sarvam_voice.py"
spec = importlib.util.spec_from_file_location("generate_sarvam_voice", MODULE_PATH)
voice = importlib.util.module_from_spec(spec)
spec.loader.exec_module(voice)


class SarvamVoiceTests(unittest.TestCase):
    def test_cache_key_matches_game_speaker_line_contract(self):
        self.assertEqual(voice.cache_key("Mira Sen", "Hello"), "f054f489458754")

    def test_manifest_accepts_exchange_arrays_with_hinglish_and_hindi(self):
        records = voice.parse_manifest({"exchange": [["Mira Sen", "Namaste", "नमस्ते"]]})
        self.assertEqual(records, [{"speaker": "Mira Sen", "text": "Namaste", "hindi": "नमस्ते"}])

    def test_missing_lines_use_existing_cache_and_preserve_caption_identity(self):
        records = [{"speaker": "Mira Sen", "text": "Hello", "hindi": "नमस्ते"}]
        missing = voice.find_missing(records, {voice.cache_key("Mira Sen", "Hello")})
        self.assertEqual(missing, [])

    def test_voice_assignment_distinguishes_mira_from_other_characters(self):
        self.assertEqual(voice.voice_for_character("Mira Sen"), "simran_en_customer")
        self.assertEqual(voice.voice_for_character("Rex"), "shubh_enhi_ads")

    def test_overwrite_selects_cached_lines_only_when_explicit(self):
        records = [{"speaker": "Mira Sen", "text": "Hello", "hindi": "नमस्ते"}]
        cached = {voice.cache_key("Mira Sen", "Hello")}
        self.assertEqual(voice.select_records(records, cached), [])
        self.assertEqual(voice.select_records(records, cached, overwrite=True), records)

    def test_payload_targets_hindi_natural_voice_and_mp3_output(self):
        payload = voice.make_payload("Namaste.", "simran_en_customer", "bulbul:v4-flash")
        self.assertEqual(payload["text"], "Namaste.")
        self.assertEqual(payload["language_code"], "hi-IN")
        self.assertEqual(payload["speaker"], "simran_en_customer")
        self.assertEqual(payload["output_audio_codec"], "mp3")
        self.assertEqual(payload["model"], "bulbul:v4-flash")


if __name__ == "__main__":
    unittest.main()
