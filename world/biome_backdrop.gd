extends Node2D

## Multi-layer atmospheric biome backdrop.
## Opening frontier uses subdued cerulean sky, misty mountains, distant Sanctuary
## aqueduct silhouettes, and layered pine ridges above horizon (y <= 340), backed
## below by deep earth slate so sky never bleeds beneath grounded terrain.

var _sky_rect: Polygon2D
var _subsurface_fill: Polygon2D
var _surface_sky: Parallax2D
var _surface_clouds: Parallax2D
var _surface_far_peaks: Parallax2D
var _surface_aqueduct: Parallax2D
var _surface_far_pines: Parallax2D
var _surface_mid_pines: Parallax2D

var _deep_sky: Parallax2D
var _deep_far: Parallax2D
var _deep_mid: Parallax2D
var _deep_trees: Parallax2D

var _biome_tint := Color.WHITE
var _surface_blend := 1.0

func _ready() -> void:
	z_index = -50
	# Deep neutral slate below street horizon so zero bright sky leaks under solid ground
	var bg_layer := Parallax2D.new()
	bg_layer.scroll_scale = Vector2.ZERO
	add_child(bg_layer)

	_sky_rect = Polygon2D.new()
	_sky_rect.polygon = PackedVector2Array([Vector2(-120, -420), Vector2(800, -420), Vector2(800, 360), Vector2(-120, 360)])
	_sky_rect.color = Color("b6dde6")
	bg_layer.add_child(_sky_rect)

	_subsurface_fill = Polygon2D.new()
	_subsurface_fill.polygon = PackedVector2Array([Vector2(-120, 260), Vector2(800, 260), Vector2(800, 720), Vector2(-120, 720)])
	_subsurface_fill.color = Color("131a24")
	bg_layer.add_child(_subsurface_fill)

	# Opening surface subdued daylight atmospheric layers
	var nbg := "res://art/packs/backgrounds/normal_forest/GandalfHardcore Background layers_layer "
	_surface_sky = _add_layer(nbg + "5.png", Vector2(0.01, 0.0), Vector2(1024, 0), 3, Vector2(-120, -240), Color(0.95, 0.99, 1.0, 0.92), Vector2(1.0, 1.45))
	_surface_clouds = _add_cloud_layer()
	_surface_far_peaks = _add_layer(nbg + "4.png", Vector2(0.05, 0.015), Vector2(1024, 0), 3, Vector2(-120, -40), Color(0.84, 0.90, 0.96, 0.72), Vector2(1.0, 1.0))
	_surface_aqueduct = _add_layer("res://art/runtime/opening_far_aqueduct.png", Vector2(0.09, 0.025), Vector2(960, 0), 4, Vector2(0, 62), Color(0.85, 0.92, 0.98, 0.72), Vector2(2.0, 2.0))
	_surface_far_pines = _add_layer(nbg + "3.png", Vector2(0.14, 0.04), Vector2(1024, 0), 3, Vector2(-120, -10), Color(0.74, 0.84, 0.86, 0.80), Vector2(1.0, 1.0))
	_surface_mid_pines = _add_layer(nbg + "2.png", Vector2(0.22, 0.06), Vector2(1024, 0), 3, Vector2(-120, 16), Color(0.68, 0.78, 0.78, 0.86), Vector2(1.0, 1.0))

	# Deeper Sanctuary biome layers (faded out cleanly on opening surface)
	_deep_sky = _add_layer("res://art/backgrounds/sky.png", Vector2(0.02, 0.0), Vector2(480, 0), 4, Vector2(0, -320), Color(0.85, 0.92, 1.0, 0.0), Vector2(3.0, 3.6))
	_deep_far = _add_layer("res://art/backgrounds/far-mountains.png", Vector2(0.08, 0.02), Vector2(160, 0), 6, Vector2(0, -100), Color(0.75, 0.85, 0.95, 0.0), Vector2(2.0, 2.0))
	_deep_mid = _add_layer("res://art/backgrounds/mountains.png", Vector2(0.18, 0.05), Vector2(320, 0), 4, Vector2(0, -70), Color(0.72, 0.82, 0.90, 0.0), Vector2(2.0, 2.0))
	_deep_trees = _add_layer("res://art/backgrounds/trees.png", Vector2(0.32, 0.08), Vector2(240, 0), 5, Vector2(0, -30), Color(0.76, 0.86, 0.84, 0.0), Vector2(2.0, 2.0))

func _add_cloud_layer() -> Parallax2D:
	var layer := Parallax2D.new()
	layer.scroll_scale = Vector2(0.03, 0.01)
	layer.repeat_size = Vector2(900, 0)
	layer.repeat_times = 3
	add_child(layer)
	for spec: Array in [
		["res://art/packs/platformer/cloud1.png", Vector2(60, -20)],
		["res://art/packs/platformer/cloud2.png", Vector2(320, 12)],
		["res://art/packs/platformer/cloud3.png", Vector2(580, -28)],
		["res://art/packs/platformer/cloud4.png", Vector2(760, 16)],
	]:
		if ResourceLoader.exists(spec[0]):
			var s := Sprite2D.new()
			s.texture = load(spec[0])
			s.centered = false
			s.position = spec[1]
			s.scale = Vector2(1.4, 1.4)
			s.modulate = Color(1.0, 1.0, 1.0, 0.55)
			layer.add_child(s)
	return layer

func _add_layer(tex_path: String, scroll_scale: Vector2, repeat_size: Vector2, repeat_times: int, base_offset: Vector2, tint_color: Color, layer_scale: Vector2 = Vector2(2.0, 2.0)) -> Parallax2D:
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
		sprite.scale = layer_scale
		sprite.modulate = tint_color
		layer.add_child(sprite)
	return layer

func update_for_position(world_x: float, world_y: float, dt: float) -> void:
	var want_surface := 1.0 if (world_x < 5600.0 and world_y < 410.0) else 0.0
	_surface_blend = lerpf(_surface_blend, want_surface, minf(1.0, dt * 4.5))

	var target := Color(0.92, 0.96, 1.0)
	if world_y > 600.0:
		target = Color(0.48, 0.44, 0.72)
	elif world_y > 410.0:
		target = Color(0.50, 0.68, 0.80)
	elif world_x >= 17560.0:
		target = Color(0.76, 0.62, 0.88)
	elif world_x >= 15040.0:
		target = Color(0.68, 0.86, 0.92)
	elif world_x >= 13440.0:
		target = Color(0.84, 0.90, 0.96)
	elif world_x >= 12700.0:
		target = Color(0.58, 0.68, 0.94)
	elif world_x >= 11200.0:
		target = Color(0.86, 0.78, 0.68)
	elif world_x >= 10520.0:
		target = Color(0.90, 0.78, 0.64)
	elif world_x >= 6400.0:
		target = Color(0.70, 0.92, 0.82)
	elif world_x >= 3200.0:
		target = Color(0.90, 0.94, 0.98)
	_biome_tint = _biome_tint.lerp(target, minf(1.0, dt * 3.0))

	var sa := _surface_blend
	var da := 1.0 - _surface_blend
	for sl: Parallax2D in [_surface_sky, _surface_clouds, _surface_far_peaks, _surface_aqueduct, _surface_far_pines, _surface_mid_pines]:
		if is_instance_valid(sl):
			sl.modulate = Color(_biome_tint.r, _biome_tint.g, _biome_tint.b, sa)
			sl.visible = sa > 0.02
	if is_instance_valid(_sky_rect):
		_sky_rect.color = Color("b6dde6").lerp(Color("162231"), da)
	for dl: Parallax2D in [_deep_sky, _deep_far, _deep_mid, _deep_trees]:
		if is_instance_valid(dl):
			dl.modulate = Color(_biome_tint.r, _biome_tint.g, _biome_tint.b, da)
			dl.visible = da > 0.02
