# LAVA RUNNER

A landscape 2D platform runner set in the Volcanic Lands. Built with Godot 4.6.3 and generated placeholder art; it has no external asset or plugin dependency.

Generated tones provide button and gameplay sound feedback. A background music track is not bundled yet; its volume preference is saved for future music assets.

## Run it

Open this folder (`Mario1`) in Godot 4.6.3 and press **F6** or **F5**. The main scene is `res://scenes/main/main.tscn`.

- Desktop: Left/Right Arrow moves; Space, W, or Up Arrow jumps; Escape pauses; R restarts the current stage; F3 toggles hitbox debug.
- Android: use the on-screen direction and JUMP buttons, plus pause. Set the device to landscape.

## Project layout

- `scenes/main/`: project entry scene.
- `scripts/core/`: gameplay state, screens, save manager.
- `scripts/player/`: player controller and generated visual.
- `scripts/worlds/`: reusable interactive world object.
- `scripts/levels/`: level registry and JSON loader.
- `scripts/levels/level_data.gd` and `resources/levels/world_1/`: reusable level metadata resources for names and difficulty.
- `resources/levels/levels.json`: five World 1 gameplay layouts.
- `assets/backgrounds/home_screen.png`: supplied main-menu artwork; remaining asset folders are ready for replacement art and audio.
- `interface/`: reserved for extracted UI scenes as the UI grows.
- `documentation/`: architecture notes.

## Level system

`LevelManager` loads gameplay layouts from `resources/levels/levels.json` and matching `LevelData` resources from `resources/levels/world_1/`. `GameRoot` builds the common world, HUD and player and applies each level's distinct platforms, collectibles, hazards, enemies and power-ups. The checkpoint map and previews use the resource metadata; completion and unlock progress comes from `SaveManager`.

To add level 6, append a definition to the JSON with a unique name, geometry, objects and score thresholds. The level registry, unlock flow, final-stage check and scrollable level selection use the number of definitions automatically. Open and test the new layout in Godot.

World objects are configured by `WorldObject` and can be extended with a new kind and visual. Add an enemy by placing its definition in the level JSON and implementing its behavior/rendering in `scripts/worlds/world_object.gd`. Coins and other rewards are handled by the shared object touch signal.

Replace player artwork under the player's `VisualRoot` in `scripts/player/player.gd`; collision is separately configured. Platform art is generated in `GameRoot._add_platform`, independent of its collision shape. Audio can be added under `assets/audio/` without changing game progression.

Save data is stored at `user://lava_runner.cfg` using ConfigFile. It contains unlocked/completed levels, best scores, total coins and volume preferences.

## Validation

Run the headless gameplay smoke check from a terminal with `godot --headless --path . --script res://tests/validation.gd`. It loads all five level layouts, checks core screens, player movement/jump buffering, collectibles, power-ups, damage, pause/resume, level completion and save persistence.
