# Implementation gaps

**Revision inspected:** `899c29adf17d30f758035f7a381730d52cfe2ac5`  
This is a gap inventory, not a completion claim or a final priority decision.

| Area | Verified state | Missing or partial work |
|---|---|---|
| Continuous geography | V4 has region/landmark/path data; atlas uses explored mapped points. | Runtime is still 64 screen-sized rooms. No continuous terrain, camera follow, region terrain streaming, or physically traversable V4 geography. |
| Movement/world bounds | Ground jump, double jump, air fire, dodge, drop-through and wall behavior are coded. | Jump metrics are not yet a systematic terrain contract; fall death and Rewind still have legacy screen assumptions; wall movement approval is unresolved. |
| Rewind | Personal path snapshots, collision checks, resource/cooldown, domain-tagged global positions, activation-wide movement tracking. | Campaign clears history on every room load; no real chunk-boundary test; default safety box remains screen-sized; moving platform/domain lifecycle not established. |
| Enemy Echoes | Persistent physical pickups at defeat location; collection releases Echo and credits energy once; stable IDs prevent duplicate claims. | Pickup is a geometric marker, no polished capture/release animation/audio, limited interaction/overlap review, no continuous-world persistence beyond legacy room/local coordinates. |
| Echo resource | Stored Echo Energy is distinct from Echo souls; player uses Energy for weapons and Rewind. | Full-capacity overflow presentation and capture transaction are only partly represented; no polished Collector animation or concurrency/interrupt review. |
| Combat | Weapon heat/cooling, ranged fire, melee signal, dodge and enemy/boss behavior prototypes exist. | Melee/hazards often use distance/position checks; cover/solid-obstruction rules need review; attack animation timing, combat balance, sound and human playtesting remain. |
| Puzzle design | 12 main puzzle records, optional puzzle sequence, hint tiers and flags exist. | Many core interactions resolve through answer-choice panels rather than physically operated connected machinery; global infrastructure consequences need actual world implementation. |
| World state/ecology | Day clock and biome tint exist; narrative/region notes describe wildlife and changes. | No simulation or event-driven persistent ecology (waterways, wildlife, vegetation, habitat changes) has been demonstrated in the playable world. |
| Map | Atlas can reveal landmarks and authored links; keyboard/controller and pointer selection are in code. | Map is based on visited legacy rooms rather than explored terrain polygons. Map controls need an interactive input pass; no observed terrain shape, player world coordinates, or map annotation persistence. |
| Saves | Schema-v2 room checkpoints, validated restoration, backup recovery, and persistent flags/ledgers exist. | No global coordinates, domain/world revision, region checkpoint anchor, terrain/chunk state, or explicit legacy-to-continuous save migration. |
| Camera/streaming | None in active campaign. | Camera follow, chunk loading/unloading, persistent actors/interactables, world ownership and memory/performance strategy need design and prototype. |
| Content scale | 64 room records; V4 reference has 16 regions, 87 landmarks, 105 path links. | Counts are data records, not individually finished levels; full physical traversal has not been verified. No proof all connections correspond to viable natural terrain. |
| Art/audio | Temporary player/environment assets and geometric markers are used; reference art exists in the worktree. | No full production art bible, consistent tileset pipeline, final character animations, region soundtrack/ambience, comprehensive attribution/license audit, or visual runtime acceptance. Untracked references have not been audited. |
| Platform scope | Project targets desktop/mobile/web configuration; Windows/Linux/macOS/Web exports are reported. | Android setup lacks local SDK/JDK per production notes; iOS needs Apple signing workflow; console requires SDK/access. Native device, browser, console and controller hardware results are not established here. |
| QA | Parent reports 24/24 contracts and a physical opening-route runner pass at this revision. | No independently repeated full playthrough, no hardware/browser check, no complete blind progression test, no broad geometry/softlock proof, and no release QA. |

## Highest-leverage next verification

Build one separate, continuous opening pilot using the real Aster controller and authored terrain while retaining the 64-room campaign unchanged as a fallback. Before declaring this pilot complete, physically validate its required route, map discovery, checkpoint/save/load, enemy Echo pickup, and Rewind behavior across a technical chunk boundary. Do not add final art until the route and mechanics are playable, but preserve a cohesive silhouette/material plan so placeholders do not encode impossible terrain.
