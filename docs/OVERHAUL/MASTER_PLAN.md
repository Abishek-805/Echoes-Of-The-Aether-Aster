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
implementation acceptance must cite new runtime tests separately. At that baseline:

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

Current unfinished gate: **Milestone A** critical corrections and full baseline
execution, with **Milestone B** exact-ID register and shared blueprint drafted.
No region is yet accepted as reconstructed solely because these artifacts exist.
Continue through milestones C–H from the user request; do not stop at A/B.

- **Engine**: Godot 4.7.2 (`GL Compatibility`, `640x360` logical view, `1280x720` window)
- **Active Continuous World**: `res://world/continuous_world.tscn` (launched from `res://ui/title.tscn`)
- **Legacy Regression Sandbox**: `res://world/campaign.tscn` + `res://world/sandbox.tscn` (retained for legacy contract tests)

## Phase IV checkpoint — 2026-11-29

Work branch: `codex/phase4-world-production`, baseline `cc3ab5d`.
Save-path injection and optional domain validation are integrated; QA uses an
isolated user-data directory and fingerprints production save/config files.
The intro now triggers, the Rewind sequence uses `ECHO_REWIND`, and a nearer
pickup takes priority over an overlapping bench. These targeted checks pass;
all fifteen story triggers are not yet implemented.

The exact-ID ledger covers 357 original entries. The editable opening study in
`world/authored/opening_preview.tscn` passed its input-driven traversal test but
is not wired into production. Highest roofs, full reverse routes, combat and
visual acceptance remain open. Do not label the sixteen production regions
reconstructed based on the study or ledger.

Next work: finish Milestone A story/weapon/shutter/ending/persistence corrections;
reconcile the proposed two-axis scaffold with the opening study, then integrate
and physically review that authored section before expanding regions. The full
fresh-expedition-to-refuge input runner and runtime visual review remain required.

## Historical phase summaries — not Phase IV acceptance evidence
1. **Audit & Critical Fixes**: Fixed `BUG-012` (`systems/slice_save.gd` backup corruption guard), verified `BUG-011` (`rewind_history.gd` partial-playback refund already guarded), wired `WorldMap` (`M`) in `continuous_world.gd`.
2. **Movement, Pogo & Game Feel**: Upgraded `actors/player/player.gd` with ground/air acceleration, asymmetric gravity, apex hang, ceiling corner correction, all 7 Aster animations, directional blade (`up`/`down` pogo), `systems/game_feel.gd` (hit-stop, squash-and-stretch, bursts, procedural SFX), and `systems/follow_camera.gd` (look-ahead + trauma shake).
3. **Concept Art Tilesets & Parallax**: Built `world_tileset.tres`, `oneway_tileset.tres`, `decor_tileset.tres` via `tools/build_world_tileset.gd`; wired `world/biome_backdrop.gd` (`Parallax2D`) and `GandalfHardcore` props + bird wildlife.
4. **16-Region Continuous World & 6 Bosses**: Implemented `world/continuous_world.gd` + `world/continuous_regions_ext.gd` spanning all 16 canon regions (`x = 0..18400`) and all 6 bosses (`B01`–`B06`), destructible Aether crates, pogo crystals, Sanctuary Benches, physical Sluice conductors, and Fold Shutter Rewind puzzle.
