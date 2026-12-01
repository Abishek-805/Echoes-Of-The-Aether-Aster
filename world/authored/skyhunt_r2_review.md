# Skyhunt architecture revision 2

`skyhunt_r2.tscn` owns twelve named, editable collision polygons. Four open-riser
stair flights connect the ground entrance to archive/watch floors and an
observation deck. Projecting balconies have diagonal load-bearing trusses; the
west blind is carried by trunks. Down+jump provides a lower return through the
open stairs. The Warp courtyard remains at 4240,282.

`skyhunt_r2.gd.build(world)` instantiates this scene and returns `terrain`,
`observation`, and the revised `HUN-TOWER` landmark position (4060,-98).
Production must remove the superseded Hunter rock platforms, tower-wall tiles
and tower-picture dressing rather than layering them over the scene.

Masonry and timber repeat native crops from the existing GandalfHardcore
`art/packs/platformer/House Tiles.png` (masonry 96,112,32,16; beam 64,96,32,8).
The existing asset integration register attributes the pack to the locally
included free-use terms. No source sheet is copied or newly distributed by this
change. Artistic refinement and final distribution/license review remain open.

The input runner starts from a controlled tower-entry fixture, then ascends all
four stair flights, reaches the observation deck and canopy exit, drops through
the stairs and returns to the Warp courtyard using actual input. It does not
prove a complete fresh expedition. Use `--production` to instantiate the actual
continuous-world scene, and `--capture` with a display to save interior and
observation views after actual traversal.

Inspected production captures show the architecture is readable and no longer
depends on the old tower picture. They also expose inherited grass/foliage strips
crossing the stairwell, which the parent integration must remove. Window details,
railings, material transitions and tree support art still need refinement. These
captures are evidence of a work in progress, not creative approval.
