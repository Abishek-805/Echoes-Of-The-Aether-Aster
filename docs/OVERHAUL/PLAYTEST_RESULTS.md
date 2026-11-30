# Playtest & Automated Verification Results (Phase V Alpha Prep)

## Runtime Screenshots & Visual Review (`tools/capture_continuous_views.gd`)
- Inspected full regional continuous captures (`art/previews/cw_*.png`, `p4_*.png`), restored hydraulic scenes (`p4_water_garden_restored.png`, `p4_echo_reservoir_active.png`), upgraded terrain-silhouette exploration map (`p4_map_preview.png`), and dedicated closeups for `E04` (`p4_e04_turret.png`) and `E06` (`p4_e06_keeper.png`).
- Inspecting `p4_e04_turret.png` uncovered `forager.gd` missing Layer-4 (`oneway_tiles`) collision (`collision_mask = 1 -> 9`), fixed so `REL-TUR-01` and elevated deck units stand solidly on one-way platforms.
- Unscripted **human blind playtesting & creative approval** remains explicitly pending (`human_approved_entries: 0` in `data/world_phase4_acceptance.json`).

## Sustained Rendered Performance Benchmark (`tools/benchmark_sustained.gd`)
Measured via Godot 4.7.2 (`GL Compatibility`, NVIDIA RTX 3050 A Laptop GPU, 1280x720 window, `--disable-vsync`, 20 warmup frames excluded, 705 sampled rendered frames across biome travel, active combat/particles, restored waterfalls/wildlife, Rewind ribbon playback, Exploration Map pan/zoom, and live save/destroy/reload):

| Metric | Measured Result |
|---|---:|
| Sampled Frames (after 20-frame warmup) | `705` |
| Average Frame Time / FPS | `2.49 ms` (`401.3 FPS`) |
| Median Frame Time (`p50`) | `2.08 ms` |
| 95th Percentile (`p95`) | `4.54 ms` |
| 99th Percentile (`p99`) | `6.48 ms` |
| Worst Frame Spike (map terrain cache/reload boundary) | `33.17 ms` |
| Save + Destroy + Reload Duration | `174.49 ms` |
| Peak Static Memory | `71.49 MB` |

## Standalone Windows Release Export (`build/windows/aster.exe`)
- **Executable**: `build/windows/aster.exe` (`109,178,368` bytes) + `build/windows/aster.pck` (`66,372,248` bytes).
- Pack migration moved actively used spritesheets/props out of `Concept art/` into `res://art/packs/`, gated `Concept art/` with `.gdignore`, and tightened `export_presets.cfg` exclusions.
- Verified launch, OpenGL 3.3 initialization, and clean quit (`--quit-after 45`) in an isolated `%APPDATA%` sandbox.

## Automated Regression & Contract Suite (`tests/run_full_regression.py`)
Executed in an isolated temporary user-data directory with SHA-256 verification ensuring real production saves remain untouched:
- **Contracts**: `continuous_world_contract.gd`, `continuous_story_router_contract.gd`, `rewind_save_contract.gd`, `network_paths_contract.gd`, `enemy_variant_arena_contract.gd`, `ui_map_diagnostics_contract.gd`, `platform_contract.gd`, and all legacy/core system contracts.
- **Physical Scene Runners**:
  - `tests/production_opening_runner.tscn` (Opening spine, `P02`, `M04` pack separation)
  - `tests/production_hydraulic_runner.tscn` (Echo Sluice, Rootspan, Reliquary Works, `B01`/`B02`)
  - `tests/production_ancient_runner.tscn` (Survey Vault, Warped Verge, Veraya Fold, Silent Gallery, Echo Reservoir, physical `PATH-078`, `B03`)
  - `tests/production_finale_runner.tscn` (Rewind Sanctuary, Folded Depths, Final Approach, Warp-Broken Gate, physical `PATH-086`, Layer-5 `P09`/`M16`/`M14`, `B04`/`B05`/`B06`)
  - `tests/production_optional_runner.tscn` (Optional collectibles including `SHD02` High Canopy climb, `M02`/`M03`, `WPN01..03`, side stories)
  - `tests/production_campaign_runner.tscn` (Uninterrupted campaign start-to-ending across all 15 stories, 7 reload checkpoints, and strict optional-content exclusion checks)
  - `tests/production_routes_early_runner.tscn` (All 26 Batch 1–2 secondary connections `PATH-007`..`PATH-048` + live `E04` combat states)
  - `tests/production_routes_late_runner.tscn` (All 28 Batch 3–4 secondary connections `PATH-052`..`PATH-104` + live `E06` armor deflect/combat + all 14 canonical V4 checkpoints `OUT-TRAIL`..`GAT-REFUGE` save/destroy/reload)
