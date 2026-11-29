# Overhaul Issue Register

| ID | System | File | Severity | Status | Resolution |
|---|---|---|---|---|---|
| BUG-001..005 | Legacy room grid & fixed Y=450 death | `world/campaign.gd`, `world/continuous_world.gd` | Critical | Resolved for main play | Title launches `continuous_world.tscn` (`TileMapLayer` continuous terrain, `fall_limit_y=720`, persistent Rewind history). `campaign.gd` kept for legacy tests. |
| BUG-006 | World map not wired to continuous world | `world/continuous_world.gd`, `ui/continuous_world_map.gd` | High | Fixed | `_toggle_map()` now configures `WorldMap` with `data/continuous_world_v4.json` and discovered landmarks. |
| BUG-007..008 | Text Q&A puzzles / route panels | `world/continuous_world.gd` | High | Replaced in continuous world | Replaced with physical Sanctuary Benches, Brook Bridge valve, 3 Sluice Conductors, and Fold Shutter Rewind latch. |
| BUG-009 | Echo release bypassing physical pickup | `world/continuous_world.gd` | High | Fixed | Enemy defeats drop `pending_echoes`; `[E]` triggers `player.collect()` + upward Echo release beam. |
| BUG-010 | Incomplete player animations | `actors/player/player.gd` | High | Fixed | Wired all 7 `art/runtime/aster_*.png` sheets (`idle`, `run`, `blade`, `jump`, `dodge`, `fire`, `hurt`). |
| BUG-011 | Rewind refund after partial playback | `actors/player/rewind_history.gd` | High | Verified OK | `moved_during_activation` prevents refund after movement; verified by `one_way_platform_contract.gd`. |
| BUG-012 | Backup save overwrite with corrupt primary | `systems/slice_save.gd` | High | Fixed | Added `_is_valid_save(path)` check before copying primary over `.backup`. |
| BUG-013..015 | Boss/enemy balance, art integration, full run | `actors/enemies/`, `Concept art/` | High/Crit | In Progress | Added ledge detection, knockback, hurt flash, `Concept art/` tilesets/props/wildlife; full human playthrough still recommended. |
