# Echoes of the Aether: Aster — Overhaul Master Plan

- **Engine**: Godot 4.7.2 (`GL Compatibility`, `640x360` logical view, `1280x720` window)
- **Active Continuous World**: `res://world/continuous_world.tscn` (launched from `res://ui/title.tscn`)
- **Legacy Regression Sandbox**: `res://world/campaign.tscn` + `res://world/sandbox.tscn` (retained for legacy contract tests)

## Completed Phases
1. **Audit & Critical Fixes**: Fixed `BUG-012` (`systems/slice_save.gd` backup corruption guard), verified `BUG-011` (`rewind_history.gd` partial-playback refund already guarded), wired `WorldMap` (`M`) in `continuous_world.gd`.
2. **Movement, Pogo & Game Feel**: Upgraded `actors/player/player.gd` with ground/air acceleration, asymmetric gravity, apex hang, ceiling corner correction, all 7 Aster animations, directional blade (`up`/`down` pogo), `systems/game_feel.gd` (hit-stop, squash-and-stretch, bursts, procedural SFX), and `systems/follow_camera.gd` (look-ahead + trauma shake).
3. **Concept Art Tilesets & Parallax**: Built `world_tileset.tres`, `oneway_tileset.tres`, `decor_tileset.tres` via `tools/build_world_tileset.gd`; wired `world/biome_backdrop.gd` (`Parallax2D`) and `GandalfHardcore` props + bird wildlife.
4. **16-Region Continuous World & 6 Bosses**: Implemented `world/continuous_world.gd` + `world/continuous_regions_ext.gd` spanning all 16 canon regions (`x = 0..18400`) and all 6 bosses (`B01`–`B06`), destructible Aether crates, pogo crystals, Sanctuary Benches, physical Sluice conductors, and Fold Shutter Rewind puzzle.
