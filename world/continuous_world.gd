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
	"TOW-GUILD":    {"pos": Vector2(440, 282),   "name": "Guild Hall",             "region": "Guild Town"},
	"TOW-YARD":     {"pos": Vector2(780, 282),   "name": "Artificer Terrace",      "region": "Guild Town"},
	"OUT-TRAIL":    {"pos": Vector2(1260, 282),  "name": "Trailhead Shelter",      "region": "Outer Wilds"},
	"OUT-BROOK":    {"pos": Vector2(1900, 282),  "name": "Brook Crossing",         "region": "Outer Wilds"},
	"OUT-BELL":     {"pos": Vector2(2420, 282),  "name": "Bell Overlook",          "region": "Outer Wilds"},
	"OUT-AQUA":     {"pos": Vector2(2920, 282),  "name": "Broken Aqueduct",        "region": "Outer Wilds"},
	"HUN-TRAIL":    {"pos": Vector2(3380, 282),  "name": "Hunter Trail",           "region": "Hunter's Reach"},
	"HUN-TOWER":    {"pos": Vector2(4080, 68),   "name": "Skyhunt Tower",          "region": "Hunter's Reach"},
	"CAM-SHELTER":  {"pos": Vector2(4820, 282),  "name": "Camp Shelter",           "region": "Survey Camp"},
	"CAM-SURVEY":   {"pos": Vector2(5460, 282),  "name": "Survey Overlook",        "region": "Survey Camp"},
	"SLU-GALLERY":  {"pos": Vector2(6120, 542),  "name": "Conductor Gallery",      "region": "Echo Sluice"},
	"SLU-BRIDGE":   {"pos": Vector2(6740, 542),  "name": "Main Sluice Bridge",     "region": "Echo Sluice"},
	"SLU-REST":     {"pos": Vector2(7340, 542),  "name": "Warden Rest",            "region": "Echo Sluice"},
	"SLU-COURT":    {"pos": Vector2(7760, 542),  "name": "Warden Court",           "region": "Echo Sluice"},
	"ROT-CANOPY":   {"pos": Vector2(9050, 220),  "name": "Great Root Canopy",      "region": "Rootspan"},
	"ROT-GARDEN":   {"pos": Vector2(9960, 282),  "name": "Forgotten Water Garden", "region": "Rootspan"},
	"REL-WORK":     {"pos": Vector2(10900, 282), "name": "Relic Workshop",         "region": "Reliquary Works"},
	"GAT-APPROACH": {"pos": Vector2(17400, 282), "name": "Gate Approach",          "region": "Final Approach"},
	"GAT-CORE":     {"pos": Vector2(17900, 282), "name": "Broken Gate Core",       "region": "Warp-Broken Gate"},
}

const BENCHES := [
	"TOW-MEM", "TOW-YARD", "OUT-TRAIL", "OUT-AQUA", "HUN-TRAIL",
	"CAM-SHELTER", "SLU-REST", "ROT-CANOPY", "ROT-GARDEN", "REL-WORK",
	"SUR-VAULT", "SIL-GALLERY", "REW-SANCTUM", "GAT-APPROACH",
]
const SLUICE_PLINTHS := [Vector2(6020, 542), Vector2(6200, 542), Vector2(6380, 542)]

## Survey Camp map alignment markers (x=4720..5520). Aligning all 3 sets MAP_ALIGNED (P02).
const ARCHIVE_MARKERS := [Vector2(4720, 282), Vector2(5080, 282), Vector2(5520, 282)]

## Survey Vault P04 Archive Plates (Receiver -> Archive -> Anchor) before SURVEY_VAULT at x=11400.
## Spaced >=50px from Fold Latch (11220) and SUR-VAULT Bench (11400).
## Must be activated in order; activating out of order resets local progress cleanly.
const SURVEY_VAULT_PLATES := [Vector2(11270, 282), Vector2(11310, 282), Vector2(11350, 282)]

## Rewind training pedestals inside Rewind Sanctuary (solid ground x=15040..15680).
## Triggering all 3 after REWIND_ACQUIRED completes P09 and sets REWIND_TRAINED.
const REWIND_TRAINING_SPOTS := [Vector2(15480, 282), Vector2(15550, 282), Vector2(15620, 282)]

var solid_tiles: TileMapLayer
var oneway_tiles: TileMapLayer
var decor_tiles: TileMapLayer
var backdrop: BiomeBackdrop
var tint: CanvasModulate
var player: CharacterBody2D
var camera: FollowCamera
var hud: MetroidvaniaHUD

var flags: Dictionary = {}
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

var _archive_markers_activated: Array[bool] = [false, false, false]
var _vault_plate_step: int = 0
var _rewind_training_done: Array[bool] = [false, false, false]
var _brook_bridge: StaticBody2D
var _maintenance_gate: StaticBody2D
var _sluice_bridge: StaticBody2D
var _warden_gate: StaticBody2D
var _fold_shutter: StaticBody2D
var _sluice_conductors: Array[bool] = [false, false, false]
var _pause_panel: PanelContainer
var _modal_panel: PanelContainer
var _modal_label: Label
var _map_view: Control
var story_sequence: CanvasLayer
var stories_enabled: bool = true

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
	PlatformInput.new_run_requested = false

	player.position = _landmark_pos(checkpoint)
	player.spawn = player.position
	player.rewind_unlocked = flags.get("REWIND_ACQUIRED", false)

	player.shot.connect(_on_player_shot)
	player.blade_directed.connect(_on_player_blade)
	player.died.connect(_on_player_died)
	player.landed.connect(func(spd: float) -> void:
		if spd > 280.0:
			camera.add_trauma(0.15))

	_apply_world_gates()
	_spawn_world_pickups()
	_spawn_world_enemies()
	_build_ui()
	for device: Dictionary in END_DEVICES:
		var label := Label.new()
		label.text = "E: "+str(device.label)
		label.position = device.at+Vector2(-40,-70-24*END_DEVICES.find(device))
		label.add_theme_font_size_override("font_size",10)
		add_child(label)
	if checkpoint == "TOW-MEM":
		play_story("CIN01_TOWN")

func _build_world_geometry() -> void:
	# Left world boundary (right boundary is at X=18400 in continuous_regions_ext.gd)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(-32, -480, 32, 1980), 0)

	var opening: Dictionary = preload("res://world/authored/opening_builder.gd").build(self)
	_maintenance_gate = opening.maintenance_gate
	_brook_bridge = opening.brook_bridge

	# 3. Hunter's Reach & Skyhunt Tower (3200..4640) + Survey Camp (4640..5664) — seamless earth strip
	TilePainter.paint_solid_rect(solid_tiles, Rect2(3200, 304, 2464, 512), 0)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(3520, 272, 320, 32), 0)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(3840, 240, 288, 64), 0)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(4128, 272, 240, 32), 0)
	# Vertical Skyhunt Tower walls (48px archway above y=240 floor) + warm timber catwalks
	TilePainter.paint_solid_rect(solid_tiles, Rect2(3952, 48, 32, 144), 0, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(4192, 48, 32, 144), 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(4000, 192), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(4096, 144), 80, 0, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(4000, 96), 176, 0, true)

	# 5. Echo Sluice Cavern Descent (5664..8160, drops to y=560) — subterranean stone
	TilePainter.paint_solid_rect(solid_tiles, Rect2(5600, 432, 64, 384), 1, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(5680, 368), 96, 1, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(5792, 432), 96, 1, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(5680, 496), 96, 1, true)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(5664, 560, 896, 256), 1, true)
	# Sluice Chasm (x=6560..6920)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(6560, 640, 360, 176), 1, true)
	_sluice_bridge = _make_gate(Rect2(6560, 560, 360, 16), Color("5dc6b4"))
	TilePainter.paint_solid_rect(solid_tiles, Rect2(6920, 560, 1240, 256), 1, true)
	_warden_gate = _make_gate(Rect2(7960, 464, 20, 96), Color("70d8c8"))

	# 6. Rootspan Ascent & Canopy (8160..10560)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8128, 496), 96, 1, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8224, 432), 96, 1, true)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8128, 368), 96, 1)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(8256, 304, 2304, 512), 1)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(8864, 240), 160, 1)
	TilePainter.paint_oneway_ledge(oneway_tiles, Vector2(9088, 208), 160, 1)

	# 7. Reliquary Works & Fold Shutter (10560..11200) -> Extended Regions (11200..18400)
	TilePainter.paint_solid_rect(solid_tiles, Rect2(10560, 304, 640, 896), 2, true)
	_fold_shutter = _make_gate(Rect2(10960, 176, 16, 128), Color("73e4d2"))
	_fold_shutter.collision_layer = 16
	RegionsExt.build_extended_terrain(solid_tiles, oneway_tiles, pogo_crystals)
	lifts = RegionsExt.spawn_lifts(self)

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
	return body

func _build_props_and_crystals() -> void:
	var prop_base := "res://Concept art/GandalfHardcore FREE Platformer Assets/"
	var prop_specs := [
		["Large Pine Tree.png", 3320.0, 216.0],
		["Small Tent.png", 3420.0, 272.0],
		["Angel Statue.png", 4080.0, 64.0],
		["Tree3.png", 4460.0, 200.0],
		["Large Tent.png", 4820.0, 240.0],
		["Small Tent.png", 5120.0, 272.0],
		["Tree1.png", 8640.0, 200.0],
		["Tree2.png", 9760.0, 200.0],
	]
	for spec: Array in prop_specs:
		var path: String = prop_base + str(spec[0])
		if ResourceLoader.exists(path):
			var spr := Sprite2D.new()
			spr.texture = load(path)
			spr.position = Vector2(float(spec[1]), float(spec[2]))
			spr.z_index = -3
			add_child(spr)

	# Campfire at Survey Camp shelter + foreground grass across Hunter's Reach & Survey Camp
	var fire_path := prop_base + "Animated Sprites/Campfire sheet.png"
	if ResourceLoader.exists(fire_path):
		var fire := Sprite2D.new()
		fire.texture = load(fire_path)
		fire.region_enabled = true
		fire.region_rect = Rect2(0, 0, 32, 32)
		fire.position = Vector2(4870.0, 288.0)
		fire.z_index = -2
		add_child(fire)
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

	# Ambient wildlife birds that scatter when Aster approaches
	var bird_tex_path := prop_base + "birds1.png"
	var bird_tex: Texture2D = load(bird_tex_path) if ResourceLoader.exists(bird_tex_path) else null
	for bx: float in [290.0, 560.0, 1340.0, 2180.0, 3280.0, 4940.0, 8560.0]:
		var bspr := Sprite2D.new()
		if bird_tex != null:
			bspr.texture = bird_tex
		bspr.position = Vector2(bx, 294.0)
		bspr.z_index = 2
		add_child(bspr)
		wildlife_birds.append({"node": bspr, "home": Vector2(bx, 294.0), "scared": false, "vel": Vector2.ZERO})

	# Destructible Aether Capacitor Crates (unique persistent IDs, no repeat farming)
	var crate_xs := [860.0, 1620.0, 2760.0, 3460.0, 6240.0, 8820.0]
	for idx_c in range(crate_xs.size()):
		var cx: float = crate_xs[idx_c]
		var cid := "CRATE_%02d" % (idx_c + 1)
		if flags.get(cid, false):
			continue
		var cy := 546.0 if cx > 6000.0 and cx < 8000.0 else 290.0
		crates.append({"id": cid, "pos": Vector2(cx, cy), "hp": 2})

	# Pogo crystals over Brook Crossing, Sluice Chasm, and Rootspan Canopy
	for cp: Vector2 in [
		Vector2(1860, 278), Vector2(1980, 278),
		Vector2(6660, 534), Vector2(6800, 534),
		Vector2(8960, 212), Vector2(9160, 180),
	]:
		pogo_crystals.append({"pos": cp, "flash": 0.0})

func _spawn_world_pickups() -> void:
	pickups.clear()
	_add_pickup("SHD01", Vector2(2432, 174), "shard", "Health Shard (+20 Max HP)")
	_add_pickup("SHD02", Vector2(3100, -104), "shard", "Health Shard (+20 Max HP)")
	_add_pickup("WPN01", Vector2(4080, 76), "weapon", "Scatter Repeater (2)")
	_add_pickup("WPN02", Vector2(9160, 188), "weapon", "Aether Lance (3)")
	_add_pickup("WPN03", Vector2(13800, 282), "weapon", "Harmonic Carbine (4)")
	_add_pickup("REWIND_PEDESTAL", Vector2(15440, 282), "rewind", "Echo Rewind Pedestal")

func _add_pickup(id: String, pos: Vector2, kind: String, label: String) -> void:
	if kind == "shard" and flags.get("GOT_" + id, false):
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

	RegionsExt.spawn_extended_enemies(self, player, flags, actors, _on_enemy_defeated)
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
		_toggle_pause()
	if Input.is_action_just_pressed("map"):
		_toggle_map()
	if Input.is_action_just_pressed("interact") and not get_tree().paused:
		_interact()
	if Input.is_action_just_pressed("first"):
		player.equip("RIF01")
	elif Input.is_action_just_pressed("second") and flags.get("OWN_WPN01", false):
		player.equip("WPN01")
	elif Input.is_action_just_pressed("third") and flags.get("OWN_WPN02", false):
		player.equip("WPN02")
	elif Input.is_action_just_pressed("fourth") and flags.get("OWN_WPN03", false):
		player.equip("WPN03")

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
		_update_wildlife(dt)
		_update_beams(dt)
		_update_projectiles(dt)
		_update_hazards(dt)
		_update_crystals(dt)
		_update_prompt()
	hud.update_hud(player, dt)
	queue_redraw()

func _physics_process(dt: float) -> void:
	if get_tree().paused:
		return
	for lf: Dictionary in lifts:
		lf["t"] += dt
		var phase := 0.5 - 0.5 * cos(lf["t"] * TAU / lf["period"])
		lf["body"].position = lf["a"].lerp(lf["b"], phase)

func _update_discovery() -> void:
	var cell_key := "%d,%d" % [int(floor(player.position.x / 160.0)), int(floor(player.position.y / 120.0))]
	explored_cells[cell_key] = true
	for lm_dict: Dictionary in [LANDMARKS, RegionsExt.EXTRA_LANDMARKS]:
		for id: String in lm_dict:
			var lm: Dictionary = lm_dict[id]
			if player.position.distance_to(lm["pos"]) < 130.0:
				if not discovered.has(id):
					discovered[id] = true
				if lm["region"] != current_region:
					current_region = lm["region"]
					hud.show_zone(current_region)

func _landmark_pos(id: String) -> Vector2:
	if LANDMARKS.has(id):
		return LANDMARKS[id]["pos"]
	if RegionsExt.EXTRA_LANDMARKS.has(id):
		return RegionsExt.EXTRA_LANDMARKS[id]["pos"]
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
		for idx in range(SLUICE_PLINTHS.size()):
			if not _sluice_conductors[idx] and player.position.distance_to(SLUICE_PLINTHS[idx]) < 36.0:
				msg = "[E] Align Sluice Conductor %d/3" % (idx + 1)
				break
	if msg.is_empty() and not flags.get("MAP_ALIGNED", false):
		for idx in range(ARCHIVE_MARKERS.size()):
			if not _archive_markers_activated[idx] and player.position.distance_to(ARCHIVE_MARKERS[idx]) < 44.0:
				var done := _archive_markers_activated.count(true)
				msg = "[E] Calibrate Survey Marker %d/3" % (done + 1)
				break
	if msg.is_empty() and not flags.get("ARCHIVE_ALIGNED", false):
		const PLATE_NAMES := ["Receiver", "Archive", "Anchor"]
		for idx in range(SURVEY_VAULT_PLATES.size()):
			if player.position.distance_to(SURVEY_VAULT_PLATES[idx]) < 36.0 and idx >= _vault_plate_step:
				msg = "[E] Align Vault Plate: %s (%d/3)" % [PLATE_NAMES[idx], _vault_plate_step + 1]
				break
	if msg.is_empty() and flags.get("REWIND_ACQUIRED", false) and not flags.get("REWIND_TRAINED", false):
		for idx in range(REWIND_TRAINING_SPOTS.size()):
			if not _rewind_training_done[idx] and player.position.distance_to(REWIND_TRAINING_SPOTS[idx]) < 44.0:
				var done := _rewind_training_done.count(true)
				msg = "[E] Practice Echo Rewind — Step %d/3" % (done + 1)
				break
	if msg.is_empty() and player.position.distance_to(Vector2(11220, 282)) < 44.0 and not flags.get("M16_LATCH", false):
		msg = "[E] Trigger Fold Latch (then Rewind [F] past shutter)"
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
			if not _sluice_conductors[idx] and player.position.distance_to(SLUICE_PLINTHS[idx]) < 36.0:
				_sluice_conductors[idx] = true
				_sfx("pickup")
				_burst(SLUICE_PLINTHS[idx], Color("5ef2d6"), 10)
				if _sluice_conductors[0] and _sluice_conductors[1] and _sluice_conductors[2]:
					flags["SLUICE_OPEN"] = true
					_apply_world_gates()
					hud.show_zone("Sluice Bridge Restored")
				_save_progress()
				return
	if player.position.distance_to(Vector2(11220, 282)) < 44.0 and not flags.get("M16_LATCH", false):
		flags["M16_LATCH"] = true
		_sfx("pickup")
		hud.show_zone("Fold Latch Active — Press F to Rewind")
		return
	# Survey Camp map alignment markers (P02)
	if not flags.get("MAP_ALIGNED", false):
		for idx in range(ARCHIVE_MARKERS.size()):
			if not _archive_markers_activated[idx] and player.position.distance_to(ARCHIVE_MARKERS[idx]) < 44.0:
				_archive_markers_activated[idx] = true
				_sfx("pickup")
				_burst(ARCHIVE_MARKERS[idx], Color("ffe0a0"), 8)
				var done := _archive_markers_activated.count(true)
				if done >= 3:
					flags["MAP_ALIGNED"] = true
					_save_progress()
					hud.show_zone("Survey Map Aligned — Hydraulic route charted")
				else:
					hud.show_zone("Marker %d/3 calibrated" % done)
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
						_save_progress()
						hud.show_zone("Survey Archive Aligned — Vault record unlocked")
					else:
						hud.show_zone("Vault plate %d/3 aligned" % _vault_plate_step)
				else:
					_vault_plate_step = 0
					hud.show_zone("Sequence mismatch — align Receiver → Archive → Anchor")
				return
	# Rewind training pedestals — sets REWIND_TRAINED once all 3 are triggered
	if flags.get("REWIND_ACQUIRED", false) and not flags.get("REWIND_TRAINED", false):
		for idx in range(REWIND_TRAINING_SPOTS.size()):
			if not _rewind_training_done[idx] and player.position.distance_to(REWIND_TRAINING_SPOTS[idx]) < 44.0:
				_rewind_training_done[idx] = true
				_sfx("pickup")
				_burst(REWIND_TRAINING_SPOTS[idx], Color("aef9eb"), 10)
				var done := _rewind_training_done.count(true)
				if done >= 3:
					flags["REWIND_TRAINED"] = true
					_save_progress()
					hud.show_zone("Echo Rewind Training Complete")
				else:
					hud.show_zone("Training step %d/3 — keep practising" % done)
				return

func _collect_pickup(p: Dictionary) -> void:
	match p["kind"]:
		"shard":
			flags["GOT_" + p["id"]] = true
			player.max_hp += 20.0
			player.hp = player.max_hp
			_sfx("pickup")
		"weapon":
			flags["OWN_" + p["id"]] = true
			player.equip(p["id"])
			_sfx("pickup")
		"rewind":
			flags["REWIND_ACQUIRED"] = true
			player.rewind_unlocked = true
			_sfx("rewind")
			hud.show_zone("Echo Rewind Acquired [F]")
			play_story("ECHO_REWIND")
	_save_progress()

func _apply_world_gates() -> void:
	_set_gate_open(_brook_bridge, not flags.get("BRIDGE_OPEN", false))
	_set_gate_open(_maintenance_gate, flags.get("BRIDGE_OPEN", false))
	_set_gate_open(_sluice_bridge, not flags.get("SLUICE_OPEN", false))
	_set_gate_open(_warden_gate, flags.get("B01_DEFEATED", false))

func _set_gate_open(gate: StaticBody2D, open: bool) -> void:
	if not is_instance_valid(gate):
		return
	gate.visible = not open
	for child in gate.get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", open)

func _on_player_shot(origin: Vector2, dir: Vector2) -> void:
	projectiles.append({"pos": origin + dir * 12.0, "vel": dir * 420.0, "life": 0.9, "dmg": player.weapon_damage})

func _on_player_blade(origin: Vector2, aim_dir: Vector2) -> void:
	var hit_center := origin + aim_dir * 26.0
	var hit_any := false
	for c: Dictionary in pogo_crystals:
		if c["pos"].distance_to(hit_center) < 32.0:
			c["flash"] = 0.25
			hit_any = true
			if aim_dir.y > 0.5:
				player.pogo_bounce()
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
	for a: CharacterBody2D in actors:
		if not is_instance_valid(a):
			continue
		if a.global_position.distance_to(hit_center) < 42.0:
			var ray := PhysicsRayQueryParameters2D.create(origin, a.global_position, 1)
			ray.exclude = [player.get_rid(), a.get_rid()]
			if not space.intersect_ray(ray).is_empty():
				continue
			var push := signf(a.global_position.x - origin.x) * 140.0
			if a.has_method("hit"):
				a.call("hit", 18.0, push)
			hit_any = true
			if aim_dir.y > 0.5:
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
			for a: CharacterBody2D in actors:
				if is_instance_valid(a) and a.global_position.distance_to(pr["pos"]) < 24.0:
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
				player.damage(h["dmg"])
				camera.add_trauma(0.35)
		if h["life"] <= 0.0:
			hazards.remove_at(i)

func _update_crystals(dt: float) -> void:
	for c: Dictionary in pogo_crystals:
		c["flash"] = maxf(0.0, c["flash"] - dt)

func _update_wildlife(dt: float) -> void:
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
			if node.modulate.a <= 0.0:
				node.hide()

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
	_burst(at, Color("b6f3e2"), 24)
	camera.add_trauma(0.55)
	_apply_world_gates()
	_save_progress()
	if token == "B06":
		hud.show_zone("Fold Guardian Defeated — Inspect Broken Gate [E]")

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
	# Draw Sanctuary Benches
	for id: String in BENCHES:
		var p: Vector2 = _landmark_pos(id)
		draw_rect(Rect2(p + Vector2(-14, 4), Vector2(28, 6)), Color("738f99"))
		draw_rect(Rect2(p + Vector2(-10, -2), Vector2(20, 6)), Color("56cdc4") if checkpoint == id else Color("496670"))
	# Draw 3 Physical Sluice Conductor Plinths
	for idx in range(SLUICE_PLINTHS.size()):
		var sp: Vector2 = SLUICE_PLINTHS[idx]
		var lit: bool = _sluice_conductors[idx] or bool(flags.get("SLUICE_OPEN", false))
		draw_rect(Rect2(sp + Vector2(-8, -14), Vector2(16, 28)), Color("324854"))
		draw_circle(sp + Vector2(0, -10), 5.0, Color("5ef2d6") if lit else Color("d9825b"))
	# Draw 3 Archive Survey Markers in Survey Camp
	if not flags.get("MAP_ALIGNED", false):
		for idx in range(ARCHIVE_MARKERS.size()):
			var ap: Vector2 = ARCHIVE_MARKERS[idx]
			var active: bool = _archive_markers_activated[idx]
			draw_rect(Rect2(ap + Vector2(-6, -20), Vector2(12, 36)), Color("4a3820"))
			draw_colored_polygon(PackedVector2Array([ap + Vector2(0,-24), ap + Vector2(8,-16), ap + Vector2(0,-12), ap + Vector2(-8,-16)]),
				Color("ffe0a0") if active else Color("806040"))
	# Draw 3 Ordered Archive Plates in Survey Vault (P04)
	if not flags.get("ARCHIVE_ALIGNED", false):
		for idx in range(SURVEY_VAULT_PLATES.size()):
			var vp: Vector2 = SURVEY_VAULT_PLATES[idx]
			var lit_plate: bool = idx < _vault_plate_step
			draw_rect(Rect2(vp + Vector2(-8, -14), Vector2(16, 28)), Color("263945"))
			draw_circle(vp + Vector2(0, -10), 4.5, Color("5ef2d6") if lit_plate else Color("7994a0"))
	# Draw 3 Rewind Training Pedestals in Rewind Sanctuary
	if flags.get("REWIND_ACQUIRED", false) and not flags.get("REWIND_TRAINED", false):
		for idx in range(REWIND_TRAINING_SPOTS.size()):
			var rp: Vector2 = REWIND_TRAINING_SPOTS[idx]
			var done: bool = _rewind_training_done[idx]
			draw_rect(Rect2(rp + Vector2(-8, -16), Vector2(16, 28)), Color("1a3040"))
			draw_circle(rp + Vector2(0, -12), 6.0, Color("aef9eb") if done else Color("336655"))
	# Draw Broken Gate Emergency Beacon
	var bp := Vector2(18160, 282)
	draw_rect(Rect2(bp + Vector2(-12, -24), Vector2(24, 40)), Color("425b68"))
	draw_circle(bp + Vector2(0, -16), 6.0, Color("6ef2d6") if flags.get("SIGNAL_SENT", false) else (Color("f6d57a") if flags.get("B06_DEFEATED", false) else Color("664444")))
	# Draw Pogo Crystals
	for c: Dictionary in pogo_crystals:
		var col := Color.WHITE if c["flash"] > 0.0 else Color("5ef2d6")
		var p: Vector2 = c["pos"]
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, -12), p + Vector2(9, 0), p + Vector2(0, 12), p + Vector2(-9, 0)]), col)
	# Draw Pickups & Pending Echoes
	for pk: Dictionary in pickups:
		var p: Vector2 = pk["pos"]
		draw_circle(p, 8.0, Color("f6d57a") if pk["kind"] == "weapon" else Color("6ef2d6"))
	for tok: String in pending_echoes:
		draw_circle(pending_echoes[tok], 7.0, Color("9cf8e8"))
	# Draw Destructible Aether Crates
	for cr: Dictionary in crates:
		var p: Vector2 = cr["pos"]
		draw_rect(Rect2(p + Vector2(-10, -10), Vector2(20, 20)), Color("6d533b"))
		draw_rect(Rect2(p + Vector2(-8, -8), Vector2(16, 16)), Color("8f6f4f"))
		draw_line(p + Vector2(-7, -7), p + Vector2(7, 7), Color("56cdc4"), 1.5)
	# Draw Echo Release Beams
	for bm: Dictionary in release_beams:
		var alpha: float = clampf(bm["life"] / 0.65, 0.0, 1.0)
		var p: Vector2 = bm["pos"]
		draw_line(p, p + Vector2(0, -180.0 * (1.0 - alpha) - 40.0), Color(0.55, 0.98, 0.90, alpha), 3.0)
	# Draw Projectiles & Hazards
	for pr: Dictionary in projectiles:
		draw_circle(pr["pos"], 3.5, Color("aef9eb"))
	for h: Dictionary in hazards:
		var col := Color(0.95, 0.65, 0.25, 0.45) if h["delay"] > 0.0 else Color("ff5c6c")
		var kind: String = str(h.get("kind", "wave"))
		var p: Vector2 = h["pos"]
		var r: float = h["radius"]
		if kind == "beam":
			draw_rect(Rect2(p + Vector2(-r, -120), Vector2(r * 2.0, 240.0)), col)
		elif kind == "pool":
			draw_rect(Rect2(p + Vector2(-r, -6), Vector2(r * 2.0, 12.0)), col)
		elif kind == "fold":
			draw_rect(Rect2(p + Vector2(-r, -r), Vector2(r * 2.0, r * 2.0)), col, false, 3.0)
		else:
			draw_circle(p, r, col)

func _build_ui() -> void:
	hud = MetroidvaniaHUD.new()
	add_child(hud)
	hud.map_requested.connect(_toggle_map)
	hud.pause_requested.connect(_toggle_pause)
	hud.journal_requested.connect(func() -> void:
		_show_modal("Expedition Log", "Region: %s\nCheckpoint: %s\nRewind: %s" % [current_region, checkpoint, "Unlocked [F]" if player.rewind_unlocked else "Locked"]))
	hud.inventory_requested.connect(_open_inventory)

	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)

	_pause_panel = PanelContainer.new()
	_pause_panel.position = Vector2(220, 120)
	_pause_panel.size = Vector2(200, 120)
	_pause_panel.hide()
	var box := VBoxContainer.new()
	for label_txt: String in ["Resume", "Title Screen"]:
		var btn := Button.new()
		btn.text = label_txt
		btn.pressed.connect(func() -> void:
			if label_txt == "Resume":
				_toggle_pause()
			else:
				get_tree().paused = false
				PlatformInput.release_actions()
				get_tree().change_scene_to_file("res://ui/title.tscn"))
		box.add_child(btn)
	_pause_panel.add_child(box)
	layer.add_child(_pause_panel)

	_modal_panel = PanelContainer.new()
	_modal_panel.position = Vector2(140, 100)
	_modal_panel.size = Vector2(360, 150)
	_modal_panel.hide()
	var mbox := VBoxContainer.new()
	_modal_label = Label.new()
	_modal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mbox.add_child(_modal_label)
	var close_btn := Button.new()
	close_btn.text = "Continue"
	close_btn.pressed.connect(func() -> void:
		_modal_panel.hide()
		get_tree().paused = false)
	mbox.add_child(close_btn)
	_modal_panel.add_child(mbox)
	layer.add_child(_modal_panel)

	_map_view = WorldMap.new()
	_map_view.set_anchors_preset(Control.PRESET_FULL_RECT)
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

func _show_modal(title: String, body: String) -> void:
	for child: Node in _modal_panel.get_child(0).get_children():
		if child.has_meta("gear_choice"):
			child.get_parent().remove_child(child)
			child.queue_free()
	_modal_label.text = title + "\n\n" + body
	_modal_panel.show()
	get_tree().paused = true

func _open_inventory() -> void:
	_show_modal("Gear", "Choose an owned primary. Each weapon retains its heat.")
	var first: Button
	for id: String in ["RIF01","WPN01","WPN02","WPN03"]:
		if id != "RIF01" and not flags.get("OWN_"+id,false):
			continue
		var button := Button.new()
		button.text = id + (" · equipped" if player.weapon_id == id else "")
		button.set_meta("gear_choice",true)
		var selected: String = id
		button.pressed.connect(func() -> void:
			player.equip(selected)
			_save_progress()
			_open_inventory())
		_modal_panel.get_child(0).add_child(button)
		if first == null: first = button
	if first != null: first.grab_focus()

func _toggle_pause() -> void:
	var paused := not _pause_panel.visible
	_pause_panel.visible = paused
	get_tree().paused = paused

func _toggle_map() -> void:
	if _map_view.visible:
		_map_view.hide()
		get_tree().paused = false
	else:
		var all_lm := LANDMARKS.duplicate()
		all_lm.merge(RegionsExt.EXTRA_LANDMARKS)
		_map_view.configure_map(explored_cells, all_lm, BENCHES, discovered, player.position, checkpoint)
		_map_view.show()
		get_tree().paused = true

func _save_progress() -> void:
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

func _valid_save(data: Dictionary) -> bool:
	return SaveValidator.validate(data, BENCHES)

func _weapon_snapshot() -> Dictionary:
	var states: Dictionary = player.weapon_states.duplicate(true)
	states[player.weapon_id] = {"heat":player.heat,"locked":player.overheated,"since":player.since_shot,"cooling":player.weapon_cooling}
	return states

func _load_progress() -> void:
	var data := Save.read_state(save_path, _valid_save)
	if data.is_empty():
		return
	flags = data.get("flags", {})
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
	player.equip(str(data.get("weapon", "RIF01")))
	player.weapon_states = data.get("weapon_states",{}).duplicate(true)
	var active_heat: Dictionary = player.weapon_states.get(player.weapon_id,{})
	if not active_heat.is_empty():
		player.heat = active_heat.get("heat",0.0)
		player.overheated = active_heat.get("locked",false)
		player.since_shot = active_heat.get("since",10.0)
	player.released = data.get("released_echoes",{}).duplicate(true)
