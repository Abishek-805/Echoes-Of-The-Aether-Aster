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
