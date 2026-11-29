# Case study — Metroid Dread

**Research basis:** official Nintendo/Metroid developer-facing reports. No independent playthrough is claimed here.  
**Accessed:** 2026-11-28.

## Verified source-backed features

Nintendo describes the 2D Metroid structure as exploration through a sophisticated maze: acquired items and weapons expand the areas Samus can reach and can reveal alternate routes. The Dread reports document map terrain, zoom, player-placed markers, icon highlighting for repeated kinds of doors/blocks/items, and map hints for nearby hidden items. Nintendo also says main-path hidden blocks are given some clue, such as an enemy, passage glimpse or suspicious sound. The reports encourage checking prior areas after gaining an ability.

## Design reading

The map supports memory and comparison across a large space; it does not replace the environment. Marker/icon features can help players act on remembered blockers, while local cues help keep mandatory discoveries fair. Official tips are evidence about intended support, not proof that every player found the route unaided.

## Questions for Aster

- What can the player mark: seen obstruction, unexplored branch, discovered save point, or unresolved puzzle?
- Can map use help compare old route evidence with newly understood world systems, without auto-solving the puzzle?
- Does a mandatory hidden route have a local clue in the geometry, sound, light or creature behavior?
- How does double jump change accessible blockers, and how can the map support revisits without promising that every icon is now passable?

## Do not copy

Use the principles of map-as-memory and hinted mandatory blockers, not Nintendo’s map glyphs, UI layout, door taxonomy or specific upgrade gates.

## Sources

- Nintendo, [Metroid Dread Report Vol. 3: Seven points that define the 2D saga](https://metroid.nintendo.com/dread/news/metroid-dread-report-vol-3/), 2021 page; [Metroid Dread Report Vol. 11: Power through with these pointers for exploration and combat](https://metroid.nintendo.com/dread/news/metroid-dread-report-vol-11/), 2021 page. Accessed 2026-11-28.
