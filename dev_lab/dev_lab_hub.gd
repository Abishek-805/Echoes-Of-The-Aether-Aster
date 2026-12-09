extends Node2D
## Internal Phase VII Gameplay Development Laboratory (developer-only, excluded from release).
## Shares exact production Player & CombatResolver systems across 9 modules,
## including direct Scenario Warps, Unrestricted Camera + Zoom, Dedicated Echo Rewind Lab,
## Target-Lock & Input History Diagnostics, and UI Click Protection.

const PlayerScript = preload("res://actors/player/player.gd")
const ArenaLib = preload("res://dev_lab/dev_lab_arena.gd")
const Scenarios = preload("res://dev_lab/dev_lab_scenarios.gd")

const LABS: Array[String] = [
	"Movement", "Combat", "Rewind", "Animation", "Enemies", "Bosses", "Puzzles", "Audio & FX", "Integration"
]
const SCENARIO_PRESETS := {
	"Run & Turn":       {"lab": "Movement", "pos": Vector2(100, 282)},
	"Jump Profiles":    {"lab": "Movement", "pos": Vector2(160, 282)},
	"Dash Compare":     {"lab": "Movement", "pos": Vector2(80, 282)},
	"L/R Wall Kicks":   {"lab": "Movement", "pos": Vector2(985, 282)},
	"Zigzag Shaft 80":  {"lab": "Movement", "pos": Vector2(1090, 282)},
	"2-Bldg Ledge":     {"lab": "Movement", "pos": Vector2(1980, 282)},
	"Pogo Chains":      {"lab": "Movement", "pos": Vector2(2360, 282)},
	"Multi Auto-Aim":   {"lab": "Combat",   "pos": Vector2(100, 282)},
	"Melee & Air":      {"lab": "Combat",   "pos": Vector2(220, 200)},
	"Echo Rewind":      {"lab": "Rewind",   "pos": Vector2(210, 282)},
	"Guided Rewind":    {"lab": "Rewind",   "pos": Vector2(210, 282)},
	"Player Flow":      {"lab": "Integration", "pos": Vector2(210, 282)},
	"Combined Loop":    {"lab": "Integration", "pos": Vector2(210, 282)},
}
const ENEMY_IDS: Array[String] = ["E01", "E02", "E03", "E04", "E05", "E06", "E07", "E08", "V01", "V02", "V03", "V04"]
const BOSS_IDS: Array[String] = ["B01", "B02", "B03", "B04", "B05", "B06"]
const ALL_CLIPS: Array[String] = [
	"idle", "run", "turn", "jump", "fall", "double_jump", "land", "wall_slide",
	"wall_jump", "ledge_hang", "ledge_mantle", "dodge", "blade", "blade_up", "blade_down",
	"pogo", "fire", "fire_up", "fire_down", "hurt", "heal", "echo_release", "rewind", "defeat",
]

var active_lab: String = "Movement"
var active_scenario: String = "Run & Turn"
var show_hitboxes: bool = true
var dock_visible: bool = true
var camera_zoom: float = 1.0

var arena_root: Node2D
var player: PlayerScript
var camera: Camera2D
var actors: Array = []
var pogo_crystals: Array = []
var switch_nodes: Array = []
var projectiles: Array = []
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
var status_msg: String = "Movement Lab ready. [R] Reset · [H] Hitbox · [T] Cycle Target · [F1] Dock"

# Live movement & combat telemetry
var dash_start_x: float = 0.0
var dash_measuring: bool = false
var last_dash_dx: float = 0.0
var jump_start_y: float = 0.0
var max_jump_apex: float = 0.0
var shots_fired_count: int = 0
var hits_landed_count: int = 0
var misses_count: int = 0
var damage_dealt_total: float = 0.0
var ee_spent_total: float = 0.0
var overheats_count: int = 0
var input_history: Array[String] = []
var prev_loco_state: String = "idle"
var last_transition: String = "idle->idle"
var selected_enemy_id: String = "E01"
var selected_boss_id: String = "B01"
var rewind_bar: ProgressBar

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.set_default_clear_color(Color("0f1824"))
	arena_root = Node2D.new()
	add_child(arena_root)

	camera = Camera2D.new()
	camera.position = Vector2(215, 180)
	camera.enabled = true
	add_child(camera)

	_build_ui()
	_switch_lab("Movement")

func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.layer = 10
	add_child(ui_layer)

	var top_bar := PanelContainer.new()
	top_bar.position = Vector2(6, 4)
	top_bar.size = Vector2(628, 28)
	top_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.16, 0.92)
	sb.border_color = Color("3a6e78")
	sb.set_border_width_all(1)
	top_bar.add_theme_stylebox_override("panel", sb)
	ui_layer.add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 2)
	top_bar.add_child(hbox)
	for lname: String in LABS:
		var b := _btn(lname, func() -> void: _switch_lab(lname), 58)
		hbox.add_child(b)
		tab_buttons[lname] = b
	hbox.add_child(_btn("Title", func() -> void: get_tree().change_scene_to_file("res://ui/title.tscn"), 40))

	left_dock = PanelContainer.new()
	left_dock.position = Vector2(6, 36)
	left_dock.size = Vector2(186, 294)
	left_dock.mouse_filter = Control.MOUSE_FILTER_STOP
	left_dock.add_theme_stylebox_override("panel", sb)
	ui_layer.add_child(left_dock)

	var dock_v := VBoxContainer.new()
	dock_v.add_theme_constant_override("separation", 3)
	left_dock.add_child(dock_v)

	telemetry_lbl = Label.new()
	telemetry_lbl.add_theme_font_size_override("font_size", 7)
	telemetry_lbl.modulate = Color("9af2e2")
	telemetry_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	telemetry_lbl.custom_minimum_size = Vector2(174, 0)
	dock_v.add_child(telemetry_lbl)

	rewind_bar = ProgressBar.new()
	rewind_bar.min_value = 0.0
	rewind_bar.max_value = 6.0
	rewind_bar.value = 0.0
	rewind_bar.show_percentage = false
	rewind_bar.custom_minimum_size = Vector2(174, 6)
	dock_v.add_child(rewind_bar)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(176, 120)
	dock_v.add_child(scroll)
	context_box = VBoxContainer.new()
	context_box.add_theme_constant_override("separation", 3)
	scroll.add_child(context_box)

	var quick_row := HBoxContainer.new()
	quick_row.add_theme_constant_override("separation", 3)
	dock_v.add_child(quick_row)
	quick_row.add_child(_btn("Hitbox [H]", _toggle_hitboxes, 54))
	quick_row.add_child(_btn("Zoom", _cycle_zoom, 42))
	quick_row.add_child(_btn("Reset [R]", _reset_current_lab, 56))

	status_lbl = Label.new()
	status_lbl.position = Vector2(10, 338)
	status_lbl.add_theme_font_size_override("font_size", 8)
	status_lbl.modulate = Color("e8d9a2")
	ui_layer.add_child(status_lbl)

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
	projectiles.clear()
	puzzle_state.clear()
	dash_measuring = false
	shots_fired_count = 0
	hits_landed_count = 0
	misses_count = 0
	damage_dealt_total = 0.0
	ee_spent_total = 0.0
	overheats_count = 0

func _spawn_player(pos: Vector2) -> void:
	player = PlayerScript.new()
	player.position = pos
	player.spawn = pos
	player.energy = 60.0
	player.capacity = 100.0
	player.rewind_unlocked = true
	player.ledge_hang_enabled = true
	player.set_meta("fall_limit_y", 540.0)
	player.set_meta("rewind_domain_id", "dev_lab_" + active_lab)
	player.set_meta("rewind_safe_bounds", Rect2(-40.0, -640.0, 3300.0, 1140.0))
	player.target_candidates_provider = func() -> Array: return actors
	player.shot.connect(_on_shot)
	player.blade_directed.connect(_on_blade_directed)
	player.rewind_feedback.connect(_on_rewind_feedback)
	player.jumped.connect(func(_dbl: bool) -> void:
		jump_start_y = player.global_position.y
		max_jump_apex = 0.0)
	arena_root.add_child(player)

func warp_scenario(sname: String) -> void:
	if not SCENARIO_PRESETS.has(sname):
		return
	active_scenario = sname
	var spec: Dictionary = SCENARIO_PRESETS[sname]
	_switch_lab(str(spec["lab"]), spec["pos"])

func _switch_lab(lab_name: String, override_spawn: Variant = null) -> void:
	active_lab = lab_name
	for k: String in tab_buttons:
		var btn: Button = tab_buttons[k]
		btn.modulate = Color("76ffe6") if k == lab_name else Color.WHITE
	_rebuild_active_lab(override_spawn)

func _reset_current_lab() -> void:
	var preset: Variant = SCENARIO_PRESETS.get(active_scenario)
	var sp: Variant = preset["pos"] if (preset is Dictionary and str(preset["lab"]) == active_lab) else null
	_rebuild_active_lab(sp)

func _rebuild_active_lab(override_spawn: Variant = null) -> void:
	var saved_dash: String = player.dash_profile if is_instance_valid(player) else "trial_420"
	var saved_jump: String = player.jump_profile if is_instance_valid(player) else "balanced_85"
	var saved_pogo: String = player.pogo_profile if is_instance_valid(player) else "balanced_420"
	var saved_model: String = player.weapon_energy_model if is_instance_valid(player) else "trial_reduced"
	var saved_wpn: String = player.weapon_id if is_instance_valid(player) else "RIF01"
	var saved_aim: String = player.targeting_mode if is_instance_valid(player) else "auto"
	var saved_ledge: bool = player.ledge_hang_enabled if is_instance_valid(player) else true
	var saved_ds: bool = player.dash_strike_enabled if is_instance_valid(player) else false
	_clear_arena()

	var spawn_at: Vector2 = override_spawn if override_spawn is Vector2 else Vector2(100, 282)
	_spawn_player(spawn_at)
	player.apply_dash_profile(saved_dash)
	player.apply_jump_profile(saved_jump)
	player.apply_pogo_profile(saved_pogo)
	player.apply_weapon_energy_model(saved_model)
	player.equip(saved_wpn)
	player.targeting_mode = saved_aim
	player.ledge_hang_enabled = saved_ledge
	player.dash_strike_enabled = saved_ds
	prev_loco_state = player.get_locomotion_state()
	last_transition = prev_loco_state + "->" + prev_loco_state
	anim_panel.visible = (active_lab == "Animation")
	player.visible = (active_lab != "Animation")
	player.set_physics_process(active_lab != "Animation")

	match active_lab:
		"Movement":
			Scenarios.build_movement_lab(arena_root, pogo_crystals)
		"Combat":
			Scenarios.build_combat_lab(arena_root, actors, pogo_crystals, player)
		"Rewind":
			puzzle_state = Scenarios.build_rewind_lab(arena_root, actors, pogo_crystals, switch_nodes)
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
	status_msg = "%s Lab · Dash=%s · Jump=%s · Pogo=%s · Aim=%s · EE=%s" % [active_lab, player.dash_profile, player.jump_profile, player.pogo_profile, player.targeting_mode, player.weapon_energy_model]
	camera.position = Vector2(maxf(215.0, spawn_at.x + 20.0), minf(180.0, spawn_at.y - 40.0))
	queue_redraw()

func _rewind_key_label() -> String:
	var pi := get_node_or_null("/root/PlatformInput")
	var raw := str(pi.call("binding_label", "rewind")) if (pi != null and pi.has_method("binding_label")) else "F"
	var first := raw.split(" / ")[0]
	return first.replace(" (Physical)", "").replace(" - Physical", "").strip_edges()

func _rebuild_context_controls() -> void:
	for ch in context_box.get_children():
		ch.queue_free()
	match active_lab:
		"Movement":
			_add_label("Scenario Warp:")
			for sc: String in ["Run & Turn", "Jump Profiles", "Dash Compare", "L/R Wall Kicks", "Zigzag Shaft 80", "2-Bldg Ledge", "Pogo Chains", "Player Flow"]:
				_add_btn(sc, func() -> void: warp_scenario(sc))
			_add_label("Jump Profiles:")
			_add_btn("Jump: Balanced 85", func() -> void: player.apply_jump_profile("balanced_85"))
			_add_btn("Jump: Compact 75", func() -> void: player.apply_jump_profile("compact_75"))
			_add_btn("Jump: Agile 100", func() -> void: player.apply_jump_profile("agile_100"))
			_add_btn("Jump: Legacy 64", func() -> void: player.apply_jump_profile("legacy_64"))
			_add_label("Dash Profiles & Tuning:")
			_add_btn("Dash: Trial 420 (0.30s)", func() -> void: player.apply_dash_profile("trial_420"))
			_add_btn("Dash: Trial 420 (0.27s)", func() -> void: player.apply_dash_profile("trial_420_027"))
			_add_btn("Dash: Trial 400 (0.28s)", func() -> void: player.apply_dash_profile("trial_400"))
			_add_btn("Dash: Baseline 310", func() -> void: player.apply_dash_profile("baseline"))
			_add_row("Spd -20", func() -> void: player.adjust_dash_tuning(-20.0, 0.0),
				"Spd +20", func() -> void: player.adjust_dash_tuning(20.0, 0.0))
			_add_row("Dur -.02", func() -> void: player.adjust_dash_tuning(0.0, -0.02),
				"Dur +.02", func() -> void: player.adjust_dash_tuning(0.0, 0.02))
			_add_btn("Pogo: Balanced 420", func() -> void: player.apply_pogo_profile("balanced_420"))
			_add_btn("Pogo: High 455", func() -> void: player.apply_pogo_profile("high_455"))
			_add_btn("Pogo: Legacy 310", func() -> void: player.apply_pogo_profile("legacy_310"))
			_add_btn("Toggle Ledge Hang", func() -> void: player.ledge_hang_enabled = not player.ledge_hang_enabled)
		"Combat":
			_add_label("Aiming & Target:")
			_add_row("Auto (Def)", func() -> void: player.targeting_mode = "auto",
				"Hybrid", func() -> void: player.targeting_mode = "hybrid")
			_add_row("Manual", func() -> void: player.targeting_mode = "manual",
				"Next [T]", func() -> void: player.cycle_target())
			_add_label("Weapons:")
			for wid: String in ["RIF01", "WPN01", "WPN02", "WPN03"]:
				_add_btn(player.WEAPON_DISPLAY_NAMES[wid], func() -> void: player.equip(wid))
			_add_btn("EE Model A [2/4/5/2]", func() -> void: player.apply_weapon_energy_model("baseline"))
			_add_btn("EE Model B [1/2/3/1]", func() -> void: player.apply_weapon_energy_model("trial_reduced"))
			_add_btn("EE Model C [0 Heat]", func() -> void: player.apply_weapon_energy_model("heat_only"))
			_add_btn("EE Model D [0 / 6 Enh]", func() -> void: player.apply_weapon_energy_model("model_d_enhanced"))
			_add_btn("Enhanced Shot [G]", func() -> void: player.try_fire_enhanced())
			_add_btn("Toggle Dash Strike", func() -> void: player.dash_strike_enabled = not player.dash_strike_enabled)
			_add_btn("Refill HP/EE & Cool", _refill_player)
		"Rewind":
			var rw_key := _rewind_key_label()
			_add_label("Echo Rewind [" + rw_key + "]:")
			_add_btn("Activate Rewind [" + rw_key + "]", func() -> void: player.try_activate_rewind())
			_add_btn("Guided Rewind", func() -> void: warp_scenario("Guided Rewind"))
			_add_btn("Unlock Rewind", func() -> void: player.rewind_unlocked = true)
			_add_btn("Refill 100 EE", func() -> void: player.energy = player.capacity)
			_add_btn("Reset Cooldown", func() -> void: player.rewind.cooldown = 0.0)
			_add_btn("Damage Fixture (-25 HP)", func() -> void: player.immunity = 0.0; player.damage(25.0, Vector2(-120, -90)))
			_add_btn("Toggle Path Blocker", _toggle_rewind_blocker)
			_add_btn("Clear History", func() -> void: player.rewind.clear_history(player))
		"Animation":
			_add_label("Aster Clips (24):")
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
			_add_btn("Reset Mechanisms [R]", _reset_current_lab)
		"Audio & FX":
			var gf := get_node_or_null("/root/GameFeel")
			for sfx: String in ["jump", "wall_jump", "ledge_grab", "ledge_mantle", "dodge", "dash_strike", "slash", "pogo", "pogo_miss", "target_lock", "hit", "shoot", "shoot_wpn01", "shoot_wpn02", "shoot_wpn03", "overheat", "heal", "rewind"]:
				_add_btn("SFX: " + sfx, func() -> void:
					if gf != null: gf.call("play_sfx", sfx))
		"Integration":
			_add_btn("Warp: Player Flow", func() -> void: warp_scenario("Player Flow"))
			_add_btn("Refill & Unlock All", _refill_player)
			_add_btn("Activate Rewind [F]", func() -> void: player.try_activate_rewind())
			_add_btn("Reset Loop [R]", _reset_current_lab)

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

func _toggle_rewind_blocker() -> void:
	var bl: StaticBody2D = puzzle_state.get("blocker")
	if is_instance_valid(bl):
		var next_on := not bool(puzzle_state.get("blocker_on", false))
		puzzle_state["blocker_on"] = next_on
		bl.visible = next_on
		bl.collision_layer = 1 if next_on else 0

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
	player.energy = player.capacity
	player.heat = 0.0
	player.overheated = false
	player.rewind.cooldown = 0.0
	shots_fired_count = 0
	hits_landed_count = 0
	misses_count = 0
	damage_dealt_total = 0.0
	ee_spent_total = 0.0
	overheats_count = 0

func _toggle_hitboxes() -> void:
	show_hitboxes = not show_hitboxes
	queue_redraw()

func _cycle_zoom() -> void:
	camera_zoom = 0.75 if is_equal_approx(camera_zoom, 1.0) else (1.25 if is_equal_approx(camera_zoom, 0.75) else 1.0)
	camera.zoom = Vector2(camera_zoom, camera_zoom)

func _record_input_tag(tag: String) -> void:
	if input_history.is_empty() or input_history[-1] != tag:
		input_history.append(tag)
		if input_history.size() > 6:
			input_history.pop_front()

func _on_shot(origin: Vector2, dir: Vector2) -> void:
	shots_fired_count += 1
	if player.last_shot_enhanced and player.weapon_energy_model == "model_d_enhanced":
		ee_spent_total += player.ENHANCED_SHOT_EE_COST
	elif player.last_shot_enhanced:
		ee_spent_total += player.weapon_cost + player.ENHANCED_SHOT_EE_COST
	else:
		ee_spent_total += player.weapon_cost
	if player.overheated:
		overheats_count += 1
	ArenaLib.resolve_shot(player, origin, dir, projectiles)

func _on_rewind_feedback(ok: bool, reason: String) -> void:
	status_msg = ("REWIND OK: " if ok else "REWIND BLOCKED: ") + reason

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
	for act_tag: String in ["jump", "dodge", "melee", "fire", "rewind", "heal"]:
		if Input.is_action_just_pressed(act_tag):
			_record_input_tag(act_tag)
	var step_res := ArenaLib.step_projectiles(arena_root, player, actors, projectiles, dt)
	hits_landed_count += int(step_res["hits"])
	misses_count += int(step_res["misses"])
	damage_dealt_total += float(step_res["damage"])
	for c: Dictionary in pogo_crystals:
		c["flash"] = maxf(0.0, float(c["flash"]) - dt)
	if active_lab in ["Rewind", "Puzzles", "Integration"] and not puzzle_state.is_empty():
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
		# Unrestricted vertical + horizontal camera tracking (offset left so left_dock stays clear)
		if active_lab in ["Movement", "Rewind", "Integration"]:
			camera.position.x = lerpf(camera.position.x, maxf(160.0, player.global_position.x - 40.0), minf(1.0, dt * 8.0))
			camera.position.y = lerpf(camera.position.y, clampf(player.global_position.y - 36.0, -560.0, 210.0), minf(1.0, dt * 8.0))
		else:
			camera.position = Vector2(180, 180)
		_update_telemetry()
	queue_redraw()

func _tick_puzzle_lab(dt: float) -> void:
	if Input.is_action_just_pressed("interact"):
		if active_lab == "Integration" and player.global_position.x < 140.0:
			_refill_player()
			status_msg = "Bench Rested · HP=100 EE=100 Heat=0"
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
			status_msg = "Timed Shutter Triggered (3.5s) — [F] Rewind!"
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
		elif event.keycode == KEY_T and is_instance_valid(player):
			player.cycle_target()
		elif event.keycode == KEY_F1:
			dock_visible = not dock_visible
			left_dock.visible = dock_visible

func _update_telemetry() -> void:
	var rw_key := _rewind_key_label()
	var rw_info: Dictionary = player.rewind.get_readiness(player) if player.rewind.has_method("get_readiness") else {}
	var hist_sec := float(rw_info.get("history_seconds", float(player.rewind.history.size()) / 60.0))
	if is_instance_valid(rewind_bar):
		rewind_bar.value = hist_sec
	var cur_loco := player.get_locomotion_state()
	if cur_loco != prev_loco_state:
		last_transition = "%s->%s" % [prev_loco_state, cur_loco]
		prev_loco_state = cur_loco
	var ti: Dictionary = player.target_info
	var t_score := float(ti.get("score", 0.0))
	var t_reason := str(ti.get("reason", "-"))
	var t_name := str(player.locked_target.get("archetype")) if is_instance_valid(player.locked_target) else "none"
	var rw_state := "ACTIVE" if player.rewind.playing else ("READY" if bool(rw_info.get("ready", false)) else str(rw_info.get("reason", "Locked")))
	telemetry_lbl.text = (
		"Pos:(%.0f,%.0f) Vel:(%.0f,%.0f) F:%.0f/%.0f\n" % [player.global_position.x, player.global_position.y, player.velocity.x, player.velocity.y, player.facing, player.weapon_facing]
		+ "St:%s/%s (%s)\n" % [cur_loco, player.get_action_state(), last_transition]
		+ "HP:%.0f EE:%.0f/%.0f Heat:%.0f%% (%s)\n" % [player.hp, player.energy, player.rewind_cost, player.heat, player.weapon_energy_model.substr(0, 6)]
		+ "Rw[%s]:%s %.1fs cd%.1f\n" % [rw_key, rw_state, hist_sec, player.rewind.cooldown]
		+ "Tgt:%s(%s,%.2f,%s)\n" % [t_name, player.targeting_mode, t_score, t_reason]
		+ "Sh:%d Hit:%d Mis:%d Dmg:%.0f EE:-%.0f OH:%d\n" % [shots_fired_count, hits_landed_count, misses_count, damage_dealt_total, ee_spent_total, overheats_count]
		+ "J:%s D:%.0f/%.2f(%.0f) Ap:%.0f\n" % [player.jump_profile.substr(0, 7), player.dash_speed, player.dash_duration, last_dash_dx, max_jump_apex]
		+ "In:[%s]" % ",".join(input_history)
	)
	if is_instance_valid(anim_info_lbl) and is_instance_valid(anim_sprite):
		var cnt := maxi(1, anim_sprite.sprite_frames.get_frame_count(anim_clip))
		anim_info_lbl.text = "Clip: %s · Frame %d/%d · Speed %.2fx · Flip=%s" % [anim_clip, anim_sprite.frame + 1, cnt, anim_speed_scale, str(anim_flip)]
	status_lbl.text = "%s | %s:%s | A/D Spc Shf LMB RMB %s:Rw T:Tgt G:Enh R:Rst" % [active_lab, player.jump_profile, player.targeting_mode, rw_key]

func _draw() -> void:
	draw_set_transform_matrix(arena_root.transform)
	# Visible Echo Rewind recorded history trail
	if is_instance_valid(player) and player.rewind_unlocked and player.rewind.history.size() >= 2:
		var pts := PackedVector2Array()
		for i in range(0, player.rewind.history.size(), 6):
			pts.append(player.rewind.history[i]["at"])
		if pts.size() >= 2:
			draw_polyline(pts, Color(0.55, 0.85, 1.0, 0.38), 1.6)
	for c: Dictionary in pogo_crystals:
		var cp: Vector2 = c["pos"]
		var col := Color("ffffff") if float(c["flash"]) > 0.0 else Color("5eead8")
		draw_colored_polygon(PackedVector2Array([cp + Vector2(0, -10), cp + Vector2(8, 0), cp + Vector2(0, 10), cp + Vector2(-8, 0)]), col)
	for s_node: Dictionary in switch_nodes:
		var sp: Vector2 = s_node["pos"]
		draw_rect(Rect2(sp - Vector2(7, 7), Vector2(14, 14)), Color("ffd970"))
	if active_lab == "Movement":
		for tx: int in range(80, 340, 20):
			var h := 14.0 if (tx - 80) in [60, 120] else 6.0
			var c := Color("ffd970") if (tx - 80) == 120 else Color(0.55, 0.78, 0.85, 0.7)
			draw_line(Vector2(float(tx), 300.0), Vector2(float(tx), 300.0 - h), c, 1.5)
	for pr: Dictionary in projectiles:
		draw_circle(pr["pos"], float(pr["radius"]), pr["col"])
		draw_line(pr["pos"], (pr["pos"] as Vector2) - (pr["vel"] as Vector2).normalized() * 14.0, pr["col"], 2.0)
	ArenaLib.draw_debug_overlay(self, player, actors, show_hitboxes and active_lab != "Animation")
	draw_set_transform_matrix(Transform2D.IDENTITY)
