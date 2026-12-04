extends Node2D

## Continuous interconnected Metroidvania world for Echoes of the Aether: Aster.
## Uses Concept art TileMapLayers, Parallax2D biomes, directional blade/pogo combat,
## Sanctuary rest benches, physical Sluice/Rewind puzzles, and boss encounters.

const Player = preload("res://actors/player/player.gd")
const FollowCamera = preload("res://systems/follow_camera.gd")
const BiomeBackdrop = preload("res://world/biome_backdrop.gd")
const TilePainter = preload("res://world/tile_painter.gd")
const MetroidvaniaHUD = preload("res://ui/metroidvania_hud.gd")
const Enemy = preload("res://actors/enemies/campaign_enemy.gd")
const Boss = preload("res://actors/enemies/campaign_boss.gd")
const Save = preload("res://systems/slice_save.gd")
const SaveValidator = preload("res://systems/continuous_save_validator.gd")
var story_router = preload("res://systems/continuous_story_router.gd").new()
const WorldMap = preload("res://ui/explored_terrain_map.gd")
const RegionsExt = preload("res://world/continuous_regions_ext.gd")
const AncientBuilder = preload("res://world/authored/ancient_civilization_builder.gd")
const FinaleBuilder = preload("res://world/authored/finale_world_builder.gd")
const Batch34 = preload("res://world/authored/batch34_mechanisms.gd")

const SAVE_PATH := "user://aster_continuous_v2.json"
var save_path: String = SAVE_PATH
var beacon_transmit_seconds: float = 5.0
const END_DEVICES := [
	{"at":Vector2(18096,282),"flag":"FAILED_ANCHOR_INSPECTED","requires":"GATE_DIAGNOSED","label":"Inspect failed transit anchor"},
	{"at":Vector2(18144,282),"flag":"TRANSIT_ISOLATED","requires":"FAILED_ANCHOR_INSPECTED","label":"Isolate damaged transit load"},
	{"at":Vector2(18192,282),"flag":"BEACON_RESERVE_ROUTED","requires":"TRANSIT_ISOLATED","label":"Route reserve power to beacon"},
	{"at":Vector2(18240,282),"flag":"BEACON_ACTIVATED","requires":"BEACON_RESERVE_ROUTED","label":"Activate distress transmitter"}]
const WORLD_TILESET := preload("res://art/tiles/world_tileset.tres")
const ONEWAY_TILESET := preload("res://art/tiles/oneway_tileset.tres")
const DECOR_TILESET := preload("res://art/tiles/decor_tileset.tres")

const LANDMARKS := {
	"TOW-MEM":      {"pos": Vector2(120, 282),   "name": "Release Square",         "region": "Guild Town"},
	"TOW-ORP":      {"pos": Vector2(800, 46),    "name": "Guild Orphanage",        "region": "Guild Town"},
	"TOW-GUILD":    {"pos": Vector2(440, 282),   "name": "Guild Hall",             "region": "Guild Town"},
	"TOW-YARD":     {"pos": Vector2(780, 282),   "name": "Artificer Terrace",      "region": "Guild Town"},
	"TOW-EXIT":     {"pos": Vector2(1420, 282),  "name": "Town East Gate",         "region": "Guild Town"},
	"OUT-TRAIL":    {"pos": Vector2(1260, 282),  "name": "Trailhead Shelter",      "region": "Outer Wilds"},
	"OUT-BROOK":    {"pos": Vector2(1900, 382),  "name": "Brook Crossing",         "region": "Outer Wilds"},
	"OUT-BELL":     {"pos": Vector2(2420, 282),  "name": "Bell Overlook",          "region": "Outer Wilds"},
	"OUT-CACHE":    {"pos": Vector2(2590, 158),  "name": "Outer Wilds Cache",      "region": "Outer Wilds"},
	"OUT-AQUA":     {"pos": Vector2(2920, 282),  "name": "Broken Aqueduct",        "region": "Outer Wilds"},
	"HUN-FRACT":    {"pos": Vector2(3220, 282),  "name": "Warp Fracture",          "region": "Hunter's Reach"},
	"HUN-TRAIL":    {"pos": Vector2(3380, 282),  "name": "Hunter Trail",           "region": "Hunter's Reach"},
	"HUN-BLIND":    {"pos": Vector2(3760, 110),  "name": "Hunter Blind",           "region": "Hunter's Reach"},
	"HUN-SPLIT":    {"pos": Vector2(4160, 224),  "name": "Split Walk",             "region": "Hunter's Reach"},
	"HUN-TOWER":    {"pos": Vector2(4060, -98),  "name": "Skyhunt Tower",          "region": "Hunter's Reach"},
	"HUN-DESC":     {"pos": Vector2(4520, 282),  "name": "Camp Descent Slope",     "region": "Hunter's Reach"},
	"CAM-TENT":     {"pos": Vector2(4760, 282),  "name": "Expedition Tent",        "region": "Survey Camp"},
	"CAM-SHELTER":  {"pos": Vector2(4820, 282),  "name": "Camp Shelter",           "region": "Survey Camp"},
	"CAM-CROSS":    {"pos": Vector2(5040, 282),  "name": "Survey Sightline",       "region": "Survey Camp"},
	"CAM-PACK":     {"pos": Vector2(5380, 282),  "name": "Lost Pack Ledge",        "region": "Survey Camp"},
	"CAM-SURVEY":   {"pos": Vector2(5540, 282),  "name": "Survey Overlook",        "region": "Survey Camp"},
	"CAM-RIDGE":    {"pos": Vector2(5580, 282),  "name": "Camp Descent Ridge",     "region": "Survey Camp"},
	"SLU-ENTRY":    {"pos": Vector2(5760, 352),  "name": "Conduit Entry",          "region": "Echo Sluice"},
	"SLU-SPILL":    {"pos": Vector2(5740, 192),  "name": "High Spillway",          "region": "Echo Sluice"},
	"SLU-ROOT":     {"pos": Vector2(5980, 414),  "name": "Root Arch Valve",        "region": "Echo Sluice"},
	"SLU-BELL":     {"pos": Vector2(6480, 414),  "name": "Bell Feeder Valve",      "region": "Echo Sluice"},
	"SLU-SPLIT":    {"pos": Vector2(6220, 542),  "name": "Split Stone Regulator",  "region": "Echo Sluice"},
	"SLU-GALLERY":  {"pos": Vector2(6120, 542),  "name": "Conductor Gallery",      "region": "Echo Sluice"},
	"SLU-BRIDGE":   {"pos": Vector2(6740, 542),  "name": "Main Sluice Bridge",     "region": "Echo Sluice"},
	"SLU-REST":     {"pos": Vector2(7340, 542),  "name": "Warden Rest",            "region": "Echo Sluice"},
	"SLU-WARD":     {"pos": Vector2(7680, 542),  "name": "Warden Approach",        "region": "Echo Sluice"},
	"SLU-COURT":    {"pos": Vector2(7760, 542),  "name": "Warden Court",           "region": "Echo Sluice"},
	"SLU-OUTLET":   {"pos": Vector2(8080, 542),  "name": "Garden Outlet",          "region": "Echo Sluice"},
	"ROT-BRIDGE":   {"pos": Vector2(8260, 542),  "name": "Root Bridge",            "region": "Rootspan"},
	"ROT-CANOPY":   {"pos": Vector2(9050, 192),  "name": "Great Root Canopy",      "region": "Rootspan"},
	"ROT-FORK":     {"pos": Vector2(8940, 128),  "name": "Crown Fork",             "region": "Rootspan"},
	"ROT-GARDEN":   {"pos": Vector2(8860, 542),  "name": "Forgotten Water Garden", "region": "Rootspan"},
	"ROT-HOLLOW":   {"pos": Vector2(9860, 412),  "name": "Moss Hollow",            "region": "Rootspan"},
	"ROT-TUNNEL":   {"pos": Vector2(7400, 734),  "name": "Underroot Culvert",      "region": "Rootspan"},
	"ROT-EAST":     {"pos": Vector2(10380, 282), "name": "Foundry Footbridge",     "region": "Rootspan"},
	"REL-WORK":     {"pos": Vector2(10640, 282), "name": "Relic Workshop",         "region": "Reliquary Works"},
	"REL-RELAY":    {"pos": Vector2(10745, 176), "name": "Service Relay",          "region": "Reliquary Works"},
	"REL-GOLEM":    {"pos": Vector2(10960, 282), "name": "Golem Foundry Walk",     "region": "Reliquary Works"},
	"REL-LOFT":     {"pos": Vector2(10780, 80),  "name": "Storage Loft",           "region": "Reliquary Works"},
	"REL-DRAIN":    {"pos": Vector2(10880, 512), "name": "Archive Service Road",   "region": "Reliquary Works"},
	"GAT-APPROACH": {"pos": Vector2(17400, 282), "name": "Gate Approach",          "region": "Final Approach"},
	"GAT-CORE":     {"pos": Vector2(17900, 282), "name": "Broken Gate Core",       "region": "Warp-Broken Gate"},
}

const BENCHES := [
	"TOW-MEM", "TOW-YARD", "OUT-TRAIL", "OUT-AQUA", "HUN-TRAIL",
	"CAM-SHELTER", "SLU-REST", "ROT-CANOPY", "ROT-GARDEN", "REL-WORK",
	"SUR-VAULT", "SIL-GALLERY", "REW-SANCTUM", "GAT-APPROACH",
]
const V4_CHECKPOINTS := [
	"OUT-TRAIL", "CAM-SHELTER", "SLU-ENTRY", "ROT-BRIDGE", "REL-WORK",
	"SUR-STEPS", "WAR-LAND", "VER-ATRIUM", "RES-DECK", "REW-VEST",
	"FOL-LAND", "FIN-WALK", "FIN-REST", "GAT-REFUGE",
]
## Ordered P01 hydraulic circuit: Root Arch (west feeder) -> Bell Feeder (east feeder) -> Split Stone (center).
const SLUICE_PLINTHS := [Vector2(5980, 414), Vector2(6480, 414), Vector2(6220, 542)]

## Survey Camp P02 map reconstruction: plot Bell & Split Rock sightlines before committing board (CAM-SURVEY).
const CAM_SIGHTINGS := [
	{"id": "SIGHT_BELL", "pos": Vector2(5040, 282), "label": "Plot Bell Sightline (west overlook)"},
	{"id": "SIGHT_ROCK", "pos": Vector2(5380, 282), "label": "Plot Split Rock Sightline (P02)"},
]
const CAM_BOARD_POS := Vector2(5540, 282)
const M04_LOST_PACK_POS := Vector2(5440, 282)

## Reliquary Works P03 power routing: Source -> Service Relay -> Receiver (leave Dead Archive Spur isolated).
const WORKS_RELAY_NODES := [Vector2(10690, 176), Vector2(10745, 176), Vector2(10800, 176)]
const WORKS_ARCHIVE_SPUR := Vector2(10835, 176)

## Physical Batch 2 minor challenge / shortcut valves
const M05_SPILLWAY_POS := Vector2(5740, 192)
const M06_GARDEN_VALVE_POS := Vector2(9120, 542)
const M07_HOLLOW_MARKER_POS := Vector2(9600, 412)
const M08_LOFT_RELAY_POS := Vector2(10780, 80)

## Survey Vault P04 Archive Plates (Receiver -> Archive -> Anchor) before SURVEY_VAULT at x=11400.
## Spaced >=50px from Fold Latch (11220) and SUR-VAULT Bench (11400).
## Must be activated in order; activating out of order resets local progress cleanly.
const SURVEY_VAULT_PLATES := [Vector2(11270, 282), Vector2(11310, 282), Vector2(11350, 282)]

var solid_tiles: TileMapLayer
var oneway_tiles: TileMapLayer
var decor_tiles: TileMapLayer
var backdrop: BiomeBackdrop
var tint: CanvasModulate
var player: CharacterBody2D
var camera: FollowCamera
var hud: MetroidvaniaHUD

var flags: Dictionary = {}
var rewind_trials: Dictionary = {}
var discovered: Dictionary = {}
var checkpoint: String = "TOW-MEM"
var current_region: String = ""
var day_seconds: float = 420.0
var persistence_enabled: bool = true

var actors: Array[CharacterBody2D] = []
var pogo_crystals: Array[Dictionary] = []
var pickups: Array[Dictionary] = []
var crates: Array[Dictionary] = []
var lifts: Array[Dictionary] = []
var explored_cells: Dictionary = {}
var wildlife_birds: Array[Dictionary] = []
var release_beams: Array[Dictionary] = []
var pending_echoes: Dictionary = {}
var hazards: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var v4_atlas: Dictionary = {}

var _vault_plate_step: int = 0
var _works_step: int = 0
var _p10_step: int = 0
var _m02_step: int = 0
var _m03_step: int = 0
var _b3: Dictionary = {}
var _b4: Dictionary = {}
var _warp_fracture_wall: StaticBody2D
var _camp_ridge_gate: StaticBody2D
var _spillway_gate: StaticBody2D
var _underroot_gate: StaticBody2D
var _works_door: StaticBody2D
var _loft_rail_gate: StaticBody2D
var _brook_bridge: StaticBody2D
var _maintenance_gate: StaticBody2D
var _sluice_bridge: StaticBody2D
var _warden_gate: StaticBody2D
var _rootspan_crown_seal: StaticBody2D
var _hyd: Dictionary = {}
var _grass_sprites: Array[Sprite2D] = []
var _env_clock: float = 0.0
var _sluice_conductors: Array[bool] = [false, false, false]
var _pause_panel: PanelContainer
var _modal_panel: PanelContainer
var _modal_label: Label
var _modal_close_btn: Button
var _diag_btn: Button
var _map_view: Control
var story_sequence: CanvasLayer
var stories_enabled: bool = true
var diagnostics = preload("res://systems/playtest_diagnostics.gd").new()
var _gate_records: Array[Dictionary] = []
var _map_terrain_cache: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.set_default_clear_color(Color("162634"))

	backdrop = BiomeBackdrop.new()
	add_child(backdrop)

	tint = CanvasModulate.new()
	add_child(tint)

	solid_tiles = TileMapLayer.new()
	solid_tiles.tile_set = WORLD_TILESET
	solid_tiles.z_index = 0
	add_child(solid_tiles)

	oneway_tiles = TileMapLayer.new()
	oneway_tiles.tile_set = ONEWAY_TILESET
	oneway_tiles.z_index = 1
	add_child(oneway_tiles)

	decor_tiles = TileMapLayer.new()
	decor_tiles.tile_set = DECOR_TILESET
	decor_tiles.z_index = -2
	add_child(decor_tiles)

	if persistence_enabled and not PlatformInput.new_run_requested:
		var pre := Save.read_state(save_path, _valid_save)
		if not pre.is_empty():
			flags = pre.get("flags", {})
	_build_world_geometry()
	_build_props_and_crystals()

	player = Player.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.set_meta("rewind_domain_id", "eldara-veraya-continuous")
	player.set_meta("rewind_safe_bounds", Rect2(16.0, -480.0, 18368.0, 2000.0))
	player.set_meta("fall_limit_y", 1520.0)
	add_child(player)

	camera = FollowCamera.new()
	camera.target = player
	camera.limit_left = 0
	camera.limit_right = 18400
	camera.limit_top = -480
	camera.limit_bottom = 1480
	player.add_child(camera)
	camera.make_current()

	if persistence_enabled and not PlatformInput.new_run_requested:
		_load_progress()
	else:
		_sync_player_upgrades()
	PlatformInput.new_run_requested = false

	player.position = _landmark_pos(checkpoint)
	player.spawn = player.position
	player.rewind_unlocked = flags.get("REWIND_ACQUIRED", false)

	player.shot.connect(_on_player_shot)
	player.blade_directed.connect(_on_player_blade)
	player.died.connect(_on_player_died)
	player.landed.connect(func(spd: float) -> void:
		_burst(player.position + Vector2(0, 16), Color("94a8b0"), 4)
		if spd > 280.0:
			camera.add_trauma(0.15))
	player.jumped.connect(func(is_dbl: bool) -> void:
		_burst(player.position + Vector2(0, 14), Color("aef9eb") if is_dbl else Color("94a8b0"), 5))

	_apply_world_gates()
	_spawn_world_pickups()
	_spawn_world_enemies()
	_build_ui()
	for idx in range(END_DEVICES.size()):
		var device: Dictionary = END_DEVICES[idx]
		var label := Label.new()
		label.text = "[%d]" % (idx + 1)
		label.position = device.at + Vector2(-8, -42)
		label.add_theme_font_size_override("font_size", 10)
		label.modulate = Color("a8dce6")
		add_child(label)
	if checkpoint == "TOW-MEM":
		play_story("CIN01_TOWN")

func _build_world_geometry() -> void:
	# Left world boundary (right boundary is at X=18400 in continuous_regions_ext.gd)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(-32, -480, 32, 1980), 0)

	var opening: Dictionary = preload("res://world/authored/opening_builder.gd").build(self)
	_maintenance_gate = opening.maintenance_gate
	_brook_bridge = opening.brook_bridge

	preload("res://world/authored/skyhunt_r2.gd").build(self)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(4640,304,1024,512),0)
	# Survey Camp ruin terrace foundations (break up long flat dirt span)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(4760, 256), 128, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(5160, 256), 96, 0, true)
	# PATH-020 High Canopy Overlook spanning Hunter's Split (4160) -> Rootspan Crown Fork (8940)
	for cx in range(4240, 8880, 256):
		TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(float(cx), -32), 256, 0, false)
		if (cx / 256) % 3 == 0:
			TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(float(cx) + 48.0, -72), 112, 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8864, 32), 144, 0, false)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8864, 88), 144, 0, false)
	# Warden Seal below ROT-FORK (prevents bypass to lower Rootspan until B01 Warden defeated)
	_rootspan_crown_seal = _make_gate(Rect2(8840, 176, 280, 18), Color("67d18c"))
	# Warp surface fracture cliff at x=3184 (closed after ECHO_WARP prevents town return)
	_warp_fracture_wall = _make_gate(Rect2(3184, -480, 32, 784), Color("362848"))

	# 4-6. Batch 2 Interconnected Hydraulic World (Echo Sluice, Rootspan, Reliquary Works, 5600..11200)
	_hyd = preload("res://world/authored/hydraulic_world_builder.gd").build(self, solid_tiles, oneway_tiles, decor_tiles, pogo_crystals)
	_camp_ridge_gate = _hyd.camp_ridge_gate
	_spillway_gate = _hyd.spillway_gate
	_sluice_bridge = _hyd.sluice_bridge
	_warden_gate = _hyd.warden_gate
	_underroot_gate = _hyd.underroot_gate
	_works_door = _hyd.works_door
	_loft_rail_gate = _hyd.loft_rail_gate

	# 7. Batch 3 Ancient Civilization & Batch 4 Finale Regions (11200..18400)
	RegionsExt.build_extended_terrain(solid_tiles, oneway_tiles, pogo_crystals)
	_b3 = AncientBuilder.build(self, solid_tiles, oneway_tiles, decor_tiles)
	_b4 = FinaleBuilder.build(self, solid_tiles, oneway_tiles, pogo_crystals)
	lifts = RegionsExt.spawn_lifts(self)
	lifts.append_array(_hyd.extra_lifts)
	lifts.append_array(_b3.get("extra_lifts", []))
	lifts.append_array(_b4.extra_lifts)

func _make_gate(rect: Rect2, color: Color) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	body.collision_layer = 1
	var col := CollisionShape2D.new()
	var shp := RectangleShape2D.new()
	shp.size = rect.size
	col.shape = shp
	body.add_child(col)
	var poly := Polygon2D.new()
	var hs := rect.size * 0.5
	poly.polygon = PackedVector2Array([-hs, Vector2(hs.x, -hs.y), hs, Vector2(-hs.x, hs.y)])
	poly.color = color
	body.add_child(poly)
	add_child(body)
	_gate_records.append({"body": body, "rect": rect})
	return body

func _build_props_and_crystals() -> void:
	var prop_base := "res://art/packs/platformer/"
	var prop_specs := [
		["Large Pine Tree.png", 3320.0, 216.0],
		["Small Tent.png", 3420.0, 272.0],
		["Angel Statue.png", 4080.0, 64.0],
		["Tree3.png", 4460.0, 200.0],
		["Large Tent.png", 4820.0, 240.0],
		["Small Tent.png", 5120.0, 272.0],
	]
	for spec: Array in prop_specs:
		var path: String = prop_base + str(spec[0])
		if ResourceLoader.exists(path):
			var spr := Sprite2D.new()
			spr.texture = load(path)
			spr.position = Vector2(float(spec[1]), float(spec[2]))
			spr.z_index = -3
			add_child(spr)

	# Animated Campfire at Survey Camp shelter + foreground grass across Hunter's Reach & Survey Camp
	var fire_path := prop_base + "Animated Sprites/Campfire sheet.png"
	if ResourceLoader.exists(fire_path):
		var ftex: Texture2D = load(fire_path)
		var fspr := AnimatedSprite2D.new()
		var fsf := SpriteFrames.new()
		fsf.add_animation("burn")
		fsf.set_animation_speed("burn", 8.0)
		for fidx in range(4):
			var fat := AtlasTexture.new()
			fat.atlas = ftex
			fat.region = Rect2(fidx * 32, 0, 32, 32)
			fsf.add_frame("burn", fat)
		fspr.sprite_frames = fsf
		fspr.position = Vector2(4870.0, 288.0)
		fspr.z_index = -2
		fspr.play("burn")
		add_child(fspr)
	var decor_path := prop_base + "Decor.png"
	if ResourceLoader.exists(decor_path):
		var dtex: Texture2D = load(decor_path)
		for dx_pos: Vector2 in [Vector2(4785, 288), Vector2(5165, 240)]:
			var ds := Sprite2D.new()
			ds.texture = dtex
			ds.region_enabled = true
			ds.region_rect = Rect2(0, 0, 48, 48)
			ds.position = dx_pos
			ds.z_index = -2
			add_child(ds)
	var grass_path := prop_base + "Tall Grass.png"
	if ResourceLoader.exists(grass_path):
		var gtex: Texture2D = load(grass_path)
		for gspec: Array in [
			[3260.0, 288.0], [3580.0, 256.0], [3900.0, 224.0],
			[4200.0, 256.0], [4700.0, 288.0], [5020.0, 288.0], [5400.0, 288.0],
		]:
			var gs := Sprite2D.new()
			gs.texture = gtex
			gs.region_enabled = true
			gs.region_rect = Rect2(0, 0, 48, 32)
			gs.position = Vector2(float(gspec[0]), float(gspec[1]))
			gs.z_index = 2
			add_child(gs)
			_grass_sprites.append(gs)

	# Ambient wildlife birds (2-frame flapping flutter when scared, gently return when player leaves)
	var btex1: Texture2D = load(prop_base + "birds1.png") if ResourceLoader.exists(prop_base + "birds1.png") else null
	var btex2: Texture2D = load(prop_base + "birds2.png") if ResourceLoader.exists(prop_base + "birds2.png") else null
	for bx: float in [290.0, 560.0, 1340.0, 2180.0, 3280.0, 4940.0, 8560.0]:
		var bspr := Sprite2D.new()
		if btex1 != null:
			bspr.texture = btex1
		bspr.position = Vector2(bx, 294.0)
		bspr.z_index = 2
		add_child(bspr)
		wildlife_birds.append({"node": bspr, "home": Vector2(bx, 294.0), "scared": false, "vel": Vector2.ZERO, "t1": btex1, "t2": btex2})

	# Destructible Aether Capacitor Crates (unique persistent IDs, no repeat farming)
	var crate_xs := [860.0, 1620.0, 2760.0, 3460.0, 6240.0, 8820.0]
	for idx_c in range(crate_xs.size()):
		var cx: float = crate_xs[idx_c]
		var cid := "CRATE_%02d" % (idx_c + 1)
		if flags.get(cid, false):
			continue
		var cy := 546.0 if cx > 6000.0 and cx < 8000.0 else 290.0
		crates.append({"id": cid, "pos": Vector2(cx, cy), "hp": 2})

	# Pogo crystals over Brook Crossing & Sluice Chasm (Rootspan/Reliquary added in hydraulic_world_builder.gd)
	for cp: Vector2 in [
		Vector2(1860, 278), Vector2(1980, 278),
		Vector2(6660, 534), Vector2(6800, 534),
	]:
		pogo_crystals.append({"pos": cp, "flash": 0.0})

func _spawn_world_pickups() -> void:
	pickups.clear()
	_add_pickup("AR01",  Vector2(760, 48),   "lore", "Archive Record AR01: Founding Release")
	_add_pickup("DAWN01",Vector2(1040, 416), "lore", "Dawn Record DAWN01: Initial Roster")
	_add_pickup("MEM01", Vector2(1940, 384), "lore", "Memory Imprint MEM01: Before the Fold")
	_add_pickup("SHD01", Vector2(2432, 174), "shard", "Health Shard (+20 Max HP)")
	_add_pickup("AR02",  Vector2(2860, 282), "lore", "Archive Record AR02: Outer Aqueduct Span")
	_add_pickup("SHD02", Vector2(3100, -104), "shard", "Health Shard (+20 Max HP)")
	_add_pickup("DAWN03",Vector2(4760, 282), "lore", "Dawn Record DAWN03: Riven's Dispatch")
	_add_pickup("AR03",  Vector2(4960, 282), "lore", "Archive Record AR03: Sluice Survey Notes")
	_add_pickup("AR04",  Vector2(5820, 352), "lore", "Archive Record AR04: Water Circulation")
	_add_pickup("AR05",  Vector2(6140, 542), "lore", "Archive Record AR05: Conductor Order")
	_add_pickup("AR12",  Vector2(12940, 254), "lore", "Archive Record AR12: Verayan Diagnostics")
	_add_pickup("AR14",  Vector2(13580, 282), "lore", "Archive Record AR14: Hall of Names")
	_add_pickup("AR15",  Vector2(13840, 282), "lore", "Archive Record AR15: Residual Memory")
	_add_pickup("AR17",  Vector2(14320, 352), "lore", "Archive Record AR17: Safe Release Schematic")
	_add_pickup("AR20",  Vector2(15696, 446), "lore", "Archive Record AR20: Continuum Doctrine")
	_add_pickup("AR21",  Vector2(15750, 926), "lore", "Archive Record AR21: Nalora Fragment")
	_add_pickup("AR22",  Vector2(16700, 282), "lore", "Archive Record AR22: Anchor Network")
	_add_pickup("AR23",  Vector2(17350, 282), "lore", "Archive Record AR23: Isolation Directive")
	_add_pickup("AR24",  Vector2(17980, 282), "lore", "Archive Record AR24: Custodian Final Directive")
	_add_pickup("WPN01", Vector2(4060, -98), "weapon", "Scatter Repeater (2)")
	_add_pickup("REWIND_PEDESTAL", Vector2(15440, 282), "rewind", "Echo Rewind Pedestal")

func _add_pickup(id: String, pos: Vector2, kind: String, label: String) -> void:
	if kind in ["shard", "lore"] and flags.get("GOT_" + id, false):
		return
	if kind == "weapon" and flags.get("OWN_" + id, false):
		return
	if kind == "rewind" and flags.get("REWIND_ACQUIRED", false):
		return
	pickups.append({"id": id, "pos": pos, "kind": kind, "label": label})

func _spawn_world_enemies() -> void:
	var specs := [
		["OUT-FOR-01", "E01", Vector2(2520, 256)],
		["OUT-FOR-02", "E01", Vector2(2820, 282)],
		["HUN-SKI-01", "E03", Vector2(3680, 250)],
		["HUN-FOR-01", "E01", Vector2(4240, 250)],
		["ROT-SEN-01", "E05", Vector2(8760, 282)],
		["ROT-SKI-01", "E03", Vector2(9440, 282)],
	]
	for s: Array in specs:
		if flags.get("DEAD_" + s[0], false):
			continue
		var e := Enemy.new()
		e.token = s[0]
		e.archetype = s[1]
		e.position = s[2]
		e.target = player
		e.process_mode = Node.PROCESS_MODE_PAUSABLE
		e.defeated.connect(_on_enemy_defeated)
		e.marked_attack.connect(_spawn_hazard)
		add_child(e)
		actors.append(e)

	if not flags.get("B01_DEFEATED", false):
		var warden: CharacterBody2D = Boss.new()
		warden.set("boss_id", "B01")
		warden.set("token", "B01")
		warden.position = Vector2(7760, 512)
		warden.set("target", player)
		warden.set("arena_bounds", Rect2(7420, 320, 680, 280))
		warden.process_mode = Node.PROCESS_MODE_PAUSABLE
		warden.connect("shockwave", _spawn_shockwave)
		warden.connect("defeated", _on_boss_defeated)
		add_child(warden)
		actors.append(warden)

	RegionsExt.spawn_extended_enemies(self, player, flags, actors, _on_enemy_defeated, _spawn_hazard)
	RegionsExt.spawn_extended_bosses(self, player, flags, actors, _spawn_hazard, _on_boss_defeated)

	if not flags.get("B06_DEFEATED", false):
		var guardian: CharacterBody2D = Boss.new()
		guardian.set("boss_id", "B06")
		guardian.set("token", "B06")
		guardian.set("hp", 420.0)
		guardian.set("max_health", 420.0)
		guardian.position = Vector2(17940, 260)
		guardian.set("target", player)
		guardian.set("arena_bounds", Rect2(17560, 60, 820, 280))
		guardian.process_mode = Node.PROCESS_MODE_PAUSABLE
		guardian.connect("marked_attack", _spawn_hazard)
		guardian.connect("defeated", _on_boss_defeated)
		add_child(guardian)
		actors.append(guardian)

func _process(dt: float) -> void:
	if is_instance_valid(story_sequence) and story_sequence.busy:
		return
	if not get_tree().paused and story_router.try_play(self,true):
		return
	if Input.is_action_just_pressed("pause"):
		if _modal_panel.visible:
			_close_modal()
		elif _map_view.visible:
			_toggle_map()
		else:
			_toggle_pause()
	if Input.is_action_just_pressed("map") and not _pause_panel.visible and not _modal_panel.visible:
		_toggle_map()
	if not get_tree().paused:
		if Input.is_action_just_pressed("journal"):
			_open_journal()
		elif Input.is_action_just_pressed("inventory"):
			_open_inventory()
		elif Input.is_action_just_pressed("interact"):
			_interact()
		if Input.is_action_just_pressed("first"):
			_equip_weapon("RIF01")
		elif Input.is_action_just_pressed("second") and flags.get("OWN_WPN01", false):
			_equip_weapon("WPN01")
		elif Input.is_action_just_pressed("third") and flags.get("OWN_WPN02", false):
			_equip_weapon("WPN02")
		elif Input.is_action_just_pressed("fourth") and flags.get("OWN_WPN03", false):
			_equip_weapon("WPN03")

	if not get_tree().paused:
		if flags.get("BEACON_ACTIVATED",false) and not flags.get("SIGNAL_SENT",false):
			beacon_transmit_seconds = maxf(0.0,beacon_transmit_seconds-dt)
			hud.show_zone("Transmitting distress packet · %.1fs" % beacon_transmit_seconds)
			if beacon_transmit_seconds == 0.0:
				flags["SIGNAL_SENT"] = true
				_save_progress()
		day_seconds = fmod(day_seconds + dt * 4.0, 1440.0)
		var daylight := 0.55 + 0.45 * sin((day_seconds / 1440.0) * TAU - PI * 0.5)
		if player.position.y > 420.0:
			tint.color = Color(0.62, 0.76, 0.88)
		else:
			tint.color = Color(0.45, 0.52, 0.72).lerp(Color.WHITE, daylight)
		backdrop.update_for_position(player.position.x, player.position.y, dt)
		_update_discovery()
		var gf := get_node_or_null("/root/GameFeel")
		if gf != null:
			gf.call("update_region_audio", current_region, player.position.y)
		if player.rewind.playing and Engine.get_process_frames() % 2 == 0:
			_burst(player.position, Color("aef9eb"), 3)
		_update_wildlife(dt)
		_update_beams(dt)
		_update_projectiles(dt)
		_update_hazards(dt)
		_update_crystals(dt)
		_sync_hydraulic_visuals(dt)
		Batch34.update_tick(self)
		_update_prompt()
	hud.update_hud(player, dt)
	queue_redraw()

func _sync_hydraulic_visuals(dt: float) -> void:
	if _hyd.is_empty():
		return
	var wheel: Sprite2D = _hyd.get("wheel")
	if is_instance_valid(wheel) and flags.get("SLUICE_OPEN", false):
		wheel.rotation += dt * 0.9
	var gear_speed: float = 2.6 if flags.get("WORKS_POWER", false) else 0.35
	for g: Sprite2D in _hyd.get("gears", []):
		if is_instance_valid(g):
			g.rotation += dt * gear_speed
	var sluice_open: bool = bool(flags.get("SLUICE_OPEN", false))
	for n: Node2D in _hyd.get("sluice_wet", []):
		if is_instance_valid(n): n.visible = sluice_open
	for n: Node2D in _hyd.get("sluice_dry", []):
		if is_instance_valid(n): n.visible = not sluice_open
	var garden_open: bool = bool(flags.get("GARDEN_RESTORED", false))
	for n: Node2D in _hyd.get("garden_wet", []):
		if is_instance_valid(n): n.visible = garden_open
	for n: Node2D in _hyd.get("garden_dry", []):
		if is_instance_valid(n): n.visible = not garden_open
	var works_on: bool = bool(flags.get("WORKS_POWER", false))
	for n: Node2D in _hyd.get("conduits", []):
		if is_instance_valid(n): n.visible = works_on

func _physics_process(dt: float) -> void:
	if get_tree().paused:
		return
	for lf: Dictionary in lifts:
		lf["t"] += dt
		var phase := 0.5 - 0.5 * cos(lf["t"] * TAU / lf["period"])
		lf["body"].position = lf["a"].lerp(lf["b"], phase)
	Batch34.update_tick(self)

func _update_discovery() -> void:
	var cell_key := "%d,%d" % [int(floor(player.position.x / 160.0)), int(floor(player.position.y / 120.0))]
	explored_cells[cell_key] = true
	for lm_dict: Dictionary in [LANDMARKS, RegionsExt.EXTRA_LANDMARKS, AncientBuilder.BATCH3_LANDMARKS, FinaleBuilder.BATCH4_LANDMARKS]:
		for id: String in lm_dict:
			var lm: Dictionary = lm_dict[id]
			if player.position.distance_to(lm["pos"]) < 130.0:
				if not discovered.has(id):
					discovered[id] = true
				if lm["region"] != current_region:
					current_region = lm["region"]
					hud.show_zone(current_region)

func _landmark_pos(id: String) -> Vector2:
	for lm_dict: Dictionary in [LANDMARKS, RegionsExt.EXTRA_LANDMARKS, AncientBuilder.BATCH3_LANDMARKS, FinaleBuilder.BATCH4_LANDMARKS]:
		if lm_dict.has(id):
			return lm_dict[id]["pos"]
	return LANDMARKS["TOW-MEM"]["pos"]

func _update_prompt() -> void:
	var msg: String = story_router.prompt(player.global_position,flags) if stories_enabled else ""
	for id: String in BENCHES:
		if msg.is_empty() and player.position.distance_to(_landmark_pos(id)) < 44.0 and not _pickup_is_nearer():
			msg = "[E] Rest at Sanctuary Bench"
			break
	if msg.is_empty():
		for p: Dictionary in pickups:
			if player.position.distance_to(p["pos"]) < 36.0:
				if p["kind"] == "rewind" and not flags.get("B04_DEFEATED", false):
					msg = "Relic Sealed — Defeat Reliquary Keeper"
				else:
					msg = "[E] Collect " + str(p["label"])
				break
	if msg.is_empty() and player.position.distance_to(Vector2(1560, 282)) < 44.0 and not flags.get("BRIDGE_OPEN", false):
		msg = "[E] Open Brook Bridge & Maintenance Gate"
	if msg.is_empty() and not flags.get("SLUICE_OPEN", false):
		const SLUICE_NAMES := ["Root Arch Valve (1/3)", "Bell Feeder Valve (2/3)", "Split Stone Regulator (3/3)"]
		for idx in range(SLUICE_PLINTHS.size()):
			if not _sluice_conductors[idx] and player.position.distance_to(SLUICE_PLINTHS[idx]) < 38.0:
				msg = "[E] Open " + SLUICE_NAMES[idx]
				break
	if msg.is_empty() and not flags.get("MAP_ALIGNED", false):
		for s: Dictionary in CAM_SIGHTINGS:
			if not flags.get(s.id, false) and player.position.distance_to(s.pos) < 42.0:
				msg = "[E] " + str(s.label)
				break
		if msg.is_empty() and player.position.distance_to(CAM_BOARD_POS) < 42.0:
			msg = "[E] Align Survey Map Board"
	if msg.is_empty() and not flags.get("M04_PACK_FOUND", false) and player.position.distance_to(M04_LOST_PACK_POS) < 38.0:
		msg = "[E] Inspect Lost Survey Pack (M04)"
	if msg.is_empty() and not flags.get("SPILL_OPEN", false) and player.position.distance_to(M05_SPILLWAY_POS) < 40.0:
		msg = "[E] Operate High Spillway Valve (M05)" if flags.get("SLUICE_OPEN", false) else "Spillway Dry — Restore Sluice Flow First"
	if msg.is_empty() and not flags.get("GARDEN_RESTORED", false) and player.position.distance_to(M06_GARDEN_VALVE_POS) < 40.0:
		msg = "[E] Irrigate Forgotten Garden (M06)" if flags.get("SLUICE_OPEN", false) else "Dry Channel — Open Sluice Flow First"
	if msg.is_empty() and not flags.get("TITAN_MARKED", false) and player.position.distance_to(M07_HOLLOW_MARKER_POS) < 40.0:
		msg = "[E] Mark Moss Hollow Cairn (M07)"
	if msg.is_empty() and not flags.get("WORKS_POWER", false):
		const RELAY_NAMES := ["Bridge Source Conduit", "Bridge Service Relay", "Bridge Receiver"]
		for idx in range(WORKS_RELAY_NODES.size()):
			if player.position.distance_to(WORKS_RELAY_NODES[idx]) < 32.0 and idx >= _works_step:
				msg = "[E] " + RELAY_NAMES[idx]
				break
		if msg.is_empty() and player.position.distance_to(WORKS_ARCHIVE_SPUR) < 28.0:
			msg = "[E] Dead Archive Spur (Overload Risk)"
	if msg.is_empty() and not flags.get("LOFT_RELAY", false) and player.position.distance_to(M08_LOFT_RELAY_POS) < 40.0:
		msg = "[E] Connect Storage Loft Relay & Cache (M08)"
	if msg.is_empty() and not flags.get("ARCHIVE_ALIGNED", false):
		const PLATE_NAMES := ["Receiver", "Archive", "Anchor"]
		for idx in range(SURVEY_VAULT_PLATES.size()):
			if player.position.distance_to(SURVEY_VAULT_PLATES[idx]) < 36.0 and idx >= _vault_plate_step:
				msg = "[E] Align Vault Plate: %s (%d/3)" % [PLATE_NAMES[idx], _vault_plate_step + 1]
				break
	if msg.is_empty():
		msg = Batch34.prompt_for(self)
	if msg.is_empty():
		for cp_id: String in V4_CHECKPOINTS:
			if not BENCHES.has(cp_id) and player.position.distance_to(_landmark_pos(cp_id)) < 44.0:
				msg = "[E] Rest at Sanctuary Checkpoint"
				break
	if msg.is_empty() and flags.get("B06_DEFEATED", false) and not flags.get("END_COMPLETE", false):
		for device: Dictionary in END_DEVICES:
			if not flags.get(device.flag, false) and player.global_position.distance_to(device.at) < 23.0:
				msg = "[E] " + str(device.label)
				break
	hud.set_prompt(msg)

func _pickup_is_nearer() -> bool:
	var bench_distance := 44.0
	for id: String in BENCHES:
		bench_distance = minf(bench_distance,player.position.distance_to(_landmark_pos(id)))
	for pickup: Dictionary in pickups:
		var distance: float = player.position.distance_to(pickup.pos)
		if distance < 36.0 and distance <= bench_distance:
			return true
	return false

func _interact() -> void:
	if story_router.try_play(self,false):
		return
	for device: Dictionary in END_DEVICES:
		if player.global_position.distance_to(device.at)<23.0:
			if not flags.get("B06_DEFEATED",false) or not flags.get(device.requires,false):
				hud.show_zone("Circuit locked · inspect and isolate the failed transit anchor first")
				return
			flags[device.flag] = true
			_save_progress()
			hud.show_zone(device.label+" · complete; transit gate remains broken")
			return
	for id: String in BENCHES:
		if player.position.distance_to(_landmark_pos(id)) < 44.0 and not _pickup_is_nearer():
			checkpoint = id
			player.spawn = _landmark_pos(id)
			player.hp = player.max_hp
			player.heal_charges = 3
			_sfx("heal")
			_save_progress()
			hud.show_zone("Rested · Checkpoint Saved")
			return
	for i in range(pickups.size() - 1, -1, -1):
		var p: Dictionary = pickups[i]
		if player.position.distance_to(p["pos"]) < 36.0:
			if p["kind"] == "rewind" and not flags.get("B04_DEFEATED", false):
				hud.show_zone("Relic Shield Active — Defeat Reliquary Keeper")
				return
			_collect_pickup(p)
			pickups.remove_at(i)
			return
	for tok: String in pending_echoes.keys():
		var echo_pos: Vector2 = pending_echoes[tok]
		if player.position.distance_to(echo_pos) < 42.0:
			if player.collect(tok, 18.0):
				release_beams.append({"pos": echo_pos, "life": 0.65})
				_burst(echo_pos, Color("aef9eb"), 12)
				pending_echoes.erase(tok)
				_save_progress()
				return
	if player.position.distance_to(Vector2(1560, 282)) < 44.0 and not flags.get("BRIDGE_OPEN", false):
		flags["BRIDGE_OPEN"] = true
		_apply_world_gates()
		_sfx("pickup")
		_save_progress()
		return
	if not flags.get("SLUICE_OPEN", false):
		for idx in range(SLUICE_PLINTHS.size()):
			if player.position.distance_to(SLUICE_PLINTHS[idx]) < 38.0:
				if _sluice_conductors[idx]:
					hud.show_zone("Valve already pressurized — follow relief: Root Arch → Bell Feeder → Split Stone")
					return
				var prior_ok := true
				for prev in range(idx):
					if not _sluice_conductors[prev]:
						prior_ok = false
				if not prior_ok:
					_sluice_conductors.fill(false)
					hud.show_zone("Sequence mismatch — relief marks Root Arch → Bell Feeder → Split Stone")
					return
				_sluice_conductors[idx] = true
				_sfx("pickup")
				_burst(SLUICE_PLINTHS[idx], Color("5ef2d6"), 10)
				if _sluice_conductors[0] and _sluice_conductors[1] and _sluice_conductors[2]:
					flags["SLUICE_OPEN"] = true
					_apply_world_gates()
					hud.show_zone("Sluice Bridge & Water Flow Restored")
				else:
					hud.show_zone("Conductor %d/3 pressurized" % (idx + 1))
				_save_progress()
				return
	if not flags.get("M04_PACK_FOUND", false) and player.position.distance_to(M04_LOST_PACK_POS) < 38.0:
		flags["M04_PACK_FOUND"] = true
		flags["GOT_DAWN04"] = true
		flags["GOT_MAP03"] = true
		_sfx("pickup")
		_burst(M04_LOST_PACK_POS, Color("cfa858"), 10)
		Batch34.sync_side_stories(self)
		_save_progress()
		hud.show_zone("Recovered Lost Pack (M04) · DAWN04 & MAP03 Added")
		return
	# Survey Camp P02 geographical map reconstruction: sight Bell & Split Rock, then commit board
	if not flags.get("MAP_ALIGNED", false):
		for s: Dictionary in CAM_SIGHTINGS:
			if not flags.get(s.id, false) and player.position.distance_to(s.pos) < 42.0:
				flags[s.id] = true
				_sfx("pickup")
				_burst(s.pos, Color("ffe0a0"), 8)
				_save_progress()
				hud.show_zone(str(s.label) + " · Recorded")
				return
		if player.position.distance_to(CAM_BOARD_POS) < 42.0:
			if not flags.get("SIGHT_BELL", false) or not flags.get("SIGHT_ROCK", false):
				hud.show_zone("Plot Bell & Split Rock sightlines west of camp before aligning map")
				return
			flags["MAP_ALIGNED"] = true
			_apply_world_gates()
			_sfx("pickup")
			_burst(CAM_BOARD_POS, Color("ffe0a0"), 12)
			_save_progress()
			hud.show_zone("Survey Map Aligned — Sluice Maintenance Descent Open")
			return
	# M05 High Spillway -> opens PATH-035 back to Hunter's Split
	if not flags.get("SPILL_OPEN", false) and player.position.distance_to(M05_SPILLWAY_POS) < 40.0:
		if not flags.get("SLUICE_OPEN", false):
			hud.show_zone("Spillway dry — restore Sluice Flow (P01) first")
			return
		flags["SPILL_OPEN"] = true
		flags["GOT_DAWN05"] = true
		flags["BP02"] = true
		_sync_player_upgrades()
		_apply_world_gates()
		_sfx("pickup")
		_burst(M05_SPILLWAY_POS, Color("56cdc4"), 12)
		_save_progress()
		hud.show_zone("Spillway Opened · Hunter Return (PATH-035) Unlocked & Capacity +10")
		return
	# M06 Forgotten Water Garden irrigation -> ecological restoration + PATH-040 Underroot return
	if not flags.get("GARDEN_RESTORED", false) and player.position.distance_to(M06_GARDEN_VALVE_POS) < 40.0:
		if not flags.get("SLUICE_OPEN", false):
			hud.show_zone("No downstream water — restore Echo Sluice flow first")
			return
		flags["GARDEN_RESTORED"] = true
		flags["GOT_HP01"] = true
		flags["GOT_AR06"] = true
		flags["GOT_MEM02"] = true
		_sync_player_upgrades()
		player.hp = player.max_hp
		_apply_world_gates()
		_sfx("heal")
		_burst(M06_GARDEN_VALVE_POS, Color("6ef2d6"), 14)
		_save_progress()
		hud.show_zone("Water Garden Restored · Ecology & Underroot Culvert Active (+10 Max HP)")
		return
	# M07 Moss Hollow marker (optional Titan arena)
	if not flags.get("TITAN_MARKED", false) and player.position.distance_to(M07_HOLLOW_MARKER_POS) < 40.0:
		if not flags.get("B01_DEFEATED", false):
			hud.show_zone("Hollow dormant — defeat Sluice Warden first")
			return
		flags["TITAN_MARKED"] = true
		_sfx("pickup")
		_burst(M07_HOLLOW_MARKER_POS, Color("829c6a"), 10)
		_save_progress()
		hud.show_zone("Moss Hollow Marked — Optional Titan Stirs East")
		return
	# P03 Reliquary Works Service Relay routing (Source -> Relay -> Receiver; isolate Dead Archive Spur)
	if not flags.get("WORKS_POWER", false):
		if player.position.distance_to(WORKS_ARCHIVE_SPUR) < 28.0:
			_works_step = 0
			hud.show_zone("Overload! Dead archive branch isolated — reset Source -> Relay -> Receiver")
			return
		for idx in range(WORKS_RELAY_NODES.size()):
			if player.position.distance_to(WORKS_RELAY_NODES[idx]) < 32.0:
				if idx == _works_step:
					_works_step += 1
					_sfx("pickup")
					_burst(WORKS_RELAY_NODES[idx], Color("56cdc4"), 8)
					if _works_step >= 3:
						flags["WORKS_POWER"] = true
						flags["GOT_AR07"] = true
						_apply_world_gates()
						_save_progress()
						hud.show_zone("Foundry Power Restored — Golem Walk Door Opened")
					else:
						hud.show_zone("Conduit node %d/3 bridged" % _works_step)
				else:
					_works_step = 0
					hud.show_zone("Relay order mismatch — route Source -> Service Relay -> Receiver")
				return
	# M08 Storage Loft Relay -> opens PATH-049 Canopy Rail back to Great Root Canopy
	if not flags.get("LOFT_RELAY", false) and player.position.distance_to(M08_LOFT_RELAY_POS) < 40.0:
		flags["LOFT_RELAY"] = true
		flags["GOT_HP02"] = true
		flags["BP03"] = true
		flags["GOT_AR08"] = true
		flags["GOT_DAWN06"] = true
		_sync_player_upgrades()
		player.hp = player.max_hp
		_apply_world_gates()
		_sfx("pickup")
		_burst(M08_LOFT_RELAY_POS, Color("c5a572"), 12)
		_save_progress()
		hud.show_zone("Loft Relay Connected · Canopy Rail (PATH-049) Unlocked & Max HP/EE +10")
		return
	# Survey Vault P04 archive alignment (Receiver -> Archive -> Anchor ordered sequence)
	if not flags.get("ARCHIVE_ALIGNED", false):
		for idx in range(SURVEY_VAULT_PLATES.size()):
			if player.position.distance_to(SURVEY_VAULT_PLATES[idx]) < 36.0:
				if idx == _vault_plate_step:
					_vault_plate_step += 1
					_sfx("pickup")
					_burst(SURVEY_VAULT_PLATES[idx], Color("5ef2d6"), 8)
					if _vault_plate_step >= 3:
						flags["ARCHIVE_ALIGNED"] = true
						_apply_world_gates()
						_save_progress()
						hud.show_zone("Survey Archive Aligned — Vault record unlocked")
					else:
						hud.show_zone("Vault plate %d/3 aligned" % _vault_plate_step)
				else:
					_vault_plate_step = 0
					hud.show_zone("Sequence mismatch — align Receiver → Archive → Anchor")
				return
	if Batch34.try_interact(self):
		Batch34.sync_side_stories(self)
		return
	for cp_id: String in V4_CHECKPOINTS:
		if not BENCHES.has(cp_id) and player.position.distance_to(_landmark_pos(cp_id)) < 44.0:
			checkpoint = cp_id
			player.spawn = _landmark_pos(cp_id)
			player.hp = player.max_hp
			player.heal_charges = 3
			_sfx("heal")
			_save_progress()
			hud.show_zone("Rested · Checkpoint Saved")
			return

func _collect_pickup(p: Dictionary) -> void:
	match p["kind"]:
		"shard":
			flags["GOT_" + p["id"]] = true
			_sync_player_upgrades()
			player.hp = player.max_hp
			_sfx("pickup")
		"lore":
			flags["GOT_" + p["id"]] = true
			if p["id"] == "AR20":
				flags["ARCHIVE_RETURN"] = true
			_sfx("pickup")
			hud.show_zone(str(p["label"]))
		"weapon":
			flags["OWN_" + p["id"]] = true
			_equip_weapon(p["id"])
			_sfx("pickup")
		"rewind":
			flags["REWIND_ACQUIRED"] = true
			player.rewind_unlocked = true
			_sfx("rewind")
			hud.show_zone("Echo Rewind Acquired [F]")
			play_story("ECHO_REWIND")
	Batch34.sync_side_stories(self)
	_save_progress()

func _apply_world_gates() -> void:
	_set_gate_open(_brook_bridge, not flags.get("BRIDGE_OPEN", false))
	_set_gate_open(_maintenance_gate, flags.get("BRIDGE_OPEN", false))
	_set_gate_open(_warp_fracture_wall, not flags.get("WARP", false))
	_set_gate_open(_camp_ridge_gate, flags.get("MAP_ALIGNED", false))
	_set_gate_open(_spillway_gate, flags.get("SLUICE_OPEN", false) and flags.get("SPILL_OPEN", false))
	_set_gate_open(_sluice_bridge, not flags.get("SLUICE_OPEN", false))
	_set_gate_open(_warden_gate, flags.get("B01_DEFEATED", false))
	_set_gate_open(_rootspan_crown_seal, flags.get("B01_DEFEATED", false))
	_set_gate_open(_underroot_gate, flags.get("GARDEN_RESTORED", false) and flags.get("B01_DEFEATED", false))
	_set_gate_open(_works_door, flags.get("WORKS_POWER", false))
	_set_gate_open(_loft_rail_gate, flags.get("LOFT_RELAY", false) and flags.get("B01_DEFEATED", false))
	if not _b3.is_empty():
		_set_gate_open(_b3.get("vault_archive_gate"), flags.get("ARCHIVE_ALIGNED", false))
		_set_gate_open(_b3.get("vault_map_gate"), flags.get("VAULT_MAP", false))
		_set_gate_open(_b3.get("memorial_walk_gate"), flags.get("MEMORIAL_SEEN", false))
		_set_gate_open(_b3.get("reservoir_court_gate"), flags.get("RESERVOIR_STABLE", false))
		_set_gate_open(_b3.get("reservoir_exit_gate"), flags.get("B03_DEFEATED", false))
		_set_gate_open(_b3.get("path078_shaft_gate"), flags.get("RESERVOIR_STABLE", false) and flags.get("OVERFLOW_ISOLATED", false))
		_set_gate_open(_b3.get("path078_east_gate"), flags.get("RESERVOIR_STABLE", false) and flags.get("OVERFLOW_ISOLATED", false))
		_set_gate_open(_b3.get("path086_west_gate"), flags.get("REWIND_TRAINED", false) and flags.get("SHELF_OPEN", false) and flags.get("ARCHIVE_RETURN", false))
		_set_gate_open(_b3.get("path086_east_gate"), flags.get("REWIND_TRAINED", false) and flags.get("SHELF_OPEN", false) and flags.get("ARCHIVE_RETURN", false))
	if not _b4.is_empty():
		_set_gate_open(_b4.get("keeper_court_gate"), flags.get("KEEPER_EXPOSED", false))
		_set_gate_open(_b4.get("keeper_exit_gate"), flags.get("B04_DEFEATED", false))
		_set_gate_open(_b4.get("p09_shutter"), not bool(rewind_trials.get("P09", {}).get("switch_on", false)) or bool(flags.get("REWIND_TRAINED", false)))
		_set_gate_open(_b4.get("rewind_exit_gate"), flags.get("REWIND_TRAINED", false) and flags.get("P08_SYNCED", false))
		_set_gate_open(_b4.get("m16_shutter"), not bool(rewind_trials.get("M16", {}).get("switch_on", false)) or bool(flags.get("REWIND_RETURN", false)))
		_set_gate_open(_b4.get("m14_shutter"), not bool(rewind_trials.get("M14", {}).get("switch_on", false)) or bool(flags.get("NEST_LATCH", false)))
		_set_gate_open(_b4.get("nest_gate"), flags.get("NEST_LATCH", false))
		_set_gate_open(_b4.get("folds_ridge_gate"), flags.get("FOLDS_ALIGNED", false))
		_set_gate_open(_b4.get("final_anchors_gate"), flags.get("ANCHORS_STABLE", false))
		_set_gate_open(_b4.get("guardian_exit_gate"), flags.get("B06_DEFEATED", false))

func _set_gate_open(gate: StaticBody2D, open: bool) -> void:
	if not is_instance_valid(gate):
		return
	gate.visible = not open
	for child in gate.get_children():
		if child is CollisionShape2D:
			(child as CollisionShape2D).disabled = open

func _on_player_shot(origin: Vector2, dir: Vector2) -> void:
	var spd := 440.0
	var radius := 3.5
	var col := Color("aef9eb")
	var life := 0.9
	match player.weapon_id:
		"WPN01":
			spd = 390.0; radius = 3.0; col = Color("f6b26b"); life = 0.52
		"WPN02":
			spd = 720.0; radius = 4.2; col = Color("d88cff"); life = 0.85
		"WPN03":
			spd = 480.0; radius = 4.5; col = Color("ffd970"); life = 1.05
	var barrel_pos := origin + Vector2(dir.x * 16.0, -7.0 + dir.y * 10.0)
	projectiles.append({"pos": barrel_pos, "vel": dir * spd, "life": life, "dmg": player.weapon_damage, "radius": radius, "col": col, "kind": player.weapon_id})
	_burst(barrel_pos, Color("f6d57a") if player.heat >= 70.0 else col, 4)

func _actor_hit_distance(a: CharacterBody2D, pt: Vector2) -> float:
	var half := Vector2(26.0, 40.0) if a.get("boss_id") != null else Vector2(16.0, 18.0)
	var closest := Vector2(
		clampf(pt.x, a.global_position.x - half.x, a.global_position.x + half.x),
		clampf(pt.y, a.global_position.y - half.y, a.global_position.y + half.y)
	)
	return closest.distance_to(pt)

func _on_player_blade(origin: Vector2, aim_dir: Vector2) -> void:
	var hit_center := origin + Vector2(0.0, -5.0) + aim_dir * 26.0
	var hit_any := false
	var did_pogo := false
	for c: Dictionary in pogo_crystals:
		if c["pos"].distance_to(hit_center) < 32.0:
			c["flash"] = 0.25
			hit_any = true
			if aim_dir.y > 0.5 and not did_pogo:
				did_pogo = true
				player.pogo_bounce()
				camera.add_trauma(0.14)
				var gf_p := get_node_or_null("/root/GameFeel")
				if gf_p != null:
					gf_p.call("hit_stop", 0.032, 0.08)
			_burst(c["pos"], Color("7df2df"), 8)
	for i in range(crates.size() - 1, -1, -1):
		var cr: Dictionary = crates[i]
		if cr["pos"].distance_to(hit_center) < 30.0:
			cr["hp"] -= 1
			hit_any = true
			_burst(cr["pos"], Color("c29b6c"), 8)
			if cr["hp"] <= 0:
				flags[cr["id"]] = true
				player.energy = minf(player.capacity, player.energy + 8.0)
				_sfx("pickup")
				crates.remove_at(i)
				_save_progress()
	var space := get_world_2d().direct_space_state
	for raw_a in actors:
		if not is_instance_valid(raw_a):
			continue
		var a := raw_a as CharacterBody2D
		if a == null:
			continue
		if _actor_hit_distance(a, hit_center) < 26.0:
			var ray := PhysicsRayQueryParameters2D.create(origin, a.global_position, 1)
			ray.exclude = [player.get_rid(), a.get_rid()]
			if not space.intersect_ray(ray).is_empty():
				continue
			var push := signf(a.global_position.x - origin.x) * 140.0
			if a.has_method("hit"):
				a.call("hit", 18.0, push)
			hit_any = true
			if aim_dir.y > 0.5 and not did_pogo:
				did_pogo = true
				player.pogo_bounce()
			_burst(a.global_position, Color("b6f3e2"), 10)
	if hit_any:
		_sfx("hit")
		camera.add_trauma(0.24)
		var gf := get_node_or_null("/root/GameFeel")
		if gf != null:
			gf.call("hit_stop", 0.04, 0.05)

func _update_projectiles(dt: float) -> void:
	var space := get_world_2d().direct_space_state
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr["life"] -= dt
		var prev_pos: Vector2 = pr["pos"]
		var next_pos: Vector2 = prev_pos + pr["vel"] * dt
		var wall_ray := PhysicsRayQueryParameters2D.create(prev_pos, next_pos, 1)
		wall_ray.exclude = [player.get_rid()]
		if not space.intersect_ray(wall_ray).is_empty():
			_burst(prev_pos, Color("69eddb"), 4)
			projectiles.remove_at(i)
			continue
		pr["pos"] = next_pos
		var hit := false
		for i_cr in range(crates.size() - 1, -1, -1):
			var cr: Dictionary = crates[i_cr]
			if cr["pos"].distance_to(pr["pos"]) < 18.0:
				cr["hp"] -= 1
				_burst(cr["pos"], Color("c29b6c"), 6)
				_sfx("hit")
				if cr["hp"] <= 0:
					flags[cr["id"]] = true
					player.energy = minf(player.capacity, player.energy + 8.0)
					crates.remove_at(i_cr)
					_save_progress()
				hit = true
				break
		if not hit:
			for raw_a in actors:
				if not is_instance_valid(raw_a):
					continue
				var a := raw_a as CharacterBody2D
				if a != null and _actor_hit_distance(a, pr["pos"]) < 10.0:
					var push := signf(pr["vel"].x) * 80.0
					a.call("hit", pr["dmg"], push)
					_burst(pr["pos"], Color("69eddb"), 6)
					_sfx("hit")
					camera.add_trauma(0.14)
					hit = true
					break
		if hit or pr["life"] <= 0.0:
			projectiles.remove_at(i)

func _spawn_shockwave(at: Vector2, dir: float) -> void:
	hazards.append({"kind": "wave", "pos": at, "vel": Vector2(dir * 165.0, 0.0), "delay": 0.0, "life": 1.8, "dmg": 18.0, "radius": 18.0})

func _spawn_hazard(at: Vector2, kind: String, delay: float, dmg: float) -> void:
	match kind:
		"beam":
			hazards.append({"kind": "beam", "pos": at, "vel": Vector2.ZERO, "delay": delay, "life": delay + 0.45, "dmg": dmg, "radius": 18.0})
		"wave":
			var wave_dir: float = -1.0 if (is_instance_valid(player) and player.global_position.x < at.x) else 1.0
			hazards.append({"kind": "wave", "pos": at, "vel": Vector2(wave_dir * 130.0, 0.0), "delay": delay, "life": delay + 1.05, "dmg": dmg, "radius": 20.0})
		"drain":
			hazards.append({"kind": "drain", "pos": at, "vel": Vector2.ZERO, "delay": delay, "life": delay + 0.40, "dmg": dmg, "radius": 28.0})
		"ceiling":
			hazards.append({"kind": "ceiling", "pos": at + Vector2(0, -140), "vel": Vector2(0, 260.0), "delay": delay * 0.5, "life": delay + 0.65, "dmg": dmg, "radius": 22.0})
		"pool":
			hazards.append({"kind": "pool", "pos": at, "vel": Vector2.ZERO, "delay": delay, "life": delay + 2.2, "dmg": dmg * 0.6, "radius": 34.0})
		"fold":
			hazards.append({"kind": "fold", "pos": at, "vel": Vector2.ZERO, "delay": delay, "life": delay + 0.5, "dmg": dmg, "radius": 30.0})
		_:
			hazards.append({"kind": kind, "pos": at, "vel": Vector2.ZERO, "delay": delay, "life": delay + 0.35, "dmg": dmg, "radius": 26.0})

func _update_hazards(dt: float) -> void:
	for i in range(hazards.size() - 1, -1, -1):
		var h: Dictionary = hazards[i]
		h["delay"] = maxf(0.0, h["delay"] - dt)
		h["life"] -= dt
		if h["delay"] <= 0.0:
			h["pos"] += h["vel"] * dt
			var hit_player := false
			if h["kind"] == "beam":
				hit_player = absf(player.global_position.x - h["pos"].x) < h["radius"] and absf(player.global_position.y - h["pos"].y) < 120.0
			else:
				hit_player = player.global_position.distance_to(h["pos"]) < h["radius"]
			if hit_player:
				var was_immune: bool = player.immunity > 0.0 or player.rewind.playing or player.hp <= 0.0
				var kb_dir: float = signf(player.global_position.x - h["pos"].x)
				if is_zero_approx(kb_dir):
					kb_dir = -player.facing
				var kb_vec: Vector2 = Vector2(kb_dir * 165.0, -115.0) if h["kind"] == "wave" else Vector2(kb_dir * 55.0, -55.0)
				player.damage(h["dmg"], kb_vec)
				if not was_immune:
					camera.add_trauma(0.28)
		if h["life"] <= 0.0:
			hazards.remove_at(i)

func _update_crystals(dt: float) -> void:
	for c: Dictionary in pogo_crystals:
		c["flash"] = maxf(0.0, c["flash"] - dt)

func _update_wildlife(dt: float) -> void:
	_env_clock += dt
	for idx_g in range(_grass_sprites.size()):
		var gs := _grass_sprites[idx_g]
		if is_instance_valid(gs):
			gs.rotation = sin(_env_clock * 2.1 + float(idx_g) * 0.7) * 0.045
	for b: Dictionary in wildlife_birds:
		var node: Sprite2D = b["node"]
		if not is_instance_valid(node):
			continue
		if not b["scared"] and player.position.distance_to(node.position) < 95.0:
			b["scared"] = true
			var dir := signf(node.position.x - player.position.x)
			if is_zero_approx(dir):
				dir = 1.0
			b["vel"] = Vector2(dir * randf_range(75.0, 125.0), randf_range(-130.0, -90.0))
			node.flip_h = dir < 0.0
		if b["scared"]:
			node.position += b["vel"] * dt
			b["vel"].y -= 15.0 * dt
			node.modulate.a = maxf(0.0, node.modulate.a - dt * 0.45)
			if b.get("t2") != null and b.get("t1") != null:
				node.texture = b["t2"] if int(_env_clock * 8.0) % 2 == 0 else b["t1"]
			if node.modulate.a <= 0.0:
				node.hide()
				if player.position.distance_to(b["home"]) > 280.0:
					b["scared"] = false
					node.position = b["home"]
					node.modulate.a = 1.0
					if b.get("t1") != null:
						node.texture = b["t1"]
					node.show()

func _update_beams(dt: float) -> void:
	for i in range(release_beams.size() - 1, -1, -1):
		release_beams[i]["life"] -= dt
		if release_beams[i]["life"] <= 0.0:
			release_beams.remove_at(i)

func _on_enemy_defeated(token: String, at: Vector2) -> void:
	flags["DEAD_" + token] = true
	pending_echoes[token] = at
	_burst(at, Color("7ef0db"), 14)

func _on_boss_defeated(token: String, at: Vector2) -> void:
	flags[token + "_DEFEATED"] = true
	if token == "B01":
		flags["WARDEN_DOWN"] = true
		hud.show_zone("Sluice Warden Defeated — Outlet & Canopy Opened")
	elif token == "B02":
		flags["TITAN_DOWN"] = true
		flags["GOT_MAP04"] = true
		flags["GOT_ALLOY"] = true
		hud.show_zone("Mossbound Titan Defeated — Acquired Map Annotation & Alloy")
	elif token == "B03":
		flags["COLOSSUS_DOWN"] = true
		hud.show_zone("Wayfinder Colossus Defeated — Vault Supply Bridge Opened")
	elif token == "B04":
		flags["KEEPER_DOWN"] = true
		hud.show_zone("Reliquary Keeper Defeated — Continuity Shrine Opened")
	elif token == "B05":
		flags["DEVOURER_DOWN"] = true
		flags["GOT_HP04"] = true
		flags["GOT_MAP06"] = true
		flags["GOT_MEM05"] = true
		_sync_player_upgrades()
		player.hp = player.max_hp
		hud.show_zone("Rift Devourer Defeated — Acquired HP04 (+10 Max HP), MAP06 & MEM05")
	elif token == "B06":
		flags["GUARDIAN_DOWN"] = true
	_burst(at, Color("b6f3e2"), 24)
	camera.add_trauma(0.55)
	_apply_world_gates()
	_save_progress()
	if token == "B06":
		hud.show_zone("Fold Guardian Defeated — Inspect Broken Gate [E]")
	Batch34.sync_side_stories(self)

func _on_player_died() -> void:
	camera.add_trauma(0.45)

func _burst(at: Vector2, color: Color, count: int) -> void:
	var gf := get_node_or_null("/root/GameFeel")
	if gf != null:
		gf.call("spawn_burst", self, at, color, count)

func _sfx(kind: String) -> void:
	var gf := get_node_or_null("/root/GameFeel")
	if gf != null:
		gf.call("play_sfx", kind)

func _draw() -> void:
	# Draw Sanctuary Benches & Canonical V4 Checkpoint Beacons (opening benches use opening_bench_lantern sprites)
	for id: String in BENCHES:
		var p: Vector2 = _landmark_pos(id)
		if p.x < 4640.0:
			continue
		draw_rect(Rect2(p + Vector2(-14, 4), Vector2(28, 6)), Color("738f99"))
		draw_rect(Rect2(p + Vector2(-10, -2), Vector2(20, 6)), Color("56cdc4") if checkpoint == id else Color("496670"))
	for cp_id: String in V4_CHECKPOINTS:
		if BENCHES.has(cp_id):
			continue
		var bp_pos: Vector2 = _landmark_pos(cp_id)
		draw_rect(Rect2(bp_pos + Vector2(-6, -12), Vector2(12, 20)), Color("364a54"))
		draw_circle(bp_pos + Vector2(0, -10), 4.0, Color("6ef2d6") if checkpoint == cp_id else Color("4a7480"))
	# Draw 3 Physical Sluice Conductor Plinths
	for idx in range(SLUICE_PLINTHS.size()):
		var sp: Vector2 = SLUICE_PLINTHS[idx]
		var lit: bool = _sluice_conductors[idx] or bool(flags.get("SLUICE_OPEN", false))
		draw_rect(Rect2(sp + Vector2(-8, -14), Vector2(16, 28)), Color("324854"))
		draw_circle(sp + Vector2(0, -10), 5.0, Color("5ef2d6") if lit else Color("d9825b"))
	# Draw Survey Camp P02 Sightlines & Alignment Board
	if not flags.get("MAP_ALIGNED", false):
		for s: Dictionary in CAM_SIGHTINGS:
			var ap: Vector2 = s.pos
			var active: bool = bool(flags.get(s.id, false))
			draw_rect(Rect2(ap + Vector2(-5, -18), Vector2(10, 34)), Color("4a3820"))
			draw_circle(ap + Vector2(0, -18), 5.0, Color("ffe0a0") if active else Color("806040"))
		draw_rect(Rect2(CAM_BOARD_POS + Vector2(-12, -22), Vector2(24, 38)), Color("382c22"))
		draw_rect(Rect2(CAM_BOARD_POS + Vector2(-9, -19), Vector2(18, 18)), Color("5ef2d6") if (flags.get("SIGHT_BELL", false) and flags.get("SIGHT_ROCK", false)) else Color("8a7254"))
	# Draw Batch 2 Valves / Markers (M05, M06, M07, M08, P03 Relays)
	for vspec: Array in [
		[M05_SPILLWAY_POS, flags.get("SPILL_OPEN", false), Color("56cdc4")],
		[M06_GARDEN_VALVE_POS, flags.get("GARDEN_RESTORED", false), Color("829c6a")],
		[M07_HOLLOW_MARKER_POS, flags.get("TITAN_MARKED", false), Color("c5a572")],
		[M08_LOFT_RELAY_POS, flags.get("LOFT_RELAY", false), Color("aef9eb")],
	]:
		var vp: Vector2 = vspec[0]
		var on: bool = bool(vspec[1])
		draw_rect(Rect2(vp + Vector2(-7, -14), Vector2(14, 28)), Color("2a3a42"))
		draw_circle(vp + Vector2(0, -12), 5.0, vspec[2] if on else Color("7a624a"))
	if not flags.get("WORKS_POWER", false):
		for idx in range(WORKS_RELAY_NODES.size()):
			var wp: Vector2 = WORKS_RELAY_NODES[idx]
			draw_rect(Rect2(wp + Vector2(-6, -12), Vector2(12, 24)), Color("364652"))
			draw_circle(wp + Vector2(0, -8), 4.5, Color("56cdc4") if idx < _works_step else Color("e09c5a"))
		draw_circle(WORKS_ARCHIVE_SPUR + Vector2(0, -8), 4.5, Color("d95b5b"))
	# Draw 3 Ordered Archive Plates in Survey Vault (P04)
	if not flags.get("ARCHIVE_ALIGNED", false):
		for idx in range(SURVEY_VAULT_PLATES.size()):
			var vp: Vector2 = SURVEY_VAULT_PLATES[idx]
			var lit_plate: bool = idx < _vault_plate_step
			draw_rect(Rect2(vp + Vector2(-8, -14), Vector2(16, 28)), Color("263945"))
			draw_circle(vp + Vector2(0, -10), 4.5, Color("5ef2d6") if lit_plate else Color("7994a0"))
	# Draw Batch 3-4 overlays (Verge Anchors, Stabilizer Pylons, Isolators, Shutters)
	Batch34.draw_overlays(self)
	# Draw Broken Gate Emergency Beacon
	var bp := Vector2(18160, 282)
	draw_rect(Rect2(bp + Vector2(-12, -24), Vector2(24, 40)), Color("425b68"))
	draw_circle(bp + Vector2(0, -16), 6.0, Color("6ef2d6") if flags.get("SIGNAL_SENT", false) else (Color("f6d57a") if flags.get("B06_DEFEATED", false) else Color("664444")))
	# Draw Pogo Crystals
	for c: Dictionary in pogo_crystals:
		var col := Color.WHITE if c["flash"] > 0.0 else Color("5ef2d6")
		var p: Vector2 = c["pos"]
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -12), p + Vector2(9, 0), p + Vector2(0, 12), p + Vector2(-9, 0)]), col)
	# Draw Pickups & Pending Echoes (opening pickups render pixel icons via OpeningOverlaySync)
	for pk: Dictionary in pickups:
		var p: Vector2 = pk["pos"]
		if p.x < 4640.0:
			var ring_col := Color(0.96, 0.84, 0.48, 0.38) if pk["kind"] == "weapon" else Color(0.43, 0.95, 0.84, 0.32)
			draw_arc(p, 11.0, 0.0, TAU, 16, ring_col, 1.2)
		else:
			draw_circle(p, 8.0, Color("f6d57a") if pk["kind"] == "weapon" else Color("6ef2d6"))
	for tok: String in pending_echoes:
		draw_circle(pending_echoes[tok], 7.0, Color("9cf8e8"))
	# Draw Destructible Aether Crates (opening crates use Decor.png sprites via OpeningOverlaySync)
	for cr: Dictionary in crates:
		var p: Vector2 = cr["pos"]
		if p.x < 4640.0:
			continue
		draw_rect(Rect2(p + Vector2(-10, -10), Vector2(20, 20)), Color("6d533b"))
		draw_rect(Rect2(p + Vector2(-8, -8), Vector2(16, 16)), Color("8f6f4f"))
		draw_line(p + Vector2(-7, -7), p + Vector2(7, 7), Color("56cdc4"), 1.5)
	# Draw Echo Release Beams
	for bm: Dictionary in release_beams:
		var alpha: float = clampf(bm["life"] / 0.65, 0.0, 1.0)
		var p: Vector2 = bm["pos"]
		draw_line(p, p + Vector2(0, -180.0 * (1.0 - alpha) - 40.0), Color(0.55, 0.98, 0.90, alpha), 3.0)
	# Draw Rewind history ribbon when recording or playing back
	if is_instance_valid(player) and player.rewind != null and player.rewind.playing and player.rewind.playback.size() >= 2:
		var pts := PackedVector2Array()
		var take: int = mini(player.rewind.playback.size(), 28)
		for idx in range(player.rewind.playback.size() - take, player.rewind.playback.size()):
			var sample_pos: Variant = player.rewind.playback[idx].get("pos", Vector2.ZERO)
			if sample_pos is Vector2:
				pts.append(sample_pos)
		if pts.size() >= 2:
			draw_polyline(pts, Color(0.45, 0.96, 0.92, 0.72), 2.5)
	# Draw Projectiles & Hazards
	for pr: Dictionary in projectiles:
		var pcol: Color = pr.get("col", Color("aef9eb"))
		var prad: float = float(pr.get("radius", 3.5))
		draw_circle(pr["pos"], prad, pcol)
		draw_line(pr["pos"], pr["pos"] - pr["vel"].normalized() * (prad * 3.0), Color(pcol.r, pcol.g, pcol.b, 0.5), 2.0)
	for h: Dictionary in hazards:
		var col := Color(0.95, 0.65, 0.25, 0.45) if h["delay"] > 0.0 else Color("ff5c6c")
		var kind: String = str(h.get("kind", "wave"))
		var p: Vector2 = h["pos"]
		var r: float = h["radius"]
		if kind == "beam":
			draw_rect(Rect2(p + Vector2(-r, -120), Vector2(r * 2.0, 240.0)), col)
		elif kind == "drain":
			draw_circle(p, r, Color(0.68, 0.36, 0.96, 0.35 if h["delay"] > 0.0 else 0.75))
			draw_arc(p, r + 4.0, 0.0, TAU, 20, Color("d488ff"), 2.0)
		elif kind == "pool":
			draw_rect(Rect2(p + Vector2(-r, -6), Vector2(r * 2.0, 12.0)), col)
		elif kind == "fold":
			draw_rect(Rect2(p + Vector2(-r, -r), Vector2(r * 2.0, r * 2.0)), col, false, 3.0)
		else:
			draw_circle(p, r, col)
	# Subtle region-appropriate atmospheric ecosystem particles around Aster's view
	var motes_col := Color(0.70, 0.94, 0.84, 0.42)
	if current_region in ["Survey Vault", "Reliquary Works"]:
		motes_col = Color(0.88, 0.76, 0.48, 0.36)
	elif current_region in ["Veraya Fold", "Folded Depths", "Warp-Broken Gate"]:
		motes_col = Color(0.74, 0.56, 0.96, 0.38)
	elif current_region == "Silent Gallery":
		motes_col = Color(0.92, 0.96, 0.98, 0.44)
	elif current_region == "Rootspan" and flags.get("GARDEN_RESTORED", false):
		motes_col = Color(0.54, 0.98, 0.78, 0.55)
	var base_phase := day_seconds * 0.35
	for mi in range(8):
		var mx := player.position.x - 240.0 + fmod(float(mi) * 73.0 + base_phase * 22.0, 480.0)
		var my := player.position.y - 120.0 + fmod(float(mi) * 51.0 + sin(base_phase + float(mi)) * 24.0 + 200.0, 220.0)
		draw_circle(Vector2(mx, my), 1.6, motes_col)

func _build_ui() -> void:
	hud = MetroidvaniaHUD.new()
	add_child(hud)
	hud.map_requested.connect(_toggle_map)
	hud.pause_requested.connect(_toggle_pause)
	hud.journal_requested.connect(_open_journal)
	hud.inventory_requested.connect(_open_inventory)

	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)

	_pause_panel = PanelContainer.new()
	_pause_panel.position = Vector2(180, 26)
	_pause_panel.size = Vector2(280, 308)
	_pause_panel.hide()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	var gf_bus := get_node_or_null("/root/GameFeel")
	for bus_spec: Array in [["Music Volume", "Music"], ["Ambience Volume", "Ambience"], ["SFX Volume", "SFX"]]:
		var lbl := Label.new()
		lbl.text = str(bus_spec[0])
		lbl.add_theme_font_size_override("font_size", 10)
		box.add_child(lbl)
		var slider := HSlider.new()
		slider.min_value = 0.0
		slider.max_value = 1.0
		slider.step = 0.05
		slider.value = float(gf_bus.call("get_bus_linear", bus_spec[1])) if gf_bus != null else 0.8
		var bus_key: String = str(bus_spec[1])
		slider.value_changed.connect(func(val: float) -> void:
			var gf2 := get_node_or_null("/root/GameFeel")
			if gf2 != null:
				gf2.call("set_bus_linear", bus_key, val))
		box.add_child(slider)
	var pause_specs: Array[String] = ["Resume", "Controls", "Dialogue settings", "Playtest Log (F9): OFF", "Title Screen"]
	if OS.get_name() != "Web":
		pause_specs.append("Quit Game")
	for label_txt: String in pause_specs:
		var btn := Button.new()
		btn.text = label_txt
		btn.add_theme_font_size_override("font_size", 11)
		if label_txt.begins_with("Playtest Log"):
			_diag_btn = btn
		btn.pressed.connect(func() -> void:
			if label_txt == "Resume":
				_toggle_pause()
			elif label_txt == "Controls":
				PlatformInput.open_controls()
			elif label_txt == "Dialogue settings":
				preload("res://ui/accessibility_menu.gd").open_menu(get_tree())
			elif label_txt.begins_with("Playtest Log"):
				diagnostics.enabled = not diagnostics.enabled
				_diag_btn.text = "Playtest Log (F9): " + ("ON" if diagnostics.enabled else "OFF")
				if diagnostics.enabled:
					diagnostics.record("diag_enabled", current_region)
					diagnostics.write_snapshot(self, "menu_enabled")
			elif label_txt == "Quit Game":
				get_tree().quit()
			else:
				get_tree().paused = false
				PlatformInput.release_actions()
				get_tree().change_scene_to_file("res://ui/title.tscn"))
		box.add_child(btn)
	_pause_panel.add_child(box)
	layer.add_child(_pause_panel)

	_modal_panel = PanelContainer.new()
	_modal_panel.position = Vector2(120, 62)
	_modal_panel.size = Vector2(400, 226)
	_modal_panel.hide()
	var mbox := VBoxContainer.new()
	var mscroll := ScrollContainer.new()
	mscroll.custom_minimum_size = Vector2(376, 168)
	mscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_modal_label = Label.new()
	_modal_label.custom_minimum_size.x = 360
	_modal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mscroll.add_child(_modal_label)
	mbox.add_child(mscroll)
	_modal_close_btn = Button.new()
	_modal_close_btn.text = "Continue"
	_modal_close_btn.pressed.connect(_close_modal)
	mbox.add_child(_modal_close_btn)
	_modal_panel.add_child(mbox)
	layer.add_child(_modal_panel)

	_map_view = WorldMap.new()
	_map_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_map_view.close_requested.connect(_toggle_map)
	_map_view.hide()
	layer.add_child(_map_view)
	if ResourceLoader.exists("res://data/continuous_world_v4.json") or FileAccess.file_exists("res://data/continuous_world_v4.json"):
		var raw := FileAccess.get_file_as_string("res://data/continuous_world_v4.json")
		var parsed: Variant = JSON.parse_string(raw)
		if parsed is Dictionary:
			v4_atlas = parsed
	story_sequence = load("res://systems/story_sequence.gd").new()
	story_sequence.sequence_finished.connect(func(_sid: String, updates: Dictionary) -> void:
		for k: String in updates:
			flags[k] = updates[k]
		if _sid == "DISTRESS_REFUGE" and flags.get("SIGNAL_SENT",false):
			flags["END_COMPLETE"] = true
		_apply_world_gates()
		_save_progress())
	add_child(story_sequence)
	add_child(load("res://ui/touch_controls.gd").new())

func play_story(scene_id: String) -> bool:
	if not stories_enabled or not is_instance_valid(story_sequence) or story_sequence.busy:
		return false
	if not story_sequence.scenes.has(scene_id):
		return false
	var data: Dictionary = story_sequence.scenes[scene_id]
	var complete_flag: String = str(data.get("complete_flag", ""))
	if not complete_flag.is_empty() and flags.get(complete_flag, false):
		return false
	return story_sequence.play(scene_id)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		diagnostics.enabled = true
		if is_instance_valid(_diag_btn):
			_diag_btn.text = "Playtest Log (F9): ON"
		diagnostics.record("manual_snapshot", current_region)
		diagnostics.write_snapshot(self, "hotkey_f9")
		hud.show_zone("Playtest snapshot saved (user://aster_playtest_log.json)")

func _open_journal() -> void:
	_show_modal("Expedition Log & Optional Stories", Batch34.journal_summary(self))

func _close_modal() -> void:
	_modal_panel.hide()
	get_tree().paused = false
	PlatformInput.release_actions()

func _show_modal(title: String, body: String) -> void:
	PlatformInput.release_actions()
	for child: Node in _modal_panel.get_child(0).get_children():
		if child.has_meta("gear_choice"):
			child.get_parent().remove_child(child)
			child.queue_free()
	_modal_label.text = title + "\n\n" + body
	_modal_panel.show()
	get_tree().paused = true
	if is_instance_valid(_modal_close_btn):
		_modal_close_btn.grab_focus()

func _open_inventory() -> void:
	_show_modal("Gear", "Choose an owned primary. Each weapon retains its heat.")
	var first: Button
	for id: String in ["RIF01","WPN01","WPN02","WPN03"]:
		if id != "RIF01" and not flags.get("OWN_"+id,false):
			continue
		var button := Button.new()
		var display_name: String = str(Player.WEAPON_DISPLAY_NAMES.get(id, id))
		button.text = display_name + (" · equipped" if player.weapon_id == id else "")
		button.set_meta("gear_choice",true)
		var selected: String = id
		button.pressed.connect(func() -> void:
			_equip_weapon(selected)
			_save_progress()
			_open_inventory())
		_modal_panel.get_child(0).add_child(button)
		if first == null: first = button
	if first != null: first.grab_focus()

func _toggle_pause() -> void:
	PlatformInput.release_actions()
	var paused := not _pause_panel.visible
	_pause_panel.visible = paused
	get_tree().paused = paused
	if paused:
		for child in _pause_panel.get_child(0).get_children():
			if child is Button:
				(child as Control).grab_focus()
				break

func _toggle_map() -> void:
	PlatformInput.release_actions()
	if _map_view.visible:
		_map_view.hide()
		get_tree().paused = false
	else:
		var all_lm := LANDMARKS.duplicate()
		all_lm.merge(RegionsExt.EXTRA_LANDMARKS)
		all_lm.merge(AncientBuilder.BATCH3_LANDMARKS)
		all_lm.merge(FinaleBuilder.BATCH4_LANDMARKS)
		_map_view.configure_map(explored_cells, all_lm, _all_checkpoints(), discovered, player.position, checkpoint, v4_atlas, flags, _get_map_terrain())
		_map_view.show()
		_map_view.grab_focus()
		get_tree().paused = true

func _merge_tile_rects(layer: TileMapLayer) -> Array[Rect2]:
	var rows: Dictionary = {}
	for cell: Vector2i in layer.get_used_cells():
		if not rows.has(cell.y):
			rows[cell.y] = []
		(rows[cell.y] as Array).append(cell.x)
	var out: Array[Rect2] = []
	for ry: int in rows:
		var xs: Array = rows[ry]
		xs.sort()
		var run_start: int = xs[0]
		var run_prev: int = run_start
		for idx in range(1, xs.size()):
			var x: int = xs[idx]
			if x == run_prev + 1 and int(floor(float(x) / 10.0)) == int(floor(float(run_start) / 10.0)):
				run_prev = x
			else:
				out.append(Rect2(float(run_start) * 16.0, float(ry) * 16.0, float(run_prev - run_start + 1) * 16.0, 16.0))
				run_start = x
				run_prev = x
		out.append(Rect2(float(run_start) * 16.0, float(ry) * 16.0, float(run_prev - run_start + 1) * 16.0, 16.0))
	return out

func _get_map_terrain() -> Dictionary:
	if _map_terrain_cache.is_empty():
		var solids: Array[Rect2] = _merge_tile_rects(solid_tiles)
		var authored: Array[PackedVector2Array] = []
		for node: Node in find_children("*", "CollisionPolygon2D", true, false):
			var collision := node as CollisionPolygon2D
			if collision.disabled or collision.polygon.size() < 3: continue
			var polygon := PackedVector2Array()
			for point: Vector2 in collision.polygon:
				polygon.append(collision.to_global(point))
			authored.append(polygon)
		var oneways: Array[Rect2] = _merge_tile_rects(oneway_tiles)
		var tracks: Array[Array] = []
		for lf: Dictionary in lifts:
			tracks.append([lf["a"], lf["b"]])
		_map_terrain_cache = {"solid_rects": solids, "authored_polygons": authored, "oneway_rects": oneways, "lift_tracks": tracks}
	var g_rects: Array[Dictionary] = []
	for gref: Dictionary in _gate_records:
		var body: Variant = gref.get("body")
		if is_instance_valid(body):
			g_rects.append({"rect": gref["rect"], "open": not (body as Node2D).visible})
	var out := _map_terrain_cache.duplicate()
	out["gate_rects"] = g_rects
	return out

func _save_progress() -> void:
	Batch34.sync_side_stories(self)
	if not persistence_enabled:
		return
	var saved_echoes := {}
	for tok: String in pending_echoes:
		var ep: Vector2 = pending_echoes[tok]
		saved_echoes[tok] = [ep.x, ep.y]
	Save.write_state({
		"schema_version": 2,
		"beacon_transmit_seconds": beacon_transmit_seconds,
		"checkpoint": checkpoint,
		"flags": flags,
		"discovered": discovered,
		"explored_cells": explored_cells,
		"pending_echoes": saved_echoes,
		"sluice_conductors": _sluice_conductors,
		"day_seconds": day_seconds,
		"hp": player.hp,
		"max_hp": player.max_hp,
		"heal_charges": player.heal_charges,
		"energy": player.energy,
		"rewind_cooldown": player.rewind.cooldown,
		"weapon": player.weapon_id,
		"capacity": player.capacity,
		"weapon_states": _weapon_snapshot(),
		"released_echoes": player.released,
	}, save_path, _valid_save)

func _all_checkpoints() -> Array:
	var ids: Array = BENCHES.duplicate()
	for cp: String in V4_CHECKPOINTS:
		if not ids.has(cp):
			ids.append(cp)
	return ids

func _valid_save(data: Dictionary) -> bool:
	return SaveValidator.validate(data, _all_checkpoints())

func _weapon_snapshot() -> Dictionary:
	var states: Dictionary = player.weapon_states.duplicate(true)
	states[player.weapon_id] = {"heat":player.heat,"locked":player.overheated,"since":player.since_shot,"cooling":player.weapon_cooling}
	return states

func _load_progress() -> void:
	var data := Save.read_state(save_path, _valid_save)
	if data.is_empty():
		return
	flags = data.get("flags", {})
	rewind_trials.clear()
	beacon_transmit_seconds = float(data.get("beacon_transmit_seconds",5.0))
	discovered = data.get("discovered", {})
	explored_cells = data.get("explored_cells", {})
	var raw_echoes: Variant = data.get("pending_echoes", {})
	if raw_echoes is Dictionary:
		pending_echoes.clear()
		for tok: String in raw_echoes:
			var arr: Variant = raw_echoes[tok]
			if arr is Array and arr.size() >= 2:
				pending_echoes[tok] = Vector2(float(arr[0]), float(arr[1]))
	var raw_sluice: Variant = data.get("sluice_conductors", [false, false, false])
	if raw_sluice is Array and raw_sluice.size() == 3:
		_sluice_conductors = [bool(raw_sluice[0]), bool(raw_sluice[1]), bool(raw_sluice[2])]
	checkpoint = str(data.get("checkpoint", "TOW-MEM"))
	day_seconds = float(data.get("day_seconds", 420.0))
	player.max_hp = float(data.get("max_hp", 100.0))
	player.hp = float(data.get("hp", player.max_hp))
	player.heal_charges = int(data.get("heal_charges", 3))
	player.energy = float(data.get("energy", 60.0))
	player.capacity = float(data.get("capacity",100.0))
	player.rewind.cooldown = float(data.get("rewind_cooldown", 0.0))
	_equip_weapon(str(data.get("weapon", "RIF01")))
	player.weapon_states = data.get("weapon_states",{}).duplicate(true)
	var active_heat: Dictionary = player.weapon_states.get(player.weapon_id,{})
	if not active_heat.is_empty():
		player.heat = active_heat.get("heat",0.0)
		player.overheated = active_heat.get("locked",false)
		player.since_shot = active_heat.get("since",10.0)
	player.released = data.get("released_echoes",{}).duplicate(true)
	_sync_player_upgrades()
	_apply_world_gates()

func _sync_player_upgrades() -> void:
	## Idempotently recomputes permanent HP/EE caps and BP01..BP06 combat modifiers without compounding or free healing.
	var hp_bonus := 0.0
	for shd_key: String in ["GOT_SHD01", "GOT_SHD02"]:
		if flags.get(shd_key, false):
			hp_bonus += 20.0
	for hp_key: String in ["GOT_HP01", "GOT_HP02", "GOT_HP03", "GOT_HP04"]:
		if flags.get(hp_key, false):
			hp_bonus += 10.0
	player.max_hp = minf(200.0, 100.0 + hp_bonus)
	player.hp = clampf(player.hp, 0.0, player.max_hp)
	var cap_bonus := 0.0
	for bp_cap_key: String in ["BP01", "BP02", "BP03"]:
		if flags.get(bp_cap_key, false):
			cap_bonus += 10.0
	if flags.get("BP05", false):
		cap_bonus += 20.0
	player.capacity = minf(160.0, 100.0 + cap_bonus)
	player.energy = clampf(player.energy, 0.0, player.capacity)
	player.sync_upgrades(flags)

func _equip_weapon(id: String) -> void:
	## Equip a primary weapon and preserve earned BP01..BP06 bonuses deterministically without compounding.
	player.sync_upgrades(flags)
	player.equip(id)
