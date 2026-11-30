# Echoes of the Aether: Aster — Overhaul Master Plan

## Phase IV authority and current gate — 2026-11-29

Phase IV starts from `cc3ab5d7c26fc207a0bacdb74c9bb41a5514584d` on
`codex/phase4-world-production`. The historical phase descriptions below record
what was attempted; they do **not** establish content, animation or gameplay
completion. The user requires substantial geographical reconstruction and original
content restoration in addition to defect correction. Main must remain unchanged.

`data/world_phase4_migration.json` is the reproducible baseline migration ledger.
It enumerates 357 typed original IDs: 16 regions, 87 landmarks, 105 paths, 14 V4
checkpoints, 12 major puzzles, 16 minor challenges, 56 collectibles, eight enemy
bases, four variants, six bosses, seven optional stories, 15 story sequences,
five weapons (including the blade), and six blueprint upgrades. Every record
contains its original payload/purpose, geographical anchor, dependencies, runtime
evidence, asset requirements, status and physical-test evidence. No record is
physically accepted from source inspection alone.

Generate with `python tools/content_migration_register.py`; verify determinism,
source counts, unique typed IDs and valid path endpoints with
`python tools/content_migration_register.py --check`. This is a static inventory
check, not the required physical whole-campaign test.

The ledger is pinned to the Phase III revision to preserve audit history. Current
acceptance is tracked separately in `data/world_phase4_acceptance.json`, with the
same 357 typed IDs. Its reviewed-revision snapshot separates design approval,
authored terrain, runtime integration, mechanics, assets, static checks, physical
checks and visual review. Each gate is `pending`, `partial`, `verified` or
`not_applicable`; partial evidence never makes an entry accepted. A quoted source
ID is recorded only as an observation. Zero fully accepted entries does not deny
the implemented subsystems: it means complete per-entry production acceptance
has not been demonstrated across every required gate.

Validate with `python tools/live_acceptance_register.py --check`. After an
implementation batch and evidence review, explicitly refresh using
`python tools/live_acceptance_register.py --refresh --revision <commit>` and
check again. The snapshot records its inspected revision and source hashes, so
later commits do not silently become acceptance evidence. Update the curated
evidence rules in that tool when actual physical/visual acceptance expands; do
not automatically promote gates from source references or aggregate green tests.
The `design_approved` gate refers to the current detailed reconstructed design,
not rejection of established original canon. At the historical baseline:

| Content | Exact original-ID evidence | Interpretation |
|---|---:|---|
| Landmarks | 13/87 | Another 16 runtime landmark IDs are unmatched aliases/new IDs; 29 registrations cannot be called 29 original landmarks migrated. |
| Intended V4 checkpoints | 3/14 | Fourteen benches exist, but only three exactly match original designated rest IDs. Validate explicit aliases or intentionally redesign with a recorded mapping. |
| Collectibles | 3/56 | WPN01/02/03 are exact IDs; names/effects still require semantic review. SHD01/02 and Rewind pedestal do not replace original HP/record content. |
| Enemy bases / variants | 8/8 and 0/4 | A quoted source reference is weaker than a physically tested encounter. |
| Bosses | 6/6 referenced | Location, gate, attacks and retry acceptance remain separate. |
| Valid story trigger calls | 0/15 | `S09` is not a valid source story ID. |
| Optional stories | 0/7 | Legacy tracker presence is not continuous-world integration. |

### Shared geography and construction contract

`data/world_phase4_blueprint.json` preserves all V4 landmark/path IDs, topology,
dependencies, direction and atlas polylines. It stores old runtime coordinates
separately from the **proposed** two-axis world coordinates. The 128 pixels per
atlas-unit scale is an editable layout seed, not movement-tested collision
geometry or permission to relocate live saves. The original V4 regional briefs
remain attached so geometry is derived from place/history rather than a chain
of rectangular floors. Read `WORLD_BLUEPRINT.md` in this directory before terrain
assignment. One lead must approve shared coordinates and transition interfaces;
independent terrain agents must not assign competing region positions.

Current gate status: **Phase IV Finalization (Batches 1–4 + Technical Defect & Content Closure)** is implemented across all 16 regions (`TOW` through `GAT`, `0..18400`): genuine Layer-5 Rewind shutter telemetry (`P09`, `M16`, `M14`, zero integer bypasses or `clear_history` test hacks), all 56 collectibles / 87 landmarks / 105 paths (with physical `PATH-078` overflow tunnel & `PATH-086` overhead viaduct lifts replacing teleports), `M02` / `M03` continuous shrines (`BP01`), 12-frame `48x48` pixel-art enemy & variant sprite sheets (`E01`–`E08`, `V01`–`V04`) with continuous-world `E08`/`V04` fold fix, animated `96x96` boss sheets (`B01`–`B06`), Sanctuary Geographical Atlas map with fog-of-war/zoom/pan (`BUG-404`), multi-bus regional audio & pause volume sliders (`Music`/`Ambience`/`SFX`), and entry-specific live acceptance provenance (`BUG-405`). Unscripted **human blind playtest and creative sign-off** (`human_approved_entries: 0`) remains a mandatory manual gate before merging to `main`.

- **Engine**: Godot 4.7.2 (`GL Compatibility`, `640x360` logical view, `1280x720` window)
- **Active Continuous World**: `res://world/continuous_world.tscn` (launched from `res://ui/title.tscn`)
- **Legacy Regression Sandbox**: `res://world/campaign.tscn` + `res://world/sandbox.tscn` (retained for legacy contract tests)

## Phase IV Batches 1–4 & Finalization status — 2026-11-30

Work branch: `codex/phase4-world-production`, baseline `cc3ab5d` (`main` untouched at `aac2114`).
1. **Batch 1 Opening Closure & M02/M03 (`TOW`, `OUT`, `HUN`, `CAM`)**: `world/authored/opening_builder.gd`, `world/authored/batch34_mechanisms.gd`, and `world/continuous_world.gd` deliver Guild Town buildings, Artificer forge yard, Brook Bridge, `OUT-CACHE` (`M02`, `BP01`, `MAP01`), `SHD01` perch, `HUN-BLIND` canopy (`M03`, `DAWN02`, `MAP02`, `PATH-015` tower span), Warp fracture wall (`x=3184`), P02 geographical sightlines (`MAP_ALIGNED`), and all 9 missing landmarks (`87/87` landmarks, `56/56` collectibles). Verified in `tests/production_opening_runner.tscn` and `tests/production_optional_runner.tscn`.
2. **Batch 2 Hydraulic World (`SLU`, `ROT`, `REL`, `5600..11200`)**: `world/authored/hydraulic_world_builder.gd` builds Echo Sluice (`P01`, rotating bronze waterwheel, flow-reactive waterfalls/water/glassfin fish, `M05`, `PATH-035`, 3-tier Sluice lift, animated `B01`), Rootspan (`>=3` elevations, stairwell, `M06` Water Garden, Float Deck shaft, `PATH-040`, optional `M07` + `B02`), and Reliquary Works (`P03` + isolated dead spur, Crane Lift, `M08` Storage Loft, `PATH-049`).
3. **Batch 3 Ancient Civilization & Physical Shortcuts (`SUR`, `WAR`, `VER`, `SIL`, `RES`, `11200..15040`)**: `world/authored/ancient_civilization_builder.gd` and `world/authored/batch34_mechanisms.gd` reconstruct multi-tier `Survey Vault` (`P04`, `M09`, `VAULT_MAP`), fractured `Warped Verge` (`P05` mismatch resets + diamond match, `M10`, `PATH-061/062`), foreign `Veraya Fold` (`veraya-fold` rewind domain boundary, `M11` `WPN02`/`BP04`, `PATH-067`), peaceful enemy-free `Silent Gallery` (`M12` Seren Shrine), `Echo Reservoir` (`P06` dry/alarm/stabilized water states, `M13` Overflow, `B03` Wayfinder Colossus), plus **real physical `PATH-078`** subterranean overflow tunnel + counterweight shaft + express rail replacing legacy teleports.
4. **Batch 4 Final Descent (`REW`, `FOL`, `FIN`, `GAT`, `15040..18400`) & Genuine Layer-5 Rewind**: `world/authored/finale_world_builder.gd` reconstructs `Rewind Sanctuary` (`P07`, `B04`, `P08` infrastructure sync, and **genuine Layer-5 shutter `P09`** backed by `player.collision_mask = 25` and per-activation `RewindHistory.last_attempt` crossing telemetry), **real physical `PATH-086`** overhead archive viaduct + twin vertical shafts + express rail, `Folded Depths` (`PATH-088`, `M16`/`M14` shutters, `P10` Anchor Pairs, optional `B05` Devourer), `Final Approach` (non-linear distributed `P11` Stabilizers A/B/C + Anchor Control, `M15` `WPN03`/`BP06`), and `Warp-Broken Gate` (`B06` Fold Guardian with arena-relative phase-3 anchor, broken gate diagnosis, `P12` `END_DEVICES`, Refuge Terrace).
5. **Enemy Sprite Sheets, Geographical Map, Multi-Bus Audio & Verification**: Generated 12-frame `48x48` pixel-art sprite sheets for `E01`–`E08` and `V01`–`V04` (`tools/build_enemy_art.py`), fixed `E08`/`V04` continuous-world `fold_destination` bounds (`actors/enemies/campaign_enemy.gd`), upgraded `ui/explored_terrain_map.gd` into the interactive fog-of-war Sanctuary Geographical Atlas (`BUG-404`), added multi-bus audio (`SFX`, `Ambience`, `Music`), biome motifs & pause sliders (`systems/game_feel.gd`), fixed `biome_backdrop.gd` upper sky seam (`frontleaves.png`), expanded `tests/production_campaign_runner.tscn` to 7 save/destroy/reload checkpoints + all 15 story flags + optional exclusion checks, added `tests/production_optional_runner.tscn`, `tests/rewind_save_contract.gd`, `tests/network_paths_contract.gd`, and `tests/enemy_variant_arena_contract.gd`, and refactored `tools/live_acceptance_register.py` (`BUG-405`). Genuine remaining gaps stay explicitly tracked in `data/world_phase4_acceptance.json` (uninspected individual closeups for `E04`/`E06`, secondary un-walked cross-links, and `human_approved_entries: 0`).

## Phase V — Alpha Quality, World Refinement & Playtest Preparation (`codex/phase5-alpha-polish`)

Branched from Phase IV checkpoint `5474df5` (leaving `codex/phase4-world-production` and `main` at `aac2114` untouched):
1. **Combat, Bosses, AI & Feel**: Fixed `E02..E08` `hurt_flash` & attack anim timers, `V03` vertical turret beam placement, `E03`/`E05` LOS/cliff-guarded melee lunges, `E07` LOS hover, `E08`/`V04` `test_move`-validated fold destinations, and `E02/E05/E06` armor deflect clang + cyan spark feedback (`actors/enemies/campaign_enemy.gd`). Added `forager.gd` Layer-4 (`oneway_tiles`) collision (`collision_mask = 9`). Upgraded `B01–B06` phase transitions, `boss_roar` FX, directional charge contact hitboxes, and visual armor/phase aura (`actors/enemies/warden.gd`, `campaign_boss.gd`). Added dodge i-frames (`0.22s`, 1 air dodge), 6-frame melee arc, >75% heat vent puffs, terrain footsteps, look-ahead camera tuning, and crossfading biome audio with persisted mixer volume (`user://aster_settings.json`).
2. **World Craft, Pack Hygiene & Routes**: Migrated actively used third-party assets into `res://art/packs/`, gated `Concept art/` via `.gdignore`, and documented licenses (`docs/ASSET_LICENSES.md`). Added animated torches, water, waterfalls, fish, birds, foliage, and 10-frame portal sheets; grounded `ROT-BRIDGE` (`y=542`), widened `ROT-CANOPY` (`336px`), added `PATH-020` canopy skywalk (`4240..8880` gated by `_rootspan_crown_seal`), `PATH-010`/`PATH-096` step landings, and `V4_CHECKPOINTS` support for all 14 canonical checkpoints (`world/continuous_world.gd`); separated optional `M04` from `SIGHT_ROCK`; and removed puzzle-solution spoilers from `[E]` prompts.
3. **Atlas, Menus, Diagnostics & Export**: Upgraded `ui/explored_terrain_map.gd` to render merged real solid walls, one-way decks, lift shafts, and gates clipped strictly inside explored cells with arrow panning and button controls; wired `J`/`I`/`Esc` modal/pause conflict handling; added focus restore on `ControlsMenu` & `AccessibilityMenu`; added opt-in `F9` `PlaytestDiagnostics`; created `art/runtime/aster_icon.png`; exported & smoke-tested `build/windows/aster.exe` (`66.3 MB` `.pck`); and measured sustained rendered performance (`tools/benchmark_sustained.gd`, `docs/OVERHAUL/PLAYTEST_RESULTS.md`).
4. **Closure of Technical Acceptance (`human_approved_entries: 0`)**: Closed all 54 secondary connections (`tests/production_routes_early_runner.gd` & `tests/production_routes_late_runner.gd`), live `E04`/`E06` combat & closeup PNG inspections (`p4_e04_turret.png`, `p4_e06_keeper.png`), and all 14 canonical V4 checkpoint reloads (`data/world_phase4_acceptance.json`). Human blind playtest approval remains `human_approved_entries: 0` pending playtesting via `docs/PLAYTEST_GUIDE.md`.

## Historical phase summaries — not Phase IV acceptance evidence
1. **Audit & Critical Fixes**: Fixed `BUG-012` (`systems/slice_save.gd` backup corruption guard), verified `BUG-011` (`rewind_history.gd` partial-playback refund already guarded), wired `WorldMap` (`M`) in `continuous_world.gd`.
2. **Movement, Pogo & Game Feel**: Upgraded `actors/player/player.gd` with ground/air acceleration, asymmetric gravity, apex hang, ceiling corner correction, all 7 Aster animations, directional blade (`up`/`down` pogo), `systems/game_feel.gd` (hit-stop, squash-and-stretch, bursts, procedural SFX), and `systems/follow_camera.gd` (look-ahead + trauma shake).
3. **Concept Art Tilesets & Parallax**: Built `world_tileset.tres`, `oneway_tileset.tres`, `decor_tileset.tres` via `tools/build_world_tileset.gd`; wired `world/biome_backdrop.gd` (`Parallax2D`) and `GandalfHardcore` props + bird wildlife.
4. **16-Region Continuous World & 6 Bosses**: Implemented `world/continuous_world.gd` + `world/continuous_regions_ext.gd` spanning all 16 canon regions (`x = 0..18400`) and all 6 bosses (`B01`–`B06`), destructible Aether crates, pogo crystals, Sanctuary Benches, physical Sluice conductors, and Fold Shutter Rewind puzzle.
