# Editable opening terrain study

Baseline inspected: cc3ab5d, Phase III. This is a separate construction experiment,
not a production-world replacement or completed art.

`opening_terrain.tscn` contains named editable CollisionPolygon2D silhouettes and
matching visible polygons. Open `opening_preview.tscn` to traverse them with the
actual player. Coordinates preserve the first town/wilds x range (0–3200) and
main road y304. Final V4 topology integration requires a separate position adapter.

The tested loop drops from the street into a lower service passage, follows its
supported rising exit, crosses the brook recovery bed, and returns to the upper
wilds bank. Balcony stairs introduce a second elevation with a visible supported
landing and guild roof above the road. No mandatory wall-jump or new relic is used.

The town concept image was visually inspected: its terraces, supported balcony
streets, water channels and lower service spaces inform this study. Garden's Forest
trees.png was also visually inspected; its large repeated trunks alone cannot
provide town architecture or collision silhouettes. Neither image is shipped by
this scene. Exact pack licenses remain unverified; no asset acceptance is claimed.

Natural test: `--scene res://tests/authored_opening_terrain_runner.tscn`.
The test walks and jumps using input, verifies the first two balcony elevations,
drops into the service passage, exits up the ramp, and crosses the wilds. It uses
no player relocation after initial spawn. It does not cover the highest roof,
combat, puzzles, story, accessibility/hardware or every return direction.

Independent critique: the baseline has a long flat main street and disconnected
one-way maintenance ledges. This study adds an actual lower spatial loop and
editable nonrectangular bank/ramp silhouettes, but it still needs broader hub
branches, building interiors, hydraulic interaction and art composition. It is
an inexpensive physical prototype toward the shared blueprint, not Phase IV
geographical acceptance.

## Production adapter and verified routes

`opening_builder.gd.build(world)` instantiates this editable terrain and removes
the preview's right boundary before adding it to the live world. It returns
`terrain`, `maintenance_gate`, and `brook_bridge`. The live controller retains
ownership of valve flags, collision changes and save state. Replace only its
old Guild Town/Outer Wilds geometry (sections 1 and 2), leaving Hunter's Reach
at x3200 and later geometry unchanged. Assign the returned gates to the existing
`_maintenance_gate` and `_brook_bridge` fields.

The upper route now continues from Guild roof along a supported workshop deck
at y176. Its existing maintenance barrier is opened by the brook valve at x1560.
The lower utility passage remains an independent drop-and-ramp loop. A 32px
western recovery step makes the brook bed recoverable in both directions. Main
interaction positions remain at their existing production coordinates.

`--scene res://world/authored/opening_integration_runner.tscn` passed with actual
walk and single-jump inputs: all five terrace elevations to roof y46, roof to
maintenance deck, closed-gate walking blockage and opened passage, forward
wilds crossing into a Hunter floor at x3280, reverse brook crossing and lower
service passage return. No player relocation occurs after initial spawn.
The test toggles gate collision as a fixture; it does not validate the production
valve, story, enemies, pickups, save logic or full-world runtime visuals.

Visuals remain explicit geometry placeholders. No asset license acceptance,
runtime screenshot review or complete world reconstruction is claimed.
