# Open questions

## Decisions requiring creator input before final metrics

- Are wall jumps and wall slides intended player mechanics, or should they be removed? They exist in `actors/player/player.gd` but are not recorded among the latest approved movement requirements.
- Should map pins/annotations be part of the target Aster map, or should it stay unexplored and landmark-led?
- Should save points restore all Echo Energy or only the documented floor/partial amount? Current design notes differ in wording and need a canon-level check.

## Research questions

- Which parts of V4's 16-region order and named spaces are fixed canon versus editable construction proposals?
- Does the 2021 UPC thesis provide a reproducible method and empirical playtest evidence, or primarily a student design workflow and prototype? Read the full thesis before drawing conclusions.
- Which world details can be communicated visually without harming readability at 640×360 logical resolution and on touch screens?
- What target frame rate, device floor, and maximum memory budget should the continuous world support? Do not invent benchmarks.

## Technical questions

- What spatial-domain boundaries are appropriate for Rewind if/when the world uses streamed chunks?
- Should the first continuous pilot be a separate scene with its own persistent state or a migration of the current campaign entry scene after architecture review?
- How should V4 landmark/path IDs map to terrain polygons and explored-fog data once those shapes are authored?
- How will old room-keyed saves migrate to geographic checkpoint anchors without losing collectibles, flags, or one-time Echo rewards?
