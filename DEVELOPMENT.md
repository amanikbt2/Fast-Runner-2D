# Development notes

## Runtime structure

`scenes/main/main.tscn` starts `GameRoot` (`scripts/core/game_root.gd`). GameRoot owns screen state, builds the shared gameplay world and changes between splash, menus, play, pause, game over and completion. The CanvasLayer is the UI layer; world geometry is kept under `LevelWorld`.

`SaveManager` is an autoload and loads/saves `user://lava_runner.cfg`. `LevelManager` is an autoload that reads `resources/levels/levels.json` at startup. Each level definition supplies its length, run speed, platform geometry and object positions. Player behavior lives in `scripts/player/player.gd`; `WorldObject` supplies reusable collectible, gate, enemy and hazard areas.

## Gameplay flow

Main menu → world card → level cards → `GameRoot.start_level(id)` → shared generated world and player → gate or end-of-route completion → save progress and results screen. Level completion unlocks the next stage. Restart resets run score, coins, crystals and player state. Save data stores permanent records and settings.

## Replacing placeholders

Keep collision nodes and gameplay scripts intact while replacing generated child visuals. Player collision is created independently of `VisualRoot`. Platform collision is a rectangle separate from its polygon decoration. World objects use circular collision independent of their `_draw` art. The menu and HUD are generated controls and can later be extracted into scenes under `interface/`.

## Current scope

The five stages are authored layouts in JSON. Platform run geometry and object placement are manually specified. This first implementation uses procedural polygons and basic animations; it has generated sound-effect tones but no background music track, checkpoint respawn, or dedicated scene files for each platform/enemy type. Music volume is persisted for when a track is added.
