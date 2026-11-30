extends RefCounted
## Constructs Batch 2: the interconnected Hydraulic World spanning
## Echo Sluice (5600..8160), Rootspan (8160..10560), and Reliquary Works (10560..11200)
## with multi-elevation routes, shortcuts PATH-035 / PATH-040 / PATH-049,
## flow-reactive water/ecology, rotating machinery, and animated boss habitats.

const TilePainter = preload("res://world/tile_painter.gd")

static func build(world: Node2D, solid_tiles: TileMapLayer, oneway_tiles: TileMapLayer, decor_tiles: TileMapLayer, pogo_crystals: Array[Dictionary]) -> Dictionary:
	var root := Node2D.new()
	root.name = "HydraulicWorld"
	world.add_child(root)

	# =========================================================================
	# 1. ECHO SLUICE (5600..8160) — Multi-elevation water-regulation head
	# =========================================================================
	# Maintenance ridge gate from Survey Camp (opens on MAP_ALIGNED)
	var camp_ridge_gate: StaticBody2D = world._make_gate(Rect2(5600, 208, 16, 96), Color("d4a456"))

	# Step descent: Survey Camp (304) -> SLU-ENTRY (368) -> Feeder (432) -> Split Stone (560)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(5600, 432, 64, 384), 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(5664, 368), 160, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(5792, 432), 96, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(5680, 496), 96, 0, true)

	# High Spillway (SLU-SPILL, y=208) & PATH-035 return viaduct to Hunter's Split (4240..5760)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(5664, 208), 176, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(5792, 288), 96, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(4240, 208), 1424, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(4176, 240), 80, 0, true)
	var spillway_gate: StaticBody2D = world._make_gate(Rect2(5660, 128, 16, 80), Color("56cdc4"))

	# Feeder Loop decks (y=432) cradling Giant Bronze Waterwheel (center x=6220, y=420)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(5888, 432, 192, 32), 0, true)   # West Feeder (SLU-ROOT)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(5920, 496), 96, 0, true)  # Stair between Split Stone (560) and Root Arch (432)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(6048, 432), 336, 0, true) # Flush walkable wheel gantry linking Root & Bell
	TilePainter.paint_solid_rect(solid_tiles, Rect2(6352, 432, 224, 32), 0, true)   # East Feeder (SLU-BELL)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(6448, 496), 96, 0, true)

	# Central Split Stone Regulator deck (y=560) & Sluice Chasm recovery floor (y=640..672, leaving y=672..752 open for PATH-040)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(5664, 560, 896, 112), 0, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(6560, 640, 360, 32), 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(6576, 600), 64, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(6840, 600), 64, 0, true)
	var sluice_bridge: StaticBody2D = world._make_gate(Rect2(6560, 560, 360, 16), Color("5dc6b4"))

	# Warden Rest (7340) & Warden Court (7420..8160, y=560) with tactical elevated arena platforms
	TilePainter.paint_solid_rect(solid_tiles, Rect2(6920, 560, 1240, 112), 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(7520, 448), 88, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(7920, 448), 88, 0, true)
	var warden_gate: StaticBody2D = world._make_gate(Rect2(7960, 464, 20, 96), Color("70d8c8"))

	# =========================================================================
	# 2. UNDERROOT CULVERT PATH-040 (y=688, x=6380..8800 beneath Warden Court)
	# =========================================================================
	TilePainter.paint_solid_rect(solid_tiles, Rect2(6352, 752, 2480, 64), 0, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(6352, 672, 16, 96), 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(6400, 688), 96, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(6448, 624), 96, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(7160, 704), 112, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(7840, 704), 112, 0, true)
	var underroot_gate: StaticBody2D = world._make_gate(Rect2(8640, 624, 18, 128), Color("67d18c"))

	# =========================================================================
	# 3. ROOTSPAN (8160..10560) — Three-elevation Great Living Tree
	# =========================================================================
	# Root Bridge main walkway (y=560 -> 8720) & <=48px stair ascent through open Tree Stairwell (8352..8640)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(8160, 560, 560, 64), 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8288, 512), 128, 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8368, 464), 112, 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8432, 416), 112, 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8496, 368), 112, 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8528, 320), 112, 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8560, 304), 96, 0, false)

	# Middle Trunk Galleries (8256..8352 and 8640..9520, y=304) & Canopy Steps (ROT-CANOPY y=208, Crown Fork y=144)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(8256, 304, 96, 64), 0, false)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(8640, 304, 880, 64), 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8864, 256), 240, 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(9008, 208), 336, 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8864, 144), 176, 0, false)  # Crown Fork overlook
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(9328, 240), 256, 0, false)  # High trunk bypass over Hollow
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(9552, 240), 400, 0, false)  # Upper Canopy bridge above Titan
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(9920, 256), 416, 0, false)  # Bypass toward ROT-EAST

	# Forgotten Water Garden (ROT-GARDEN, y=560, x=8800..9520) with 80px Float Deck shaft at 8720..8800
	TilePainter.paint_solid_rect(solid_tiles, Rect2(8800, 560, 720, 256), 0, false)   # Forgotten Water Garden solid terrace

	# Optional Moss Hollow (ROT-HOLLOW, y=432, x=9520..10304) sealed to bedrock (no hollow void gap below)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(9424, 512), 96, 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(9472, 464), 80, 0, false)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(9520, 432, 784, 384), 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(10224, 384), 80, 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(10272, 344), 80, 0, false)
	# Retreat / east bridge linking to Foundry Footbridge (10320..10560, y=304)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(10304, 304, 256, 512), 0, false)

	# =========================================================================
	# 4. RELIQUARY WORKS (10560..11200) — Four-elevation industrial foundry
	# =========================================================================
	# Level 1 Main Foundry Floor (y=304) & Level 0 Archive Service Road (y=528)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(10560, 304, 640, 80), 0, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(10560, 528, 640, 128), 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(10592, 416), 96, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(10656, 480), 96, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(11072, 432), 96, 0, true)

	# Level 2 Service Relay Mezzanine (y=192) & Works Service Door (10840, WORKS_POWER)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(10592, 256), 96, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(10656, 208), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(10672, 192), 192, 0, true)
	var works_door: StaticBody2D = world._make_gate(Rect2(10840, 208, 18, 96), Color("f09c5a"))

	# Level 3 Storage Loft (y=96, REL-LOFT) & PATH-049 Canopy Viaduct (9200..10640, y=96)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(10640, 96), 448, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(9200, 96), 1440, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(9056, 144), 128, 0, false)
	var loft_rail_gate: StaticBody2D = world._make_gate(Rect2(10632, 16, 16, 80), Color("aef9eb"))

	# =========================================================================
	# 5. VISUAL ARCHITECTURE, WATERWHEEL, WATER, TREE, MACHINERY & WILDLIFE
	# =========================================================================
	var refs := _build_visuals_and_lifts(world, root, decor_tiles, pogo_crystals)
	refs["camp_ridge_gate"] = camp_ridge_gate
	refs["spillway_gate"] = spillway_gate
	refs["sluice_bridge"] = sluice_bridge
	refs["warden_gate"] = warden_gate
	refs["underroot_gate"] = underroot_gate
	refs["works_door"] = works_door
	refs["loft_rail_gate"] = loft_rail_gate
	return refs

static func _build_visuals_and_lifts(world: Node2D, root: Node2D, decor_tiles: TileMapLayer, pogo_crystals: Array[Dictionary]) -> Dictionary:
	var gh := "res://art/packs/platformer/"
	var lf := "res://art/packs/high_forest/"

	# --- Hydraulic Waterwheel (x=6220, y=420) & Machinery Framing ---
	var wheel := Sprite2D.new()
	var wtex_path := "res://art/runtime/waterwheel_bronze.png"
	if ResourceLoader.exists(wtex_path):
		wheel.texture = load(wtex_path)
	wheel.position = Vector2(6220, 420)
	wheel.z_index = -2
	root.add_child(wheel)

	# Background aqueduct arches & stone piers across Echo Sluice & Underroot Culvert
	for ax: float in [5900.0, 6220.0, 6520.0, 7520.0, 7880.0]:
		_sprite_region(root, lf + "Props-Rocks.png", Rect2(4, 166, 55, 105), Vector2(ax, 508), -3)
	for ux: float in [6680.0, 7180.0, 7680.0, 8180.0]:
		_rect_poly(root, Vector2(ux, 672), Vector2(16, 160), Color("28343d"), -4)
		_sprite_region(root, gh + "Ores.png", Rect2(0, 0, 32, 32), Vector2(ux + 24.0, 736.0), -2)
	for tx: float in [5760.0, 6020.0, 6460.0, 7340.0, 7720.0]:
		_spawn_anim_sheet(root, gh + "Torch.png", 32, 32, 1, 6, 8.0, Vector2(tx, 544), -2)

	# Flow-reactive water channels & animated waterfalls (hidden until SLUICE_OPEN)
	var sluice_wet: Array[Node2D] = []
	var sluice_dry: Array[Node2D] = []
	for wf_x: float in [6020.0, 6220.0, 6460.0]:
		var dry_col := _rect_poly(root, Vector2(wf_x, 450), Vector2(28, 220), Color(0.24, 0.28, 0.30, 0.35), -4)
		sluice_dry.append(dry_col)
		var wet_holder := Node2D.new()
		wet_holder.visible = false
		wet_holder.z_index = -3
		root.add_child(wet_holder)
		_rect_poly(wet_holder, Vector2(wf_x, 450), Vector2(32, 220), Color(0.18, 0.64, 0.78, 0.55), 0)
		_rect_poly(wet_holder, Vector2(wf_x - 5.0, 450), Vector2(6, 220), Color(0.68, 0.96, 1.0, 0.45), 1)
		_rect_poly(wet_holder, Vector2(wf_x, 558), Vector2(44, 10), Color(0.84, 0.98, 1.0, 0.65), 1)
		sluice_wet.append(wet_holder)

	var water_sheet := gh + "Animated Sprites/GandalfHardcore Water Tiles sheet.png"
	if ResourceLoader.exists(water_sheet):
		for wx in range(5720, 7920, 64):
			var ws := _spawn_anim_sheet(root, water_sheet, 32, 16, 0, 4, 6.0, Vector2(float(wx), 556.0), -1, Color(0.75, 0.96, 1.0, 0.78))
			if ws != null:
				ws.scale = Vector2(2.0, 1.0)
				ws.visible = false
				sluice_wet.append(ws)
		for fx: float in [6120.0, 6400.0, 7100.0]:
			var fish := _animated_fish(root, Vector2(fx, 576.0))
			fish.visible = false
			sluice_wet.append(fish)

	# --- Rootspan Massive Living Tree Backdrop, Canopies & Foliage Clusters ---
	# Towering trunk pillars anchored into terrain bedrock (extend down to y=600 so no gap floats above floors)
	for trunk_x: float in [8480.0, 8820.0, 9120.0, 9380.0, 9760.0, 10180.0]:
		_rect_poly(root, Vector2(trunk_x, 220), Vector2(76, 760), Color("36281c"), -5)
		_rect_poly(root, Vector2(trunk_x - 16.0, 220), Vector2(18, 760), Color("4a3826"), -5)
	_sprite(root, gh + "Tree1.png", Vector2(8640, 160), -3)
	_sprite(root, gh + "Weeping Willow1.png", Vector2(8980, 156), -3)
	_sprite(root, gh + "Flowering Tree.png", Vector2(9280, 156), -3)
	_sprite(root, gh + "Tree2.png", Vector2(9760, 152), -3)
	_sprite(root, gh + "Weeping Willow2.png", Vector2(10120, 164), -3)
	_sprite(root, gh + "Tree3.png", Vector2(9180, 456), -3)
	_sprite(root, gh + "Small Tent.png", Vector2(8260, 464), -3)

	# Canopy foliage clusters along Great Root branches using Legacy-Fantasy Tree-Assets
	for lx in range(8440, 10360, 280):
		_sprite_region(root, lf + "Tree-Assets.png", Rect2(0, 0, 160, 96), Vector2(float(lx), 96.0), -2)

	# Forgotten Water Garden restoration layers (M06 -> GARDEN_RESTORED)
	var garden_wet: Array[Node2D] = []
	var garden_dry: Array[Node2D] = []
	var dry_basin := _rect_poly(root, Vector2(9020, 562), Vector2(360, 16), Color("524d42"), -2)
	garden_dry.append(dry_basin)
	if ResourceLoader.exists(water_sheet):
		for gx in range(8860, 9220, 32):
			var gws := _spawn_anim_sheet(root, water_sheet, 32, 16, 0, 4, 5.5, Vector2(float(gx), 560.0), -1)
			if gws != null:
				gws.visible = false
				garden_wet.append(gws)
		for fpos: Vector2 in [Vector2(8940, 564), Vector2(9080, 566)]:
			var gf := _animated_fish(root, fpos)
			gf.visible = false
			garden_wet.append(gf)
	var garden_fall := Node2D.new()
	garden_fall.visible = false
	garden_fall.z_index = -3
	root.add_child(garden_fall)
	_rect_poly(garden_fall, Vector2(9020, 440), Vector2(28, 220), Color(0.28, 0.80, 0.88, 0.60), 0)
	_rect_poly(garden_fall, Vector2(9016, 440), Vector2(6, 220), Color(0.76, 0.98, 1.0, 0.50), 1)
	_rect_poly(garden_fall, Vector2(9020, 554), Vector2(40, 10), Color(0.84, 0.98, 1.0, 0.70), 1)
	garden_wet.append(garden_fall)
	for fl_x: float in [8840.0, 8920.0, 9160.0, 9240.0]:
		var fl := _sprite_ret(root, gh + "Tall Grass.png", Vector2(fl_x, 544), 2)
		if fl != null:
			fl.visible = false
			garden_wet.append(fl)

	# --- Reliquary Works Industrial Architecture, Gears, Pistons & Furnace ---
	for px: float in [10620.0, 10890.0]:
		_sprite_region(root, lf + "Props-Rocks.png", Rect2(4, 166, 55, 105), Vector2(px, 252), -3)
	_sprite_region(root, gh + "Torch.png", Rect2(0, 32, 32, 32), Vector2(10676, 288), -2)
	_sprite_region(root, gh + "Furnace and Sawmill.png", Rect2(10, 6, 44, 58), Vector2(10910, 275), -2)
	var gears: Array[Sprite2D] = []
	var gtex_path := "res://art/runtime/industrial_gear.png"
	if ResourceLoader.exists(gtex_path):
		var gtex: Texture2D = load(gtex_path)
		for gp: Vector2 in [Vector2(10730, 145), Vector2(10800, 165), Vector2(10980, 240), Vector2(11050, 220)]:
			var gs := Sprite2D.new()
			gs.texture = gtex
			gs.position = gp
			gs.z_index = -3
			root.add_child(gs)
			gears.append(gs)

	# Power conduit glow strips along Service Relay -> Foundry (energized on WORKS_POWER)
	var conduit_nodes: Array[Node2D] = []
	conduit_nodes.append(_rect_poly(root, Vector2(10820, 192), Vector2(220, 4), Color("56cdc4"), -2))
	conduit_nodes.append(_rect_poly(root, Vector2(10960, 250), Vector2(200, 4), Color("56cdc4"), -2))
	for cn: Node2D in conduit_nodes:
		cn.visible = false

	# --- Moving Lifts & Pistons (top flush at floor_y+7 at summit, floor_y+8 below bottom floor so one-way cleanly catches standing players) ---
	var extra_lifts: Array[Dictionary] = [
		_make_lift(world, Vector2(5860, 215), Vector2(5860, 568), 4.6, Color("5dc6b4")),   # Sluice 3-tier Lift (208 <-> 560)
		_make_lift(world, Vector2(8760, 567), Vector2(8760, 760), 3.6, Color("74c890")),   # Water Garden <-> Underroot Float Deck (560 <-> 752)
		_make_lift(world, Vector2(11120, 103), Vector2(11120, 312), 4.0, Color("c5a572")), # Reliquary Crane Lift (96 <-> 304)
	]

	# Extra Pogo Crystals inside Rootspan Canopy & Sluice
	for cp: Vector2 in [Vector2(8960, 212), Vector2(9160, 180), Vector2(9700, 212), Vector2(10960, 140)]:
		pogo_crystals.append({"pos": cp, "flash": 0.0})

	return {
		"root": root,
		"wheel": wheel,
		"gears": gears,
		"conduits": conduit_nodes,
		"sluice_wet": sluice_wet,
		"sluice_dry": sluice_dry,
		"garden_wet": garden_wet,
		"garden_dry": garden_dry,
		"extra_lifts": extra_lifts,
	}

static func _make_lift(world: Node2D, a: Vector2, b: Vector2, period: float, color: Color) -> Dictionary:
	var body := AnimatableBody2D.new()
	body.sync_to_physics = true
	body.collision_layer = 8
	body.position = a
	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(64, 14)
	col.shape = rect
	col.one_way_collision = true
	body.add_child(col)
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([Vector2(-32, -7), Vector2(32, -7), Vector2(32, 7), Vector2(-32, 7)])
	poly.color = color
	body.add_child(poly)
	world.add_child(body)
	return {"body": body, "a": a, "b": b, "period": period, "t": 0.0}

static func _rect_poly(parent: Node2D, center: Vector2, sz: Vector2, col: Color, z: int) -> Polygon2D:
	var p := Polygon2D.new()
	var hs := sz * 0.5
	p.polygon = PackedVector2Array([-hs, Vector2(hs.x, -hs.y), hs, Vector2(-hs.x, hs.y)])
	p.position = center
	p.color = col
	p.z_index = z
	parent.add_child(p)
	return p

static func _sprite(parent: Node2D, path: String, pos: Vector2, z: int) -> void:
	_sprite_ret(parent, path, pos, z)

static func _sprite_ret(parent: Node2D, path: String, pos: Vector2, z: int) -> Sprite2D:
	if not ResourceLoader.exists(path):
		return null
	var spr := Sprite2D.new()
	spr.texture = load(path)
	spr.position = pos
	spr.z_index = z
	parent.add_child(spr)
	return spr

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

static func _spawn_anim_sheet(parent: Node2D, path: String, fw: int, fh: int, row: int, cols: int, fps: float, pos: Vector2, z: int, tint: Color = Color.WHITE) -> AnimatedSprite2D:
	if not ResourceLoader.exists(path):
		return null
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
	return anim

static func _animated_fish(parent: Node2D, pos: Vector2) -> AnimatedSprite2D:
	var spr := AnimatedSprite2D.new()
	spr.position = pos
	spr.z_index = -1
	var tex_path := "res://art/runtime/glassfin_fish.png"
	if ResourceLoader.exists(tex_path):
		var sheet: Texture2D = load(tex_path)
		var sf := SpriteFrames.new()
		sf.add_animation("swim")
		sf.set_animation_speed("swim", 4.0)
		for f in range(2):
			var at := AtlasTexture.new()
			at.atlas = sheet
			at.region = Rect2(f * 24, 0, 24, 16)
			sf.add_frame("swim", at)
		spr.sprite_frames = sf
		spr.play("swim")
	parent.add_child(spr)
	var tw := spr.create_tween().set_loops()
	tw.tween_property(spr, "position:x", pos.x + 44.0, 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: spr.flip_h = true)
	tw.tween_property(spr, "position:x", pos.x - 44.0, 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void: spr.flip_h = false)
	return spr
