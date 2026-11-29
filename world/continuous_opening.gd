extends Node2D

# Authored terrain coordinates are pixels, independent of the discovery atlas.
const Player = preload("res://actors/player/player.gd")
const Save = preload("res://systems/slice_save.gd")
const CampaignState = preload("res://systems/campaign_state.gd")
var campaign_state = CampaignState.new()
const SAVE_PATH := "user://aster_continuous_pilot_v1.json"
const POINTS := {
	"TOW-MEM": [Vector2(100, 282), "Release Square"],
	"TOW-GUILD": [Vector2(450, 282), "Guild Hall"],
	"TOW-YARD": [Vector2(750, 282), "Artificer Terrace"],
	"TOW-EXIT": [Vector2(1000, 282), "East Road"],
	"OUT-TRAIL": [Vector2(1250, 282), "Trailhead Shelter"],
	"OUT-BROOK": [Vector2(1750, 282), "Brook Crossing"],
	"OUT-BELL": [Vector2(2400, 282), "Bell Overlook"],
	"OUT-AQUA": [Vector2(2920, 282), "Broken Aqueduct"],
	"HUN-TRAIL": [Vector2(3380, 282), "Hunter Trail"],
	"HUN-SPLIT": [Vector2(3720, 250), "Split Walk"],
	"HUN-TOWER": [Vector2(4000, 218), "Skyhunt Tower"],
	"HUN-FRACT": [Vector2(4240, 250), "Fracture Crossing"],
	"HUN-DESC": [Vector2(4550, 282), "Camp Descent"],
	"CAM-SHELTER": [Vector2(4800, 282), "Camp Shelter"],
	"CAM-TENT": [Vector2(5100, 282), "Map Tent"],
	"CAM-SURVEY": [Vector2(5400,282), "Survey platform"],
	"SLU-GALLERY": [Vector2(6100,282), "Conductor Gallery"],
	"SLU-BRIDGE": [Vector2(6700,282), "Main Sluice Bridge"],
	"SLU-REST": [Vector2(7480,282), "Warden Rest"],
	"SLU-COURT": [Vector2(7960,282), "Warden Court"],
	"ROT-APPROACH": [Vector2(8520,282), "Rootspan Approach"],
	"ROT-BRIDGE": [Vector2(8900,282), "Root Bridge"],
	"ROT-CANOPY": [Vector2(9400,218), "Great Root Canopy"],
	"ROT-GARDEN": [Vector2(10000,282), "Forgotten Water Garden"],
	"ROT-EAST": [Vector2(10300,282), "Foundry Footbridge"],
	"REL-WORK": [Vector2(10500,250), "Workshop"],
	"REL-RELAY": [Vector2(11000,250), "Service Relay"],
	"REL-DRAIN": [Vector2(11800,250), "Archive Service Road"]}
var warp_occurred: bool = false
var surface_cut: StaticBody2D
var player: CharacterBody2D
var camera: Camera2D
var discovered: Dictionary = {}
var flow_restored: bool = false
var checkpoint: String = "TOW-MEM"
var persistence_enabled: bool = true
var bridge: StaticBody2D
var shortcut: StaticBody2D
var hud: Label
var map_panel: Control
var day_seconds: float = 480.0
var tint: CanvasModulate
var combat_enabled: bool = true
var stories_enabled: bool = true
var story_sequence: CanvasLayer
var warden_arena: Node2D
var enemy: CharacterBody2D
var pending_echo: Dictionary = {}
var released_echoes: Dictionary = {}
var echo_marker: Label
const ENEMY_TOKEN := "OUT-AQUA-FORAGER-01"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.set_default_clear_color(Color("203a4b"))
	# Broad supported terrain, shallow brook recovery deck, then stepped aqueduct.
	solid(Rect2(0, 300, 1800, 80))
	solid(Rect2(1800, 360, 240, 40))
	solid(Rect2(2040, 300, 1160, 80))
	solid(Rect2(-32, -150, 32, 550))
	solid(Rect2(3200, 300, 2200, 100))
	# Hunter lookout terraces rise with the cliff; the lower service trail remains
	# visible beneath them. Required rises are 32px, below a single jump's apex.
	solid(Rect2(3500, 268, 350, 32))
	solid(Rect2(3850, 236, 300, 64))
	solid(Rect2(4150, 268, 250, 32))
	var sluice = load("res://world/continuous_sluice.gd").new()
	sluice.game = self
	add_child(sluice)
	surface_cut = solid(Rect2(3180, -300, 24, 750))
	# Recovery stairs let a failed bridge jump return to either bank.
	solid(Rect2(1800, 330, 48, 30))
	solid(Rect2(1992, 330, 48, 30))
	bridge = solid(Rect2(1800, 300, 240, 12))
	# Optional elevated maintenance loop. Main path never needs wall movement.
	for step in range(4):
		solid(Rect2(700 + step * 80, 268 - step * 32, 80, 12), true)
	solid(Rect2(1020, 172, 480, 12), true)
	shortcut = solid(Rect2(1180, 116, 16, 56))
	for step in range(4):
		solid(Rect2(1500 + step * 72, 172 + step * 32, 72, 12), true)
	tint = CanvasModulate.new()
	add_child(tint)
	player = Player.new()
	player.process_mode = Node.PROCESS_MODE_PAUSABLE
	player.set_meta("rewind_domain_id", "eldara-opening")
	player.set_meta("rewind_safe_bounds", Rect2(16, -140, 11968, 550))
	add_child(player)
	player.position = POINTS[checkpoint][0]
	player.spawn = player.position
	player.died.connect(_restore_checkpoint)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.limit_left = 0
	camera.limit_right = 12000
	camera.limit_top = -100
	camera.limit_bottom = 420
	camera.drag_horizontal_enabled = true
	camera.drag_horizontal_offset = 0.0
	player.add_child(camera)
	camera.make_current()
	if persistence_enabled:
		load_progress()
	apply_flow()
	make_ui()
	player.shot.connect(_shoot)
	player.blade.connect(_blade)
	spawn_enemy()
	warden_arena = load("res://world/continuous_warden.gd").new()
	warden_arena.game = self
	add_child(warden_arena)
	var rootspan = load("res://world/continuous_rootspan.gd").new()
	rootspan.game = self
	add_child(rootspan)
	echo_marker = Label.new()
	echo_marker.text = "E: capture and safely release Echo"
	echo_marker.add_theme_font_size_override("font_size", 11)
	add_child(echo_marker)
	story_sequence = load("res://systems/story_sequence.gd").new()
	story_sequence.layer = 20
	story_sequence.sequence_finished.connect(_on_story_finished)
	add_child(story_sequence)
	var touch: CanvasLayer = load("res://ui/touch_controls.gd").new()
	touch.expanded = true
	add_child(touch)
	play_story("CIN01_TOWN")

func play_story(scene_id: String) -> bool:
	if not stories_enabled or story_sequence.busy or not story_sequence.scenes.has(scene_id):
		return false
	var flag: String = story_sequence.scenes[scene_id].get("complete_flag", "")
	if not flag.is_empty() and campaign_state.flags.get(flag, false):
		return false
	return story_sequence.play(scene_id)

func _on_story_finished(_id: String, flags: Dictionary) -> void:
	for key: String in flags:
		campaign_state.flags[key] = flags[key]
	save_progress()

func solid(rect: Rect2, one_way: bool = false) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.position
	body.collision_layer = 8 if one_way else 1
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collision.shape = shape
	collision.position = rect.size / 2
	collision.one_way_collision = one_way
	body.add_child(collision)
	var visible_shape := Polygon2D.new()
	visible_shape.polygon = PackedVector2Array([Vector2.ZERO, Vector2(rect.size.x, 0), rect.size, Vector2(0, rect.size.y)])
	visible_shape.color = Color("718c88") if not one_way else Color("b79c68")
	body.add_child(visible_shape)
	add_child(body)
	return body

func make_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(10, 8)
	hud.add_theme_font_size_override("font_size", 12)
	layer.add_child(hud)
	map_panel = load("res://ui/continuous_terrain_map.gd").new()
	map_panel.position = Vector2(50, 60)
	map_panel.size = Vector2(540, 240)
	map_panel.close_requested.connect(func() -> void:
		map_panel.hide()
		get_tree().paused = false
		PlatformInput.release_actions())
	map_panel.hide()
	layer.add_child(map_panel)
	for id: String in POINTS:
		var label := Label.new()
		label.text = str(POINTS[id][1])
		label.position = POINTS[id][0] + Vector2(-50, -70)
		label.add_theme_font_size_override("font_size", 13)
		add_child(label)
	var valve := Label.new()
	valve.text = "E: route water through service bypass\nBridge and maintenance gate share this pressure line"
	valve.position = Vector2(1450, 215)
	valve.add_theme_font_size_override("font_size", 11)
	add_child(valve)

func _process(dt: float) -> void:
	if is_instance_valid(story_sequence) and story_sequence.busy:
		return
	if is_instance_valid(PlatformInput.controls_menu) or get_tree().root.has_node("AccessibilityMenu"):
		return
	if Input.is_action_just_pressed("map") or Input.is_action_just_pressed("pause"):
		map_panel.visible = not map_panel.visible
		get_tree().paused = map_panel.visible
		PlatformInput.release_actions()
		map_panel.configure(discovered, POINTS, player.position, flow_restored)
	if get_tree().paused:
		return
	if not warp_occurred and player.position.x > 4180:
		warp_occurred = true
		# The passage to the surface is lost, but the sanctuary-side trail stays
		# traversable. Move the recovery anchor before committing this world change.
		checkpoint = "HUN-TRAIL"
		player.spawn = POINTS[checkpoint][0]
		apply_flow()
		save_progress()
		if play_story("ECHO_WARP"):
			return
	if is_instance_valid(enemy):
		enemy.set_physics_process(absf(enemy.position.x-player.position.x) < 300)
	if is_instance_valid(echo_marker):
		echo_marker.visible = not pending_echo.is_empty()
		if not pending_echo.is_empty():
			echo_marker.position = Vector2(pending_echo.x, pending_echo.y)-Vector2(80,45)
	day_seconds = fposmod(day_seconds + dt, 1440.0)
	var sun := clampf(sin((day_seconds / 1440.0 - 0.25) * TAU) * 0.5 + 0.5, 0, 1)
	tint.color = Color("45566e").lerp(Color.WHITE, sun)
	for id: String in POINTS:
		if player.position.distance_to(POINTS[id][0]) < 90:
			discovered[id] = true
	if Input.is_action_just_pressed("interact"):
		if player.position.distance_to(POINTS["TOW-GUILD"][0]) < 65 and play_story("GUILD_BRIEFING"):
			return
		if player.position.distance_to(POINTS["TOW-YARD"][0]) < 65 and play_story("ARTIFICER_TUTORIAL"):
			return
		if not pending_echo.is_empty() and player.position.distance_to(Vector2(pending_echo.x,pending_echo.y)) < 40:
			if player.collect(ENEMY_TOKEN, 18):
				released_echoes[ENEMY_TOKEN] = true
				pending_echo.clear()
				save_progress()
		if player.position.distance_to(Vector2(1550, 282)) < 65:
			flow_restored = true
			apply_flow()
			save_progress()
		for id: String in ["TOW-MEM", "OUT-TRAIL", "OUT-AQUA", "HUN-TRAIL", "CAM-SHELTER", "SLU-REST", "REL-WORK"]:
			if player.position.distance_to(POINTS[id][0]) < 65:
				checkpoint = id
				player.spawn = POINTS[id][0]
				player.hp = player.max_hp
				player.heal_charges = 3
				save_progress()
	var region := "Survey Camp" if player.position.x > 4650 else ("Hunter's Reach" if player.position.x > 3200 else ("Outer Wilds" if player.position.x > 1050 else "Guild Town"))
	if player.position.x > 5800:
		region = "Echo Sluice · Rootspan approach" if player.position.x > 7040 else "Echo Sluice"
	if player.position.x > 8800:
		region = "Reliquary Works" if player.position.x > 10400 else "Rootspan"
	hud.text = "Continuous terrain pilot · %s\nE: nearby rest/valve · M: discovered landmarks · %s" % [region, "Warp cut the surface passage; sanctuary trail remains open" if warp_occurred else ("Flow restored: bridge + shortcut open" if flow_restored else "Find the service bypass valve")]

func apply_flow() -> void:
	if is_instance_valid(surface_cut):
		surface_cut.visible = warp_occurred
		surface_cut.get_child(0).set_deferred("disabled", not warp_occurred)
	bridge.visible = flow_restored
	bridge.get_child(0).set_deferred("disabled", not flow_restored)
	shortcut.visible = not flow_restored
	shortcut.get_child(0).set_deferred("disabled", flow_restored)

func _restore_checkpoint() -> void:
	player.spawn = POINTS[checkpoint][0]
	player.position = player.spawn
	player.rewind.clear_history(player)
	camera.reset_smoothing()
	player.heal_charges = 3
	spawn_enemy()
	if is_instance_valid(warden_arena):
		warden_arena.reset_encounter()
	save_progress()

func save_progress(path: String = SAVE_PATH) -> Error:
	if not persistence_enabled:
		return OK
	capture_campaign_state()
	return Save.write_state({"pilot_schema":2,"campaign":campaign_state.serialize(),"checkpoint": checkpoint, "discovered": discovered, "flow_restored": flow_restored, "warp_occurred":warp_occurred, "day_seconds": day_seconds, "pending_echo":pending_echo, "released_echoes":released_echoes}, path)

func capture_campaign_state() -> void:
	campaign_state.checkpoint = checkpoint
	campaign_state.visited = discovered.duplicate()
	campaign_state.flags.WARP = warp_occurred
	campaign_state.flags.FIRST_RELEASE = released_echoes.has(ENEMY_TOKEN)
	campaign_state.day_seconds = day_seconds
	campaign_state.released = released_echoes.duplicate()
	campaign_state.hp = player.hp
	campaign_state.max_hp = player.max_hp
	campaign_state.capacity = player.capacity
	campaign_state.energy = player.energy
	campaign_state.heal_charges = player.heal_charges
	campaign_state.rewind_cooldown = player.rewind.cooldown
	campaign_state.equipped = player.weapon_id
	player.weapon_states[player.weapon_id] = {"heat":player.heat,"locked":player.overheated,"since":player.since_shot,"cooling":player.weapon_cooling}
	campaign_state.thermal = player.weapon_states.duplicate(true)

func apply_campaign_state() -> void:
	player.max_hp = campaign_state.max_hp
	player.hp = campaign_state.hp
	player.capacity = campaign_state.capacity
	player.energy = campaign_state.energy
	player.heal_charges = campaign_state.heal_charges
	player.weapon_states = campaign_state.thermal.duplicate(true)
	player.equip(campaign_state.equipped)
	player.weapon_states = campaign_state.thermal.duplicate(true)
	# equip() snapshots the old weapon; restore saved heat for that same weapon.
	var thermal: Dictionary = campaign_state.thermal.get(campaign_state.equipped,{})
	player.heat = thermal.get("heat",0.0)
	player.overheated = thermal.get("locked",false)
	player.since_shot = thermal.get("since",10.0)
	player.rewind.cooldown = campaign_state.rewind_cooldown
	player.rewind_unlocked = campaign_state.flags.get("REWIND_ACQUIRED",false)

func load_progress(path: String = SAVE_PATH) -> bool:
	for state: Dictionary in Save.read_candidates(path):
		var version: Variant = state.get("pilot_schema",1)
		if not (version is int or version is float) or (version != 1.0 and version != 2.0):
			continue
		if not POINTS.has(state.get("checkpoint", "")) or not state.get("discovered") is Dictionary or not state.get("flow_restored") is bool:
			continue
		var valid := true
		var warped: Variant = state.get("warp_occurred", false)
		if not warped is bool:
			continue
		if warped and str(state.checkpoint).begins_with("TOW"):
			continue
		if warped and str(state.checkpoint).begins_with("OUT"):
			continue
		for id: String in state.discovered:
			valid = valid and POINTS.has(id) and state.discovered[id] is bool
		if not valid:
			continue
		var clock: Variant = state.get("day_seconds", 480.0)
		if not (clock is float or clock is int) or not is_finite(float(clock)):
			continue
		var pending: Variant = state.get("pending_echo", {})
		var released: Variant = state.get("released_echoes", {})
		if not pending is Dictionary or not released is Dictionary:
			continue
		if not pending.is_empty() and (not pending.has("x") or not pending.has("y") or not (pending.x is float or pending.x is int) or not (pending.y is float or pending.y is int) or not is_finite(float(pending.x)) or not is_finite(float(pending.y))):
			continue
		if not pending.is_empty() and (float(pending.x) < 0 or float(pending.x) > camera.limit_right or float(pending.y) < camera.limit_top or float(pending.y) > camera.limit_bottom):
			continue
		if released.keys().any(func(key: Variant) -> bool: return key != ENEMY_TOKEN or released[key] != true):
			continue
		var restored_campaign = CampaignState.new()
		if state.has("campaign"):
			if not state.campaign is Dictionary or not restored_campaign.restore(state.campaign,POINTS.keys()):
				continue
			if restored_campaign.checkpoint != state.checkpoint or restored_campaign.released != released:
				continue
			if restored_campaign.flags.get("WARP",false) != warped or restored_campaign.flags.get("FIRST_RELEASE",false) != released.has(ENEMY_TOKEN):
				continue
		else:
			# Older pilot saves had no resource snapshot. Migrate their documented
			# starting defaults once, retaining permanent exploration and rewards.
			restored_campaign.checkpoint = state.checkpoint
			restored_campaign.visited = state.discovered.duplicate()
			restored_campaign.released = released.duplicate()
			restored_campaign.flags.WARP = warped
			restored_campaign.flags.FIRST_RELEASE = released.has(ENEMY_TOKEN)
		campaign_state = restored_campaign
		checkpoint = state.checkpoint
		warp_occurred = warped
		pending_echo = {} if released.has(ENEMY_TOKEN) else pending.duplicate()
		released_echoes = released.duplicate()
		player.released = released_echoes.duplicate()
		discovered = state.discovered.duplicate()
		flow_restored = state.flow_restored
		day_seconds = fposmod(float(clock), 1440.0)
		player.spawn = POINTS[checkpoint][0]
		player.position = player.spawn
		player.rewind.clear_history(player)
		apply_campaign_state()
		camera.reset_smoothing()
		if is_instance_valid(bridge):
			apply_flow()
		spawn_enemy()
		if is_instance_valid(warden_arena):
			warden_arena.reset_encounter()
		return true
	return false

func spawn_enemy() -> void:
	if is_instance_valid(enemy):
		remove_child(enemy)
		enemy.queue_free()
	if not combat_enabled or not pending_echo.is_empty() or released_echoes.has(ENEMY_TOKEN):
		return
	enemy = load("res://actors/enemies/forager.gd").new()
	enemy.position = Vector2(2600, 280)
	enemy.target = player
	enemy.token = ENEMY_TOKEN
	enemy.process_mode = Node.PROCESS_MODE_PAUSABLE
	enemy.defeated.connect(func(_token: String, at: Vector2) -> void:
		pending_echo = {"x":at.x,"y":minf(at.y,282)}
		save_progress())
	add_child(enemy)

func _shoot(origin: Vector2, direction: Vector2) -> void:
	var query := PhysicsRayQueryParameters2D.create(origin, origin+direction*420, 5)
	query.exclude = [player.get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and (hit.collider == enemy or (is_instance_valid(warden_arena) and hit.collider == warden_arena.boss)):
		hit.collider.hit(player.weapon_damage)

func _blade(origin: Vector2, direction: float) -> void:
	if is_instance_valid(warden_arena):
		warden_arena.blade_hit(origin,direction)
	if not is_instance_valid(enemy):
		return
	var delta := enemy.position-origin
	if delta.length() <= 55 and delta.x*direction >= -5:
		var query := PhysicsRayQueryParameters2D.create(origin,enemy.position,1)
		query.exclude = [player.get_rid()]
		if get_world_2d().direct_space_state.intersect_ray(query).is_empty():
			enemy.hit(18)

