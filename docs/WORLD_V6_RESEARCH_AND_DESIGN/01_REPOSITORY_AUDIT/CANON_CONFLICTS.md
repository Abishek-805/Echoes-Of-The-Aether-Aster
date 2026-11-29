# Canon conflicts and implementation decisions

**Revision inspected:** `899c29adf17d30f758035f7a381730d52cfe2ac5`  
This file separates owner-approved decisions from prototype behavior. It proposes no canon changes.

## Owner-approved decisions to preserve

Sources: `docs/PLAYER_DIRECTED_OVERRIDES.md`, `docs/design_v2/00_MASTER_CANON/CANON_DECISIONS.md`, and current design docs.

- Aster's game is single-player and includes double jump and airborne shooting. These later owner instructions override older V2 single-jump restrictions.
- The project should remain completable using placeholders before final art replacement; the world should still communicate coherent geography and history during graybox production.
- A world day/night cycle is required. Keyboard **M** opens a map that reveals only explored locations.
- Weapons have no ammunition, magazines, or reloads. They spend stored Echo Energy, heat with sustained firing, and cool automatically; melee remains available at zero Energy or while overheated.
- The Echo Collector captures a bound/liberated Echo, safely releases it, and stores the resulting Echo Energy. The player consumes energy, not souls. Full-capacity excess dissipates safely.
- Echo Rewind is Aster's only personal relic ability. It may rewind Aster's recent personal state; it must not reverse permanent world progress, duplicate items, restore spent weapon energy, or reverse heat.
- The final game of the trilogy is *Echoes of the Aether: The Lost Echoes*. Orion is an NPC ally in Aster's game II, and Echo Relay remains Orion's unfinished advanced space-time concept until a quest in III.
- At the end of Aster's game, the final gate remains physically broken because of the Echo Warp. Orion must help Aster escape in game II.
- Eldara is Aster's homeworld, Veraya is Orion's, and Nalora is the ancient civilization planet for III. The two planets' dungeons, rather than dimensions, are what merge during the Echo Warp event in game II.

## Conflicts or questions requiring owner decision

| Topic | Documented approval / state | Source implementation | Treatment in V6 |
|---|---|---|---|
| Wall jump | Not listed as an approved movement ability in `PLAYER_DIRECTED_OVERRIDES.md`; earlier conversation specifically left it unresolved. | `player.gd` jumps away from a wall when jump is buffered and caps downward wall velocity, so wall-jump and wall-slide behavior exist. | Mark as **unapproved implementation behavior**, not canon. Do not build critical routes around it until the owner decides. |
| Wall slide | Same unresolved status. | `is_on_wall() and velocity.y > 75` clamps fall speed. | Keep out of movement metrics and mandatory progression pending the decision. |
| “All Metroidvania features” | Owner asked for familiar mechanics appropriate to the game's established design and stated not to add checklist mechanics without a world/gameplay purpose. | Current code has double jump, wall movement, dodge, melee, ranged weapons, healing, Rewind, shortcuts and gates. | Do not infer approval for dash, wall climb, grappling, crouch, or other powers. Design each as proposal, not new canon. |
| Rewind across chunks | Canon says Rewind concerns Aster's personal state and cannot reverse permanent world consequences. | Current `load_room()` clears history. New snapshots are domain-tagged/global, but runtime still uses screen rooms and legacy safety bounds. | A continuous pilot must preserve personal rewind only inside a defined safe spatial domain and never roll back permanent world-state ledgers. |
| Echo pickup interaction | Canon permits collection of an Echo liberated by a defeated enemy through the Collector; environmental bound Echoes use interaction. | Latest code creates physical drops for defeated enemies and uses the interact action to collect/release. | Consistent with canon. Maintain stable one-time IDs and commit the release transaction without duplicating drops. |
| Legacy campaign graph | V2 describes an authored topology and new V4 describes continuous geographic spaces. | Runtime continues to use room IDs, local layouts, x-edge transitions and route panels at junctions. | Treat graph IDs as compatibility/test data during migration, not as the final fiction of separate levels. |
| Day/night | Explicitly requested. | Campaign advances a saved day clock and applies biome `CanvasModulate` tint; this is not a full weather/ecology simulation. | Approved feature is present in prototype form. Do not claim persistent ecosystem changes are implemented. |
| Map reveal | M and unexplored-layout secrecy are explicitly approved. | Atlas marks legacy-mapped landmarks on room visitation, not area polygons derived from actual movement. | Keep the secrecy rule; migrate discovery to explored terrain rather than exposing planned atlas geography. |
| Scope and platforms | Owner wants PC/mobile/console/web support and a complete placeholder game. | Config is 640×360 with GL Compatibility and exports have been reported for desktop/web; platform hardware is not validated. | Treat export configuration as a target, not a guarantee. Android/iOS/console readiness remains open. |

## Historical material not automatically active

Old co-op timing, reload animation entries, detailed earlier Relay ideas, and other V2 proposals may remain in the source archive. Current explicit overrides and trilogy canon take priority. A future proposal that changes one of these decisions must be labeled and accepted before it is treated as canon.
