extends RefCounted
## Keeps editable collision silhouettes separate from world progression ownership
## while applying Concept art tile surfaces, architecture, bridges, vegetation, and NPCs.
const TERRAIN := preload("res://world/authored/opening_terrain.tscn")
const TilePainter = preload("res://world/tile_painter.gd")
const DECOR_TILESET := preload("res://art/tiles/decor_tileset.tres")

static func build(world: Node2D) -> Dictionary:
	var terrain := TERRAIN.instantiate()
	# Preview boundaries are not barriers between production regions.
	var boundary := terrain.get_node("RightBoundary")
	terrain.remove_child(boundary)
	boundary.free()
	world.add_child(terrain)

	# Hide Silhouette polygons on rectangular bodies cleanly covered by visual_tiles so no black seam borders peek out
	for node_name: String in ["MemorialStreet", "WorkshopStreet", "WestRecoveryStep", "BrookRecovery", "BalconyLanding", "GuildRoof", "GuildStair0", "GuildStair1", "GuildStair2", "WorkshopMaintenanceDeck"]:
		var sil := terrain.get_node_or_null(node_name + "/Silhouette") as Polygon2D
		if sil != null:
			sil.visible = false

	# Paint crisp Concept art surface tiles (non-colliding visual layer aligned over physics polygons)
	var visual_tiles := TileMapLayer.new()
	visual_tiles.tile_set = DECOR_TILESET
	visual_tiles.z_index = 0
	terrain.add_child(visual_tiles)

	# Guild Town masonry streets, steps, balcony, roof, and lower service floor
	# Use source_id=0 stone_only=true (warm carved Legacy-Fantasy paving & timber decks)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(0, 304, 1000, 48), 0, true)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(1120, 304, 336, 48), 0, true)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(960, 432, 496, 48), 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(208, 256), 80, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(328, 208), 80, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(432, 160), 96, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(544, 112), 112, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(672, 64), 288, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(960, 176), 496, 0, true)

	# Outer Wilds grassy soil, recovery step, brook basin, and elevated wilds plateaus
	TilePainter.paint_solid_rect(visual_tiles, Rect2(1600, 304, 160, 64), 0, false)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(1800, 368, 48, 32), 0, false)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(1760, 400, 320, 48), 0, false)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(2112, 304, 288, 144), 0, false)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(2464, 272, 192, 176), 0, false)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(2736, 304, 464, 144), 0, false)
	# Outer Wilds Cache Terrace (OUT-CACHE, y=176), West Shard Perch (SHD01, y=192), & West Return Drop Ledge (PATH-010)
	TilePainter.paint_oneway_ledge(world.oneway_tiles, Vector2(2400, 192), 80, 0, true)
	TilePainter.paint_oneway_ledge(world.oneway_tiles, Vector2(2288, 240), 96, 0, true)
	TilePainter.paint_oneway_ledge(world.oneway_tiles, Vector2(2480, 224), 64, 0, true)
	TilePainter.paint_oneway_ledge(world.oneway_tiles, Vector2(2528, 176), 144, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(2400, 192), 80, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(2288, 240), 96, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(2480, 224), 64, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(2528, 176), 144, 0, true)

	_add_opening_visuals(terrain)

	var bridge: StaticBody2D = world._make_gate(Rect2(1760, 304, 320, 16), Color("6f4e31"))
	_decorate_bridge(bridge)
	return {
		"terrain": terrain,
		"maintenance_gate": world._make_gate(Rect2(1180, 112, 16, 64), Color("70d8c8")),
		"brook_bridge": bridge,
	}

static func _decorate_bridge(bridge: StaticBody2D) -> void:
	var tex_path := "res://art/packs/platformer/Floor Tiles2.png"
	if ResourceLoader.exists(tex_path):
		var tex: Texture2D = load(tex_path)
		for i in range(20):
			var seg := Sprite2D.new()
			seg.texture = tex
			seg.region_enabled = true
			seg.region_rect = Rect2(32, 96, 16, 16)
			seg.position = Vector2(-152.0 + i * 16.0, 0.0)
			bridge.add_child(seg)

static func _add_opening_visuals(parent: Node2D) -> void:
	var gh := "res://art/packs/platformer/"
	var lf := "res://art/packs/high_forest/"

	# Guild Town architecture (Release Square statue, backed Guild Hall, backed Artificer House & Forge)
	_sprite(parent, gh + "Angel Statue.png", Vector2(120, 272), -3)
	_house_backing(parent, Vector2(440, 304), 156, 134)
	_sprite_region(parent, gh + "House Tiles.png", Rect2(20, 0, 184, 224), Vector2(440, 192), -3)
	_house_backing(parent, Vector2(780, 304), 156, 134)
	_sprite_region(parent, gh + "House Tiles.png", Rect2(244, 0, 184, 224), Vector2(780, 192), -3)
	_sprite_region(parent, gh + "Furnace and Sawmill.png", Rect2(10, 6, 44, 58), Vector2(885, 275), -2)
	_sprite_region(parent, lf + "Buildings.png", Rect2(272, 208, 128, 160), Vector2(1260, 224), -3)

	# Guild Town craft benches & alchemical workshop props
	_sprite_region(parent, gh + "Alchemy Decor.png", Rect2(0, 0, 64, 64), Vector2(745, 272), -2)
	_sprite_region(parent, gh + "Decor.png", Rect2(0, 0, 64, 64), Vector2(490, 272), -2)

	# Street torches along Guild Town & Service Passage (animated flickering flame)
	for tx: float in [60.0, 200.0, 340.0, 560.0, 670.0, 930.0, 1160.0, 1380.0]:
		_spawn_animated_strip(parent, gh + "Torch.png", 32, 32, 1, 6, 8.0, Vector2(tx, 288), -2)
	for stx: float in [1040.0, 1260.0]:
		_spawn_animated_strip(parent, gh + "Torch.png", 32, 32, 1, 6, 8.0, Vector2(stx, 416), -2)

	# Grounded Town Residents (Guild Archivist & Artificer, 80x64 frames = 10x7)
	_spawn_npc(parent, "Male", Vector2(405, 272))
	_spawn_npc(parent, "Female", Vector2(825, 272))

	# Brook Crossing flowing water strip (animated 4-frame strip inside BrookRecovery)
	var water_tex := gh + "Animated Sprites/GandalfHardcore Water Tiles sheet.png"
	if ResourceLoader.exists(water_tex):
		for wx in range(1776, 2080, 32):
			_spawn_animated_strip(parent, water_tex, 32, 16, 0, 4, 5.5, Vector2(float(wx), 392.0), -1, Color(0.85, 0.96, 1.0, 0.88))

	# Outer Wilds trees, boulders, aqueduct ruins, and foreground tall grass
	_sprite(parent, gh + "Tree1.png", Vector2(1650, 200), -3)
	_sprite(parent, gh + "Tree2.png", Vector2(2240, 200), -3)
	_sprite(parent, gh + "Birch1.png", Vector2(2760, 248), -3)
	_sprite(parent, gh + "Large Pine Tree.png", Vector2(3080, 216), -3)
	_sprite_region(parent, lf + "Props-Rocks.png", Rect2(4, 166, 55, 105), Vector2(2880, 252), -3)
	_sprite_region(parent, lf + "Props-Rocks.png", Rect2(71, 177, 40, 94), Vector2(2960, 257), -3)
	_sprite_region(parent, lf + "Props-Rocks.png", Rect2(6, 34, 55, 46), Vector2(2360, 281), -2)
	_sprite_region(parent, lf + "Props-Rocks.png", Rect2(64, 34, 63, 46), Vector2(1700, 281), -2)

	for gx: float in [1640.0, 2160.0, 2310.0, 2520.0, 2610.0, 2810.0, 3120.0]:
		var gy := 256.0 if gx >= 2470.0 and gx <= 2660.0 else 288.0
		_sprite_region(parent, gh + "Tall Grass.png", Rect2(0, 0, 48, 32), Vector2(gx, gy), 2)
	# OUT-CACHE timber support posts & wall circuit cue (Source -> Relay -> Receiver, red dead spur)
	for px: float in [2536.0, 2662.0]:
		var post := Polygon2D.new()
		post.polygon = PackedVector2Array([Vector2(-4, 0), Vector2(4, 0), Vector2(4, 96), Vector2(-4, 96)])
		post.position = Vector2(px, 176.0)
		post.color = Color("4f3b2b")
		post.z_index = -3
		parent.add_child(post)
	var line := Polygon2D.new()
	line.polygon = PackedVector2Array([Vector2(2538, 152), Vector2(2656, 152), Vector2(2656, 156), Vector2(2538, 156)])
	line.color = Color("56cdc4")
	line.z_index = -3
	parent.add_child(line)

static func _house_backing(parent: Node2D, base_center: Vector2, width: float, height: float) -> void:
	var back := Polygon2D.new()
	var hw := width * 0.5
	back.polygon = PackedVector2Array([
		base_center + Vector2(-hw, -height),
		base_center + Vector2(hw, -height),
		base_center + Vector2(hw, 0.0),
		base_center + Vector2(-hw, 0.0),
	])
	back.color = Color("524a46")
	back.z_index = -4
	parent.add_child(back)

static func _spawn_animated_strip(parent: Node2D, path: String, fw: int, fh: int, row: int, cols: int, fps: float, pos: Vector2, z: int, tint: Color = Color.WHITE) -> void:
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	var anim := AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.add_animation("loop")
	sf.set_animation_speed("loop", fps)
	sf.set_animation_loop("loop", true)
	for c in range(cols):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(c * fw, row * fh, fw, fh)
		sf.add_frame("loop", at)
	anim.sprite_frames = sf
	anim.position = pos
	anim.z_index = z
	anim.modulate = tint
	anim.play("loop")
	parent.add_child(anim)

static func _sprite(parent: Node2D, path: String, pos: Vector2, z: int) -> void:
	if not ResourceLoader.exists(path):
		return
	var spr := Sprite2D.new()
	spr.texture = load(path)
	spr.position = pos
	spr.z_index = z
	parent.add_child(spr)

static func _sprite_region(parent: Node2D, path: String, region: Rect2, pos: Vector2, z: int) -> void:
	if not ResourceLoader.exists(path):
		return
	var spr := Sprite2D.new()
	spr.texture = load(path)
	spr.region_enabled = true
	spr.region_rect = region
	spr.position = pos
	spr.z_index = z
	parent.add_child(spr)

static func _spawn_npc(parent: Node2D, gender: String, pos: Vector2) -> void:
	var base := "res://art/packs/characters/"
	var layers: Array[String] = [base + "Character skin colors/" + gender + " Skin1.png"]
	if gender == "Male":
		layers.append_array([
			base + "Male Clothing/Pants.png",
			base + "Male Clothing/Blue Shirt v2.png",
			base + "Male Clothing/Boots.png",
			base + "Male Hair/Male Hair1.png",
		])
	else:
		layers.append_array([
			base + "Female Clothing/Skirt.png",
			base + "Female Clothing/Blue Corset v2.png",
			base + "Female Clothing/Boots.png",
			base + "Female Hair/Female Hair1.png",
		])
	var holder := Node2D.new()
	holder.position = pos
	holder.z_index = -1
	for layer_path: String in layers:
		if not ResourceLoader.exists(layer_path):
			continue
		var spr := Sprite2D.new()
		spr.texture = load(layer_path)
		spr.hframes = 10
		spr.vframes = 7
		spr.frame = 0
		holder.add_child(spr)
	parent.add_child(holder)
