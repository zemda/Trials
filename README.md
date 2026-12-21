# Trials

![Jumping past a spider in the rain](docs/images/rain.png)

## Gameplay Mechanics
Navigate through intricate levels using these mechanics:

### Grappling Hook
- **Activated with Left Mouse Button**
- Attachable to specific blue line "points" starting from Level 03. Points might have some chance to be only one time use

### Attachable Rope
- **Triggered by pressing the E Key**
- Not all ropes are attachable -> spot the difference through subtle texture details

### Portals
- There's a chance, that they will either move you forward or not...

![Riding the clockwork wheels in the belfry](docs/images/belfry.png)

## Controls

| Action | Keys |
| --- | --- |
| Move | A / D or Left / Right |
| Jump | W, Up or Space |
| Grappling hook | Left mouse button |
| Grab rope | E |
| Leave rope | E, Space or Up |
| Climb a rope | Shift up, S or Down down |
| Dash | Q or right mouse button |
| Glide | Hold jump while falling |
| Slam | C |
| Recall | X |
| Ward | F |
| Back to checkpoint | R |
| Pause | P |
| Skip level | ESC (debug builds only) |
| Fly mode | Z (debug builds only) |

*All controls can be modified in the settings*

## Leaderboard System
- Powered by Talo
- Tracks best times per level and continuous run
- Only randomly generated player names :(

## Notes
- Skipping levels will prevent time tracking
- Clearing cache resets your account (pls don't)
- Only the best times are saved into leaderboard (online leaderboard UI might be buggy)
- It is meant to be hard

## Development

Godot 4.8. The project is in `src/`.

```
tools/godot.sh --headless --import   # first run only
TRIALS_WINDOW=1 tools/godot.sh       # run the game, offline
tools/test.sh --filter=rope  # cases with rope in their name
TRIALS_SKIP_E2E=1 tools/test.sh --jobs=8   # everything but the full playthrough
tools/test.sh                # whole test suite
tools/shot.sh 4 guide        # contact sheet of a level
```

`tools/godot.sh` runs offline with a throwaway profile, so it never touches the live leaderboard.

Layout of `src/`:

- `core/` autoloads, run session, level catalog, replay and ghosts, state machine, level manager.
- `nodes/` player, grappling hook, enemies, projectiles, world objects and traps.
- `levels/` one folder per level plus shared pieces (checkpoint, fade area, level done area, teleport area).
- `ui/` start screen, pause menu, settings, stats, leaderboard, end screen.
- `assets/` sprites, tilesets, sounds, shaders, fonts.
- `tests/` test cases, routes, fixtures and tools.

Adding a level, in short:

1. Write `src/levels/levelNN/levelNN.txt`: a header (`name:`, `origin:`), a `map:` of characters and an `objects:` list.
2. Build the scene: `tools/godot.sh --headless res://tests/tools/build_level.tscn -- levelNN.txt LevelNN.tscn`
3. Add a `Level.new(...)` line for it in `src/core/run/level_catalog.gd`.
4. Check it with `res://tests/tools/dump_level.tscn` and add a route test if it has to stay beatable.

## Assets
- Tileset from [uheartbeast](https://github.com/uheartbeast)
- Level background music generated via Suno
