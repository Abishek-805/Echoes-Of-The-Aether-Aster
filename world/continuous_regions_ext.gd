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
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(3872, -56), 112, 0)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(2960, -80, 880, 32), 0)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(2448, -48), 448, 0)
	pogo_crystals.append({"pos": Vector2(2900, -78), "flash": 0.0})
	# Batch 3 (11200..15040) and Batch 4 (15040..18400) authored terrain live in:
	# world/authored/ancient_civilization_builder.gd and world/authored/finale_world_builder.gd

static func spawn_lifts(_world: Node2D) -> Array[Dictionary]:
	# Moving lifts live in hydraulic_world_builder.gd and finale_world_builder.gd.
	return []

static func spawn_extended_bosses(world: Node2D, player: CharacterBody2D, flags: Dictionary, actors: Array[CharacterBody2D], hazard_cb: Callable, defeat_cb: Callable) -> void:
	# B02 Mossbound Titan (optional Moss Hollow habitat), B03 Wayfinder Colossus,
	# B04 Reliquary Keeper, B05 Rift Devourer
	var boss_specs := [
		["B02", Vector2(9900, 400),  420.0, Rect2(9520, 280, 720, 170)],
		["B03", Vector2(14860, 520), 360.0, Rect2(14744, 360, 272, 220)],
		["B04", Vector2(15280, 260), 360.0, Rect2(15175, 80, 240, 230)],
		["B05", Vector2(16460, 900), 380.0, Rect2(16300, 760, 320, 200)],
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

static func spawn_extended_enemies(world: Node2D, player: CharacterBody2D, flags: Dictionary, actors: Array[CharacterBody2D], defeat_cb: Callable, hazard_cb: Callable = Callable()) -> void:
	# Restore full enemy roster E02, E04, E06, E07, E08 plus all 4 canonical variants V01-V04
	# (Silent Gallery x=13440..14240 remains enemy-free per canon)
	# Columns: [token, archetype, pos, variant_id, hp, damage]
	var specs := [
		["SLU-GRD-01", "E02", Vector2(7160, 540),  "",    55.0,  14.0],
		["REL-TUR-01", "E04", Vector2(10920, 80),  "",    55.0,  14.0],
		["REL-GRD-02", "E02", Vector2(10760, 282), "",    55.0,  14.0],
		["SUR-GRD-01", "E06", Vector2(11520, 282), "",    85.0,  18.0],
		["SUR-TUR-01", "E04", Vector2(11600, 282), "",    55.0,  14.0],
		["WAR-SKI-01", "E03", Vector2(12540, 254), "",    45.0,  14.0],
		["VER-SEN-01", "E05", Vector2(13060, 254), "",    55.0,  16.0],
		["RES-LEE-02", "E07", Vector2(14300, 352), "",    40.0,  10.0],
		["RES-SEN-01", "E05", Vector2(14360, 352), "",    55.0,  16.0],
		["RES-LEE-01", "E07", Vector2(14660, 542), "",    40.0,  10.0],
		["REW-GRD-01", "E06", Vector2(15110, 282), "",    90.0,  18.0],
		["FOL-STK-01", "E08", Vector2(16080, 926), "",    75.0,  18.0],
		["FIN-GRD-01", "E06", Vector2(16760, 282), "",    95.0,  18.0],
		# Canonical enemy variants V01..V04 (campaign.json)
		["REL-V01-01", "E02", Vector2(11020, 282), "V01", 110.0, 20.0],
		["HUN-V02-01", "E01", Vector2(3900, 224),  "V02", 65.0,  15.0],
		["VER-V03-01", "E04", Vector2(13120, 412), "V03", 75.0,  16.0],
		["FOL-V04-01", "E08", Vector2(16380, 926), "V04", 125.0, 22.0],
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
		if hazard_cb.is_valid():
			e.marked_attack.connect(hazard_cb)
		world.add_child(e)
		actors.append(e)
