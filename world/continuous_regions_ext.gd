extends RefCounted

## Builds the interconnected 2D Metroidvania regions:
## - Upper Canopy loop (y = -96..-48) above Outer Wilds & Hunter's Reach
## - Reliquary Works, Survey Vault, Warped Verge, Veraya Fold, Silent Gallery
## - Echo Reservoir (y = 560) & Deep Folded Depths (y = 944)
## - Moving maintenance lifts & bosses B02-B05

const TilePainter = preload("res://world/tile_painter.gd")
const Boss = preload("res://actors/enemies/campaign_boss.gd")
const Enemy = preload("res://actors/enemies/campaign_enemy.gd")

const EXTRA_LANDMARKS := {
	"CAN-BRIDGE":   {"pos": Vector2(3100, -98),  "name": "High Canopy Bridge", "region": "Rootspan"},
	"SUR-VAULT":    {"pos": Vector2(11400, 282), "name": "Survey Vault",       "region": "Survey Vault"},
	"WAR-VERGE":    {"pos": Vector2(12200, 250), "name": "Warped Verge",       "region": "Warped Verge"},
	"VER-FOLD":     {"pos": Vector2(13000, 250), "name": "Veraya Fold",        "region": "Veraya Fold"},
	"SIL-GALLERY":  {"pos": Vector2(13800, 282), "name": "Silent Gallery",     "region": "Silent Gallery"},
	"RES-BASIN":    {"pos": Vector2(14600, 542), "name": "Echo Reservoir",     "region": "Echo Reservoir"},
	"REW-SANCTUM":  {"pos": Vector2(15400, 282), "name": "Rewind Sanctuary",   "region": "Rewind Sanctuary"},
	"FOL-DEPTHS":   {"pos": Vector2(16000, 926), "name": "Folded Depths",      "region": "Folded Depths"},
	"FIN-APPROACH": {"pos": Vector2(17000, 282), "name": "Final Approach",     "region": "Final Approach"},
}

static func build_extended_terrain(solid_tiles: TileMapLayer, oneway_tiles: TileMapLayer, pogo_crystals: Array[Dictionary]) -> void:
	# Upper Canopy Loop above Outer Wilds -> Skyhunt Tower (y = -80, x = 2360..4000)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(3840, 32), 144, 0)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(3984, -32), 160, 0)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(2960, -80, 880, 32), 0)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(2448, -48), 448, 0)
	pogo_crystals.append({"pos": Vector2(2900, -78), "flash": 0.0})

	# Reliquary Works -> Survey Vault -> Warped Verge -> Veraya Fold (11200..13600)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(11200, 304, 800, 896), 2, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(12000, 272, 1440, 928), 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(12480, 208), 160, 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(12920, 192), 160, 2, true)

	# Silent Gallery (13440..14240, enemy-free memory theatre)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(13440, 304, 800, 896), 1, true)

	# Echo Reservoir (14240..15040, sunken basin at y=560)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14256, 368), 96, 1, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14352, 464), 96, 1, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(14240, 560, 800, 640), 1, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14912, 464), 96, 1, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15008, 368), 96, 1, true)

	# Base pogo crystal for Rewind Sanctuary (Rootspan/Reliquary crystals now come from hydraulic_world_builder.gd)
	pogo_crystals.append({"pos": Vector2(15360, 244), "flash": 0.0})

	# Deep Folded Depths (15680..16640, deep cavern at y=944)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15696, 432), 112, 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15824, 560), 112, 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15696, 688), 112, 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15824, 816), 112, 2, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(15680, 944, 960, 320), 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16496, 816), 112, 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16368, 688), 112, 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16496, 560), 112, 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16368, 432), 112, 2, true)

	# Final Approach & Broken Gate Arena (16640..18400)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(16640, 304, 1760, 896), 2, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(18400, -480, 32, 1980), 2, true)

static func spawn_lifts(world: Node2D) -> Array[Dictionary]:
	# Sluice, Water Garden, and Reliquary lifts are spawned by hydraulic_world_builder.gd.
	# Retain the Folded Depths lift here.
	var specs := [
		[Vector2(15740, 312), Vector2(15740, 928), 6.0, Color("73e4d2")], # Folded Depths Lift
	]
	var out: Array[Dictionary] = []
	for s: Array in specs:
		var body := AnimatableBody2D.new()
		body.sync_to_physics = true
		body.collision_layer = 1
		body.position = s[0]
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(64, 14)
		col.shape = rect
		body.add_child(col)
		var poly := Polygon2D.new()
		poly.polygon = PackedVector2Array([Vector2(-32, -7), Vector2(32, -7), Vector2(32, 7), Vector2(-32, 7)])
		poly.color = s[3]
		body.add_child(poly)
		world.add_child(body)
		out.append({"body": body, "a": s[0], "b": s[1], "period": float(s[2]), "t": 0.0})
	return out

static func spawn_extended_bosses(world: Node2D, player: CharacterBody2D, flags: Dictionary, actors: Array[CharacterBody2D], hazard_cb: Callable, defeat_cb: Callable) -> void:
	# B02 Mossbound Titan (optional Moss Hollow habitat), B03 Wayfinder Colossus,
	# B04 Reliquary Keeper, B05 Rift Devourer
	var boss_specs := [
		["B02", Vector2(9900, 400),  420.0, Rect2(9520, 280, 720, 170)],
		["B03", Vector2(12400, 230), 340.0, Rect2(12000, 60, 800, 280)],
		["B04", Vector2(15280, 260), 360.0, Rect2(15040, 80, 640, 280)],
		["B05", Vector2(16120, 900), 380.0, Rect2(15680, 740, 960, 260)],
	]
	for spec: Array in boss_specs:
		var bid: String = spec[0]
		if flags.get(bid + "_DEFEATED", false):
			continue
		var b := Boss.new()
		b.boss_id = bid
		b.token = bid
		b.hp = float(spec[2])
		b.max_health = float(spec[2])
		b.position = spec[1]
		b.target = player
		b.arena_bounds = spec[3]
		b.process_mode = Node.PROCESS_MODE_PAUSABLE
		b.marked_attack.connect(hazard_cb)
		b.defeated.connect(defeat_cb)
		world.add_child(b)
		actors.append(b)

static func spawn_extended_enemies(world: Node2D, player: CharacterBody2D, flags: Dictionary, actors: Array[CharacterBody2D], defeat_cb: Callable) -> void:
	# Restore full enemy roster E02, E04, E06, E07, E08 plus all 4 canonical variants V01-V04
	# (Silent Gallery x=13440..14240 remains enemy-free per canon)
	# Columns: [token, archetype, pos, variant_id, hp, damage]
	var specs := [
		["SLU-GRD-01", "E02", Vector2(7160, 540),  "",    55.0,  14.0],
		["REL-TUR-01", "E04", Vector2(10920, 80),  "",    45.0,  14.0],
		["REL-GRD-02", "E02", Vector2(10760, 282), "",    55.0,  14.0],
		["SUR-GRD-01", "E06", Vector2(11520, 282), "",    60.0,  16.0],
		["VER-SEN-01", "E05", Vector2(13080, 250), "",    55.0,  16.0],
		["RES-LEE-01", "E07", Vector2(14560, 540), "",    40.0,  10.0],
		["FOL-STK-01", "E08", Vector2(15920, 926), "",    75.0,  18.0],
		["FIN-GRD-01", "E06", Vector2(17080, 282), "",    65.0,  16.0],
		# Canonical enemy variants V01..V04 (campaign.json)
		["REL-V01-01", "E02", Vector2(11020, 282), "V01", 110.0, 20.0],
		["HUN-V02-01", "E01", Vector2(3900, 224),  "V02", 65.0,  15.0],
		["VER-V03-01", "E04", Vector2(12600, 250), "V03", 75.0,  16.0],
		["FOL-V04-01", "E08", Vector2(16320, 926), "V04", 125.0, 22.0],
	]
	for s: Array in specs:
		if flags.get("DEAD_" + s[0], false):
			continue
		var e := Enemy.new()
		e.token = s[0]
		e.archetype = s[1]
		e.position = s[2]
		e.variant_id = s[3]
		e.hp = float(s[4])
		e.attack_damage = float(s[5])
		e.double_lunge = (e.variant_id == "V02")
		e.target = player
		e.process_mode = Node.PROCESS_MODE_PAUSABLE
		e.defeated.connect(defeat_cb)
		world.add_child(e)
		actors.append(e)
