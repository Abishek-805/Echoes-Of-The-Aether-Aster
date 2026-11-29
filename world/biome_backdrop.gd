extends Node2D

## Multi-layer parallax biome backdrop using Concept art packs.
## Transitions tint smoothly as Aster moves across continuous regions.

var _sky_layer: Parallax2D
var _far_layer: Parallax2D
var _mid_layer: Parallax2D
var _tree_layer: Parallax2D
var _fore_layer: Parallax2D
var _biome_tint := Color.WHITE

func _ready() -> void:
	z_index = -50
	_sky_layer = _add_layer("res://art/backgrounds/sky.png", Vector2(0.02, 0.0), Vector2(320, 0), 4, Vector2(0, -160), Color(0.85, 0.92, 1.0))
	_far_layer = _add_layer("res://art/backgrounds/far-mountains.png", Vector2(0.08, 0.02), Vector2(160, 0), 6, Vector2(0, -100), Color(0.75, 0.85, 0.95))
	_mid_layer = _add_layer("res://art/backgrounds/mountains.png", Vector2(0.18, 0.05), Vector2(320, 0), 4, Vector2(0, -70), Color(0.72, 0.82, 0.90))
	_tree_layer = _add_layer("res://art/backgrounds/trees.png", Vector2(0.32, 0.08), Vector2(240, 0), 5, Vector2(0, -30), Color(0.76, 0.86, 0.84))
	_fore_layer = _add_layer("res://Concept art/Garden's Forest/frontleaves.png", Vector2(1.18, 1.05), Vector2(480, 0), 3, Vector2(0, 120), Color(0.65, 0.82, 0.72, 0.45))
	_fore_layer.z_index = 30

func _add_layer(tex_path: String, scroll_scale: Vector2, repeat_size: Vector2, repeat_times: int, base_offset: Vector2, tint_color: Color) -> Parallax2D:
	var layer := Parallax2D.new()
	layer.scroll_scale = scroll_scale
	layer.repeat_size = repeat_size
	layer.repeat_times = repeat_times
	add_child(layer)
	if ResourceLoader.exists(tex_path):
		var sprite := Sprite2D.new()
		sprite.texture = load(tex_path)
		sprite.centered = false
		sprite.position = base_offset
		sprite.scale = Vector2(2.0, 2.0)
		sprite.modulate = tint_color
		layer.add_child(sprite)
	return layer

func update_for_position(world_x: float, world_y: float, dt: float) -> void:
	var target := Color(0.95, 0.98, 1.0)
	if world_y > 420.0:
		# Subterranean Sluice / Ruins / Archive
		target = Color(0.55, 0.72, 0.82)
	elif world_x > 6400.0:
		# Rootspan / Forgotten Garden / Foundry
		target = Color(0.70, 0.92, 0.82)
	elif world_x > 3200.0:
		# Hunter's Reach / Survey Camp
		target = Color(0.86, 0.90, 0.96)
	_biome_tint = _biome_tint.lerp(target, minf(1.0, dt * 3.0))
	if is_instance_valid(_far_layer):
		_far_layer.modulate = _biome_tint
	if is_instance_valid(_mid_layer):
		_mid_layer.modulate = _biome_tint
	if is_instance_valid(_tree_layer):
		_tree_layer.modulate = _biome_tint
