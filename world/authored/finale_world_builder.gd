extends RefCounted
## Batch 4 Interconnected Rewind Sanctuary & Finale Builder (15040..18400):
## 13. Rewind Sanctuary (15040..15680) — P07 Isolators, B04 Keeper, P08 Relic Sync & genuine Layer-5 P09 trial
## 14. Folded Depths (15680..16640) — Branching levels, PATH-086/088, P10 Anchor Pairs, M14/M16 shutters, B05 Devourer
## 15. Final Approach (16640..17560) — Multi-level P11 Stabilizers A/B/C, Anchor Control, M15 Niche (WPN03/BP06)
## 16. Warp-Broken Gate (17560..18400) — Containment Court B06, shattered gate diagnosis, P12 END_DEVICES & Refuge

const TilePainter = preload("res://world/tile_painter.gd")

const BATCH4_LANDMARKS := {
	"REW-VEST":    {"pos": Vector2(15080, 282), "name": "Vault Vestibule",             "region": "Rewind Sanctuary"},
	"REW-KEEP":    {"pos": Vector2(15280, 282), "name": "Keeper Court",                "region": "Rewind Sanctuary"},
	"REW-RELIC":   {"pos": Vector2(15440, 282), "name": "Personal Continuity Shrine",  "region": "Rewind Sanctuary"},
	"REW-TRAIN":   {"pos": Vector2(15500, 446), "name": "Return-Path Terrace",         "region": "Rewind Sanctuary"},
	"REW-SERVICE": {"pos": Vector2(15620, 446), "name": "Lower Service Landing",       "region": "Rewind Sanctuary"},
	"FOL-LAND":    {"pos": Vector2(15720, 446), "name": "History Landing",             "region": "Folded Depths"},
	"FOL-ONE":     {"pos": Vector2(15900, 606), "name": "One-Way Gallery",             "region": "Folded Depths"},
	"FOL-JUNC":    {"pos": Vector2(16000, 926), "name": "Fold Junction",               "region": "Folded Depths"},
	"FOL-NEST":    {"pos": Vector2(16420, 926), "name": "Devourer Nest",               "region": "Folded Depths"},
	"FOL-RIDGE":   {"pos": Vector2(16420, 734), "name": "Deep Service Ridge",          "region": "Folded Depths"},
	"FIN-WALK":    {"pos": Vector2(16720, 282), "name": "Stabilizer Walk",             "region": "Final Approach"},
	"FIN-A":       {"pos": Vector2(16860, 206), "name": "Western Stabilizer",          "region": "Final Approach"},
	"FIN-B":       {"pos": Vector2(17060, 94),  "name": "Upper Stabilizer",            "region": "Final Approach"},
	"FIN-C":       {"pos": Vector2(17060, 446), "name": "Lower Stabilizer",            "region": "Final Approach"},
	"FIN-CTRL":    {"pos": Vector2(17260, 282), "name": "Anchor Control",              "region": "Final Approach"},
	"FIN-REST":    {"pos": Vector2(17400, 282), "name": "Last Rest",                   "region": "Final Approach"},
	"FIN-NICHE":   {"pos": Vector2(17420, 126), "name": "Service Niche",               "region": "Final Approach"},
	"GAT-ARENA":   {"pos": Vector2(17760, 282), "name": "Containment Court",           "region": "Warp-Broken Gate"},
	"GAT-GATE":    {"pos": Vector2(18040, 282), "name": "Broken Transit Gate",         "region": "Warp-Broken Gate"},
	"GAT-BEACON":  {"pos": Vector2(18160, 282), "name": "Emergency Beacon",            "region": "Warp-Broken Gate"},
	"GAT-REFUGE":  {"pos": Vector2(18320, 238), "name": "Refuge Terrace",              "region": "Warp-Broken Gate"},
}

static func build(world: Node2D, solid_tiles: TileMapLayer, oneway_tiles: TileMapLayer, pogo_crystals: Array[Dictionary]) -> Dictionary:
	var root := Node2D.new()
	root.name = "Batch4FinaleGeometry"
	root.z_index = -3
	world.add_child(root)

	# =========================================================================
	# 13. REWIND SANCTUARY (15040..15680) — Vault, Keeper, Relic & Genuine P09
	# =========================================================================
	TilePainter.paint_solid_rect(solid_tiles, Rect2(15040, 304, 544, 64), 1, false)  # Upper vault deck (shaft open 15584..15680)
	# Right Isolator balcony (P07-B) above vestibule (15104..15184, y=208)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15088, 256), 64, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15104, 208), 80, 0, true)
	# Return-Path Terrace floor (y=464) & enclosed corridor ceiling (y=368..384 solid so player cannot jump over P09 shutter!)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(15168, 464, 512, 160), 1, false)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(15168, 368, 416, 16), 1, false)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(15152, 368, 16, 96), 1, false) # West corridor end wall
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15584, 416), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15584, 368), 80, 0, true)
	var keeper_court_gate: StaticBody2D = world._make_gate(Rect2(15168, 208, 18, 96), Color("56cdc4"))
	var keeper_exit_gate: StaticBody2D = world._make_gate(Rect2(15416, 208, 18, 96), Color("cfa858"))
	# Genuine History-Compatible Shutter on Layer 5 (collision_layer = 16 -> bypassed only during Echo Rewind [F]!)
	var p09_shutter: StaticBody2D = _make_shutter(world, Rect2(15392, 384, 16, 80), Color("73e4d2"))
	var rewind_exit_gate: StaticBody2D = world._make_gate(Rect2(15648, 384, 18, 80), Color("aef9eb"))

	# =========================================================================
	# 14. FOLDED DEPTHS (15680..16640) — Branching Elevations, Shutters & Nest
	# =========================================================================
	# Upper History Landing (y=464, PATH-085 arrival from Rewind Sanctuary & PATH-086 archive lift)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(15680, 464, 128, 48), 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15808, 464), 64, 0, true) # Drop-through hatch into FOL-ONE
	# Middle One-Way Gallery (y=624, with M16 Layer-5 Shutter Pocket; entry opening 15744..15872)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15792, 544), 64, 0, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(15744, 624, 368, 32), 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15824, 576), 48, 0, true) # Step up over optional M16 roof
	TilePainter.paint_solid_rect(solid_tiles, Rect2(15880, 528, 232, 16), 2, true) # Solid ceiling forcing shutter use across 15920
	var m16_shutter: StaticBody2D = _make_shutter(world, Rect2(15920, 544, 16, 80), Color("b46dd4"))
	# Main stairs from One-Way Gallery (y=624) down to Fold Junction floor (y=944)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16112, 624), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16080, 688), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16048, 752), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16080, 816), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16048, 896), 80, 0, true)
	# Deep Fold Junction (y=944, 15680..16240) + Optional Devourer Nest (y=944, 16240..16640)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(15680, 944, 960, 256), 2, true)
	# Sealed M14 Shutter & Nest Entry Gate (keeps B05 strictly optional from main Deep Service Ridge above)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(16176, 848, 128, 16), 2, true)
	var m14_shutter: StaticBody2D = _make_shutter(world, Rect2(16224, 864, 16, 80), Color("d95b5b"))
	var nest_gate: StaticBody2D = world._make_gate(Rect2(16288, 864, 18, 80), Color("7a549e"))
	# Deep Service Ridge (FOL-RIDGE, y=752, 16224..16640) reachable via <=48px steps from 944 -> 896 -> 848 -> 800 -> 752
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16088, 848), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16136, 800), 80, 0, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(16224, 752, 416, 32), 2, true)
	var folds_ridge_gate: StaticBody2D = world._make_gate(Rect2(16240, 656, 18, 96), Color("cfa858"))
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16496, 688), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16432, 624), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16496, 560), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16432, 496), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16496, 432), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16432, 368), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16496, 320), 144, 0, true)

	# =========================================================================
	# 15. FINAL APPROACH (16640..17560) — Distributed P11 Stabilizers & Rest
	# =========================================================================
	TilePainter.paint_solid_rect(solid_tiles, Rect2(16640, 304, 240, 96), 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16880, 304), 320, 0, true) # Over lower FIN-C service deck
	TilePainter.paint_solid_rect(solid_tiles, Rect2(17200, 304, 360, 96), 2, true)
	# Western Stabilizer FIN-A (y=224, 16816..16912)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16768, 256), 64, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16816, 224), 96, 0, true)
	# Upper Stabilizer FIN-B (y=112, 17008..17120)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16896, 176), 96, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16944, 144), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(17008, 112), 112, 0, true)
	# Lower Stabilizer FIN-C (y=464, 16896..17200) + descent shaft gap past 16880..17200 via oneway
	TilePainter.paint_solid_rect(solid_tiles, Rect2(16880, 464, 336, 96), 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16880, 400), 80, 0, true) # West ramp -> FIN-C
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16848, 352), 80, 0, true) # PATH-096 west climb step
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(17088, 416), 80, 0, true) # East step 1 (464 -> 416)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(17136, 368), 80, 0, true) # East step 2 (416 -> 368)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(17168, 320), 80, 0, true) # East step 3 (368 -> 304)
	# Service Niche FIN-NICHE (M15, y=144, 17360..17520; all steps <=48px)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(17328, 256), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(17344, 208), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(17352, 160), 64, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(17360, 144), 160, 0, true)
	var final_anchors_gate: StaticBody2D = world._make_gate(Rect2(17320, 192, 18, 112), Color("56cdc4"))

	# =========================================================================
	# 16. WARP-BROKEN GATE (17560..18400) — Containment Court, Shattered Gate & Refuge
	# =========================================================================
	TilePainter.paint_solid_rect(solid_tiles, Rect2(17560, 304, 840, 896), 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(17680, 216), 80, 0, true) # Containment Court tactical perch W
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(17880, 216), 80, 0, true) # Containment Court tactical perch E
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(18272, 256), 128, 0, true) # Refuge Terrace GAT-REFUGE
	TilePainter.paint_solid_rect(solid_tiles, Rect2(18400, -480, 32, 1980), 2, true)
	var guardian_exit_gate: StaticBody2D = world._make_gate(Rect2(18000, 160, 18, 144), Color("7a549e"))

	# =========================================================================
	# LIFTS, POGO CRYSTALS & BATCH 4 MONUMENTAL ARCHITECTURE
	# =========================================================================
	var extra_lifts: Array[Dictionary] = [
		_make_lift(world, Vector2(15740, 471), Vector2(15740, 952), 5.0, Color("73e4d2")),   # Folded Depths vertical shaft
		_make_lift(world, Vector2(16592, 311), Vector2(16592, 760), 4.6, Color("88c9e8")),   # Deep Ridge -> Final Approach lift
	]
	pogo_crystals.append({"pos": Vector2(15360, 244), "flash": 0.0})
	pogo_crystals.append({"pos": Vector2(17080, 240), "flash": 0.0})

	# Rewind Sanctuary symmetrical ribs & P09 lane markers
	for rx: float in [15080.0, 15280.0, 15440.0]:
		_rect(root, Vector2(rx, 200), Vector2(22, 200), Color("3c4b5c"), -4)
	_rect(root, Vector2(15500, 460), Vector2(44, 6), Color("56cdc4"), -2) # P09 Starting Pad
	_rect(root, Vector2(15280, 460), Vector2(36, 6), Color("cfa858"), -2) # P09 Switch Pad

	# Final Approach distributed Stabilizer Pylons & distant silhouette of the Broken Gate
	_sprite(root, "res://art/runtime/stabilizer_pylon.png", Vector2(16860, 186), -2)
	_sprite(root, "res://art/runtime/stabilizer_pylon.png", Vector2(17060, 74), -2)
	_sprite(root, "res://art/runtime/stabilizer_pylon.png", Vector2(17060, 426), -2)
	# Distant foreshadowing silhouette of the colossal Gate visible behind Final Approach & Containment Court
	_rect(root, Vector2(17360, 110), Vector2(140, 320), Color("1f2638"), -5)
	_rect(root, Vector2(17360, 90), Vector2(72, 240), Color("121520"), -5)

	# Monumental Warp-Broken Gate cracked archway & dead destination aperture
	for gx: float in [17680.0, 17840.0, 18000.0]:
		_rect(root, Vector2(gx, 176), Vector2(28, 250), Color("2f3b4c"), -4)
	_rect(root, Vector2(18080, 160), Vector2(150, 280), Color("29233c"), -4)
	_rect(root, Vector2(18080, 150), Vector2(78, 220), Color("100d1a"), -4)
	var gate_fracture := Polygon2D.new()
	gate_fracture.polygon = PackedVector2Array([Vector2(-32, -90), Vector2(-10, -24), Vector2(-28, 30), Vector2(14, 96), Vector2(26, 20), Vector2(6, -42)])
	gate_fracture.position = Vector2(18080, 150)
	gate_fracture.color = Color("7a549e")
	gate_fracture.z_index = -3
	root.add_child(gate_fracture)

	return {
		"root": root,
		"extra_lifts": extra_lifts,
		"keeper_court_gate": keeper_court_gate,
		"keeper_exit_gate": keeper_exit_gate,
		"p09_shutter": p09_shutter,
		"rewind_exit_gate": rewind_exit_gate,
		"m16_shutter": m16_shutter,
		"m14_shutter": m14_shutter,
		"nest_gate": nest_gate,
		"folds_ridge_gate": folds_ridge_gate,
		"final_anchors_gate": final_anchors_gate,
		"guardian_exit_gate": guardian_exit_gate,
	}

static func _make_shutter(world: Node2D, rect: Rect2, color: Color) -> StaticBody2D:
	## History-compatible shutter placed on Layer 5 (collision_layer = 16) so Echo Rewind traverses it while walking is blocked.
	var gate := StaticBody2D.new()
	gate.collision_layer = 16
	gate.collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	col.shape = shape
	col.position = rect.get_center()
	gate.add_child(col)
	var poly := Polygon2D.new()
	var half := rect.size * 0.5
	poly.polygon = PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)])
	poly.position = rect.get_center()
	poly.color = color
	gate.add_child(poly)
	world.add_child(gate)
	return gate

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
