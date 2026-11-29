extends RefCounted

## Builds the remaining continuous Metroidvania regions (Reliquary Works through
## Warp-Broken Gate) and spawns bosses B02-B05 so all 16 canon regions & 6 bosses
## exist as physically traversable continuous terrain.

const TilePainter = preload("res://world/tile_painter.gd")
const Boss = preload("res://actors/enemies/campaign_boss.gd")
const Enemy = preload("res://actors/enemies/campaign_enemy.gd")

const EXTRA_LANDMARKS := {
	"SUR-VAULT":    {"pos": Vector2(11400, 282), "name": "Survey Vault",      "region": "Survey Vault"},
	"WAR-VERGE":    {"pos": Vector2(12200, 250), "name": "Warped Verge",      "region": "Warped Verge"},
	"VER-FOLD":     {"pos": Vector2(13000, 250), "name": "Veraya Fold",       "region": "Veraya Fold"},
	"SIL-GALLERY":  {"pos": Vector2(13800, 282), "name": "Silent Gallery",    "region": "Silent Gallery"},
	"RES-BASIN":    {"pos": Vector2(14600, 542), "name": "Echo Reservoir",    "region": "Echo Reservoir"},
	"REW-SANCTUM":  {"pos": Vector2(15400, 282), "name": "Rewind Sanctuary",  "region": "Rewind Sanctuary"},
	"FOL-DEPTHS":   {"pos": Vector2(16200, 542), "name": "Folded Depths",     "region": "Folded Depths"},
	"FIN-APPROACH": {"pos": Vector2(17000, 282), "name": "Final Approach",    "region": "Final Approach"},
}

static func build_extended_terrain(solid_tiles: TileMapLayer, oneway_tiles: TileMapLayer, pogo_crystals: Array[Dictionary]) -> void:
	# Reliquary Works -> Survey Vault -> Warped Verge -> Veraya Fold (11200..13600)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(11200, 304, 800, 512), 2, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(12000, 272, 1440, 544), 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(12480, 208), 160, 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(12920, 192), 160, 2, true)

	# Silent Gallery (13440..14240, enemy-free memory theatre)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(13440, 304, 800, 512), 1, true)

	# Echo Reservoir (14240..15040, sunken basin at y=560)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14256, 368), 96, 1, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14352, 464), 96, 1, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(14240, 560, 800, 256), 1, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(14912, 464), 96, 1, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15008, 368), 96, 1, true)

	# Rewind Sanctuary (15040..15840)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(15040, 304, 800, 512), 2, true)
	pogo_crystals.append({"pos": Vector2(15360, 244), "flash": 0.0})

	# Folded Depths (15840..16640, subterranean at y=560)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(15856, 400), 96, 2, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(15840, 560, 800, 256), 2, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(16512, 432), 96, 2, true)

	# Final Approach & Broken Gate Arena (16640..18400)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(16640, 304, 1760, 512), 2, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(18400, -160, 32, 980), 2, true)

static func spawn_extended_bosses(world: Node2D, player: CharacterBody2D, flags: Dictionary, actors: Array[CharacterBody2D], hazard_cb: Callable, defeat_cb: Callable) -> void:
	var boss_specs := [
		["B02", Vector2(9360, 260), 300.0],   # Mossbound Titan (Rootspan)
		["B03", Vector2(12400, 230), 340.0],  # Wayfinder Colossus (Warped Verge)
		["B04", Vector2(14680, 520), 360.0],  # Reliquary Keeper (Echo Reservoir)
		["B05", Vector2(16240, 520), 380.0],  # Rift Devourer (Folded Depths)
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
		b.process_mode = Node.PROCESS_MODE_PAUSABLE
		b.marked_attack.connect(hazard_cb)
		b.defeated.connect(defeat_cb)
		world.add_child(b)
		actors.append(b)
