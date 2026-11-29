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

Current unfinished gates: **Milestone A** still lacks earned archive/Rewind and
ending progression despite completed isolated baseline checks; **Milestone B** has
the historical ledger, live acceptance register and shared geography scaffold;
**Milestone C** has integrated editable opening graybox routes, but production
art, original-content parity and the real opening journey remain unaccepted.
No region is finished solely because its scene, source ID or register exists.
Continue through milestones C–H; do not restart planning or stop at A/B.

- **Engine**: Godot 4.7.2 (`GL Compatibility`, `640x360` logical view, `1280x720` window)
- **Active Continuous World**: `res://world/continuous_world.tscn` (launched from `res://ui/title.tscn`)
- **Legacy Regression Sandbox**: `res://world/campaign.tscn` + `res://world/sandbox.tscn` (retained for legacy contract tests)

## Phase IV checkpoint — 2026-11-29

Work branch: `codex/phase4-world-production`, baseline `cc3ab5d`.
Save-path injection and optional domain validation are integrated; QA uses an
isolated user-data directory and fingerprints production save/config files.
The intro now triggers, the Rewind sequence uses `ECHO_REWIND`, and a nearer
pickup takes priority over an overlapping bench. These targeted checks pass;
all fifteen canonical router entries are now connected, but the archive,
Rewind-training and emergency-power prerequisites still require legitimate
mechanics and a combined physical story playthrough.

The exact-ID ledger covers 357 original entries. The editable opening scene is
wired through `world/authored/opening_builder.gd` into the production controller.
Its fixture traverses roofs, maintenance deck, Hunter join and lower/brook return
loop with real movement. The fixture directly changes gate collision and does
not prove production story, puzzles, combat, pickups or visual quality. The
separate real-campaign opening runner remains required. Do not label the sixteen
production regions reconstructed based on this scene or ledger.

Next work: finish earned archive/Rewind/shutter/ending progression; reconcile the
two-axis scaffold with the opening terrain, integrate licensed opening art and
original landmarks/content, and test the real fresh production opening before
expanding the same standard through subsequent batches. Fourth-weapon selection,
owned gear choices and per-weapon heat/released-Echo reload checks are present;
physical acquisition and all device controls remain separate acceptance gates.
The full fresh-expedition-to-Survey-Camp input runner (`tests/production_opening_runner.tscn`) now passes with real walking/jumping/shooting/dialogue input (`INTRO_DONE` -> `BRIEFED` -> `TUTORIAL_DONE` -> `BRIDGE_OPEN` -> `FIRST_ECHO_RELEASED` -> `WARP` -> `CAMP_RECORD_SEEN`). Concept art tile surfaces, houses, stone forge, torches, brook water, aqueduct rocks, tall grass, campfire, and layered townsfolk NPCs were integrated into `opening_builder.gd` and visually inspected in `art/previews/p4_*.png`. Ordered/physical puzzle prerequisites (`P02` `MAP_ALIGNED`, `P04` ordered `ARCHIVE_ALIGNED` with reset, `P09` `REWIND_TRAINED`, `P12` `END_DEVICES`), upgrade-derived save ceilings, canonical enemy variants `V01`–`V04`, and unique visual identities for bosses `B01`–`B06` are active and covered by contract suites (`12/12` continuous/Phase IV checks passing). Regions beyond Survey Camp and full cross-world boss combat runners remain pending acceptance.

## Historical phase summaries — not Phase IV acceptance evidence
1. **Audit & Critical Fixes**: Fixed `BUG-012` (`systems/slice_save.gd` backup corruption guard), verified `BUG-011` (`rewind_history.gd` partial-playback refund already guarded), wired `WorldMap` (`M`) in `continuous_world.gd`.
2. **Movement, Pogo & Game Feel**: Upgraded `actors/player/player.gd` with ground/air acceleration, asymmetric gravity, apex hang, ceiling corner correction, all 7 Aster animations, directional blade (`up`/`down` pogo), `systems/game_feel.gd` (hit-stop, squash-and-stretch, bursts, procedural SFX), and `systems/follow_camera.gd` (look-ahead + trauma shake).
3. **Concept Art Tilesets & Parallax**: Built `world_tileset.tres`, `oneway_tileset.tres`, `decor_tileset.tres` via `tools/build_world_tileset.gd`; wired `world/biome_backdrop.gd` (`Parallax2D`) and `GandalfHardcore` props + bird wildlife.
4. **16-Region Continuous World & 6 Bosses**: Implemented `world/continuous_world.gd` + `world/continuous_regions_ext.gd` spanning all 16 canon regions (`x = 0..18400`) and all 6 bosses (`B01`–`B06`), destructible Aether crates, pogo crystals, Sanctuary Benches, physical Sluice conductors, and Fold Shutter Rewind puzzle.
