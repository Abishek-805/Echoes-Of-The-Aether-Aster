extends CharacterBody2D
signal died
signal changed
signal shot(origin: Vector2, direction: Vector2)
signal blade(origin: Vector2, direction: float)
signal blade_directed(origin: Vector2, aim_dir: Vector2)
signal landed(impact_speed: float)
signal jumped(is_double: bool)
signal rewind_feedback(ok: bool, reason: String)

const Rewind = preload("res://actors/player/rewind_history.gd")
const CombatResolver = preload("res://systems/combat_resolver.gd")
const RUN_SPEED := 195.0
const GROUND_ACCEL := 2000.0
const GROUND_DECEL := 2400.0
const AIR_ACCEL := 1500.0
const AIR_DECEL := 1050.0
const APEX_THRESHOLD := 55.0
const APEX_HANG := 0.5
const MAX_FALL_SPEED := 560.0
const COYOTE_TICKS := 6
const WALL_COYOTE_TICKS := 7
const BUFFER_TICKS := 7
const DOWN_BLADE_BUFFER_TICKS := 6
const NEVER_TICK := -1000000

const JUMP_PROFILES := {
	"legacy_64":   {"run": 180.0, "jump": -325.0, "double": -305.0, "rise_g": 880.0, "fall_g": 1420.0, "wj_x": 245.0, "wj_y": 335.0},
	"compact_75":  {"run": 195.0, "jump": -362.0, "double": -332.0, "rise_g": 940.0, "fall_g": 1520.0, "wj_x": 252.0, "wj_y": 360.0},
	"balanced_85": {"run": 195.0, "jump": -388.0, "double": -355.0, "rise_g": 940.0, "fall_g": 1520.0, "wj_x": 252.0, "wj_y": 360.0},
	"agile_100":   {"run": 208.0, "jump": -425.0, "double": -388.0, "rise_g": 960.0, "fall_g": 1560.0, "wj_x": 265.0, "wj_y": 385.0},
}

const POGO_PROFILES := {
	"legacy_310":   -310.0,
	"balanced_420": -420.0,
	"high_455":     -455.0,
}

# Model B (Preferred trial starting point): reduced EE trigger cost with overheating retained
const WEAPON_SPECS := {
	"RIF01": [12.0, 1.0, 13.0, 0.25, 25.0, 1],
	"WPN01": [6.0,  2.0, 24.0, 0.55, 30.0, 4],
	"WPN02": [32.0, 3.0, 30.0, 0.85, 22.0, 1],
	"WPN03": [16.0, 1.0, 10.0, 0.35, 27.0, 1],
}

const ENHANCED_SHOT_EE_COST := 6.0

const WEAPON_ENERGY_MODELS := {
	"baseline":        {"RIF01": 2.0, "WPN01": 4.0, "WPN02": 5.0, "WPN03": 2.0},
	"trial_reduced":   {"RIF01": 1.0, "WPN01": 2.0, "WPN02": 3.0, "WPN03": 1.0},
	"heat_only":       {"RIF01": 0.0, "WPN01": 0.0, "WPN02": 0.0, "WPN03": 0.0},
	"model_d_enhanced":{"RIF01": 0.0, "WPN01": 0.0, "WPN02": 0.0, "WPN03": 0.0},
}

const DASH_PROFILES := {
	"baseline":      {"speed": 310.0, "duration": 0.22, "iframes": 0.22, "cooldown": 0.52},
	"trial_400":     {"speed": 400.0, "duration": 0.28, "iframes": 0.24, "cooldown": 0.50},
	"trial_420_027": {"speed": 420.0, "duration": 0.27, "iframes": 0.24, "cooldown": 0.46},
	"trial_420":     {"speed": 420.0, "duration": 0.30, "iframes": 0.24, "cooldown": 0.48},
}

@export var dash_speed: float = 420.0
@export var dash_duration: float = 0.30
@export var dash_iframe_duration: float = 0.24
@export var dash_cooldown_duration: float = 0.48
@export var run_speed: float = 195.0
@export var jump_velocity: float = -388.0
@export var double_jump_velocity: float = -355.0
@export var rise_gravity: float = 940.0
@export var fall_gravity: float = 1520.0
@export var wall_jump_speed_x: float = 252.0
@export var wall_jump_force_y: float = 360.0
@export var pogo_velocity: float = -420.0
@export var allow_same_wall_climb: bool = false
@export var ledge_hang_enabled: bool = false
@export var dash_strike_enabled: bool = false
@export var targeting_mode: String = "hybrid"
var dash_profile: String = "trial_420"
var jump_profile: String = "balanced_85"
var pogo_profile: String = "balanced_420"
var weapon_energy_model: String = "trial_reduced"

const WEAPON_DISPLAY_NAMES := {
	"RIF01": "Pulse Carbine",
	"WPN01": "Shard Repeater",
	"WPN02": "Focus Lance",
	"WPN03": "Twinline Carbine",
}

var rewind = Rewind.new()
var rewind_unlocked: bool = false
var damage_multiplier: float = 1.0
var rewind_cost: float = 25.0
var rewind_delay: float = 14.0
var max_hp: float = 100.0
var capacity: float = 100.0
var air_jumps: int = 1
var heal_charges: int = 3
var heal_timer: float = 0.0
var drop_timer: float = 0.0
var wall_lock: float = 0.0
var weapon_id: String = "RIF01"
var weapon_damage: float = 12.0
var weapon_cost: float = 1.0
var weapon_heat: float = 13.0
var weapon_interval: float = 0.25
var weapon_cooling: float = 25.0
var pellet_count: int = 1
var weapon_states: Dictionary = {}
var art: AnimatedSprite2D
var hp: float = 100.0
var energy: float = 60.0
var heat: float = 0.0
var overheated: bool = false
var shot_timer: float = 0.0
var since_shot: float = 10.0
var blade_timer: float = 0.0
var blade_dir: Vector2 = Vector2.RIGHT
var fire_dir: Vector2 = Vector2.RIGHT
var dodge_timer: float = 0.0
var dodge_cooldown: float = 0.0
var immunity: float = 0.0
var facing: float = 1.0
var weapon_facing: float = 1.0
var spawn: Vector2 = Vector2(65, 270)
var released: Dictionary = {}
var hurt_flash: float = 0.0
var knockback_vel: Vector2 = Vector2.ZERO
var air_dodges: int = 1

var _bp_modifiers: Dictionary = {
	"BP01": false,
	"BP02": false,
	"BP03": false,
	"BP04": false,
	"BP06": false,
}
var _step_timer: float = 0.0
var _vent_timer: float = 0.0
var _tick: int = 0
var _last_ground_tick: int = NEVER_TICK
var _last_press_tick: int = NEVER_TICK
var _last_wall_tick: int = NEVER_TICK
var _last_wall_normal: float = 0.0
var _was_on_floor: bool = false
var _is_wall_sliding: bool = false
var _prev_vy: float = 0.0
var _anim_state: String = ""
var _turn_timer: float = 0.0
var _land_timer: float = 0.0
var _double_jump_timer: float = 0.0
var _wall_jump_timer: float = 0.0
var _mantle_timer: float = 0.0
var _pogo_timer: float = 0.0
var _echo_release_timer: float = 0.0
var _defeat_timer: float = 0.0
var _last_wall_jump_normal: float = 0.0
var _last_wall_jump_x: float = 0.0
var _dash_strike_active: bool = false
var _was_dodging: bool = false
var _is_ledge_hanging: bool = false
var _ledge_normal: float = 0.0
var _ledge_hang_pos: Vector2 = Vector2.ZERO
var _ledge_climb_pos: Vector2 = Vector2.ZERO
var _ledge_regrab_cooldown: float = 0.0
var _ledge_collider: Object = null
var _ledge_collider_prev: Vector2 = Vector2.ZERO
var _down_blade_buffer_ticks: int = 0
var _blade_swing_id: int = 0
var _pogoed_swing_id: int = -1
var _manual_aim_timer: float = 0.0
var _prev_mouse_pos: Vector2 = Vector2.ZERO
var locked_target: CharacterBody2D = null
var target_info: Dictionary = {}
var target_candidates_provider: Callable = Callable()
var ui_blocks_combat: bool = false
var _manual_target_lock: bool = false
var last_shot_enhanced: bool = false
var last_rewind_feedback: String = ""
var _rewind_feedback_timer: float = 0.0

func _ready() -> void:
	collision_layer = 2
	# World solids use collision layer 1; one-way platforms use layer 4 (bitmask 8);
	# history-compatible Rewind shutters use layer 5 (bitmask 16).
	collision_mask = 25
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18, 36)
	shape.shape = rect
	add_child(shape)
	_setup_animations()

func _setup_animations() -> void:
	if not ResourceLoader.exists("res://art/runtime/aster_idle.png"):
		return
	art = AnimatedSprite2D.new()
	art.position = Vector2(0, -5)
	art.sprite_frames = SpriteFrames.new()
	var specs: Array = [
		["idle",         4,  6.0, true],
		["run",          8, 12.0, true],
		["turn",         2, 14.0, false],
		["jump",         4, 10.0, false],
		["fall",         4, 10.0, true],
		["double_jump",  4, 14.0, false],
		["land",         3, 16.0, false],
		["wall_slide",   3,  8.0, true],
		["wall_jump",    3, 14.0, false],
		["ledge_hang",   2,  6.0, true],
		["ledge_mantle", 3, 14.0, false],
		["dodge",        4, 16.0, false],
		["blade",        6, 18.0, false],
		["blade_up",     6, 18.0, false],
		["blade_down",   6, 18.0, false],
		["pogo",         4, 16.0, false],
		["fire",         4, 16.0, false],
		["fire_up",      4, 16.0, false],
		["fire_down",    4, 16.0, false],
		["hurt",         3, 12.0, false],
		["heal",         4,  8.0, true],
		["echo_release", 4, 10.0, false],
		["rewind",       4, 12.0, true],
		["defeat",       3,  8.0, false],
	]
	for spec: Array in specs:
		var anim_name: String = spec[0]
		var path := "res://art/runtime/aster_%s.png" % anim_name
		if not ResourceLoader.exists(path):
			continue
		var sheet: Texture2D = load(path)
		var count: int = mini(int(spec[1]), maxi(1, int(sheet.get_width() / 48)))
		art.sprite_frames.add_animation(anim_name)
		art.sprite_frames.set_animation_speed(anim_name, float(spec[2]))
		art.sprite_frames.set_animation_loop(anim_name, bool(spec[3]))
		for frame: int in range(count):
			var texture := AtlasTexture.new()
			texture.atlas = sheet
			texture.region = Rect2(frame * 48, 0, 48, 56)
			art.sprite_frames.add_frame(anim_name, texture)
	add_child(art)

func _feel() -> Node:
	return get_node_or_null("/root/GameFeel")

func _sfx(kind: String) -> void:
	var gf := _feel()
	if gf != null:
		gf.call("play_sfx", kind)

func _squash(scale_target: Vector2) -> void:
	var gf := _feel()
	if gf != null and is_instance_valid(art):
		gf.call("squash", art, scale_target)

func get_locomotion_state() -> String:
	if rewind.playing:
		return "rewind"
	if dodge_timer > 0.0:
		return "dodge"
	if _is_ledge_hanging:
		return "ledge_hang"
	if _mantle_timer > 0.0:
		return "ledge_mantle"
	if _is_wall_sliding:
		return "wall_slide"
	if _wall_jump_timer > 0.0 and not is_on_floor():
		return "wall_jump"
	if _double_jump_timer > 0.0 and not is_on_floor():
		return "double_jump"
	if not is_on_floor():
		return "fall" if velocity.y > 20.0 else "jump"
	if _land_timer > 0.0:
		return "land"
	if _turn_timer > 0.0:
		return "turn"
	if absf(velocity.x) > 8.0:
		return "run"
	return "idle"

func get_action_state() -> String:
	if _defeat_timer > 0.0:
		return "defeat"
	if hurt_flash > 0.0:
		return "hurt"
	if heal_timer > 0.0:
		return "heal"
	if _pogo_timer > 0.0:
		return "pogo"
	if blade_timer > 0.12:
		return "blade"
	if since_shot < 0.14:
		return "fire"
	if _echo_release_timer > 0.0:
		return "echo_release"
	return "none"

func can_heal() -> bool:
	return hp > 0.0 and hp < max_hp and heal_charges > 0 and heal_timer <= 0.0 \
		and not rewind.playing and not _is_ledge_hanging and dodge_timer <= 0.0 and blade_timer <= 0.0 and hurt_flash <= 0.0

func can_dodge(grounded: bool) -> bool:
	return hp > 0.0 and not rewind.playing and dodge_timer <= 0.0 and dodge_cooldown <= 0.0 \
		and blade_timer <= 0.16 and (grounded or _is_ledge_hanging or air_dodges > 0)

func can_melee() -> bool:
	var dodge_ok := dodge_timer <= 0.0 or dash_strike_enabled
	return hp > 0.0 and not rewind.playing and not _is_ledge_hanging and blade_timer <= 0.0 and dodge_ok

func can_fire(enhanced: bool = false) -> bool:
	var cost := ENHANCED_SHOT_EE_COST if (enhanced and weapon_energy_model == "model_d_enhanced") else (ENHANCED_SHOT_EE_COST + weapon_cost if enhanced else weapon_cost)
	return hp > 0.0 and not rewind.playing and not _is_ledge_hanging and heal_timer <= 0.0 and dodge_timer <= 0.0 \
		and not overheated and shot_timer <= 0.0 and energy >= cost

func cancel_transient_actions(restore_masks: bool = true) -> void:
	# Preserves weapon heat/overheat, shot_timer, dodge_cooldown, charges, and EE.
	heal_timer = 0.0
	dodge_timer = 0.0
	blade_timer = 0.0
	drop_timer = 0.0
	wall_lock = 0.0
	hurt_flash = 0.0
	knockback_vel = Vector2.ZERO
	_is_wall_sliding = false
	_is_ledge_hanging = false
	_ledge_normal = 0.0
	_ledge_collider = null
	_last_press_tick = NEVER_TICK
	_last_wall_tick = NEVER_TICK
	_last_wall_normal = 0.0
	_last_wall_jump_normal = 0.0
	_last_wall_jump_x = 0.0
	_down_blade_buffer_ticks = 0
	_turn_timer = 0.0
	_land_timer = 0.0
	_double_jump_timer = 0.0
	_wall_jump_timer = 0.0
	_mantle_timer = 0.0
	_pogo_timer = 0.0
	_echo_release_timer = 0.0
	_defeat_timer = 0.0
	_dash_strike_active = false
	_was_dodging = false
	last_shot_enhanced = false
	if restore_masks:
		set_collision_mask_value(4, true)
		if not rewind.playing:
			set_collision_mask_value(5, true)

func _on_rewind_started() -> void:
	cancel_transient_actions(true)

func _on_rewind_finished() -> void:
	set_collision_mask_value(4, true)
	velocity = Vector2.ZERO
	knockback_vel = Vector2.ZERO
	_last_ground_tick = NEVER_TICK
	_last_press_tick = NEVER_TICK
	_last_wall_tick = NEVER_TICK
	_turn_timer = 0.0
	_land_timer = 0.0
	_double_jump_timer = 0.0
	_wall_jump_timer = 0.0
	_mantle_timer = 0.0
	_is_wall_sliding = false
	weapon_facing = facing

func try_activate_rewind() -> Dictionary:
	var started: bool = rewind.begin(self)
	if started:
		last_rewind_feedback = "Rewind Activated"
		_rewind_feedback_timer = 1.2
		_sfx("rewind")
		_update_visuals()
		changed.emit()
		queue_redraw()
		rewind_feedback.emit(true, last_rewind_feedback)
		return {"ok": true, "code": "ready", "reason": last_rewind_feedback}
	last_rewind_feedback = rewind.last_fail_reason
	_rewind_feedback_timer = 2.0
	_sfx("rewind_fail")
	changed.emit()
	rewind_feedback.emit(false, last_rewind_feedback)
	return {"ok": false, "code": rewind.last_fail_code, "reason": last_rewind_feedback}

func _physics_process(dt: float) -> void:
	_tick += 1
	shot_timer = maxf(0.0, shot_timer - dt)
	blade_timer = maxf(0.0, blade_timer - dt)
	dodge_cooldown = maxf(0.0, dodge_cooldown - dt)
	dodge_timer = maxf(0.0, dodge_timer - dt)
	immunity = maxf(0.0, immunity - dt)
	hurt_flash = maxf(0.0, hurt_flash - dt)
	_turn_timer = maxf(0.0, _turn_timer - dt)
	_land_timer = maxf(0.0, _land_timer - dt)
	_double_jump_timer = maxf(0.0, _double_jump_timer - dt)
	_wall_jump_timer = maxf(0.0, _wall_jump_timer - dt)
	_mantle_timer = maxf(0.0, _mantle_timer - dt)
	_ledge_regrab_cooldown = maxf(0.0, _ledge_regrab_cooldown - dt)
	_manual_aim_timer = maxf(0.0, _manual_aim_timer - dt)
	_rewind_feedback_timer = maxf(0.0, _rewind_feedback_timer - dt)
	if _down_blade_buffer_ticks > 0:
		_down_blade_buffer_ticks -= 1
	var cur_mouse := get_global_mouse_position()
	if cur_mouse.distance_squared_to(_prev_mouse_pos) > 9.0:
		_prev_mouse_pos = cur_mouse
		var pi_ptr := get_node_or_null("/root/PlatformInput")
		if pi_ptr != null and bool(pi_ptr.get("pointer_aim")):
			_manual_aim_timer = 0.85
	_pogo_timer = maxf(0.0, _pogo_timer - dt)
	if blade_timer <= 0.12:
		_dash_strike_active = false
	_echo_release_timer = maxf(0.0, _echo_release_timer - dt)
	_defeat_timer = maxf(0.0, _defeat_timer - dt)
	since_shot += dt
	if since_shot >= 0.5:
		heat = maxf(0.0, heat - weapon_cooling * dt)
	if overheated and heat <= 35.0:
		overheated = false
	for id: String in weapon_states:
		if id != weapon_id:
			var stored: Dictionary = weapon_states[id]
			stored.since += dt
			if stored.since > 0.5:
				stored.heat = maxf(0.0, stored.heat - stored.cooling * dt)
			if stored.heat <= 35.0:
				stored.locked = false
	if rewind.tick(self, dt):
		_update_visuals()
		changed.emit()
		queue_redraw()
		return
	if Input.is_action_just_pressed("rewind"):
		var rew_res := try_activate_rewind()
		if bool(rew_res["ok"]):
			return
	if Input.is_action_just_pressed("heal"):
		begin_heal()
	if heal_timer > 0.0:
		heal_timer = maxf(0.0, heal_timer - dt)
		if heal_timer == 0.0 and hp > 0.0 and heal_charges > 0:
			heal_charges -= 1
			hp = minf(max_hp, hp + 30.0)
			_sfx("heal")
			_squash(Vector2(1.16, 0.86))

	wall_lock = maxf(0.0, wall_lock - dt)
	_vent_timer = maxf(0.0, _vent_timer - dt)
	if heat >= 75.0 and _vent_timer <= 0.0:
		_vent_timer = 0.45
		_sfx("vent_steam")
		var gf_v := _feel()
		if gf_v != null:
			gf_v.call("spawn_burst", get_parent(), global_position + Vector2(facing * 6.0, -8.0), Color("e6f4f6"), 3, 45.0, 2.0)

	var grounded := is_on_floor()
	if grounded and not _was_on_floor and _prev_vy > 140.0:
		_land_timer = 0.14
		landed.emit(_prev_vy)
		_sfx("land")
		_squash(Vector2(1.22, 0.78))
		var gf_l := _feel()
		if gf_l != null:
			gf_l.call("spawn_burst", get_parent(), global_position + Vector2(0, 14), Color("b8c6cc"), 5, 65.0, 2.0)
	if grounded and velocity.y >= 0.0:
		air_jumps = 1
		air_dodges = 1
		_last_ground_tick = _tick
		_last_wall_tick = NEVER_TICK
		_last_wall_normal = 0.0
		_last_wall_jump_normal = 0.0
		_last_wall_jump_x = 0.0
	if grounded and absf(velocity.x) > 35.0 and dodge_timer <= 0.0:
		_step_timer -= dt
		if _step_timer <= 0.0:
			_step_timer = 0.24
			_sfx(_footstep_kind())
	else:
		_step_timer = minf(_step_timer, 0.08)

	if drop_timer > 0.0:
		drop_timer = maxf(0.0, drop_timer - dt)
		if drop_timer == 0.0:
			set_collision_mask_value(4, true)
	else:
		set_collision_mask_value(4, true)

	if Input.is_action_just_pressed("jump"):
		if Input.is_action_pressed("down") and grounded and begin_drop_through():
			pass
		else:
			_last_press_tick = _tick

	var direction: float = Input.get_axis("left", "right")
	if _is_ledge_hanging:
		_process_ledge_hang(direction, dt)
		return
	if direction != 0.0 and dodge_timer <= 0.0:
		var next_facing := signf(direction)
		if grounded and absf(velocity.x) > 40.0 and next_facing != facing:
			_turn_timer = 0.12
		facing = next_facing

	if Input.is_action_just_pressed("dodge") and can_dodge(grounded):
		if not grounded:
			air_dodges -= 1
		heal_timer = 0.0
		blade_timer = 0.0
		_dash_strike_active = false
		dodge_timer = dash_duration
		dodge_cooldown = dash_cooldown_duration
		immunity = maxf(immunity, dash_iframe_duration)
		velocity.y = minf(velocity.y, 0.0)
		wall_lock = 0.0
		_sfx("dodge")
		_squash(Vector2(1.25, 0.8))
		var gf_d := _feel()
		if gf_d != null:
			gf_d.call("spawn_burst", get_parent(), global_position, Color("9ef5ea"), 6, 85.0, 2.5)

	if knockback_vel.length_squared() > 4.0:
		knockback_vel = knockback_vel.move_toward(Vector2.ZERO, 1400.0 * dt)
	else:
		knockback_vel = Vector2.ZERO

	if wall_lock <= 0.0:
		if dodge_timer > 0.0:
			velocity.x = facing * dash_speed
			_was_dodging = true
		else:
			if _was_dodging:
				_was_dodging = false
				if absf(velocity.x) > run_speed:
					velocity.x = signf(velocity.x) * run_speed
			if heal_timer > 0.0:
				velocity.x = 0.0
			else:
				var target_vx := direction * run_speed + knockback_vel.x
				var reversing := absf(direction) > 0.01 and absf(velocity.x) > 25.0 and signf(direction) != signf(velocity.x)
				var base_accel := (GROUND_ACCEL if grounded else AIR_ACCEL) * (1.45 if reversing else 1.0)
				var accel := base_accel if absf(direction) > 0.01 else (GROUND_DECEL if grounded else AIR_DECEL)
				velocity.x = move_toward(velocity.x, target_vx, accel * dt)

	# Asymmetric Hollow Knight / Silksong gravity with apex hang
	var gravity := fall_gravity if velocity.y > 0.0 else rise_gravity
	if Input.is_action_pressed("jump") and absf(velocity.y) < APEX_THRESHOLD and not grounded:
		gravity *= APEX_HANG
	if dodge_timer > 0.0:
		gravity *= 0.20
	velocity.y = minf(velocity.y + gravity * dt, MAX_FALL_SPEED)

	var jump_buffered := (_tick - _last_press_tick) <= BUFFER_TICKS
	var coyote_ok := (_tick - _last_ground_tick) <= COYOTE_TICKS
	var detected_wall_n := _detect_wall_normal() if not grounded else 0.0
	if not is_zero_approx(detected_wall_n):
		_last_wall_tick = _tick
		_last_wall_normal = detected_wall_n
	var wall_normal_x := detected_wall_n if not is_zero_approx(detected_wall_n) else _last_wall_normal
	var wall_coyote_ok := not grounded and (not is_zero_approx(detected_wall_n) or (_tick - _last_wall_tick) <= WALL_COYOTE_TICKS) and not is_zero_approx(wall_normal_x)

	if jump_buffered and coyote_ok:
		velocity.y = jump_velocity
		_last_press_tick = NEVER_TICK
		_last_ground_tick = NEVER_TICK
		if not Input.is_action_pressed("jump"):
			velocity.y *= 0.5
		jumped.emit(false)
		_sfx("jump")
		_squash(Vector2(0.82, 1.22))
	elif jump_buffered and wall_coyote_ok:
		var same_wall_repeat := not allow_same_wall_climb \
			and is_equal_approx(_last_wall_jump_normal, wall_normal_x) \
			and absf(global_position.x - _last_wall_jump_x) <= 18.0
		var wj_vel := Vector2(wall_normal_x * wall_jump_speed_x, -wall_jump_force_y)
		if same_wall_repeat:
			# Prevent accidental infinite scaling of a single flat wall while keeping a safe kick-off.
			wj_vel = Vector2(wall_normal_x * wall_jump_speed_x * 0.92, -135.0)
		else:
			_last_wall_jump_normal = wall_normal_x
			_last_wall_jump_x = global_position.x
		velocity = wj_vel
		dodge_timer = 0.0
		facing = wall_normal_x
		wall_lock = 0.12
		_wall_jump_timer = 0.20
		_last_press_tick = NEVER_TICK
		_last_wall_tick = NEVER_TICK
		_last_wall_normal = 0.0
		_is_wall_sliding = false
		if not Input.is_action_pressed("jump"):
			velocity.y *= 0.65
		jumped.emit(false)
		_sfx("wall_jump")
		_squash(Vector2(0.82, 1.22))
		var gf_wj := _feel()
		if gf_wj != null:
			gf_wj.call("spawn_burst", get_parent(), global_position - Vector2(wall_normal_x * 9.0, 0.0), Color("c5ccb8"), 5, 70.0, 2.0)
	elif jump_buffered and air_jumps > 0:
		velocity.y = double_jump_velocity
		air_jumps -= 1
		_double_jump_timer = 0.22
		_last_press_tick = NEVER_TICK
		_last_wall_jump_normal = 0.0
		jumped.emit(true)
		_sfx("jump")
		_squash(Vector2(0.84, 1.18))

	var pushing_wall := is_on_wall() and not grounded and not is_zero_approx(get_wall_normal().x) and absf(direction) > 0.1 and signf(direction) == -signf(get_wall_normal().x)
	_is_wall_sliding = pushing_wall and velocity.y > 0.0 and dodge_timer <= 0.0
	if _is_wall_sliding and velocity.y > 75.0:
		velocity.y = 75.0
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= 0.5

	_prev_vy = velocity.y
	_was_on_floor = grounded
	if velocity.y < 0.0:
		_try_corner_correction(dt)
	move_and_slide()
	if ledge_hang_enabled and not is_on_floor() and _ledge_regrab_cooldown <= 0.0 and dodge_timer <= 0.0 and hurt_flash <= 0.0 and velocity.y >= -40.0:
		var pref_dir := signf(direction) if absf(direction) > 0.1 else facing
		_try_begin_ledge_hang(pref_dir)
	if dodge_timer > 0.0 and is_on_wall() and not is_zero_approx(get_wall_normal().x) and signf(get_wall_normal().x) == -facing:
		dodge_timer = 0.0
	if is_on_wall() and not is_on_floor() and not is_zero_approx(get_wall_normal().x):
		_last_wall_tick = _tick
		_last_wall_normal = signf(get_wall_normal().x)
	if not _was_on_floor and is_on_floor() and _prev_vy > 140.0:
		var gf_land := _feel()
		if gf_land != null:
			gf_land.call("spawn_burst", get_parent(), global_position + Vector2(0, 16), Color("c5ccb8"), 5, 55.0, 2.0)

	if rewind_unlocked:
		rewind.record(self, dt)
	_refresh_auto_target(direction)
	if not _is_pointer_over_ui():
		if Input.is_key_pressed(KEY_G) and weapon_energy_model == "model_d_enhanced" and can_fire(true):
			try_fire(true)
		elif Input.is_action_pressed("fire"):
			var want_enh := Input.is_key_pressed(KEY_ALT) and weapon_energy_model == "model_d_enhanced"
			if can_fire(want_enh):
				try_fire(want_enh)
		if Input.is_action_just_pressed("melee"):
			if can_melee():
				_perform_blade()
			elif not is_on_floor() and Input.is_action_pressed("down"):
				_down_blade_buffer_ticks = DOWN_BLADE_BUFFER_TICKS
		elif _down_blade_buffer_ticks > 0 and not is_on_floor() and can_melee() and Input.is_action_pressed("down"):
			_down_blade_buffer_ticks = 0
			_perform_blade(true)
	if global_position.y > float(get_meta("fall_limit_y", 450.0)):
		defeat()
	_update_visuals()
	changed.emit()
	queue_redraw()

func _detect_wall_normal() -> float:
	if is_on_wall() and not is_zero_approx(get_wall_normal().x):
		return signf(get_wall_normal().x)
	var space := get_world_2d().direct_space_state
	if space == null:
		return 0.0
	var probe := RectangleShape2D.new()
	probe.size = Vector2(3.0, 26.0)
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = probe
	params.collision_mask = 1
	params.exclude = [get_rid()]
	for side_dir: float in [-1.0, 1.0]:
		params.transform = Transform2D(0.0, global_position + Vector2(side_dir * 9.5, -2.0))
		if not space.intersect_shape(params).is_empty():
			return -side_dir
	return 0.0

func _shape_clear_at(center: Vector2) -> bool:
	var space := get_world_2d().direct_space_state
	if space == null:
		return false
	var box := RectangleShape2D.new()
	box.size = Vector2(17.0, 35.0)
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = box
	params.transform = Transform2D(0.0, center)
	params.collision_mask = 1
	params.exclude = [get_rid()]
	return space.intersect_shape(params).is_empty()

func _try_begin_ledge_hang(pref_dir: float) -> void:
	var space := get_world_2d().direct_space_state
	if space == null:
		return
	var dir_sign := signf(pref_dir) if not is_zero_approx(pref_dir) else facing
	var wall_ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -6.0), global_position + Vector2(dir_sign * 13.5, -6.0), 1)
	wall_ray.exclude = [get_rid()]
	var wh: Dictionary = space.intersect_ray(wall_ray)
	if wh.is_empty():
		return
	var wn := signf((wh.normal as Vector2).x)
	if absf((wh.normal as Vector2).x) < 0.7 or is_zero_approx(wn):
		return
	# Verify clear space above corner edge
	var head_ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -24.0), Vector2(wh.position.x - wn * 6.0, global_position.y - 24.0), 1)
	head_ray.exclude = [get_rid()]
	if not space.intersect_ray(head_ray).is_empty():
		return
	# Trace exact top surface downward
	var top_ray := PhysicsRayQueryParameters2D.create(Vector2(wh.position.x - wn * 6.0, global_position.y - 24.0), Vector2(wh.position.x - wn * 6.0, global_position.y + 4.0), 1)
	top_ray.exclude = [get_rid()]
	var th: Dictionary = space.intersect_ray(top_ray)
	if th.is_empty() or (th.normal as Vector2).y > -0.7:
		return
	var hang_pos := Vector2(wh.position.x + wn * 10.5, th.position.y + 18.0)
	var climb_pos := Vector2(wh.position.x - wn * 10.0, th.position.y - 19.0)
	if not _shape_clear_at(hang_pos) or not _shape_clear_at(climb_pos):
		return
	_is_ledge_hanging = true
	_ledge_normal = wn
	_ledge_hang_pos = hang_pos
	_ledge_climb_pos = climb_pos
	_ledge_collider = wh.collider
	_ledge_collider_prev = (_ledge_collider as Node2D).global_position if _ledge_collider is Node2D else Vector2.ZERO
	global_position = hang_pos
	velocity = Vector2.ZERO
	facing = -wn
	_is_wall_sliding = false
	wall_lock = 0.0
	dodge_timer = 0.0
	_sfx("ledge_grab")
	_squash(Vector2(0.92, 1.08))

func _begin_ledge_mantle() -> void:
	_is_ledge_hanging = false
	_ledge_regrab_cooldown = 0.25
	var up_delta := Vector2(0.0, _ledge_climb_pos.y - global_position.y)
	if not test_move(global_transform, up_delta):
		move_and_collide(up_delta)
	var over_delta := Vector2(_ledge_climb_pos.x - global_position.x, 0.0)
	if not test_move(global_transform, over_delta):
		move_and_collide(over_delta)
	_mantle_timer = 0.18
	velocity = Vector2(-_ledge_normal * 45.0, 0.0)
	_ledge_collider = null
	_sfx("ledge_mantle")
	_squash(Vector2(0.90, 1.12))

func _process_ledge_hang(direction: float, dt: float) -> void:
	# Track optional moving platform support cleanly
	if is_instance_valid(_ledge_collider) and _ledge_collider is Node2D:
		var n2 := _ledge_collider as Node2D
		var delta_m := n2.global_position - _ledge_collider_prev
		_ledge_collider_prev = n2.global_position
		_ledge_hang_pos += delta_m
		_ledge_climb_pos += delta_m
	global_position = _ledge_hang_pos
	velocity = Vector2.ZERO
	facing = -_ledge_normal
	var push_toward := direction * (-_ledge_normal) > 0.1
	var push_away := direction * _ledge_normal > 0.1
	if Input.is_action_just_pressed("down"):
		_is_ledge_hanging = false
		_ledge_collider = null
		_ledge_regrab_cooldown = 0.30
		velocity = Vector2(_ledge_normal * 20.0, 45.0)
	elif Input.is_action_just_pressed("dodge") and can_dodge(false):
		if air_dodges > 0 and not is_on_floor():
			air_dodges -= 1
		_is_ledge_hanging = false
		_ledge_collider = null
		_ledge_regrab_cooldown = 0.28
		facing = _ledge_normal if push_away or absf(direction) <= 0.1 else -_ledge_normal
		dodge_timer = dash_duration
		dodge_cooldown = dash_cooldown_duration
		immunity = maxf(immunity, dash_iframe_duration)
		velocity = Vector2(facing * dash_speed, 0.0)
		_sfx("dodge")
	elif Input.is_action_just_pressed("jump") or (_tick - _last_press_tick) <= BUFFER_TICKS:
		_last_press_tick = NEVER_TICK
		if push_away:
			_is_ledge_hanging = false
			_ledge_collider = null
			_ledge_regrab_cooldown = 0.28
			_last_wall_jump_normal = 0.0
			velocity = Vector2(_ledge_normal * wall_jump_speed_x, -wall_jump_force_y)
			facing = _ledge_normal
			wall_lock = 0.12
			_wall_jump_timer = 0.22
			_sfx("wall_jump")
			_squash(Vector2(0.82, 1.22))
			jumped.emit(false)
		elif push_toward or Input.is_action_pressed("up") or absf(direction) <= 0.1:
			_begin_ledge_mantle()
	elif Input.is_action_just_pressed("up"):
		_begin_ledge_mantle()

	if rewind_unlocked:
		rewind.record(self, dt)
	_prev_vy = 0.0
	_was_on_floor = false
	_update_visuals()
	changed.emit()
	queue_redraw()

func _try_corner_correction(dt: float) -> void:
	var motion := Vector2(0.0, velocity.y * dt)
	if not test_move(global_transform, motion):
		return
	for offset_px: int in range(1, 6):
		for sign_x: float in [-1.0, 1.0]:
			var shifted := global_transform.translated(Vector2(sign_x * float(offset_px), 0.0))
			if not test_move(shifted, motion):
				global_position.x += sign_x * float(offset_px)
				return

func _perform_blade(force_down: bool = false) -> void:
	if not can_melee():
		return
	heal_timer = 0.0
	_blade_swing_id += 1
	_dash_strike_active = dash_strike_enabled and dodge_timer > 0.0
	if _dash_strike_active:
		dodge_timer = 0.0
		velocity.x = facing * maxf(absf(velocity.x), 240.0)
	blade_timer = 0.34
	if force_down or (Input.is_action_pressed("down") and not is_on_floor()):
		blade_dir = Vector2(0.0, 1.0)
	elif Input.is_action_pressed("up"):
		blade_dir = Vector2(0.0, -1.0)
	else:
		blade_dir = Vector2(facing, 0.0)
		if is_on_floor() and not _dash_strike_active:
			velocity.x += facing * 42.0
	_sfx("dash_strike" if _dash_strike_active else "slash")
	_squash(Vector2(1.16, 0.88) if _dash_strike_active else Vector2(1.12, 0.92))
	blade.emit(global_position, facing)
	blade_directed.emit(global_position, blade_dir)

func _is_oneway_collider(collider: Object) -> bool:
	if collider == null:
		return false
	if collider is CollisionObject2D:
		var co := collider as CollisionObject2D
		return co.get_collision_layer_value(4) and not co.get_collision_layer_value(1)
	if collider is TileMapLayer:
		var tml := collider as TileMapLayer
		if tml.tile_set != null and tml.tile_set.get_physics_layers_count() > 0:
			var layer_bits: int = tml.tile_set.get_physics_layer_collision_layer(0)
			return (layer_bits & 8) != 0 and (layer_bits & 1) == 0
	return false

func _is_supported_by_oneway() -> bool:
	if not is_on_floor():
		return false
	var saw_oneway := false
	for i: int in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		if col == null:
			continue
		if col.get_normal().dot(up_direction) > 0.7:
			var collider := col.get_collider()
			if _is_oneway_collider(collider):
				saw_oneway = true
	var space := get_world_2d().direct_space_state
	if space != null:
		var box := RectangleShape2D.new()
		box.size = Vector2(14.0, 4.0)
		var solid_q := PhysicsShapeQueryParameters2D.new()
		solid_q.shape = box
		solid_q.transform = Transform2D(0.0, global_position + Vector2(0.0, 19.0))
		solid_q.collision_mask = 1
		solid_q.exclude = [get_rid()]
		if not space.intersect_shape(solid_q).is_empty():
			return false
		var oneway_q := PhysicsShapeQueryParameters2D.new()
		oneway_q.shape = box
		oneway_q.transform = Transform2D(0.0, global_position + Vector2(0.0, 19.0))
		oneway_q.collision_mask = 8
		oneway_q.exclude = [get_rid()]
		if not space.intersect_shape(oneway_q).is_empty():
			return true
	return saw_oneway

func _footstep_kind() -> String:
	var wx: float = global_position.x
	var wy: float = global_position.y
	if (wx >= 1740.0 and wx <= 2100.0 and wy > 350.0) or (wx >= 8750.0 and wx <= 9300.0 and wy > 490.0) or (wx >= 14460.0 and wx <= 14920.0 and wy > 515.0):
		return "step_water"
	for i: int in range(get_slide_collision_count()):
		var col := get_slide_collision(i)
		if col == null or col.get_normal().dot(up_direction) <= 0.7:
			continue
		var collider := col.get_collider()
		if collider == null:
			continue
		if collider.has_meta("surface_material"):
			return "step_" + str(collider.get_meta("surface_material"))
		if collider is TileMapLayer:
			var tml := collider as TileMapLayer
			var sample_pos: Vector2 = col.get_position() + Vector2(0.0, 4.0)
			var cell: Vector2i = tml.local_to_map(tml.to_local(sample_pos))
			var td: TileData = tml.get_cell_tile_data(cell)
			if td == null:
				cell = tml.local_to_map(tml.to_local(global_position + Vector2(0.0, 20.0)))
				td = tml.get_cell_tile_data(cell)
			if td != null:
				var sid: int = tml.get_cell_source_id(cell)
				var atlas: Vector2i = tml.get_cell_atlas_coords(cell)
				if sid == 2:
					return "step_metal"
				if sid == 0 and atlas.y <= 4:
					return "step_grass"
				return "step_stone"
		var cname := str(collider.name)
		if "Tread" in cname or "Stair" in cname or "Balcony" in cname or "Deck" in cname or "Bough" in cname or "Bridge" in cname or "Landing" in cname or "Roof" in cname:
			return "step_wood"
		if "Wilds" in cname:
			return "step_grass"
		if "Street" in cname or "Service" in cname or "TowerFoundation" in cname or "Step" in cname:
			return "step_stone"
	if wx >= 1450.0 and wx <= 4640.0 and wy < 320.0 or (wx >= 8160.0 and wx <= 10560.0 and wy < 320.0):
		return "step_grass"
	if (wx >= 10560.0 and wx <= 11200.0) or (wx >= 12700.0 and wx <= 13440.0) or (wx >= 5800.0 and wx <= 6600.0):
		return "step_metal"
	return "step_stone"

func pogo_bounce(horizontal_dir: float = 0.0, swing_id: int = -1) -> bool:
	var active_id := swing_id if swing_id >= 0 else _blade_swing_id
	if _pogoed_swing_id == active_id and swing_id >= 0:
		return false
	_pogoed_swing_id = active_id
	velocity.y = pogo_velocity
	var steer := horizontal_dir if not is_zero_approx(horizontal_dir) else Input.get_axis("left", "right")
	if absf(steer) > 0.1:
		var push_sign := signf(steer)
		facing = push_sign
		velocity.x = push_sign * maxf(absf(velocity.x), 205.0)
	dodge_timer = 0.0
	wall_lock = 0.0
	_last_wall_jump_normal = 0.0
	_pogo_timer = 0.24
	air_jumps = 1
	air_dodges = 1
	dodge_cooldown = 0.0
	_sfx("pogo")
	_squash(Vector2(0.84, 1.24))
	return true

func apply_knockback(impulse: Vector2) -> void:
	knockback_vel = impulse
	velocity.x = impulse.x
	velocity.y = minf(velocity.y, impulse.y)

func _update_visuals() -> void:
	if not is_instance_valid(art):
		return
	var loco := get_locomotion_state()
	var act := get_action_state()
	var shooting_now := (act == "fire" or since_shot < 0.16)
	var visual_facing := weapon_facing if (shooting_now and absf(Input.get_axis("left", "right")) <= 0.1) else facing
	art.flip_h = visual_facing < 0.0
	if _defeat_timer > 0.0:
		art.modulate = Color(0.85, 0.90, 0.95, 0.85)
	elif hurt_flash > 0.0:
		art.modulate = Color(1.0, 0.55, 0.55)
	elif rewind.playing:
		art.modulate = Color(0.68, 0.96, 1.0, 0.86)
	elif heal_timer > 0.0:
		art.modulate = Color(0.75, 0.98, 1.0)
	elif dodge_timer > 0.0:
		art.modulate = Color(0.82, 0.96, 1.0, 0.72)
	else:
		art.modulate = Color.WHITE

	var candidates: Array[String] = []
	var keep_loco_during_fire := (act == "fire") and (loco in ["run", "jump", "fall", "double_jump", "wall_slide", "ledge_mantle"])
	if not keep_loco_during_fire:
		match act:
			"defeat":
				candidates.append_array(["defeat", "hurt"])
			"hurt":
				candidates.append("hurt")
			"heal":
				candidates.append_array(["heal", "idle"])
			"pogo":
				candidates.append_array(["pogo", "blade_down", "blade", "jump"])
			"blade":
				if blade_dir.y < -0.5:
					candidates.append_array(["blade_up", "blade"])
				elif blade_dir.y > 0.5:
					candidates.append_array(["blade_down", "blade"])
				else:
					candidates.append("blade")
			"fire":
				if fire_dir.y < -0.5:
					candidates.append_array(["fire_up", "fire"])
				elif fire_dir.y > 0.5:
					candidates.append_array(["fire_down", "fire"])
				else:
					candidates.append("fire")
			"echo_release":
				candidates.append_array(["echo_release", "idle"])
	match loco:
		"rewind":
			candidates.append_array(["rewind", "dodge"])
		"dodge":
			candidates.append("dodge")
		"ledge_hang":
			candidates.append_array(["ledge_hang", "wall_slide", "fall"])
		"ledge_mantle":
			candidates.append_array(["ledge_mantle", "jump"])
		"wall_slide":
			candidates.append_array(["wall_slide", "fall", "jump"])
		"wall_jump":
			candidates.append_array(["wall_jump", "jump"])
		"double_jump":
			candidates.append_array(["double_jump", "jump"])
		"fall":
			candidates.append_array(["fall", "jump"])
		"jump":
			candidates.append("jump")
		"land":
			candidates.append_array(["land", "idle"])
		"turn":
			candidates.append_array(["turn", "run"])
		"run":
			candidates.append("run")
		_:
			candidates.append("idle")

	var next_anim := "idle"
	for cname: String in candidates:
		if art.sprite_frames.has_animation(cname):
			next_anim = cname
			break
	if next_anim != _anim_state:
		_anim_state = next_anim
		art.play(next_anim)

func begin_heal() -> bool:
	# Repeated input must not restart an in-progress charge. Damage, dodge,
	# blade attacks and Rewind interrupt it without consuming a charge.
	if not can_heal():
		return false
	heal_timer = 0.8
	return true

func begin_drop_through() -> bool:
	if not _is_supported_by_oneway():
		return false
	# Some authored routes stack one-way decks ~128 px apart; keep the bypass
	# active long enough to clear stacked grates into undercrofts cleanly.
	drop_timer = 0.4
	set_collision_mask_value(4, false)
	velocity.y = 60.0
	_last_press_tick = NEVER_TICK
	_last_ground_tick = NEVER_TICK
	return true

func _is_pointer_over_ui() -> bool:
	if ui_blocks_combat:
		return true
	var vp := get_viewport()
	if vp == null:
		return false
	var hovered: Control = vp.gui_get_hovered_control()
	if hovered == null:
		return false
	return hovered is BaseButton or hovered is Range or hovered is TabBar

func _gather_target_candidates() -> Array:
	if target_candidates_provider.is_valid():
		var res: Variant = target_candidates_provider.call()
		if res is Array:
			return res
	var p_node: Node = get_parent()
	while p_node != null:
		if p_node.get("actors") is Array:
			return p_node.get("actors")
		p_node = p_node.get_parent()
	return []

func _refresh_auto_target(direction: float = 0.0) -> void:
	if locked_target != null and not is_instance_valid(locked_target):
		locked_target = null
		_manual_target_lock = false
	if targeting_mode == "manual":
		locked_target = null
		_manual_target_lock = false
		target_info = {"reason": "manual_mode"}
		return
	var space := get_world_2d().direct_space_state if get_world_2d() != null else null
	var candidates := _gather_target_candidates()
	if _manual_target_lock and is_instance_valid(locked_target):
		var hp_val: Variant = locked_target.get("hp")
		var alive := (hp_val == null or float(hp_val) > 0.0)
		var base_tpos := locked_target.global_position + Vector2(0.0, -4.0)
		var geom := CombatResolver.resolve_muzzle_and_aim(global_position, base_tpos)
		var w_range := CombatResolver.weapon_range(weapon_id)
		var ex: Array[RID] = [get_rid(), locked_target.get_rid()]
		var shoulder := global_position + Vector2(0.0, -5.0)
		var los_ok := CombatResolver.has_line_of_sight(space, shoulder, geom["muzzle"], ex) and CombatResolver.has_line_of_sight(space, geom["muzzle"], base_tpos, ex)
		if alive and float(geom["dist"]) <= w_range and los_ok:
			target_info = {
				"target": locked_target,
				"aim_dir": geom["aim_dir"],
				"muzzle": geom["muzzle"],
				"target_pt": base_tpos,
				"score": 1.0,
				"dist": float(geom["dist"]),
				"reason": "manual_cycle",
			}
			return
		_manual_target_lock = false
		locked_target = null
	var pref := Vector2(signf(direction) if absf(direction) > 0.1 else facing, -1.0 if Input.is_action_pressed("up") else (1.0 if Input.is_action_pressed("down") else 0.0))
	var prev_t := locked_target
	target_info = CombatResolver.select_ranged_target(space, self, candidates, pref, locked_target, true, true)
	locked_target = target_info.get("target", null) as CharacterBody2D
	if locked_target != null and locked_target != prev_t and not OS.has_feature("headless"):
		_sfx("target_lock")

func cycle_target() -> CharacterBody2D:
	if locked_target != null and not is_instance_valid(locked_target):
		locked_target = null
	var space := get_world_2d().direct_space_state if get_world_2d() != null else null
	locked_target = CombatResolver.cycle_ranged_target(space, self, _gather_target_candidates(), Vector2(facing, 0.0), locked_target)
	if locked_target != null:
		_manual_target_lock = true
		var tpos := locked_target.global_position + Vector2(0.0, -4.0)
		var geom := CombatResolver.resolve_muzzle_and_aim(global_position, tpos)
		target_info = {
			"target": locked_target,
			"aim_dir": geom["aim_dir"],
			"muzzle": geom["muzzle"],
			"target_pt": tpos,
			"score": 1.0,
			"dist": float(geom["dist"]),
			"reason": "manual_cycle",
		}
		_sfx("target_lock")
	else:
		_manual_target_lock = false
		target_info = {"reason": CombatResolver.diagnose_targeting_state(space, self, _gather_target_candidates())}
	return locked_target

func resolve_aim_direction() -> Vector2:
	var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", 0.22)
	if stick.length() > 0.15:
		return stick.normalized()
	if targeting_mode == "manual" or (targeting_mode == "hybrid" and _manual_aim_timer > 0.0):
		var pi := get_node_or_null("/root/PlatformInput")
		if is_instance_valid(pi):
			var manual := pi.call("aim", global_position, get_global_mouse_position(), facing) as Vector2
			if manual.length_squared() > 0.01:
				return manual.normalized()
	if is_instance_valid(locked_target):
		var target_pt: Vector2 = target_info.get("target_pt", locked_target.global_position + Vector2(0.0, -4.0))
		var geom := CombatResolver.resolve_muzzle_and_aim(global_position, target_pt)
		return (geom["aim_dir"] as Vector2).normalized()
	var dpad_aim := Vector2(facing, -1.0 if Input.is_action_pressed("up") else (1.0 if Input.is_action_pressed("down") and not is_on_floor() else 0.0))
	return dpad_aim.normalized()

func try_fire(enhanced: bool = false) -> bool:
	if not can_fire(enhanced):
		return false
	var use_enhanced := enhanced
	var cost := ENHANCED_SHOT_EE_COST if (use_enhanced and weapon_energy_model == "model_d_enhanced") else (ENHANCED_SHOT_EE_COST + weapon_cost if use_enhanced else weapon_cost)
	var heat_gain := weapon_heat * (1.35 if use_enhanced else 1.0)
	energy -= cost
	heat = minf(100.0, heat + heat_gain)
	var just_overheated := heat >= 100.0
	overheated = just_overheated
	since_shot = 0.0
	shot_timer = weapon_interval
	last_shot_enhanced = use_enhanced
	var move_dir := Input.get_axis("left", "right")
	_refresh_auto_target(move_dir)
	var aim: Vector2 = resolve_aim_direction()
	if aim == Vector2.ZERO:
		aim = Vector2(facing, 0.0)
	fire_dir = aim.normalized()
	if absf(fire_dir.x) > 0.15:
		weapon_facing = signf(fire_dir.x)
	else:
		weapon_facing = facing
	# Preserve movement orientation while running/retreating; only turn idle body toward aim.
	if absf(move_dir) <= 0.1 and absf(fire_dir.x) > 0.22:
		facing = signf(fire_dir.x)
	_squash(Vector2(0.94, 1.04))
	if just_overheated:
		_sfx("overheat")
	elif use_enhanced:
		_sfx("shoot_enhanced")
	elif weapon_id == "WPN01":
		_sfx("shoot_wpn01")
	elif weapon_id == "WPN02":
		_sfx("shoot_wpn02")
	elif weapon_id == "WPN03":
		_sfx("shoot_wpn03")
	else:
		_sfx("shoot")
	for pellet in range(pellet_count):
		shot.emit(global_position, aim.rotated((float(pellet) - float(pellet_count - 1) / 2.0) * 0.07))
	return true

func try_fire_enhanced() -> bool:
	return try_fire(true)

func collect(token: String, amount: float) -> bool:
	if released.has(token):
		return false
	released[token] = true
	energy = minf(capacity, energy + amount)
	_echo_release_timer = 0.38
	_sfx("pickup")
	changed.emit()
	return true

func damage(amount: float, knockback_impulse: Vector2 = Vector2.ZERO) -> void:
	if immunity > 0.0 or rewind.playing or hp <= 0.0:
		return
	amount = maxf(1.0, roundf(amount * damage_multiplier))
	heal_timer = 0.0
	if _is_ledge_hanging:
		_is_ledge_hanging = false
		_ledge_collider = null
		_ledge_regrab_cooldown = 0.28
	if drop_timer > 0.0:
		drop_timer = 0.0
		set_collision_mask_value(4, true)
	rewind.damage(minf(hp, amount))
	hp = maxf(0.0, hp - amount)
	immunity = 0.7
	hurt_flash = 0.18
	if knockback_impulse != Vector2.ZERO:
		apply_knockback(knockback_impulse)
	_sfx("hurt")
	_squash(Vector2(1.25, 0.78))
	var gf := _feel()
	if gf != null:
		gf.call("hit_stop", 0.05, 0.05)
	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_2d()
		if cam != null and cam.has_method("add_trauma"):
			cam.call("add_trauma", 0.28)
	if hp <= 0.0:
		defeat()

func defeat() -> void:
	# A void fall is lethal even with health upgrades, armor or dodge immunity.
	# Worlds may supply a global fall plane for geography below the legacy screen.
	rewind.clear_history(self)
	cancel_transient_actions(true)
	locked_target = null
	_manual_target_lock = false
	target_info.clear()
	weapon_facing = facing
	collision_mask = 25
	dodge_cooldown = 0.0
	shot_timer = 0.0
	air_jumps = 1
	air_dodges = 1
	_last_ground_tick = NEVER_TICK
	_was_on_floor = false
	_prev_vy = 0.0
	_anim_state = ""
	immunity = 0.85
	_defeat_timer = 0.24
	position = spawn
	velocity = Vector2.ZERO
	hp = max_hp
	energy = maxf(50.0, energy)
	heat = 0.0
	overheated = false
	since_shot = 10.0
	if is_instance_valid(art):
		art.modulate = Color.WHITE
		art.scale = Vector2.ONE
	var pi := get_node_or_null("/root/PlatformInput")
	if is_instance_valid(pi) and pi.has_method("release_actions"):
		pi.call("release_actions")
	died.emit()

func _draw() -> void:
	if (dodge_timer > 0.0 or rewind.playing) and is_instance_valid(art) and art.sprite_frames != null and art.sprite_frames.has_animation(art.animation):
		var tex: Texture2D = art.sprite_frames.get_frame_texture(art.animation, art.frame)
		if tex != null:
			var trail_col := Color(0.45, 0.94, 0.90, clampf(dodge_timer * 2.0, 0.14, 0.38)) if dodge_timer > 0.0 else Color(0.55, 0.90, 1.0, 0.28)
			var src_size := tex.get_size()
			var dst_w: float = src_size.x * (-1.0 if facing < 0.0 else 1.0)
			for step in [1, 2]:
				var ox := -facing * float(step) * 9.0
				var alpha := trail_col.a * (1.0 if step == 1 else 0.5)
				draw_texture_rect(tex, Rect2(ox - dst_w * 0.5, art.position.y - src_size.y * 0.5, dst_w, src_size.y), false, Color(trail_col.r, trail_col.g, trail_col.b, alpha))
	if blade_timer > 0.14:
		var sprite_center := Vector2(0.0, -5.0)
		var arc_center := sprite_center + blade_dir * 16.0
		var base_angle := blade_dir.angle()
		var t_fade: float = clampf((blade_timer - 0.14) / 0.22, 0.2, 1.0)
		var arc_rad := 30.0 if _dash_strike_active else 27.0
		var tint_outer := Color(0.55, 0.96, 1.0, t_fade * 0.55) if _dash_strike_active else Color(0.28, 0.88, 0.85, t_fade * 0.45)
		draw_arc(arc_center, arc_rad, base_angle - 1.25, base_angle + 1.25, 18, tint_outer, 7.5 * t_fade)
		draw_arc(arc_center, arc_rad - 2.0, base_angle - 1.15, base_angle + 1.15, 16, Color(0.76, 0.98, 0.92, t_fade), 4.5 * t_fade)
		draw_arc(arc_center, arc_rad - 6.0, base_angle - 0.85, base_angle + 0.85, 12, Color(1.0, 1.0, 1.0, t_fade * 0.95), 2.2)
	if since_shot < 0.14:
		var muzzle := CombatResolver.muzzle_position(Vector2.ZERO, fire_dir)
		var shoulder := Vector2(weapon_facing * 4.0, -6.0)
		var barrel_col := Color("7efeff") if last_shot_enhanced else Color("a8dce6")
		draw_line(shoulder, muzzle, barrel_col, 2.2)
		if since_shot < 0.075:
			var flash_r := (1.0 - since_shot / 0.075) * (8.5 if last_shot_enhanced else 5.5)
			draw_circle(muzzle, flash_r, Color(0.45, 0.98, 1.0, 0.72) if last_shot_enhanced else Color(1.0, 0.92, 0.65, 0.72))
			draw_line(muzzle, muzzle + fire_dir * (flash_r * 2.2), Color.WHITE, 2.0)
	if is_instance_valid(art):
		return
	var coat := Color("34495c") if hurt_flash <= 0.0 else Color.WHITE
	draw_rect(Rect2(-9, -8, 18, 26), coat)
	draw_rect(Rect2(-7, -18, 14, 12), Color("c99f79"))
	draw_rect(Rect2(-8, -20, 16, 5), Color("202b3c"))
	draw_rect(Rect2(-6, 12, 5, 9), Color("1a2130"))
	draw_rect(Rect2(2, 12, 5, 9), Color("1a2130"))
	draw_rect(Rect2(facing * 8, -2, facing * 13, 4).abs(), Color("8fa8b3"))
	draw_circle(Vector2(0, -2), 2, Color("69eddb"))

func apply_dash_profile(profile_name: String) -> void:
	if not DASH_PROFILES.has(profile_name):
		return
	var p: Dictionary = DASH_PROFILES[profile_name]
	dash_profile = profile_name
	dash_speed = float(p["speed"])
	dash_duration = float(p["duration"])
	dash_iframe_duration = float(p["iframes"])
	dash_cooldown_duration = float(p["cooldown"])

func adjust_dash_tuning(speed_delta: float, duration_delta: float) -> void:
	dash_profile = "custom"
	dash_speed = clampf(dash_speed + speed_delta, 240.0, 540.0)
	dash_duration = clampf(snappedf(dash_duration + duration_delta, 0.01), 0.16, 0.45)

func apply_jump_profile(profile_name: String) -> void:
	if not JUMP_PROFILES.has(profile_name):
		return
	var p: Dictionary = JUMP_PROFILES[profile_name]
	jump_profile = profile_name
	run_speed = float(p["run"])
	jump_velocity = float(p["jump"])
	double_jump_velocity = float(p["double"])
	rise_gravity = float(p["rise_g"])
	fall_gravity = float(p["fall_g"])
	wall_jump_speed_x = float(p["wj_x"])
	wall_jump_force_y = float(p["wj_y"])

func apply_pogo_profile(profile_name: String) -> void:
	if not POGO_PROFILES.has(profile_name):
		return
	pogo_profile = profile_name
	pogo_velocity = float(POGO_PROFILES[profile_name])

func apply_weapon_energy_model(model_name: String) -> void:
	if not WEAPON_ENERGY_MODELS.has(model_name):
		return
	weapon_energy_model = model_name
	var active_vals: Array = _apply_weapon_stats_for_id(weapon_id)
	weapon_cost = float(active_vals[1])

func _apply_weapon_stats_for_id(id: String) -> Array:
	var base: Array = WEAPON_SPECS.get(id, WEAPON_SPECS["RIF01"])
	var model_costs: Dictionary = WEAPON_ENERGY_MODELS.get(weapon_energy_model, WEAPON_ENERGY_MODELS["trial_reduced"])
	var dmg := roundf(float(base[0]) * 1.15) if bool(_bp_modifiers.get("BP03", false)) else float(base[0])
	var cost := float(model_costs.get(id, float(base[1])))
	var per_shot_heat := roundf(float(base[2]) * 0.9) if bool(_bp_modifiers.get("BP04", false)) else float(base[2])
	var interval := float(base[3])
	var cooling := float(base[4]) * (1.15 if bool(_bp_modifiers.get("BP01", false)) else 1.0)
	var pellets := int(base[5])
	return [dmg, cost, per_shot_heat, interval, cooling, pellets]

func sync_upgrades(flags: Dictionary) -> void:
	_bp_modifiers["BP01"] = bool(flags.get("BP01", false))
	_bp_modifiers["BP02"] = bool(flags.get("BP02", false))
	_bp_modifiers["BP03"] = bool(flags.get("BP03", false))
	_bp_modifiers["BP04"] = bool(flags.get("BP04", false))
	_bp_modifiers["BP06"] = bool(flags.get("BP06", false))
	damage_multiplier = 0.9 if _bp_modifiers["BP02"] else 1.0
	rewind_cost = 22.0 if _bp_modifiers["BP06"] else 25.0
	rewind_delay = 12.0 if _bp_modifiers["BP06"] else 14.0
	var active_vals: Array = _apply_weapon_stats_for_id(weapon_id)
	weapon_damage = float(active_vals[0])
	weapon_cost = float(active_vals[1])
	weapon_heat = float(active_vals[2])
	weapon_interval = float(active_vals[3])
	weapon_cooling = float(active_vals[4])
	pellet_count = int(active_vals[5])
	for wid: String in weapon_states.keys():
		var wvals: Array = _apply_weapon_stats_for_id(wid)
		var st: Dictionary = weapon_states[wid]
		st["cooling"] = float(wvals[4])

func equip(id: String) -> void:
	weapon_states[weapon_id] = {"heat": heat, "locked": overheated, "since": since_shot, "cooling": weapon_cooling}
	weapon_id = id
	var values: Array = _apply_weapon_stats_for_id(id)
	weapon_damage = float(values[0])
	weapon_cost = float(values[1])
	weapon_heat = float(values[2])
	weapon_interval = float(values[3])
	weapon_cooling = float(values[4])
	pellet_count = int(values[5])
	var saved: Dictionary = weapon_states.get(id, {"heat": 0.0, "locked": false, "since": 10.0})
	heat = float(saved.heat)
	overheated = bool(saved.locked)
	since_shot = float(saved.since)
	shot_timer = maxf(shot_timer, weapon_interval)
