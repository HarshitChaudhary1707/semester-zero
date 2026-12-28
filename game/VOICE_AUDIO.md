# Hindi and Hinglish voice audio

Semester Zero plays pre-generated MP3 clips. The radio panel highlights the matching dialogue card while a clip plays. Voice clips are cached as `game/audio/voice/<hash>.mp3`; the hash is the first 14 characters of the MD5 of `speaker|caption`, which keeps existing caption/audio matching intact.

The generator scans `game/data/*.json` and can also take an extra JSON manifest. It uses a Devanagari third item as the spoken version when an exchange includes one, while keeping the existing Roman-script caption as the cache identity. Otherwise it sends the caption text to Sarvam with Hindi language guidance. City missions store the spoken readings in `speech` alongside their offer, reply and finish. The Rex showdown uses its own exchange file. Additional street, intro, tape and premiere lines are in `voice_cues.json`. Keep captions identical to their in-game text, including punctuation.

## Update the 148 scripted takes

The default Bulbul v3 cast assigns voices by character. Use the preview below to check the local files without contacting Sarvam.

```sh
python3 tools/generate_sarvam_voice.py
```

To generate missing recordings, set `SARVAM_API_KEY` locally and run the following command. Requests for uncached takes use account credits. Add `--overwrite` to refresh changed Hindi readings or cast assignments when the captions have stayed the same.

```sh
python3 tools/generate_sarvam_voice.py --generate
```

The generator keeps completed takes in the local user cache. It installs the replacement clips after the full selected batch is ready. If the service runs out of credits partway through, the same command resumes with the remaining lines. Re-export the game after changing the MP3s.

Run without `--generate` for a free preview. Add `--limit 3` for a small batch. Additional exchange arrays can be provided with `--manifest path/to/file.json`. Players hear the bundled audio offline.
