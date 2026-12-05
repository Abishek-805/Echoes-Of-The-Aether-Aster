extends CharacterBody2D
signal died
signal changed
signal shot(origin: Vector2, direction: Vector2)
signal blade(origin: Vector2, direction: float)
signal blade_directed(origin: Vector2, aim_dir: Vector2)
signal landed(impact_speed: float)
signal jumped(is_double: bool)

const Rewind = preload("res://actors/player/rewind_history.gd")
const RUN_SPEED := 180.0
const GROUND_ACCEL := 1800.0
const GROUND_DECEL := 2200.0
const AIR_ACCEL := 1250.0
const AIR_DECEL := 900.0
const JUMP_VELOCITY := -325.0
const DOUBLE_JUMP_VELOCITY := -305.0
const WALL_JUMP_VELOCITY := Vector2(245.0, -335.0)
const POGO_VELOCITY := -310.0
const RISE_GRAVITY := 880.0
const FALL_GRAVITY := 1420.0
const APEX_THRESHOLD := 55.0
const APEX_HANG := 0.5
const MAX_FALL_SPEED := 520.0
const COYOTE_TICKS := 6
const WALL_COYOTE_TICKS := 7
const BUFFER_TICKS := 7
const NEVER_TICK := -1000000

# Model B (Preferred trial starting point): reduced EE trigger cost with overheating retained
const WEAPON_SPECS := {
	"RIF01": [12.0, 1.0, 13.0, 0.25, 25.0, 1],
	"WPN01": [6.0,  2.0, 24.0, 0.55, 30.0, 4],
	"WPN02": [32.0, 3.0, 30.0, 0.85, 22.0, 1],
	"WPN03": [16.0, 1.0, 10.0, 0.35, 27.0, 1],
}

const WEAPON_ENERGY_MODELS := {
	"baseline":      {"RIF01": 2.0, "WPN01": 4.0, "WPN02": 5.0, "WPN03": 2.0},
	"trial_reduced": {"RIF01": 1.0, "WPN01": 2.0, "WPN02": 3.0, "WPN03": 1.0},
	"heat_only":     {"RIF01": 0.0, "WPN01": 0.0, "WPN02": 0.0, "WPN03": 0.0},
}

const DASH_PROFILES := {
	"baseline":  {"speed": 310.0, "duration": 0.22, "iframes": 0.22, "cooldown": 0.52},
	"trial_400": {"speed": 400.0, "duration": 0.28, "iframes": 0.24, "cooldown": 0.50},
	"trial_420": {"speed": 420.0, "duration": 0.30, "iframes": 0.24, "cooldown": 0.48},
}

@export var dash_speed: float = 400.0
@export var dash_duration: float = 0.28
@export var dash_iframe_duration: float = 0.24
@export var dash_cooldown_duration: float = 0.50
@export var allow_same_wall_climb: bool = false
@export var ledge_mantle_enabled: bool = false
@export var dash_strike_enabled: bool = false
var dash_profile: String = "trial_400"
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
var weapon_cost: float = 2.0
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
		and not rewind.playing and dodge_timer <= 0.0 and blade_timer <= 0.0 and hurt_flash <= 0.0

func can_dodge(grounded: bool) -> bool:
	return hp > 0.0 and not rewind.playing and dodge_timer <= 0.0 and dodge_cooldown <= 0.0 \
		and blade_timer <= 0.16 and (grounded or air_dodges > 0)

func can_melee() -> bool:
	var dodge_ok := dodge_timer <= 0.0 or dash_strike_enabled
	return hp > 0.0 and not rewind.playing and blade_timer <= 0.0 and dodge_ok

func can_fire() -> bool:
	return hp > 0.0 and not rewind.playing and heal_timer <= 0.0 and dodge_timer <= 0.0 \
		and not overheated and shot_timer <= 0.0 and energy >= weapon_cost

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
	_last_press_tick = NEVER_TICK
	_last_wall_tick = NEVER_TICK
	_last_wall_normal = 0.0
	_last_wall_jump_normal = 0.0
	_last_wall_jump_x = 0.0
	_turn_timer = 0.0
	_land_timer = 0.0
	_double_jump_timer = 0.0
	_wall_jump_timer = 0.0
	_mantle_timer = 0.0
	_pogo_timer = 0.0
	_echo_release_timer = 0.0
	_defeat_timer = 0.0
	_dash_strike_active = false
	if restore_masks:
		set_collision_mask_value(4, true)
		if not rewind.playing:
			set_collision_mask_value(5, true)

func _on_rewind_started() -> void:
	cancel_transient_actions(true)

func _on_rewind_finished() -> void:
	set_collision_mask_value(4, true)
	velocity = Vector2.ZERO
	_last_press_tick = NEVER_TICK
	_last_wall_tick = NEVER_TICK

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
	if Input.is_action_just_pressed("rewind") and rewind.begin(self):
		_sfx("rewind")
		_update_visuals()
		changed.emit()
		queue_redraw()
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
				if absf(velocity.x) > RUN_SPEED:
					velocity.x = signf(velocity.x) * RUN_SPEED
			if heal_timer > 0.0:
				velocity.x = 0.0
			else:
				var target_vx := direction * RUN_SPEED + knockback_vel.x
				var reversing := absf(direction) > 0.01 and absf(velocity.x) > 25.0 and signf(direction) != signf(velocity.x)
				var base_accel := (GROUND_ACCEL if grounded else AIR_ACCEL) * (1.45 if reversing else 1.0)
				var accel := base_accel if absf(direction) > 0.01 else (GROUND_DECEL if grounded else AIR_DECEL)
				velocity.x = move_toward(velocity.x, target_vx, accel * dt)

	# Asymmetric Hollow Knight / Silksong gravity with apex hang
	var gravity := FALL_GRAVITY if velocity.y > 0.0 else RISE_GRAVITY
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
		velocity.y = JUMP_VELOCITY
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
		var wj_vel := WALL_JUMP_VELOCITY
		if same_wall_repeat:
			# Prevent accidental infinite scaling of a single flat wall while keeping a safe kick-off.
			wj_vel = Vector2(wall_normal_x * WALL_JUMP_VELOCITY.x * 0.92, -135.0)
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
		velocity.y = DOUBLE_JUMP_VELOCITY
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

	if ledge_mantle_enabled and not grounded and velocity.y >= -45.0 and absf(direction) > 0.1 and dodge_timer <= 0.0 and _mantle_timer <= 0.0:
		_try_ledge_mantle(signf(direction))

	_prev_vy = velocity.y
	_was_on_floor = grounded
	if velocity.y < 0.0:
		_try_corner_correction(dt)
	move_and_slide()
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
	if Input.is_action_pressed("fire") and can_fire():
		try_fire()
	if Input.is_action_just_pressed("melee") and can_melee():
		_perform_blade()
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

func _try_ledge_mantle(dir_sign: float) -> void:
	var space := get_world_2d().direct_space_state
	if space == null:
		return
	var shin_ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, 8.0), global_position + Vector2(dir_sign * 13.0, 8.0), 1)
	shin_ray.exclude = [get_rid()]
	if space.intersect_ray(shin_ray).is_empty():
		return
	var head_ray := PhysicsRayQueryParameters2D.create(global_position + Vector2(0.0, -18.0), global_position + Vector2(dir_sign * 13.0, -18.0), 1)
	head_ray.exclude = [get_rid()]
	if not space.intersect_ray(head_ray).is_empty():
		return
	var step_target := global_position + Vector2(dir_sign * 10.0, -18.0)
	if test_move(global_transform, step_target - global_position):
		return
	global_position = step_target
	velocity = Vector2(dir_sign * 50.0, 0.0)
	_mantle_timer = 0.16
	_is_wall_sliding = false
	_sfx("jump")
	_squash(Vector2(0.88, 1.14))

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

func _perform_blade() -> void:
	if not can_melee():
		return
	heal_timer = 0.0
	_dash_strike_active = dash_strike_enabled and dodge_timer > 0.0
	if _dash_strike_active:
		dodge_timer = 0.0
		velocity.x = facing * maxf(absf(velocity.x), 240.0)
	blade_timer = 0.36
	if Input.is_action_pressed("up"):
		blade_dir = Vector2(0.0, -1.0)
	elif Input.is_action_pressed("down") and not is_on_floor():
		blade_dir = Vector2(0.0, 1.0)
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

func pogo_bounce() -> void:
	velocity.y = POGO_VELOCITY
	dodge_timer = 0.0
	wall_lock = 0.0
	_pogo_timer = 0.22
	air_jumps = 1
	air_dodges = 1
	dodge_cooldown = 0.0
	_sfx("pogo")
	_squash(Vector2(0.84, 1.2))

func apply_knockback(impulse: Vector2) -> void:
	knockback_vel = impulse
	velocity.x = impulse.x
	velocity.y = minf(velocity.y, impulse.y)

func _update_visuals() -> void:
	if not is_instance_valid(art):
		return
	art.flip_h = facing < 0.0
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
	var act := get_action_state()
	var loco := get_locomotion_state()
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

func try_fire() -> bool:
	if not can_fire():
		return false
	energy -= weapon_cost
	heat = minf(100.0, heat + weapon_heat)
	var just_overheated := heat >= 100.0
	overheated = just_overheated
	since_shot = 0.0
	shot_timer = weapon_interval
	var aim: Vector2 = Vector2(facing, 0.0)
	var platform_input: Node = get_node_or_null("/root/PlatformInput")
	if is_instance_valid(platform_input):
		aim = platform_input.call("aim", global_position, get_global_mouse_position(), facing)
	if aim == Vector2.ZERO:
		aim = Vector2(facing, 0.0)
	fire_dir = aim.normalized()
	_squash(Vector2(0.94, 1.04))
	if just_overheated:
		_sfx("overheat")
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
