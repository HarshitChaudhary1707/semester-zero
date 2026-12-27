# Semester Zero visual tuning

The world visual generator lives in `scripts/world_visuals.gd`. Its constants are the single place to tune generated geometry and materials:

- `TREE_BRANCH_DEPTH`: recursion levels after the trunk.
- `TREE_BRANCH_ANGLE`: average angle between a branch and its parent.
- `TREE_BRANCHES_PER_TIP`: minimum child branches per non-terminal segment.
- `TREE_LEAVES_PER_TIP` and `LEAF_ALPHA_CUTOFF`: leaf-card count and alpha-scissor threshold.
- `ROCK_GRID_X`, `ROCK_GRID_Z`, and `ROCK_DISPLACEMENT`: tessellation and silhouette-breaking vertex displacement.
- `CRACK_DEPTH` and `MOSS_BLEND`: carved crack contrast and upward-facing moss coverage.
- `TEXTURE_SIZE`: resolution for generated bark, rock, moss, and displacement maps.
- `SHADOW_BLUR`, `SHADOW_BIAS`, and `SHADOW_NORMAL_BIAS`: key-light shadow softness and acne/peter-panning balance.

Trees are packed into one branch surface and one alpha-masked leaf surface per tree. Rock shelves use a 36 × 24 default grid each. Texture maps are generated once per world visual manager and shared by the instances.

The project remains on Godot's Compatibility renderer. Godot's PCSS contact-hardening directional shadows are Forward+-only, so this build uses the supported soft-filter blur equivalent. Moving to Forward+ would be a renderer and platform-support change and should be checked on the Web export before considering it.

Dialogue remains pre-generated MP3 audio. `radio_audio.gd` looks up local voice clips by dialogue hash, ducks the music while voice plays, and emits `turn_started` so the dialogue card can highlight the matching caption. No cloud credentials or live TTS calls are part of the game.
