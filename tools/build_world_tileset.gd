extends SceneTree

## Generates solid, one-way, and decor TileSet resources from Concept art tilesets.
## Run: godot --headless --path . --script res://tools/build_world_tileset.gd

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/tiles"))
	var err1 := _save_set("res://art/tiles/world_tileset.tres", "solid")
	var err2 := _save_set("res://art/tiles/oneway_tileset.tres", "oneway")
	var err3 := _save_set("res://art/tiles/decor_tileset.tres", "decor")
	print("TILESET_BUILD solid=", error_string(err1), " oneway=", error_string(err2), " decor=", error_string(err3))
	quit(0 if (err1 == OK and err2 == OK and err3 == OK) else 1)

func _save_set(out_path: String, mode: String) -> Error:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	if mode == "solid":
		ts.add_physics_layer()
		ts.set_physics_layer_collision_layer(0, 1)
		ts.set_physics_layer_collision_mask(0, 0)
	elif mode == "oneway":
		ts.add_physics_layer()
		ts.set_physics_layer_collision_layer(0, 8)
		ts.set_physics_layer_collision_mask(0, 0)

	var full_box := PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)
	])
	var top_ledge := PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, 0), Vector2(-8, 0)
	])

	var sources := [
		[0, "res://Concept art/Legacy-Fantasy - High Forest 2.3/Assets/Tiles.png"],
		[1, "res://Concept art/GandalfHardcore FREE Platformer Assets/Floor Tiles1.png"],
		[2, "res://Concept art/GandalfHardcore FREE Platformer Assets/Floor Tiles2.png"],
	]
	for spec: Array in sources:
		var sid: int = spec[0]
		var tex_path: String = spec[1]
		if not ResourceLoader.exists(tex_path):
			push_error("Missing tileset texture: " + tex_path)
			return ERR_FILE_NOT_FOUND
		var atlas := TileSetAtlasSource.new()
		atlas.texture = load(tex_path)
		atlas.texture_region_size = Vector2i(16, 16)
		ts.add_source(atlas, sid)
		var tex_size: Vector2i = atlas.texture.get_size()
		var cols := tex_size.x / 16
		var rows := tex_size.y / 16
		for r in range(rows):
			for c in range(cols):
				var coords := Vector2i(c, r)
				if not atlas.has_tile(coords):
					atlas.create_tile(coords)
				if mode != "decor":
					var data := atlas.get_tile_data(coords, 0)
					data.add_collision_polygon(0)
					if mode == "oneway":
						data.set_collision_polygon_points(0, 0, top_ledge)
						data.set_collision_polygon_one_way(0, 0, true)
					else:
						data.set_collision_polygon_points(0, 0, full_box)
	return ResourceSaver.save(ts, out_path)
