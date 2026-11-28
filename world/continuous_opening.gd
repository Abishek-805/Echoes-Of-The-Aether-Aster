extends Node2D

# Authored terrain coordinates are pixels, independent of the discovery atlas.
const Player = preload("res://actors/player/player.gd")
const Save = preload("res://systems/slice_save.gd")
const SAVE_PATH := "user://aster_continuous_pilot_v1.json"
const POINTS := {
	"TOW-MEM": [Vector2(100, 282), "Release Square"],
	"TOW-GUILD": [Vector2(450, 282), "Guild Hall"],
	"TOW-YARD": [Vector2(750, 282), "Artificer Terrace"],
	"TOW-EXIT": [Vector2(1000, 282), "East Road"],
	"OUT-TRAIL": [Vector2(1250, 282), "Trailhead Shelter"],
	"OUT-BROOK": [Vector2(1750, 282), "Brook Crossing"],
	"OUT-BELL": [Vector2(2400, 282), "Bell Overlook"],
	"OUT-AQUA": [Vector2(2920, 282), "Broken Aqueduct"]}
var player: CharacterBody2D
var camera: Camera2D
var discovered: Dictionary = {}
var flow_restored: bool = false
var checkpoint: String = "TOW-MEM"
var persistence_enabled: bool = true
var bridge: StaticBody2D
var shortcut: StaticBody2D
var hud: Label
var map_panel: PanelContainer
var map_text: Label
var day_seconds: float = 480.0
var tint: CanvasModulate

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.set_default_clear_color(Color("203a4b"))
	# Broad supported terrain, shallow brook recovery deck, then stepped aqueduct.
	solid(Rect2(0, 300, 1800, 80))
	solid(Rect2(1800, 360, 240, 40))
	solid(Rect2(2040, 300, 1160, 80))
	solid(Rect2(-32, -150, 32, 550))
	solid(Rect2(3200, -150, 32, 550))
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
	player.set_meta("rewind_safe_bounds", Rect2(16, -140, 3168, 550))
	add_child(player)
	player.position = POINTS[checkpoint][0]
	player.spawn = player.position
	player.died.connect(_restore_checkpoint)
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 7.0
	camera.limit_left = 0
	camera.limit_right = 3200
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
	map_panel = PanelContainer.new()
	map_panel.position = Vector2(50, 60)
	map_panel.size = Vector2(540, 240)
	map_text = Label.new()
	map_text.add_theme_font_size_override("font_size", 14)
	map_panel.add_child(map_text)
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
	if Input.is_action_just_pressed("map") or Input.is_action_just_pressed("pause"):
		map_panel.visible = not map_panel.visible
		get_tree().paused = map_panel.visible
		PlatformInput.release_actions()
		var lines := PackedStringArray(["Surveyed opening — only visited landmarks", ""])
		for id: String in POINTS:
			if discovered.has(id):
				lines.append("%s · %s" % [id, POINTS[id][1]])
		lines.append("\nM / Escape: return")
		map_text.text = "\n".join(lines)
	if get_tree().paused:
		return
	day_seconds = fposmod(day_seconds + dt, 1440.0)
	var sun := clampf(sin((day_seconds / 1440.0 - 0.25) * TAU) * 0.5 + 0.5, 0, 1)
	tint.color = Color("45566e").lerp(Color.WHITE, sun)
	for id: String in POINTS:
		if player.position.distance_to(POINTS[id][0]) < 90:
			discovered[id] = true
	if Input.is_action_just_pressed("interact"):
		if player.position.distance_to(Vector2(1550, 282)) < 65:
			flow_restored = true
			apply_flow()
			save_progress()
		for id: String in ["TOW-MEM", "OUT-TRAIL", "OUT-AQUA"]:
			if player.position.distance_to(POINTS[id][0]) < 65:
				checkpoint = id
				player.spawn = POINTS[id][0]
				player.hp = player.max_hp
				player.heal_charges = 3
				save_progress()
	hud.text = "Continuous terrain pilot · %s\nE: nearby rest/valve · M: discovered landmarks · %s" % ["Outer Wilds" if player.position.x > 1050 else "Guild Town", "Flow restored: bridge + shortcut open" if flow_restored else "Find the service bypass valve"]

func apply_flow() -> void:
	bridge.visible = flow_restored
	bridge.get_child(0).set_deferred("disabled", not flow_restored)
	shortcut.visible = not flow_restored
	shortcut.get_child(0).set_deferred("disabled", flow_restored)

func _restore_checkpoint() -> void:
	player.spawn = POINTS[checkpoint][0]
	player.position = player.spawn
	player.rewind.clear_history(player)
	camera.reset_smoothing()

func save_progress(path: String = SAVE_PATH) -> Error:
	if not persistence_enabled:
		return OK
	return Save.write_state({"checkpoint": checkpoint, "discovered": discovered, "flow_restored": flow_restored, "day_seconds": day_seconds}, path)

func load_progress(path: String = SAVE_PATH) -> bool:
	for state: Dictionary in Save.read_candidates(path):
		if not POINTS.has(state.get("checkpoint", "")) or not state.get("discovered") is Dictionary or not state.get("flow_restored") is bool:
			continue
		var valid := true
		for id: String in state.discovered:
			valid = valid and POINTS.has(id) and state.discovered[id] is bool
		if not valid:
			continue
		var clock: Variant = state.get("day_seconds", 480.0)
		if not (clock is float or clock is int) or not is_finite(float(clock)):
			continue
		checkpoint = state.checkpoint
		discovered = state.discovered.duplicate()
		flow_restored = state.flow_restored
		day_seconds = fposmod(float(clock), 1440.0)
		player.spawn = POINTS[checkpoint][0]
		player.position = player.spawn
		player.rewind.clear_history(player)
		camera.reset_smoothing()
		if is_instance_valid(bridge):
			apply_flow()
		return true
	return false
