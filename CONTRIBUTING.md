# Contribute to Semester Zero

Open an issue to report a bug, propose a mission, or suggest a line of dialogue. For a gameplay bug, include the mission, device, browser or Android version, and the steps that reproduce it. A screenshot or short clip helps with map and camera issues.

## Run the game

Open `game/project.godot` with Godot 4.8 and press F5. For a quick browser playtest, serve the exported `play` folder using the command in the README.

Mission dialogue lives in `game/data`. City assignment progress and rewards live in `game/scripts/city_state.gd`. A useful first contribution is testing a mission with touch controls, checking Hinglish captions against their audio, or reporting a marker that sends Mira to the wrong place.

## Submit a change

Fork the project, create a branch, and open a pull request against `main`. Describe the change, how to reach it in the game, and what you tested. Include a screenshot for visible changes. Add provenance and license details with contributed art or sound.

From the project root, run the headless checks that cover your change:

```sh
godot --headless --editor --path game --import
godot --headless --path game --script ../tests/mission_map.gd
godot --headless --fixed-fps 60 --path game --script ../tests/rex_showdown.gd
```

Other test scripts cover roll-call delivery, music performance and the traffic chase. Existing saves should keep their mission progress and payments.
