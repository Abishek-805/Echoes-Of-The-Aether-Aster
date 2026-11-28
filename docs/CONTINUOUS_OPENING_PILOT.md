# Continuous opening terrain pilot

Run with Godot `--scene res://world/continuous_opening.tscn`.
The main title continues to use the existing campaign; this scene is the first
incremental terrain migration, not a complete replacement campaign.

The pilot contains 3,200 pixels of continuous terrain, authored in pixels rather
than copied from atlas coordinates. Release Square, Guild Hall, Artificer Terrace,
East Road, Trailhead Shelter, Brook Crossing, Bell Overlook and Broken Aqueduct
reuse the V4 landmark IDs. A single real Aster instance and Camera2D traverse both
regions without replacing scenes or clearing history at a screen edge.

The main ground is at y=300, with a shallow recovery deck at y=360 below the
240-pixel brook crossing. Interacting near the service valve at x=1550 restores
the bridge and opens the upper maintenance gate. The elevated maintenance loop
uses 32-pixel rises and 80-pixel-wide steps; these dimensions are conservative
relative to the controller's -300 jump impulse and 900 gravity. The optional
elevated route has not yet received a complete physical traversal test.

E near Release Square, Trailhead Shelter or Broken Aqueduct selects a geographic
checkpoint. Checkpoint, discovered landmarks, day clock and permanent valve state
save to a separate pilot file (`user://aster_continuous_pilot_v1.json`) through
the existing atomic save helper. Invalid records are rejected before changing
state and backup candidates are considered. Reload/death clears Rewind history;
ordinary travel has no boundary reset. Rewind stays locked in this opening.

M or Escape opens the visited-landmark list and pauses movement. This is an
interim geographic survey list; the full terrain-fog map integration remains.
Outdoor day/night tint follows the saved clock. Labels and primitive collision
surfaces intentionally remain placeholders.

## Verification

`--scene res://tests/continuous_opening_runner.tscn` drives actual movement and
interact input along the main route, restores the bridge/shortcut, saves and
reloads geographic progress, walks back to town, verifies the persistent player
instance and opens the paused survey list. Require its completion sentinel;
an arbitrary forced frame-limit exit is insufficient evidence.

## Remaining integration

Extend authored terrain to Hunter's Reach, Survey Camp and Sluice approach;
integrate combat/pickups and campaign story systems; physically traverse the
upper loop; measure full movement metrics; connect atlas/fog and controller/touch
map controls; migrate old saves; then evaluate chunk streaming. Terrain is all
resident in this pilot to prove continuity before adding streaming complexity.
