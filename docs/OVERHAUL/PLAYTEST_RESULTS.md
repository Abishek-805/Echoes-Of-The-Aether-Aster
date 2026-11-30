# Playtest & Automated Verification Results

## Runtime Screenshots & Visual Review (`tools/capture_continuous_views.gd`)
- Opening, Hydraulic, Ancient Civilization & Finale regions (`art/previews/cw_*.png`, `p4_*.png`), plus updated `p4_outer_cache_m02.png`, `p4_hunters_blind_m03.png`, and `p4_map_preview.png`.
- Visual inspections confirmed seamless parallax skies across `Outer Wilds` / `Hunter's Reach` (after removing the opaque-top `frontleaves.png` layer), fog-of-war & multi-elevation Atlas rendering (`M`), bespoke `48x48` enemy/variant sprite sheets (`E01`–`E03`, `E05`, `E07`–`E08`, `V01`–`V04`), and animated `96x96` boss sprites (`B01`–`B06`).
- Remaining visual/manual items tracked honestly in `data/world_phase4_acceptance.json`: isolated closeup runtime PNGs for `E04` and `E06`, secondary un-walked auxiliary cross-links, and unscripted **human blind playtesting** (`human_approved_entries: 0`).

## Rendered Continuous-World Performance Benchmark (`tools/benchmark_continuous_world.gd`)
Measured via Godot 4.7.2 (`GL Compatibility`, NVIDIA RTX 3050 A Laptop GPU, 60 rendered frames per region, isolated save sandbox):

| Region | Avg Frame Time (ms) | Max Frame Time (ms) | Actors | Scene Nodes |
|---|---:|---:|---:|---:|
| Guild Town | 6.94 | 11.32 | 29 | 667 |
| Rootspan | 7.25 | 13.17 | 29 | 667 |
| Veraya Fold | 6.91 | 9.65 | 29 | 667 |
| Folded Depths | 7.29 | 15.53 | 29 | 667 |
| Warp-Broken Gate | 7.16 | 16.88 | 29 | 667 |

- **Static Memory**: `70.0 MB` (`peak: 70.1 MB`)
- **Save File Probe**: `664 bytes` JSON (`user://benchmark_probe.json`)

## Automated Regression & Contract Suite (`tests/run_full_regression.py`)
Executed in an isolated temporary user-data directory with SHA-256 verification ensuring real production saves remain untouched:
- **Rewind & Persistence (`BUG-401`, `BUG-403`)**: `tests/rewind_save_contract.gd`
- **Enemy/Variant AI, Sprite Sheets & Continuous Bounds**: `tests/enemy_variant_arena_contract.gd`
- **V4 Topology & 105-Path Endpoint Integrity**: `tests/network_paths_contract.gd`
- **Physical Scene Runners**:
  - `tests/production_opening_runner.tscn` (Opening spine & P02)
  - `tests/production_hydraulic_runner.tscn` (Echo Sluice, Rootspan, Reliquary Works, B01/B02)
  - `tests/production_ancient_runner.tscn` (Survey Vault, Warped Verge, Veraya Fold, Silent Gallery, Echo Reservoir, physical PATH-078, B03)
  - `tests/production_finale_runner.tscn` (Rewind Sanctuary, Folded Depths, Final Approach, Warp-Broken Gate, physical PATH-086, Layer-5 P09/M16/M14, B04/B05/B06)
  - `tests/production_optional_runner.tscn` (`AR01..05, 12, 14..15, 17, 21..24`, `DAWN01..04`, `MEM01`, `SHD01`, `M02`/`BP01`/`MAP01`, `M03`/`DAWN02`/`MAP02`, `WPN01..03` firing & persistence, dynamic side stories)
  - `tests/production_campaign_runner.tscn` (Start-to-ending run across all 15 stories, 7 save/destroy/reload checkpoints, and optional-content exclusion checks)
