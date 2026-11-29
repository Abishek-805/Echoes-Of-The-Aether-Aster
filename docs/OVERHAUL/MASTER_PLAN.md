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

Current unfinished gates: **Batch 1 (Opening Production Spine)** and **Batch 2 (Hydraulic World)** are physically built, visually inspected in dry/restored states, and verified by dedicated production runners plus the full 66-test regression suite (`44/44` contracts + `22/22` physical runners); **Batches 3–4** (Survey Vault, Warped Verge, Silent Gallery, Echo Reservoir, Rewind Sanctuary, Folded Depths, Warp-Broken Gate, `B03`–`B06` physical combat runners, remaining collectibles/optional stories, and a single unbroken end-to-end campaign playthrough) remain open before any entry reaches full `accepted` status.
No region is finished solely because its scene, source ID or register exists; continue through Batches 3–4 without touching `main`.

- **Engine**: Godot 4.7.2 (`GL Compatibility`, `640x360` logical view, `1280x720` window)
- **Active Continuous World**: `res://world/continuous_world.tscn` (launched from `res://ui/title.tscn`)
- **Legacy Regression Sandbox**: `res://world/campaign.tscn` + `res://world/sandbox.tscn` (retained for legacy contract tests)

## Phase IV Batch 1–2 status — 2026-11-29

Work branch: `codex/phase4-world-production`, baseline `cc3ab5d` (`main` untouched at `aac2114`).
1. **Batch 1 Opening Closure (`TOW`, `OUT`, `HUN`, `CAM`)**: `world/authored/opening_builder.gd` and `world/continuous_world.gd` deliver Guild Town buildings, Artificer forge yard, Brook Bridge, Warp fracture wall (`x=3184`), P02 geographical sightlines (`MAP_ALIGNED`), and Camp descent to `SLU-ENTRY`. Verified in `tests/production_opening_runner.tscn` (`11` milestones through `CHECKPOINT_RECOVERED`) and visually reviewed in `art/previews/p4_guild_town_visual.png` through `p4_survey_camp_visual.png`.
2. **Batch 2 Hydraulic World (`SLU`, `ROT`, `REL`, `5600..11200`)**: `world/authored/hydraulic_world_builder.gd` builds Echo Sluice (`P01` ordered feeder loop, rotating bronze waterwheel, flow-reactive waterfalls/water/glassfin fish, `M05` Spillway, `PATH-035` upper viaduct, 3-tier Sluice lift, animated `B01` Sluice Warden fight), Rootspan (`>=3` elevations with grounded trunk pillars, stairwell to canopy bypass, Forgotten Water Garden `M06` restoration, Float Deck shaft to `PATH-040` Underroot Culvert return, and optional Moss Hollow `M07` + animated `B02` Mossbound Titan fight), and Reliquary Works (4 elevations with furnace/gears, ordered `P03` + isolated dead spur, Crane Lift to `M08` Storage Loft, and `PATH-049` Canopy Rail return).
3. **Runtime Combat & Hitbox Fixes**: Fixed boss body-bounds hit testing (`_actor_hit_distance`), restored `0.18s` slam timer in `actors/enemies/warden.gd`, and replaced typed `actors` iteration over freed enemies/bosses in `world/continuous_world.gd` so multi-boss defeats do not crash later encounters.
4. **Verification & Remaining Batches 3–4**: All `44/44` contract tests and `22/22` physical scene runners (`66/66`) pass via `python tests/run_full_regression.py` with production save-hash isolation verified. Dry and restored Batch 2 views (`art/previews/p4_sluice_*.png`, `p4_rootspan_canopy.png`, `p4_water_garden*.png`, `p4_moss_hollow_b02.png`, `p4_reliquary_*.png`) were visually inspected. Remaining Phase IV work: Batches 3–4 reconstruction (`SUR` through `END`), physical combat/puzzle runners for `P04`, `P09`, `P12`, `B03`–`B06`, remaining collectibles/optional stories, and a unified unbroken start-to-ending physical playthrough.

## Historical phase summaries — not Phase IV acceptance evidence
1. **Audit & Critical Fixes**: Fixed `BUG-012` (`systems/slice_save.gd` backup corruption guard), verified `BUG-011` (`rewind_history.gd` partial-playback refund already guarded), wired `WorldMap` (`M`) in `continuous_world.gd`.
2. **Movement, Pogo & Game Feel**: Upgraded `actors/player/player.gd` with ground/air acceleration, asymmetric gravity, apex hang, ceiling corner correction, all 7 Aster animations, directional blade (`up`/`down` pogo), `systems/game_feel.gd` (hit-stop, squash-and-stretch, bursts, procedural SFX), and `systems/follow_camera.gd` (look-ahead + trauma shake).
3. **Concept Art Tilesets & Parallax**: Built `world_tileset.tres`, `oneway_tileset.tres`, `decor_tileset.tres` via `tools/build_world_tileset.gd`; wired `world/biome_backdrop.gd` (`Parallax2D`) and `GandalfHardcore` props + bird wildlife.
4. **16-Region Continuous World & 6 Bosses**: Implemented `world/continuous_world.gd` + `world/continuous_regions_ext.gd` spanning all 16 canon regions (`x = 0..18400`) and all 6 bosses (`B01`–`B06`), destructible Aether crates, pogo crystals, Sanctuary Benches, physical Sluice conductors, and Fold Shutter Rewind puzzle.
