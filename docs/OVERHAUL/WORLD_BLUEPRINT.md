# Phase IV shared geographical construction blueprint

Status: proposed construction scaffold; not collision-ready terrain or accepted
gameplay. Source: V4's 87 landmarks and 105 links, preserving original canon and
stable IDs. Data: `data/world_phase4_blueprint.json`. Baseline runtime positions
are retained as a migration reference, not silently converted to the proposal.

## Coordinate and ownership rules

- World pixels use +X east and +Y down; source V4 atlas coordinates multiply by
  128 for the initial editable composition. Godot's terrain grid remains 16px.
- This is geography-scale placement only. Inside each region, author actual
  walkable silhouette, supports, stairs, roots, shafts, bridge decks, ceilings,
  caverns and recovery paths in editable scenes/TileMapLayers. An atlas polyline
  is never treated as a collision strip or a proof of traversability.
- Keep existing runtime coordinates until their region is deliberately migrated.
  All moved checkpoints, drops, pickups and Rewind domains need explicit save
  migration. Do not apply an affine transform to player saves.
- Region authors own their scene internals, but shared entrance/exit anchors and
  stable-ID names belong to the lead's blueprint. Chunk boundaries preserve
  player/world state and are not level-completion barriers.
- Required gaps/landing clearance must be measured from this branch's actual
  controller. Earlier controller measurements are not assumed to survive Phase II
  movement changes. Camera zones and recovery routes are authored with terrain.

## Regions as connected places

| Region | Historical geography and required internal structure | Route/interaction purpose |
|---|---|---|
| Guild Town | Cliff settlement: public release square, guild street, orphanage hill, roofs, balcony service loop and lower utility street. | Safe movement/interaction learning; ceremony precedes energy tutorial; no combat gate. |
| Outer Wilds | Foothill catchment, brook banks, fallen aqueduct piers, low rock shelves and forest recovery trail. | Observe distant bell/root; short combat clearing and an optional hunter cache above a recognizable return path. |
| Hunter's Reach | Tree-supported lookout decks and masonry skywatch tower across multiple elevations; forest floor below. | Teach vertical orientation before Warp changes connectivity; surface blockage preserves town's existence. |
| Survey Camp | Survey terraces, tents/archive shelter, broken scaffold and a visible maintenance descent. | Geographical map reconstruction locates the old hydraulic route; optional records corroborate it. |
| Echo Sluice | Upper regulator decks, supported wheel hall, lower channels, spillway and Warden court. | Root/Bell/Stone controls operate one water system; wrong sequence resets locally; restored flow changes a visible bridge and the later spillway. |
| Rootspan | Substantial canopy, trunk galleries, root tunnels, water garden and basal caverns around one living giant tree. | Multiple paths rejoin at a garden basin; restored water changes access and local habitat, without inventing world-rewinding. |
| Reliquary Works | Power/receiver halls, foundry floor, upper loft, supported catwalks, maintenance ducts and lifts. | Power routing changes actual transport; upper service route reconnects to Rootspan. |
| Survey Vault | Multi-floor archive, cartographic hall, suspended survey instruments, lower stacks and sealed shelf. | Receiver → archive → anchor is learned as an operating dependency; record reconstruction reveals later spatial routes. |
| Warped Verge | Fractured versions of supported Eldaran structures with readable stable/unstable surfaces and lower return loop. | Spatial anchors describe a localized dungeon fold, not merged dimensions; false routes recover safely. |
| Veraya Fold | Foreign laboratory atrium, clean service decks, specimens, research records and maintenance return seam. | Distinct manufacture shares interpretable circuit logic; foreshadows Orion without granting Relay or Intel to Aster. |
| Silent Gallery | Memorial plaza, halls of names, reflection garden, archive niches and lower crypt routes. | Quiet investigation; ecology/combat does not intrude on required memory theatre; clues and records must not intercept one another indefinitely. |
| Echo Reservoir | Upper inlet, filtration wing, deep central tank, control deck, pressure gates and overflow maintenance. | Safe Echo release remains distinct from water/EE storage; restored system enables Colossus/Sanctuary progress. |
| Rewind Sanctuary | Protected archives, paired shield conductors, Keeper arena, synchronization pedestal and safe return trial. | Historical clues and restored systems precede Keeper/relic acquisition; personal Rewind training has no resource/progress reversal. |
| Folded Depths | Branching underground fracture network with layered transit remnants, recovery basins, predator nest and return shelf. | Rewind mastery changes how Aster crosses persistent shutters; optional predator remains optional. |
| Final Approach | Multi-level service viaduct with three distributed stabilizers, maintenance return loop, rest refuge and visible gate silhouette. | Stabilizers are reached geographically, not three adjacent completion buttons. Isolation keeps failed transit separate from safe release. |
| Warp-Broken Gate | Broad containment court, shattered destination hardware, diagnostic deck, reserve/beacon wiring and sheltered refuge. | Guardian protects passage; diagnosis proves physical failure; beacon sequence and Orion teaser resolve Game I without repairing or bypassing the gate. |

## Whole-world networks and required return loops

Rain/springs feed Wilds and Rootspan catchments. The Sluice regulates transport
water; Works uses that service infrastructure, and the Reservoir filters/stores
its downstream flow. Echo release and stored EE occupy separately marked
conduits; the game must never imply that safe player equipment burns Echoes.
Archives document how this system worked, and spatial anchors explain where the
Warp has damaged its transport links. Biological reactions follow connected
water/habitat changes rather than an expensive planet-wide simulation.

The seven original shortcut edges are mandatory construction obligations:

| ID | Endpoints | Dependency and tangible return purpose |
|---|---|---|
| PATH-035 | SLU-SPILL ↔ HUN-SPLIT | SLUICE_OPEN + SPILL_OPEN; lower spillway returns to remembered hunter fork. |
| PATH-040 | ROT-TUNNEL ↔ SLU-SPLIT | GARDEN_RESTORED + WARDEN_DOWN; garden maintenance tunnel returns to regulator. |
| PATH-049 | REL-LOFT ↔ ROT-CANOPY | LOFT_RELAY + WARDEN_DOWN; powered loft transport reconnects canopy and industry. |
| PATH-062 | WAR-LOOP ↔ VER-GALLERY | LOOP_MARKED + TOPOLOGY_ALIGNED; understood fold provides a legible spatial return. |
| PATH-078 | RES-OVER ↔ WAR-EDGE | RESERVOIR_STABLE + OVERFLOW_ISOLATED; safe overflow maintenance bypass rewards restored pressure. |
| PATH-086 | FOL-LAND ↔ SUR-SHELF | REWIND_TRAINED + SHELF_OPEN + ARCHIVE_RETURN; post-relic archive return reinterprets earlier obstacle. |
| PATH-088 | FOL-ONE ↔ VER-RETURN | REWIND_TRAINED + REWIND_RETURN; personal-history shutter trial exposes a persistent return connection. |

The data also retains 69 main and 29 branch links. Their exact IDs/dependencies
must survive reconstruction; a generic nearby door is not a substitute. Mandatory
clues must be reachable before their own gate, optional content cannot be needed
for the ending, and each return trip must offer changed access, information or a
shorter route. Closed shutters must always leave a recoverable checkpoint path.

## Acceptance and next construction milestone

First build an editable Town/Wilds hub with a real upper/lower loop and supported
landforms, using the current-runtime coordinate adapter. Review its actual
screenshots against the town/forest concepts and verify the entire loop through
inputs before copying the construction standard into the Sluice/Rootspan hub.
Then move authored regions into the final shared topology one at a time with
checkpoint/interaction/save mappings, preserving a runnable route throughout.

For each region record mandatory and optional traversals, pre/post mechanism
state, camera framing, checkpoint retry path, encounters, original content IDs,
three representative runtime views and remaining visual defects. Static graph
connectivity, tile counts and this blueprint do not prove any of these outcomes.
