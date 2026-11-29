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

Current gate status: **Batches 1–4 (all 16 regions, `TOW` through `GAT`)** now have Phase IV authored multi-elevation terrain, animated `96x96` boss sprite sheets (`B01`–`B06`), Layer-5 Rewind shutter traversal (`P09`, `M16`, `M14`), continuous save isolation, `SideStoryTracker` journal integration, visually inspected dry/active runtime PNG captures across all 16 regions, and `69/69` passing tests (`44/44` contracts + `25/25` physical scene runners including `production_opening_runner`, `production_hydraulic_runner`, `production_ancient_runner`, `production_finale_runner`, and unified start-to-ending `production_campaign_runner`). Unscripted **human blind playtest and creative sign-off** (`human_approved_entries: 0`) remains a separate manual release gate before merging to `main`.

- **Engine**: Godot 4.7.2 (`GL Compatibility`, `640x360` logical view, `1280x720` window)
- **Active Continuous World**: `res://world/continuous_world.tscn` (launched from `res://ui/title.tscn`)
- **Legacy Regression Sandbox**: `res://world/campaign.tscn` + `res://world/sandbox.tscn` (retained for legacy contract tests)

## Phase IV Batches 1–4 status — 2026-11-29

Work branch: `codex/phase4-world-production`, baseline `cc3ab5d` (`main` untouched at `aac2114`).
1. **Batch 1 Opening Closure (`TOW`, `OUT`, `HUN`, `CAM`)**: `world/authored/opening_builder.gd` and `world/continuous_world.gd` deliver Guild Town buildings, Artificer forge yard, Brook Bridge, Warp fracture wall (`x=3184`), P02 geographical sightlines (`MAP_ALIGNED`), and Camp descent to `SLU-ENTRY`. Verified in `tests/production_opening_runner.tscn` and visually reviewed in `art/previews/p4_guild_town_visual.png` through `p4_survey_camp_visual.png`.
2. **Batch 2 Hydraulic World (`SLU`, `ROT`, `REL`, `5600..11200`)**: `world/authored/hydraulic_world_builder.gd` builds Echo Sluice (`P01`, rotating bronze waterwheel, flow-reactive waterfalls/water/glassfin fish, `M05`, `PATH-035`, 3-tier Sluice lift, animated `B01`), Rootspan (`>=3` elevations, stairwell, `M06` Water Garden, Float Deck shaft, `PATH-040`, optional `M07` + `B02`), and Reliquary Works (`P03` + isolated dead spur, Crane Lift, `M08` Storage Loft, `PATH-049`).
3. **Batch 3 Ancient Civilization (`SUR`, `WAR`, `VER`, `SIL`, `RES`, `11200..15040`)**: `world/authored/ancient_civilization_builder.gd` and `world/authored/batch34_mechanisms.gd` reconstruct multi-tier `Survey Vault` (`P04`, `M09`, `VAULT_MAP`), fractured `Warped Verge` (`P05` mismatch resets + diamond match, `M10`, `PATH-061/062`), foreign `Veraya Fold` (`veraya-fold` rewind domain boundary, `M11` `WPN02`/`BP04`, `PATH-067`), peaceful enemy-free `Silent Gallery` (`M12` Seren Shrine), and `Echo Reservoir` (`P06` dry/alarm/stabilized water states, `M13` Overflow, `PATH-078`, and `B03` Wayfinder Colossus in `RES-COURT`).
4. **Batch 4 Final Descent (`REW`, `FOL`, `FIN`, `GAT`, `15040..18400`) & Layer-5 Rewind Fix**: `world/authored/finale_world_builder.gd` reconstructs `Rewind Sanctuary` (`P07`, `B04`, `P08` infrastructure sync, and **genuine Layer-5 shutter `P09`** backed by `player.collision_mask = 25` and `RewindHistory.completions`), `Folded Depths` (`PATH-086/088`, `M16`/`M14` shutters, `P10` Anchor Pairs, optional `B05` Devourer), `Final Approach` (non-linear distributed `P11` Stabilizers A/B/C + Anchor Control, `M15` `WPN03`/`BP06`), and `Warp-Broken Gate` (`B06` Fold Guardian, broken gate diagnosis, `P12` `END_DEVICES`, Refuge Terrace). Removed the obsolete `_fold_shutter` dummy at `x=10960` (`PATH-051` is open per canon).
5. **Visual Polish & Full Regression Suite (`69/69`)**: Generated and imported animated `96x96` 12-frame sprite sheets for `B03`–`B06` (`tools/build_batch34_art.py`) alongside `astrolabe_frame.png`, `veraya_terminal.png`, `memorial_monolith.png`, and `stabilizer_pylon.png`. Captured and visually reviewed all 14 new Batch 3–4 screenshots (`art/previews/p4_survey_vault.png` through `p4_broken_gate_b06.png`, fixing the Veraya enclosure vertical backdrop and Warp-Broken Gate prompt placement). Verified `44/44` contracts and `25/25` physical scene runners (`69/69`, including `tests/production_ancient_runner.tscn`, `tests/production_finale_runner.tscn`, and full unbroken `tests/production_campaign_runner.tscn`) inside an isolated temp user-data sandbox with SHA-256 save-hash verification. Genuine partial items remain tracked in `data/world_phase4_acceptance.json` (`E01`–`E08`/`V01`–`V04` vector silhouettes & isolated variant trials, `M02`/`M03` continuous shrines, `DAWN01`–`03`, secondary pickups/paths, and `human_approved_entries: 0`).

## Historical phase summaries — not Phase IV acceptance evidence
1. **Audit & Critical Fixes**: Fixed `BUG-012` (`systems/slice_save.gd` backup corruption guard), verified `BUG-011` (`rewind_history.gd` partial-playback refund already guarded), wired `WorldMap` (`M`) in `continuous_world.gd`.
2. **Movement, Pogo & Game Feel**: Upgraded `actors/player/player.gd` with ground/air acceleration, asymmetric gravity, apex hang, ceiling corner correction, all 7 Aster animations, directional blade (`up`/`down` pogo), `systems/game_feel.gd` (hit-stop, squash-and-stretch, bursts, procedural SFX), and `systems/follow_camera.gd` (look-ahead + trauma shake).
3. **Concept Art Tilesets & Parallax**: Built `world_tileset.tres`, `oneway_tileset.tres`, `decor_tileset.tres` via `tools/build_world_tileset.gd`; wired `world/biome_backdrop.gd` (`Parallax2D`) and `GandalfHardcore` props + bird wildlife.
4. **16-Region Continuous World & 6 Bosses**: Implemented `world/continuous_world.gd` + `world/continuous_regions_ext.gd` spanning all 16 canon regions (`x = 0..18400`) and all 6 bosses (`B01`–`B06`), destructible Aether crates, pogo crystals, Sanctuary Benches, physical Sluice conductors, and Fold Shutter Rewind puzzle.
