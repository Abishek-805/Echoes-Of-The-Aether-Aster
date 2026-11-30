extends RefCounted
## Batch 3 Interconnected Ancient Civilization Builder (11200..15040):
## 8. Survey Vault (11200..12000) — Multi-tier archive, P04 plates, M09 Sealed Shelf & Cartographic Vault
## 9. Warped Verge (12000..12720) — Three-elevation fractured domain, P05 anchors, M10 loop, PATH-061/062/078
## 10. Veraya Fold (12720..13440) — Foreign lab/observatory, V03, M11 WPN02/BP04, PATH-067/088
## 11. Silent Gallery (13440..14240) — Enemy-free memorial hall & Still Garden, M12 Seren Shrine
## 12. Echo Reservoir (14240..15040) — Multi-tier filtration/release cistern, P06, M13 Overflow/PATH-078, B03 Colossus

const TilePainter = preload("res://world/tile_painter.gd")

const BATCH3_LANDMARKS := {
	"SUR-STEPS":   {"pos": Vector2(11240, 282), "name": "Archive Steps",         "region": "Survey Vault"},
	"SUR-DISPLAY": {"pos": Vector2(11310, 282), "name": "Survey Display",        "region": "Survey Vault"},
	"SUR-SHELF":   {"pos": Vector2(11480, 96),  "name": "Sealed Shelf",          "region": "Survey Vault"},
	"SUR-MAP":     {"pos": Vector2(11820, 412), "name": "Cartographic Vault",    "region": "Survey Vault"},
	"SUR-LOW":     {"pos": Vector2(11920, 412), "name": "Lower Archive Terrace", "region": "Survey Vault"},
	"WAR-LAND":    {"pos": Vector2(12040, 254), "name": "Fracture Landing",      "region": "Warped Verge"},
	"WAR-JUNC":    {"pos": Vector2(12240, 254), "name": "Three-Anchor Junction", "region": "Warped Verge"},
	"WAR-LOOP":    {"pos": Vector2(12380, 128), "name": "Unmapped Loop",         "region": "Warped Verge"},
	"WAR-FOLD":    {"pos": Vector2(12640, 254), "name": "Stable Fold",           "region": "Warped Verge"},
	"WAR-EDGE":    {"pos": Vector2(12140, 446), "name": "Broken Promenade",      "region": "Warped Verge"},
	"VER-ATRIUM":  {"pos": Vector2(12832, 254), "name": "Foreign Atrium",        "region": "Veraya Fold"},
	"VER-GALLERY": {"pos": Vector2(13000, 254), "name": "Research Gallery",      "region": "Veraya Fold"},
	"VER-SKY":     {"pos": Vector2(13280, 160), "name": "Foreign Sky Terrace",   "region": "Veraya Fold"},
	"VER-ANNEX":   {"pos": Vector2(13200, 412), "name": "Diagnostic Annex",      "region": "Veraya Fold"},
	"VER-RETURN":  {"pos": Vector2(12820, 412), "name": "Service Alcove",        "region": "Veraya Fold"},
	"SIL-HALL":    {"pos": Vector2(13540, 282), "name": "Memorial Hall",         "region": "Silent Gallery"},
	"SIL-GARDEN":  {"pos": Vector2(13660, 144), "name": "Still Garden",          "region": "Silent Gallery"},
	"SIL-SHRINE":  {"pos": Vector2(13780, 144), "name": "Keeper Shrine",         "region": "Silent Gallery"},
	"SIL-THEATRE": {"pos": Vector2(13800, 282), "name": "Memory Theatre",        "region": "Silent Gallery"},
	"SIL-WALK":    {"pos": Vector2(14100, 282), "name": "Release Walk",          "region": "Silent Gallery"},
	"RES-DECK":    {"pos": Vector2(14320, 352), "name": "Flow Deck",             "region": "Echo Reservoir"},
	"RES-SOURCE":  {"pos": Vector2(14480, 224), "name": "Source Manifold",       "region": "Echo Reservoir"},
	"RES-ROUTE":   {"pos": Vector2(14600, 542), "name": "Release Manifold",      "region": "Echo Reservoir"},
	"RES-COURT":   {"pos": Vector2(14860, 542), "name": "Alignment Court",       "region": "Echo Reservoir"},
	"RES-OVER":    {"pos": Vector2(14420, 686), "name": "Overflow Alcove",       "region": "Echo Reservoir"},
	"RES-EXIT":    {"pos": Vector2(15000, 542), "name": "Vault Supply Bridge",   "region": "Echo Reservoir"},
}

static func build(world: Node2D, solid_tiles: TileMapLayer, oneway_tiles: TileMapLayer, _decor_tiles: TileMapLayer) -> Dictionary:
	var root := Node2D.new()
	root.name = "Batch3AncientGeometry"
	root.z_index = -3
	world.add_child(root)

	# =========================================================================
	# 8. SURVEY VAULT (11200..12000) — Multi-level Ancient Archive
	# =========================================================================
	# Main Display Hall floor (11200..11712, y=304), descending stairs to Cartographic Vault (11680..12000, y=432)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(11200, 304, 512, 320), 1, false)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(11712, 432, 288, 192), 1, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(11696, 368), 80, 0, true)
	# Upper Archive Balconies & Sealed Shelf (SUR-SHELF, y=112, 11296..11680)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(11200, 256), 96, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(11248, 208), 96, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(11264, 160), 96, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(11296, 112), 384, 0, true)
	# Step up from SUR-LOW (y=432) to Warped Verge Fracture Landing (12000, y=272)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(11888, 384), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(11920, 336), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(11936, 288), 64, 0, true)
	var vault_archive_gate: StaticBody2D = world._make_gate(Rect2(11680, 208, 18, 96), Color("d4b468"))
	var vault_map_gate: StaticBody2D = world._make_gate(Rect2(11976, 192, 18, 144), Color("5ef2d6"))

	# =========================================================================
	# 9. WARPED VERGE (12000..12720) — Three-Anchor Junction, M10 & Lower Edge
	# =========================================================================
	TilePainter.paint_solid_rect(solid_tiles, Rect2(12000, 272, 672, 64), 2, true)
	# Broken Promenade WAR-EDGE split around PATH-078 hydraulic elevator shaft (x=12112..12176)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(12000, 464, 112, 160), 2, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(12176, 464, 344, 160), 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(12112, 464), 64, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(12016, 416), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(12048, 368), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(12064, 320), 80, 0, true)
	# Upper Unmapped Loop (WAR-LOOP, y=144, 12224..12608)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(12176, 224), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(12208, 176), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(12240, 144), 368, 0, true)
	# Physical domain wall separating Eldara (<=12672) from Veraya Fold (leaves y=-48 overhead viaduct and y=624..720 lower tunnel clear!)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(12672, 16, 24, 608), 2, true)

	# =========================================================================
	# 10. VERAYA FOLD (12704..13440) — Foreign Scientific Facility & Annex
	# =========================================================================
	TilePainter.paint_solid_rect(solid_tiles, Rect2(12704, 272, 624, 64), 1, true) # East Annex descent shaft open 13328..13424
	TilePainter.paint_solid_rect(solid_tiles, Rect2(12704, 432, 704, 192), 1, true) # Annex + Service Alcove
	# Stairs up to Foreign Sky Terrace (VER-SKY, y=176, 13168..13424)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(13120, 224), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(13168, 176), 256, 0, true)
	# Stairs down to Diagnostic Annex (y=432) through open shaft at 13328..13424
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(13312, 288), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(13328, 336), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(13280, 384), 80, 0, true)
	var veraya_sky_wall: StaticBody2D = world._make_gate(Rect2(13424, 16, 24, 608), Color("88c9e8"))

	# =========================================================================
	# 11. SILENT GALLERY (13448..14240) — Pale Memorial Promenade & Still Garden
	# =========================================================================
	TilePainter.paint_solid_rect(solid_tiles, Rect2(13448, 304, 792, 320), 1, false)
	# Still Garden & Keeper Shrine upper terraces (y=160, 13584..13920)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(13520, 256), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(13552, 208), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(13584, 160), 336, 0, true)
	var memorial_walk_gate: StaticBody2D = world._make_gate(Rect2(13960, 208, 18, 96), Color("f2dce6"))

	# =========================================================================
	# 12. ECHO RESERVOIR (14240..15040) — Cistern, Manifolds, Overflow & B03
	# =========================================================================
	# Flow Deck (y=368) -> Source Manifold (y=240) -> Deep Release/Colossus Court (y=560)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(14240, 368, 176, 64), 1, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14368, 320), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14400, 272), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14432, 240), 176, 0, true) # Source Manifold
	# Descent stairs into deep basin (y=560) & Overflow Alcove (y=704)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14384, 448), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14432, 512), 80, 0, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(14512, 560, 528, 320), 1, true) # Route + Alignment Court + Exit
	TilePainter.paint_solid_rect(solid_tiles, Rect2(14240, 704, 272, 176), 1, true) # Overflow Alcove RES-OVER
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14464, 656), 64, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14480, 608), 64, 0, true)
	var reservoir_court_gate: StaticBody2D = world._make_gate(Rect2(14740, 448, 18, 112), Color("56cdc4"))
	var reservoir_exit_gate: StaticBody2D = world._make_gate(Rect2(15016, 224, 18, 336), Color("cfa858"))
	# Real Physical PATH-078 Subterranean Overflow Service Tunnel (y=720, x=12080..14240) + Shaft at 12144
	TilePainter.paint_solid_rect(solid_tiles, Rect2(12080, 720, 2160, 48), 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14208, 704), 32, 0, true)
	var path078_shaft_gate: StaticBody2D = world._make_gate(Rect2(12112, 560, 64, 16), Color("56cdc4"))
	var path078_east_gate: StaticBody2D = world._make_gate(Rect2(14224, 624, 18, 80), Color("56cdc4"))
	# Real Physical PATH-086 High Archive Service Viaduct (y=-48, x=11648..15648) between West Shaft (11616) & East Shaft (15680)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(11648, -48, 4000, 16), 2, true)
	var path086_west_gate: StaticBody2D = world._make_gate(Rect2(11584, 0, 64, 16), Color("73e4d2"))
	var path086_east_gate: StaticBody2D = world._make_gate(Rect2(15648, 200, 64, 16), Color("73e4d2"))
	# Vault Supply Bridge step up from RES-EXIT (y=560) to Rewind Sanctuary Vestibule (15040, y=304)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14944, 512), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14960, 464), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14944, 416), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14960, 368), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14960, 320), 80, 0, true)

	# =========================================================================
	# ARCHITECTURAL SCENERY, FLOW-REACTIVE RESERVOIR WATER & FOREIGN SKY
	# =========================================================================
	_sprite(root, "res://art/runtime/astrolabe_frame.png", Vector2(11310, 212), -3)
	for vx: float in [11240.0, 11520.0, 11820.0]:
		_rect(root, Vector2(vx, 224), Vector2(18, 160), Color("8f7d64"), -4)
	# Survey display conduit indicator (lit on ARCHIVE_ALIGNED)
	var vault_glow := _rect(root, Vector2(11480, 296), Vector2(420, 4), Color("56cdc4"), -2)
	vault_glow.visible = false

	# Veraya Fold distinct steel & violet glass skyline framing (covers Atrium + Annex)
	_rect(root, Vector2(13080, 240), Vector2(720, 440), Color("192438"), -5)
	for lx: float in [12820.0, 13000.0, 13200.0]:
		_sprite(root, "res://art/runtime/veraya_terminal.png", Vector2(lx, 240), -2)
	_sprite(root, "res://art/runtime/veraya_terminal.png", Vector2(13240, 400), -2)
	# Ringed alien moon in Veraya observation sky
	var moon := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in range(16):
		var ang := TAU * float(i) / 16.0
		pts.append(Vector2(cos(ang), sin(ang)) * 28.0)
	moon.polygon = pts
	moon.position = Vector2(13280, 76)
	moon.color = Color("b69ee8")
	moon.z_index = -4
	root.add_child(moon)

	# Silent Gallery pale monoliths & calm reflection strips
	for mx: float in [13520.0, 13660.0, 13780.0, 13900.0]:
		_sprite(root, "res://art/runtime/memorial_monolith.png", Vector2(mx, 268), -3)
	_sprite(root, "res://art/runtime/memorial_monolith.png", Vector2(13740, 124), -3)
	_rect(root, Vector2(13760, 302), Vector2(360, 6), Color("c4e4ec"), -2)

	# Echo Reservoir distinct hydraulic tanks, conduits & flow-reactive stabilization
	var res_wet: Array[Node2D] = []
	var res_alarm := _rect(root, Vector2(14600, 480), Vector2(180, 8), Color("d95b5b"), -2)
	var water_sheet := "res://art/packs/platformer/Animated Sprites/GandalfHardcore Water Tiles sheet.png"
	if ResourceLoader.exists(water_sheet):
		var wtex: Texture2D = load(water_sheet)
		for wx in range(14540, 14960, 32):
			var anim := AnimatedSprite2D.new()
			var sf := SpriteFrames.new()
			sf.add_animation("flow")
			sf.set_animation_speed("flow", 5.5)
			for c in range(4):
				var at := AtlasTexture.new()
				at.atlas = wtex
				at.region = Rect2(c * 32, 0, 32, 16)
				sf.add_frame("flow", at)
			anim.sprite_frames = sf
			anim.position = Vector2(float(wx), 556.0)
			anim.z_index = -2
			anim.visible = false
			anim.play("flow")
			root.add_child(anim)
			res_wet.append(anim)
	# Animated Spatial Fold portals (GandalfHardcore Portal sheet 64x64 x 10 frames)
	var portal_path := "res://art/packs/platformer/Animated Sprites/GandalfHardcore Portal sheet.png"
	if ResourceLoader.exists(portal_path):
		var ptex: Texture2D = load(portal_path)
		var psf := SpriteFrames.new()
		psf.add_animation("spin")
		psf.set_animation_speed("spin", 10.0)
		for pf in range(10):
			var pat := AtlasTexture.new()
			pat.atlas = ptex
			pat.region = Rect2(pf * 64, 0, 64, 64)
			psf.add_frame("spin", pat)
		for pspec: Array in [
			[Vector2(12640, 240), Color("b46dd4")],
			[Vector2(12780, 240), Color("b46dd4")],
			[Vector2(12540, 114), Color("70d8c8")],
			[Vector2(13000, 240), Color("70d8c8")],
			[Vector2(13340, 144), Color("f0e8ff")],
			[Vector2(13500, 268), Color("f0e8ff")],
			[Vector2(12780, 400), Color("c47aff")],
		]:
			var pspr := AnimatedSprite2D.new()
			pspr.sprite_frames = psf
			pspr.position = pspec[0]
			pspr.scale = Vector2(0.75, 0.75)
			pspr.modulate = pspec[1]
			pspr.z_index = -1
			pspr.play("spin")
			root.add_child(pspr)
	res_wet.append(_rect(root, Vector2(14600, 504), Vector2(260, 6), Color("56cdc4"), -2))
	res_wet[res_wet.size() - 1].visible = false

	# Physical Hydraulic/Counterweight Lifts & Express Rail Shuttles for PATH-078 and PATH-086 (no teleportation!)
	for tx in range(12240, 14160, 160):
		_rect(root, Vector2(float(tx), 672), Vector2(10, 88), Color("283c48"), -4)
	_rect(root, Vector2(13160, 650), Vector2(2040, 6), Color("365868"), -3) # Overflow pipework
	for vx in range(11800, 15600, 220):
		_rect(root, Vector2(float(vx), -74), Vector2(12, 48), Color("2b3c4c"), -4)
	var extra_lifts: Array[Dictionary] = [
		_make_lift(root, Vector2(12144, 472), Vector2(12144, 712), 4.0, Color("56cdc4"), "path078_shaft"),
		_make_lift(root, Vector2(12224, 714), Vector2(14144, 714), 6.4, Color("5ef2d6"), "path078_rail"),
		_make_lift(root, Vector2(11616, 106), Vector2(11616, -42), 3.6, Color("73e4d2"), "path086_west"),
		_make_lift(root, Vector2(11680, -54), Vector2(15616, -54), 7.2, Color("aef9eb"), "path086_rail"),
		_make_lift(root, Vector2(15680, -42), Vector2(15680, 456), 5.0, Color("73e4d2"), "path086_east"),
	]

	return {
		"root": root,
		"extra_lifts": extra_lifts,
		"vault_glow": vault_glow,
		"vault_archive_gate": vault_archive_gate,
		"vault_map_gate": vault_map_gate,
		"veraya_sky_wall": veraya_sky_wall,
		"memorial_walk_gate": memorial_walk_gate,
		"reservoir_court_gate": reservoir_court_gate,
		"reservoir_exit_gate": reservoir_exit_gate,
		"path078_shaft_gate": path078_shaft_gate,
		"path078_east_gate": path078_east_gate,
		"path086_west_gate": path086_west_gate,
		"path086_east_gate": path086_east_gate,
		"res_wet": res_wet,
		"res_alarm": res_alarm,
	}

static func _make_lift(parent: Node2D, a: Vector2, b: Vector2, period: float, color: Color, tag: String) -> Dictionary:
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
	parent.add_child(body)
	return {"body": body, "a": a, "b": b, "period": period, "t": 0.0, "tag": tag}

static func _rect(parent: Node2D, center: Vector2, sz: Vector2, col: Color, z: int) -> Polygon2D:
	var p := Polygon2D.new()
	var hs := sz * 0.5
	p.polygon = PackedVector2Array([-hs, Vector2(hs.x, -hs.y), hs, Vector2(-hs.x, hs.y)])
	p.position = center
	p.color = col
	p.z_index = z
	parent.add_child(p)
	return p

static func _sprite(parent: Node2D, path: String, pos: Vector2, z: int) -> void:
	if not ResourceLoader.exists(path):
		return
	var spr := Sprite2D.new()
	spr.texture = load(path)
	spr.position = pos
	spr.z_index = z
	parent.add_child(spr)
