# Comparative world-design analysis — initial evidence pass

**Status:** initial source-backed synthesis; not a complete catalogue or final design decision.  
**Access date:** 2026-11-28.  
**Method limit:** this pass uses official developer/publisher material and a developer interview. It does not claim an independently completed playthrough of these games. The observations below distinguish published facts from design interpretation.

## Why these cases

This small first batch covers several different ways to make exploration legible and rewarding: a ruined kingdom with authored regions (Hollow Knight), a labyrinth guided by ability gates and mapping (Metroid), a continuous painterly platform world designed through blockout iteration (Ori and the Will of the Wisps), and a dense puzzle world whose tools can have multiple uses (Animal Well). These are comparison points, not templates to copy.

## Evidence matrix

| Case | Source-backed design fact | Design interpretation | Aster question to test |
|---|---|---|---|
| Hollow Knight | Team Cherry describes Hallownest as an underground kingdom, publishes comparisons of the same location as its visual treatment evolved, and describes King’s Pass as an opening tutorial area. Their early playtest also exposed a large difference between estimated and observed completion time and caused enemy/area refinements. | World identity can be built through repeated landmarks, regional contrast and iteration on a playable route. Player assumptions about geometry and enemies need observation, not designer expectation. | Can a landmark remain recognizable from several routes, and do outside players read the intended path and threat behavior? |
| Super Metroid / Metroid Dread | Nintendo describes Metroid as an exploratory maze where acquired items expand reachable space and alternate routes. Dread’s map can highlight recurring door/block types, accept player markers and show hidden-item hints; Nintendo says main-path breakable blocks carry clues. | The map can function as a player’s external memory and route-planning tool, while environmental clues keep the world itself informative. | How can the map record explored geography and previously noticed blockers without revealing unvisited secrets? |
| Ori and the Will of the Wisps | Moon’s director describes a pipeline from concept, to polygon blockout, to repeated playtesting and peer critique, with set dressing only after level anatomy is approved. He also describes sequence-break testing and per-enemy iteration against the full moveset. | A continuous, natural-looking world still benefits from simple collision-first blockouts and repeated traversal checks. A large moveset makes every encounter and gate more coupled. | Can the first continuous route be fun and physically readable before art, and do all movement abilities preserve intended route order? |
| Animal Well | The official site characterizes its setting as an interconnected labyrinth/puzzle box, says items can have multiple uses that alter the environment, and says creatures require the player to assess risk. Nintendo’s developer-tips article says the map fills as candles are lit and that exploration has no fixed item order. | Knowledge and observation can be progression rewards alongside movement powers. Multiple-use tools multiply interactions, but their feedback must teach rules clearly. | Which sanctuary rules can be taught through visible cause and effect, and which clues must be explicit enough to keep the main route fair? |

## Cross-case principles (interpretations, not universal genre laws)

1. **Design the route and how it teaches before decorating it.** Ori’s documented blockout pipeline and Team Cherry’s documented early playtesting support building an inexpensive route first, then revising it after people traverse it.
2. **Give players durable spatial memory.** Nintendo’s Dread guidance makes map markers, icon highlighting and revisitation explicit. For Aster, map design should support recording a remembered obstacle and returning after a new capability, without marking a secret before it is found.
3. **Make a region readable in more than one way.** The cases suggest combining silhouette, environmental cause/effect, local enemy behavior, map topology and story evidence; no single hint should carry the whole route.
4. **Treat the world graph as a coupled system.** Moon’s account explicitly calls the world one large puzzle and discusses remote effects of edits. Aster’s waterways, power routes, Echo safety and spatial tears should therefore be represented as persistent world-state dependencies, not room-local scripts alone.
5. **Measure first-play pacing.** Team Cherry’s early estimate and playtest differed substantially. Aster’s proposed 8–10 hour target needs blind or lightly guided playtime data, not room-count arithmetic.

## Failure and originality cautions

- Deep secrets can become opaque. Animal Well is a useful reference for layered optional discovery, but Aster’s mandatory story route must remain solvable without community knowledge or external guide lookup.
- Dense backtracking can become busywork. Use map notes, meaningful shortcuts, changing ecological/system state and new interpretations of landmarks to make return trips productive.
- Natural-looking terrain does not make traversal fair by itself. Every intended jump must be checked using Aster’s actual controller, including double jump, airborne fire, dodge, wall interaction if retained, and Rewind.
- Do not copy recognizable region silhouettes, room arrangements, enemy concepts, puzzle solutions, interface motifs, or art. Transfer only abstract production principles and test them against Eldara’s own ecology, Vaelari infrastructure and Echo rules.

## Research gaps

- This is a five-case initial pass, not the requested 40 deep cases or 100-title catalogue.
- No direct playthrough, speedrun trace, blind-play session, or measured map geometry was performed in this pass.
- Hollow Knight and Ori sources are mostly developer/publisher material; independent player-experience and failure evidence remains to be collected.
- Research on accessibility, cognitive mapping, challenge cadence and puzzle-learning theory is pending.
- Silksong and the other requested cases still need separate, version-aware research and primary-source checks.

## Sources

All accessed 2026-11-28.

- Team Cherry Press, [“King’s Pass gameplay, playtests, conventions, Team Cherry’s working hard!”](https://www.teamcherry.com.au/blog/kings-pass-gameplay-playtests-conventions-team-cherrys-working-hard), displayed date Jul 24 (year not shown on page). Developer account of the opening area, early playtest, estimated-versus-observed playtime, and revisions.
- Team Cherry Press, [“Hollow Knight: Then and Now”](https://www.teamcherry.com.au/blog/hollow-knight-then-and-now), displayed date Jun 21 (year not shown on page). Developer comparison of Hallownest locations and visual evolution.
- Nintendo, [Metroid Dread Report Vol. 3](https://metroid.nintendo.com/dread/news/metroid-dread-report-vol-3/), 2021 (page metadata). Developer/publisher explanation of maze exploration, ability-gated reach, map features and markers.
- Nintendo, [Metroid Dread Report Vol. 11](https://metroid.nintendo.com/dread/news/metroid-dread-report-vol-11/), 2021 (page metadata). Exploration hints, player map use, environmental clues on main-path breakables, and revisiting older areas.
- John Harris, [“Q&A: Designing the gorgeous metroidvania Ori and the Will of the Wisps”](https://www.gamedeveloper.com/design/q-a-designing-the-gorgeous-metroidvania-i-ori-and-the-will-of-the-wisps-i-), Game Developer, May 18, 2020. Interview with Moon Studios creative director Thomas Mahler about blockout, review, sequence-break testing and enemy iteration.
- Shared Memory, [Animal Well official site](https://www.animalwell.net/index.html), release date May 9, 2024 (site). Developer-authored description of interconnection, multi-use items, creatures and layered secrets.
- Nintendo, [“Explore the haunting world of Animal Well (and read some tips from the developer)”](https://www.nintendo.com/en-ca/whatsnew/explore-the-haunting-world-of-animal-well-and-read-some-tips-from-the-developer/), May 9, 2024 (page date). Publisher interview/tips sourced to Billy Basso.
- Hugo Bó Díaz and Joan Josep Pons López, [*Worldbuilding on the Metroidvania genre*](https://upcommons.upc.edu/entities/publication/21ee97b3-46bc-4435-92a5-4c086df1860e), UPC repository, 2021. Catalogued here as a pending full-text review; this synthesis does not yet attribute findings to it.
