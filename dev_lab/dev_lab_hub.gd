extends Node2D
## Internal Phase VII Gameplay Development Laboratory (developer-only, excluded from release).
## Provides 8 isolated testing modules wired directly to production Player, Enemy,
## Boss, and Audio systems plus live tuning sliders, hitbox overlays, and metric tracking.

const PlayerScript = preload("res://actors/player/player.gd")
const ArenaLib = preload("res://dev_lab/dev_lab_arena.gd")
const Scenarios = preload("res://dev_lab/dev_lab_scenarios.gd")

const LABS: Array[String] = [
	"Movement", "Combat", "Animation", "Enemies", "Bosses", "Puzzles", "Audio & FX", "Integration"
]
const ENEMY_IDS: Array[String] = ["E01", "E02", "E03", "E04", "E05", "E06", "E07", "E08", "V01", "V02", "V03", "V04"]
const BOSS_IDS: Array[String] = ["B01", "B02", "B03", "B04", "B05", "B06"]
const ALL_CLIPS: Array[String] = [
	"idle", "run", "turn", "jump", "fall", "double_jump", "land", "wall_slide",
	"wall_jump", "ledge_mantle", "dodge", "blade", "blade_up", "blade_down", "pogo",
	"fire", "fire_up", "fire_down", "hurt", "heal", "echo_release", "rewind", "defeat",
]

var active_lab: String = "Movement"
var show_hitboxes: bool = true
var dock_visible: bool = true

var arena_root: Node2D
var player: PlayerScript
var camera: Camera2D
var actors: Array = []
var pogo_crystals: Array = []
var switch_nodes: Array = []
var tracers: Array = []
var puzzle_state: Dictionary = {}

# Animation Lab previewer
var anim_panel: PanelContainer
var anim_sprite: AnimatedSprite2D
var anim_clip: String = "run"
var anim_paused: bool = false
var anim_flip: bool = false
var anim_speed_scale: float = 1.0
var anim_info_lbl: Label

# UI references
var ui_layer: CanvasLayer
var tab_buttons: Dictionary = {}
var left_dock: PanelContainer
var context_box: VBoxContainer
var telemetry_lbl: Label
var status_lbl: Label
var status_msg: String = "Movement Lab ready. [R] Reset · [H] Hitboxes · [F1] Toggle Dock"

# Live movement metrics
var dash_start_x: float = 0.0
var dash_measuring: bool = false
var last_dash_dx: float = 0.0
var jump_start_y: float = 0.0
var max_jump_apex: float = 0.0
var shots_fired_count: int = 0
var selected_enemy_id: String = "E01"
var selected_boss_id: String = "B01"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.set_default_clear_color(Color("0f1824"))
	arena_root = Node2D.new()
	add_child(arena_root)

	camera = Camera2D.new()
	camera.position = Vector2(320, 180)
	camera.enabled = true
	add_child(camera)

	_build_ui()
	_switch_lab("Movement")

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	# Top Module Bar
	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(6, 4)
	top_bar.size = Vector2(628, 28)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.16, 0.92)
	sb.border_color = Color("3a6e78")
	sb.set_border_width_all(1)
	top_bar.add_theme_stylebox_override("panel", sb)
	ui_layer.add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 3)
	top_bar.add_child(hbox)
	for lname: String in LABS:
		var b := _btn(lname, func() -> void: _switch_lab(lname), 64)
		hbox.add_child(b)
		tab_buttons[lname] = b
	hbox.add_child(_btn("Title", func() -> void: get_tree().change_scene_to_file("res://ui/title.tscn"), 44))

	# Left Parameter & Telemetry Dock
	left_dock = PanelContainer.new()
	left_dock.position = Vector2(6, 36)
	left_dock.size = Vector2(174, 294)
	left_dock.add_theme_stylebox_override("panel", sb)
	ui_layer.add_child(left_dock)

	var dock_v := VBoxContainer.new()
	dock_v.add_theme_constant_override("separation", 4)
	left_dock.add_child(dock_v)

	telemetry_lbl = Label.new()
	telemetry_lbl.add_theme_font_size_override("font_size", 8)
	telemetry_lbl.modulate = Color("9af2e2")
	dock_v.add_child(telemetry_lbl)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(164, 174)
	dock_v.add_child(scroll)
	context_box = VBoxContainer.new()
	context_box.add_theme_constant_override("separation", 3)
	scroll.add_child(context_box)

	var quick_row := HBoxContainer.new()
	quick_row.add_theme_constant_override("separation", 4)
	dock_v.add_child(quick_row)
	quick_row.add_child(_btn("Hitbox [H]", _toggle_hitboxes, 76))
	quick_row.add_child(_btn("Reset [R]", _reset_current_lab, 76))

	# Bottom status strip
	status_lbl = Label.new()
	status_lbl.position = Vector2(10, 338)
	status_lbl.add_theme_font_size_override("font_size", 9)
	status_lbl.modulate = Color("e8d9a2")
	ui_layer.add_child(status_lbl)

	# Dedicated Animation Lab Preview Panel (hidden outside Animation tab)
	anim_panel = PanelContainer.new()
	anim_panel.position = Vector2(190, 42)
	anim_panel.size = Vector2(436, 286)
	anim_panel.add_theme_stylebox_override("panel", sb)
	anim_panel.visible = false
	ui_layer.add_child(anim_panel)

func _btn(txt: String, cb: Callable, min_w: int = 72) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(min_w, 20)
	b.add_theme_font_size_override("font_size", 8)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b

func _clear_arena() -> void:
	for ch in arena_root.get_children():
		ch.queue_free()
	actors.clear()
	pogo_crystals.clear()
	switch_nodes.clear()
	tracers.clear()
	puzzle_state.clear()
	dash_measuring = false
	shots_fired_count = 0

func _spawn_player(pos: Vector2) -> void:
	player = PlayerScript.new()
	player.position = pos
	player.spawn = pos
	player.energy = 60.0
	player.capacity = 100.0
	player.rewind_unlocked = true
	player.shot.connect(_on_shot)
	player.blade_directed.connect(_on_blade_directed)
	player.jumped.connect(func(_dbl: bool) -> void:
		jump_start_y = player.global_position.y
		max_jump_apex = 0.0)
	arena_root.add_child(player)

func _switch_lab(lab_name: String) -> void:
	active_lab = lab_name
	for k: String in tab_buttons:
		var btn: Button = tab_buttons[k]
		btn.modulate = Color("76ffe6") if k == lab_name else Color.WHITE
	_rebuild_active_lab()

func _reset_current_lab() -> void:
	_rebuild_active_lab()

func _rebuild_active_lab() -> void:
	var saved_dash: String = player.dash_profile if is_instance_valid(player) else "trial_400"
	var saved_model: String = player.weapon_energy_model if is_instance_valid(player) else "trial_reduced"
	var saved_wpn: String = player.weapon_id if is_instance_valid(player) else "RIF01"
	var saved_mantle: bool = player.ledge_mantle_enabled if is_instance_valid(player) else false
	var saved_ds: bool = player.dash_strike_enabled if is_instance_valid(player) else false
	_clear_arena()

	_spawn_player(Vector2(100, 282))
	player.apply_dash_profile(saved_dash)
	player.apply_weapon_energy_model(saved_model)
	player.equip(saved_wpn)
	player.ledge_mantle_enabled = saved_mantle
	player.dash_strike_enabled = saved_ds
	anim_panel.visible = (active_lab == "Animation")
	player.visible = (active_lab != "Animation")
	player.set_physics_process(active_lab != "Animation")

	match active_lab:
		"Movement":
			Scenarios.build_movement_lab(arena_root, pogo_crystals)
		"Combat":
			Scenarios.build_combat_lab(arena_root, actors, pogo_crystals, player)
		"Animation":
			_build_animation_inspector()
		"Enemies":
			Scenarios.build_enemy_lab(arena_root, actors, player, selected_enemy_id)
		"Bosses":
			Scenarios.build_boss_lab(arena_root, actors, player, selected_boss_id)
		"Puzzles":
			puzzle_state = Scenarios.build_puzzle_lab(arena_root, pogo_crystals, switch_nodes)
		"Audio & FX":
			ArenaLib.add_box(arena_root, Vector2(360, 320), Vector2(760, 40), 1, false, Color("243440"))
		"Integration":
			puzzle_state = Scenarios.build_integration_lab(arena_root, actors, pogo_crystals, switch_nodes, player)

	_rebuild_context_controls()
	status_msg = "%s Lab ready · Profile=%s · EE Model=%s" % [active_lab, player.dash_profile, player.weapon_energy_model]
	camera.position = Vector2(215, 180)
	queue_redraw()

func _rebuild_context_controls() -> void:
	for ch in context_box.get_children():
		ch.queue_free()
	match active_lab:
		"Movement":
			_add_label("Dash Profile:")
			_add_btn("Baseline (310 x 0.22)", func() -> void: player.apply_dash_profile("baseline"))
			_add_btn("Trial 400 (400 x 0.28)", func() -> void: player.apply_dash_profile("trial_400"))
			_add_btn("Trial 420 (420 x 0.30)", func() -> void: player.apply_dash_profile("trial_420"))
			_add_row("Speed -20", func() -> void: player.dash_speed = maxf(200.0, player.dash_speed - 20.0),
				"Speed +20", func() -> void: player.dash_speed += 20.0)
			_add_row("Dur -0.02", func() -> void: player.dash_duration = maxf(0.12, player.dash_duration - 0.02),
				"Dur +0.02", func() -> void: player.dash_duration += 0.02)
			_add_row("iFr -0.02", func() -> void: player.dash_iframe_duration = maxf(0.08, player.dash_iframe_duration - 0.02),
				"iFr +0.02", func() -> void: player.dash_iframe_duration += 0.02)
			_add_btn("Toggle Ledge Mantle", func() -> void: player.ledge_mantle_enabled = not player.ledge_mantle_enabled)
			_add_btn("Toggle Single-Wall Climb", func() -> void: player.allow_same_wall_climb = not player.allow_same_wall_climb)
		"Combat":
			_add_label("Weapon & EE Model:")
			for wid: String in ["RIF01", "WPN01", "WPN02", "WPN03"]:
				_add_btn(player.WEAPON_DISPLAY_NAMES[wid], func() -> void: player.equip(wid))
			_add_btn("Model A: Baseline [2/4/5/2]", func() -> void: player.apply_weapon_energy_model("baseline"))
			_add_btn("Model B: Reduced [1/2/3/1]", func() -> void: player.apply_weapon_energy_model("trial_reduced"))
			_add_btn("Model C: Heat Only [0]", func() -> void: player.apply_weapon_energy_model("heat_only"))
			_add_btn("Toggle Dash Strike Proto", func() -> void: player.dash_strike_enabled = not player.dash_strike_enabled)
			_add_btn("Refill HP/EE & Cool", _refill_player)
		"Animation":
			_add_label("Aster Clips (23):")
			for c: String in ALL_CLIPS:
				_add_btn(c, func() -> void: _select_anim_clip(c))
		"Enemies":
			_add_label("Spawn Archetype / Variant:")
			for i in range(0, ENEMY_IDS.size(), 2):
				var a := ENEMY_IDS[i]
				var b := ENEMY_IDS[i + 1] if i + 1 < ENEMY_IDS.size() else a
				_add_row(a, func() -> void:
					selected_enemy_id = a
					_rebuild_active_lab(),
					b, func() -> void:
					selected_enemy_id = b
					_rebuild_active_lab())
		"Bosses":
			_add_label("Launch Boss Arena:")
			for bid: String in BOSS_IDS:
				_add_btn("Fight " + bid, func() -> void:
					selected_boss_id = bid
					_rebuild_active_lab())
		"Puzzles":
			_add_btn("Trigger Switch / Cool", _refill_player)
			_add_btn("Reset Mechanisms [R]", _rebuild_active_lab)
		"Audio & FX":
			var gf := get_node_or_null("/root/GameFeel")
			for sfx: String in ["jump", "wall_jump", "dodge", "dash_strike", "slash", "pogo", "hit", "shoot", "shoot_wpn01", "shoot_wpn02", "shoot_wpn03", "overheat", "heal", "rewind"]:
				_add_btn("SFX: " + sfx, func() -> void:
					if gf != null: gf.call("play_sfx", sfx))
			_add_btn("Test Hit-Stop + Shake", func() -> void:
				if gf != null:
					gf.call("hit_stop", 0.05, 0.05)
					gf.call("play_sfx", "hit"))
		"Integration":
			_add_btn("Refill & Unlock All", _refill_player)
			_add_btn("Reset Loop [R]", _rebuild_active_lab)

func _add_label(txt: String) -> void:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", 8)
	l.modulate = Color("f0dc96")
	context_box.add_child(l)

func _add_btn(txt: String, cb: Callable) -> void:
	context_box.add_child(_btn(txt, cb, 152))

func _add_row(t1: String, c1: Callable, t2: String, c2: Callable) -> void:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 3)
	r.add_child(_btn(t1, c1, 74))
	r.add_child(_btn(t2, c2, 74))
	context_box.add_child(r)

func _build_animation_inspector() -> void:
	for ch in anim_panel.get_children():
		ch.queue_free()
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	anim_panel.add_child(vbox)

	anim_info_lbl = Label.new()
	anim_info_lbl.add_theme_font_size_override("font_size", 10)
	anim_info_lbl.modulate = Color("7ef0dc")
	vbox.add_child(anim_info_lbl)

	var stage := Panel.new()
	stage.custom_minimum_size = Vector2(418, 196)
	vbox.add_child(stage)

	anim_sprite = AnimatedSprite2D.new()
	anim_sprite.sprite_frames = player.art.sprite_frames
	anim_sprite.position = Vector2(208, 106)
	anim_sprite.scale = Vector2(3.0, 3.0)
	stage.add_child(anim_sprite)

	var hitbox_guide := ReferenceRect.new()
	hitbox_guide.position = Vector2(208 - 27, 106 + 15 - 54)
	hitbox_guide.size = Vector2(54, 108)
	hitbox_guide.border_color = Color(0.28, 0.96, 0.72, 0.55)
	hitbox_guide.editor_only = false
	stage.add_child(hitbox_guide)

	var ctrl := HBoxContainer.new()
	ctrl.add_theme_constant_override("separation", 4)
	vbox.add_child(ctrl)
	ctrl.add_child(_btn("Prev Fr", func() -> void:
		anim_paused = true
		anim_sprite.pause()
		var cnt := maxi(1, anim_sprite.sprite_frames.get_frame_count(anim_clip))
		anim_sprite.frame = (anim_sprite.frame - 1 + cnt) % cnt, 60))
	ctrl.add_child(_btn("Play/Pause", func() -> void:
		anim_paused = not anim_paused
		if anim_paused: anim_sprite.pause()
		else: anim_sprite.play(anim_clip), 68))
	ctrl.add_child(_btn("Next Fr", func() -> void:
		anim_paused = true
		anim_sprite.pause()
		var cnt := maxi(1, anim_sprite.sprite_frames.get_frame_count(anim_clip))
		anim_sprite.frame = (anim_sprite.frame + 1) % cnt, 60))
	ctrl.add_child(_btn("Flip H", func() -> void:
		anim_flip = not anim_flip
		anim_sprite.flip_h = anim_flip, 56))
	for spd: float in [0.25, 0.5, 1.0]:
		ctrl.add_child(_btn("%.2fx" % spd, func() -> void:
			anim_speed_scale = spd
			anim_sprite.speed_scale = spd, 44))
	_select_anim_clip(anim_clip)

func _select_anim_clip(cname: String) -> void:
	anim_clip = cname
	if is_instance_valid(anim_sprite) and anim_sprite.sprite_frames.has_animation(cname):
		anim_sprite.play(cname)
		anim_sprite.speed_scale = anim_speed_scale
		if anim_paused:
			anim_sprite.pause()

func _refill_player() -> void:
	if not is_instance_valid(player):
		return
	player.hp = player.max_hp
	player.energy = 60.0
	player.heat = 0.0
	player.overheated = false
	shots_fired_count = 0

func _toggle_hitboxes() -> void:
	show_hitboxes = not show_hitboxes
	queue_redraw()

func _on_shot(origin: Vector2, dir: Vector2) -> void:
	shots_fired_count += 1
	ArenaLib.resolve_shot(arena_root, player, origin, dir, actors, pogo_crystals, tracers)

func _on_blade_directed(origin: Vector2, aim_dir: Vector2) -> void:
	var res := ArenaLib.resolve_blade(arena_root, player, origin, aim_dir, actors, pogo_crystals, switch_nodes)
	if bool(res["hit"]):
		var gf := get_node_or_null("/root/GameFeel")
		if gf != null:
			gf.call("hit_stop", 0.04, 0.05)

func _process(dt: float) -> void:
	if Input.is_action_just_pressed("pause"):
		get_tree().change_scene_to_file("res://ui/title.tscn")
		return
	for i in range(tracers.size() - 1, -1, -1):
		tracers[i]["life"] -= dt
		if tracers[i]["life"] <= 0.0:
			tracers.remove_at(i)
	for c: Dictionary in pogo_crystals:
		c["flash"] = maxf(0.0, float(c["flash"]) - dt)

	# Puzzle / Integration interactions
	if active_lab in ["Puzzles", "Integration"] and not puzzle_state.is_empty():
		_tick_puzzle_lab(dt)

	if is_instance_valid(player):
		if player.dodge_timer > 0.0 and not dash_measuring:
			dash_measuring = true
			dash_start_x = player.global_position.x
		elif player.dodge_timer <= 0.0 and dash_measuring:
			dash_measuring = false
			last_dash_dx = absf(player.global_position.x - dash_start_x)
		if not player.is_on_floor():
			max_jump_apex = maxf(max_jump_apex, jump_start_y - player.global_position.y)
		if active_lab == "Movement" or active_lab == "Integration":
			camera.position.x = lerpf(camera.position.x, maxf(215.0, player.global_position.x + 20.0), minf(1.0, dt * 8.0))
			camera.position.y = lerpf(camera.position.y, clampf(player.global_position.y - 40.0, 60.0, 200.0), minf(1.0, dt * 6.0))
		else:
			camera.position = Vector2(215, 180)
		_update_telemetry()
	queue_redraw()

func _tick_puzzle_lab(dt: float) -> void:
	if Input.is_action_just_pressed("interact"):
		if active_lab == "Integration" and player.global_position.x < 140.0:
			_refill_player()
			status_msg = "Bench Rested · HP=100 EE=60 Heat=0"
		elif player.global_position.distance_to(Vector2(200, 290)) < 60.0:
			puzzle_state["relay_on"] = not bool(puzzle_state.get("relay_on", false))
		elif player.global_position.distance_to(Vector2(440, 290)) < 60.0:
			puzzle_state["lift_high"] = not bool(puzzle_state.get("lift_high", false))
	var lift: Node2D = puzzle_state.get("lift")
	if is_instance_valid(lift):
		var ty := 196.0 if bool(puzzle_state.get("lift_high", false)) else 268.0
		lift.position.y = move_toward(lift.position.y, ty, 70.0 * dt)
	var gt := maxf(0.0, float(puzzle_state.get("gate_timer", 0.0)) - dt)
	for s_node: Dictionary in switch_nodes:
		if bool(s_node.get("triggered", false)):
			s_node["triggered"] = false
			gt = 3.5
			status_msg = "Timed Gate Opened (3.5s) — dash or [F] Rewind through!"
	puzzle_state["gate_timer"] = gt
	var gate: StaticBody2D = puzzle_state.get("gate")
	if is_instance_valid(gate):
		var open_gate := gt > 0.0
		gate.visible = not open_gate
		gate.collision_layer = 0 if open_gate else 16

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_H:
			_toggle_hitboxes()
		elif event.keycode == KEY_R:
			_reset_current_lab()
		elif event.keycode == KEY_F1:
			dock_visible = not dock_visible
			left_dock.visible = dock_visible

func _update_telemetry() -> void:
	telemetry_lbl.text = (
		"Pos:(%.0f,%.0f) Vel:(%.0f,%.0f)\n" % [player.global_position.x, player.global_position.y, player.velocity.x, player.velocity.y]
		+ "Loco:%s Act:%s\n" % [player.get_locomotion_state(), player.get_action_state()]
		+ "HP:%.0f EE:%.0f/%.0f Heat:%.0f%%\n" % [player.hp, player.energy, player.capacity, player.heat]
		+ "Wpn:%s(%.0fEE) Shots:%d\n" % [player.weapon_id, player.weapon_cost, shots_fired_count]
		+ "Dash:%.0fx%.2f(dx=%.0f) Apex:%.0f\n" % [player.dash_speed, player.dash_duration, last_dash_dx, max_jump_apex]
		+ "Mantle:%s DashAtk:%s" % ["ON" if player.ledge_mantle_enabled else "OFF", "ON" if player.dash_strike_enabled else "OFF"]
	)
	if is_instance_valid(anim_info_lbl) and is_instance_valid(anim_sprite):
		var cnt := maxi(1, anim_sprite.sprite_frames.get_frame_count(anim_clip))
		anim_info_lbl.text = "Clip: %s · Frame %d/%d · Speed %.2fx · Flip=%s" % [anim_clip, anim_sprite.frame + 1, cnt, anim_speed_scale, str(anim_flip)]
	status_lbl.text = status_msg

func _draw() -> void:
	var xf := get_canvas_transform()
	draw_set_transform_matrix(arena_root.get_global_transform())
	for c: Dictionary in pogo_crystals:
		var cp: Vector2 = c["pos"]
		var col := Color("ffffff") if float(c["flash"]) > 0.0 else Color("5eead8")
		draw_colored_polygon(PackedVector2Array([cp + Vector2(0, -10), cp + Vector2(8, 0), cp + Vector2(0, 10), cp + Vector2(-8, 0)]), col)
	for s_node: Dictionary in switch_nodes:
		var sp: Vector2 = s_node["pos"]
		draw_rect(Rect2(sp - Vector2(7, 7), Vector2(14, 14)), Color("ffd970"))
	if active_lab == "Movement":
		for tx: int in range(80, 320, 20):
			var h := 14.0 if (tx - 80) in [60, 120] else 6.0
			var c := Color("ffd970") if (tx - 80) == 120 else Color(0.55, 0.78, 0.85, 0.7)
			draw_line(Vector2(float(tx), 300.0), Vector2(float(tx), 300.0 - h), c, 1.5)
	for tr: Dictionary in tracers:
		draw_line(tr["a"], tr["b"], tr["col"], 2.5)
	ArenaLib.draw_debug_overlay(self, player, actors, show_hitboxes and active_lab != "Animation")
	draw_set_transform_matrix(Transform2D.IDENTITY)
	if false and xf.get_origin() != Vector2.ZERO:
		pass
