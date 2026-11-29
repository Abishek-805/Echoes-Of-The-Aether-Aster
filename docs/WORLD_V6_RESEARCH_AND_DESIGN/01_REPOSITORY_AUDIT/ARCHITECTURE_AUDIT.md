# Architecture audit

**Revision inspected:** `899c29adf17d30f758035f7a381730d52cfe2ac5`  
**Inspection basis:** static source review; no tests or runtime session were run by this auditor.

## Runtime ownership today

`world/campaign.gd` is the active campaign root and owns or coordinates most gameplay. It loads `data/campaign.json`, `data/room_layouts.json`, and the V4 atlas. It creates Aster, UI, story-sequence, room collision/visuals, platform layout, landmarks, collectibles, enemies, and hazards. The same script handles route conditions, screen-boundary transitions, map/panel state, interactions, puzzles, combat callbacks, enemy drops, death/reset, save commits, day/night tint, and HUD text.

This is practical for a prototype, but it gives a world migration a wide regression radius. World loading and local interaction assumptions share one controller with saves, puzzle flags, combat, and presentation. Incremental extraction is safer than replacing the controller wholesale.

## Coordinate spaces and room lifecycle

The live campaign is screen-local. `load_room()` removes the prior room node, creates a new room at the current root origin, resets Aster to an entry coordinate around x=25 or x=615 and y=275, clears encounter/pickup/hazard arrays, and clears Rewind history. The player and room are sibling nodes under the campaign root. Platforms and most interactables are authored in a 640×360 room coordinate space.

`_process()` checks Aster against x<15 and x>625 and calls `try_boundary_transition()`. A single available open route can transition automatically; junctions and blocked paths use a route panel. This is a screen graph with authored thresholds, not seamless geography. `world/expedition.gd` uses the same general short-room approach for its compact first slice.

No `Camera2D` or terrain-streaming service is used by the active campaign. A camera-only change would not be enough: room-local x tests, room-rooted actors, hazard coordinates, collision queries, spawn rules, route doors, pickup persistence, and Rewind would all need a coordinated coordinate contract.

## Player and Rewind

`actors/player/player.gd` is responsible for movement, coyote time, jump buffering, double jump, drop-through, dodge, weapon heat/cooling, firing, melee signals, healing, damage, animation selection, and Rewind invocation. Its collision body is 18×36 pixels; movement and fall logic are directly coded in the controller. The source includes wall-jump and wall-slide behavior: a buffered jump at a wall launches Aster away, and downward wall velocity is capped. Whether these are approved abilities is unresolved; see [Canon conflicts](CANON_CONFLICTS.md).

At this revision `actors/player/rewind_history.gd` stores `global_position` plus velocity/health/time and a domain string. Playback checks collision and refuses a different domain. `safe()` uses a supplied `rewind_safe_bounds` Rect2 when available; otherwise it preserves legacy limits x=12..628 and y<=330. Campaign `load_room()` still clears history, so domain tagging does not yet establish cross-chunk Rewind. There is no active continuous domain assigning custom bounds or preserving snapshots through chunk unloads.

The player controller also has a fixed `position.y > 450` death condition. The active room campaign depends on this legacy fallback. A future continuous world needs authored death/fall volumes or region safety limits, with legacy behavior preserved only for the old rooms.

## Progression, state, and persistence

`systems/campaign_state.gd` serializes schema version 2. Its checkpoint is a room ID; it stores flags, visited room IDs, collected/released ledgers, pending drops, defeated tokens, day clock, equipment, health, Energy, heat, materials, and Rewind cooldown. Restore validates a room ID and values before assigning state. `systems/slice_save.gd` is the lower-level storage helper, with temporary/backup files.

This is useful for keeping the present campaign playable. It does not yet describe a world revision, spatial domain, continuous position, chunk identity, region checkpoint anchor, or actor state outside the active room. Do not change the save schema without explicit migration tests and a legacy-room fallback table.

Enemy Echo drops now use `state.pending` keyed by stable reward token, with room and room-local position recorded in the save. Re-entering the relevant room recreates the pickup; collecting it records release and removes the pending item. This is a useful transaction pattern for world persistence, but the saved location shape remains tied to legacy room IDs and local coordinates.

## Atlas versus world model

`data/continuous_world_v4.json` contains region bounds, landmark coordinates, legacy-room mappings, edge prerequisites, and display/scenery notes. `ui/continuous_world_map.gd` renders this data as an atlas and reveals mapped landmarks when legacy rooms are visited. It has graph positions and edges, not collision polygons, navigable terrain, slope profiles, entrances in world coordinates, room-streaming bounds, or physical puzzle component instances.

The atlas is therefore a geography and discovery UI layer. It is not the runtime world geometry. Treating an atlas point or edge as a completed terrain route would overstate implementation.

## Code boundaries and safe migration seams

Potential future seams—proposals only, not code changes in this research phase:

1. A persistent `WorldRoot` that owns the player, camera, save/world state and spatial domain.
2. Authored continuous terrain/region resources, beginning with a small connected opening pilot.
3. A world-transition/streaming service separate from puzzle, interaction and combat logic.
4. A stable interactable and pickup interface that uses persistent IDs and domain/world coordinates.
5. A save adapter that loads legacy room saves and maps them to explicit pilot anchors.
6. Region-aware enemy activation and authored death volumes.

Keep the existing campaign available as a regression sandbox until the pilot survives progression, save/reload, pickup, room-unload, and Rewind tests.
