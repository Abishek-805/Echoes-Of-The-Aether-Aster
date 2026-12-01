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
const WALL_JUMP_VELOCITY := Vector2(215.0, -310.0)
const POGO_VELOCITY := -310.0
const RISE_GRAVITY := 880.0
const FALL_GRAVITY := 1420.0
const APEX_THRESHOLD := 55.0
const APEX_HANG := 0.5
const MAX_FALL_SPEED := 520.0
const COYOTE_TICKS := 6
const BUFFER_TICKS := 7
const NEVER_TICK := -1000000

var rewind = Rewind.new()
var rewind_unlocked: bool = false
var damage_multiplier: float = 1.0
var rewind_cost: float = 25
var rewind_delay: float = 14
var max_hp: float = 100
var capacity: float = 100
var air_jumps: int = 1
var heal_charges: int = 3
var heal_timer: float = 0
var drop_timer: float = 0
var wall_lock: float = 0
var weapon_id: String = "RIF01"
var weapon_damage: float = 12
var weapon_cost: float = 2
var weapon_heat: float = 13
var weapon_interval: float = 0.25
var weapon_cooling: float = 25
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
var dodge_timer: float = 0.0
var dodge_cooldown: float = 0.0
var immunity: float = 0.0
var facing: float = 1.0
var spawn: Vector2 = Vector2(65, 270)
var released: Dictionary = {}
var hurt_flash: float = 0.0
var knockback_vel: Vector2 = Vector2.ZERO
var _step_timer: float = 0.0
var _vent_timer: float = 0.0
var air_dodges: int = 1
var _tick: int = 0
var _last_ground_tick: int = NEVER_TICK
var _last_press_tick: int = NEVER_TICK
var _was_on_floor: bool = false
var _prev_vy: float = 0.0
var _anim_state: String = ""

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
		["idle",   4,  6.0, true],
		["run",    8, 12.0, true],
		["blade",  6, 18.0, false],
		["jump",   4, 10.0, false],
		["dodge",  4, 16.0, false],
		["fire",   4, 16.0, false],
		["hurt",   3, 12.0, false],
	]
	for spec: Array in specs:
		var anim_name: String = spec[0]
		var path := "res://art/runtime/aster_%s.png" % anim_name
		if not ResourceLoader.exists(path):
			continue
		var sheet: Texture2D = load(path)
		art.sprite_frames.add_animation(anim_name)
		art.sprite_frames.set_animation_speed(anim_name, float(spec[2]))
		art.sprite_frames.set_animation_loop(anim_name, bool(spec[3]))
		for frame: int in range(int(spec[1])):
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

func _physics_process(dt: float) -> void:
	_tick += 1
	shot_timer = maxf(0.0, shot_timer - dt)
	blade_timer = maxf(0.0, blade_timer - dt)
	dodge_cooldown = maxf(0.0, dodge_cooldown - dt)
	dodge_timer = maxf(0.0, dodge_timer - dt)
	immunity = maxf(0.0, immunity - dt)
	hurt_flash = maxf(0.0, hurt_flash - dt)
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
		return
	if Input.is_action_just_pressed("rewind") and rewind.begin(self):
		heal_timer = 0.0
		_sfx("rewind")
		return
	if Input.is_action_just_pressed("heal"):
		begin_heal()
	if heal_timer > 0.0:
		heal_timer = maxf(0.0, heal_timer - dt)
		if heal_timer == 0.0:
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
	if grounded and absf(velocity.x) > 35.0 and dodge_timer <= 0.0:
		_step_timer -= dt
		if _step_timer <= 0.0:
			_step_timer = 0.24
			_sfx(_footstep_kind())
	else:
		_step_timer = minf(_step_timer, 0.08)

	drop_timer = maxf(0.0, drop_timer - dt)
	if drop_timer == 0.0:
		set_collision_mask_value(4, true)

	if Input.is_action_just_pressed("jump"):
		if Input.is_action_pressed("down") and grounded:
			begin_drop_through()
		else:
			_last_press_tick = _tick

	var direction: float = Input.get_axis("left", "right")
	if direction != 0.0 and dodge_timer <= 0.0:
		facing = signf(direction)

	if Input.is_action_just_pressed("dodge") and dodge_cooldown <= 0.0 and (grounded or air_dodges > 0):
		if not grounded:
			air_dodges -= 1
		heal_timer = 0.0
		dodge_timer = 0.22
		dodge_cooldown = 0.52
		immunity = 0.22
		velocity.y = minf(velocity.y, 0.0)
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
			velocity.x = facing * 310.0
		elif heal_timer > 0.0:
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
		gravity *= 0.25
	velocity.y = minf(velocity.y + gravity * dt, MAX_FALL_SPEED)

	var jump_buffered := (_tick - _last_press_tick) <= BUFFER_TICKS
	var coyote_ok := (_tick - _last_ground_tick) <= COYOTE_TICKS
	if jump_buffered and coyote_ok:
		velocity.y = JUMP_VELOCITY
		_last_press_tick = NEVER_TICK
		_last_ground_tick = NEVER_TICK
		if not Input.is_action_pressed("jump"):
			velocity.y *= 0.5
		jumped.emit(false)
		_sfx("jump")
		_squash(Vector2(0.82, 1.22))
	elif jump_buffered and is_on_wall() and not grounded:
		velocity = Vector2(get_wall_normal().x * WALL_JUMP_VELOCITY.x, WALL_JUMP_VELOCITY.y)
		facing = signf(get_wall_normal().x)
		wall_lock = 0.16
		_last_press_tick = NEVER_TICK
		jumped.emit(false)
		_sfx("jump")
		_squash(Vector2(0.82, 1.22))
	elif jump_buffered and air_jumps > 0:
		velocity.y = DOUBLE_JUMP_VELOCITY
		air_jumps -= 1
		_last_press_tick = NEVER_TICK
		jumped.emit(true)
		_sfx("jump")
		_squash(Vector2(0.84, 1.18))

	if is_on_wall() and velocity.y > 75.0:
		velocity.y = 75.0
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= 0.5

	_prev_vy = velocity.y
	_was_on_floor = grounded
	if velocity.y < 0.0:
		_try_corner_correction(dt)
	move_and_slide()
	if not _was_on_floor and is_on_floor() and _prev_vy > 140.0:
		var gf_land := _feel()
		if gf_land != null:
			gf_land.call("spawn_burst", get_parent(), global_position + Vector2(0, 16), Color("c5ccb8"), 5, 55.0, 2.0)

	if rewind_unlocked:
		rewind.record(self, dt)
	if Input.is_action_pressed("fire") and heal_timer <= 0.0:
		try_fire()
	if Input.is_action_just_pressed("melee") and blade_timer <= 0.0:
		_perform_blade()
	if global_position.y > float(get_meta("fall_limit_y", 450.0)):
		defeat()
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

func _perform_blade() -> void:
	heal_timer = 0.0
	blade_timer = 0.45
	if Input.is_action_pressed("up"):
		blade_dir = Vector2(0.0, -1.0)
	elif Input.is_action_pressed("down") and not is_on_floor():
		blade_dir = Vector2(0.0, 1.0)
	else:
		blade_dir = Vector2(facing, 0.0)
	_sfx("slash")
	blade.emit(global_position, facing)
	blade_directed.emit(global_position, blade_dir)

func _footstep_kind() -> String:
	var wx: float = global_position.x
	if (wx >= 1740.0 and wx <= 2100.0 and global_position.y > 350.0) or (wx >= 8750.0 and wx <= 9300.0 and global_position.y > 490.0):
		return "step_water"
	if wx >= 1450.0 and wx <= 4640.0 or (wx >= 8160.0 and wx <= 10560.0 and global_position.y < 320.0):
		return "step_grass"
	if (wx >= 10560.0 and wx <= 11200.0) or (wx >= 12700.0 and wx <= 13440.0) or (wx >= 5800.0 and wx <= 6600.0):
		return "step_metal"
	return "step_stone"

func pogo_bounce() -> void:
	velocity.y = POGO_VELOCITY
	air_jumps = 1
	air_dodges = 1
	dodge_cooldown = 0.0
	_sfx("pogo")
	_squash(Vector2(0.84, 1.2))

func apply_knockback(impulse: Vector2) -> void:
	knockback_vel = impulse
	velocity.y = minf(velocity.y, impulse.y)

func _update_visuals() -> void:
	if not is_instance_valid(art):
		return
	art.flip_h = facing < 0.0
	art.modulate = Color(1.0, 0.55, 0.55) if hurt_flash > 0.0 else (Color(0.75, 0.98, 1.0) if heal_timer > 0.0 else (Color(0.82, 0.96, 1.0, 0.72) if dodge_timer > 0.0 else Color.WHITE))
	var next_anim := "idle"
	if hurt_flash > 0.0 and art.sprite_frames.has_animation("hurt"):
		next_anim = "hurt"
	elif dodge_timer > 0.0 and art.sprite_frames.has_animation("dodge"):
		next_anim = "dodge"
	elif blade_timer > 0.12 and art.sprite_frames.has_animation("blade"):
		next_anim = "blade"
	elif since_shot < 0.14 and art.sprite_frames.has_animation("fire"):
		next_anim = "fire"
	elif not is_on_floor() and art.sprite_frames.has_animation("jump"):
		next_anim = "jump"
	elif absf(velocity.x) > 8.0:
		next_anim = "run"
	if next_anim != _anim_state:
		_anim_state = next_anim
		art.play(next_anim)

func begin_heal() -> bool:
	# Repeated input must not restart an in-progress charge. Damage, dodge,
	# blade attacks and Rewind interrupt it without consuming a charge.
	if heal_timer > 0.0 or heal_charges <= 0 or hp >= max_hp or hp <= 0.0:
		return false
	if rewind.playing or dodge_timer > 0.0 or blade_timer > 0.0:
		return false
	heal_timer = 0.8
	return true

func begin_drop_through() -> void:
	if not is_on_floor():
		return
	# Some authored routes stack one-way decks a little more than 96 px apart;
	# keep the bypass active long enough to clear the next deck as well.
	drop_timer = 0.4
	set_collision_mask_value(4, false)
	velocity.y = 60.0
	_last_press_tick = NEVER_TICK
	_last_ground_tick = NEVER_TICK

func try_fire() -> bool:
	if hp <= 0.0 or rewind.playing or heal_timer > 0.0 or overheated or shot_timer > 0.0 or energy < weapon_cost:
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
	_sfx("pickup")
	changed.emit()
	return true

func damage(amount: float) -> void:
	if immunity > 0.0:
		return
	amount = maxf(1.0, roundf(amount * damage_multiplier))
	heal_timer = 0.0
	rewind.damage(minf(hp, amount))
	hp = maxf(0.0, hp - amount)
	immunity = 0.7
	hurt_flash = 0.18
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
	heal_timer = 0.0
	dodge_timer = 0.0
	_last_press_tick = NEVER_TICK
	_last_ground_tick = NEVER_TICK
	knockback_vel = Vector2.ZERO
	position = spawn
	velocity = Vector2.ZERO
	rewind.clear_history(self)
	hp = max_hp
	energy = maxf(50.0, energy)
	heat = 0.0
	overheated = false
	died.emit()

func _draw() -> void:
	if dodge_timer > 0.0:
		var ghost_col := Color(0.35, 0.92, 0.88, clampf(dodge_timer * 2.2, 0.08, 0.36))
		draw_rect(Rect2(-facing * 12.0 - 5.0, -14.0, 10.0, 28.0), ghost_col)
		draw_rect(Rect2(-facing * 20.0 - 4.0, -10.0, 8.0, 20.0), Color(ghost_col.r, ghost_col.g, ghost_col.b, ghost_col.a * 0.5))
	if blade_timer > 0.22:
		var arc_center := blade_dir * 16.0
		var base_angle := blade_dir.angle()
		var t_fade: float = clampf((blade_timer - 0.22) / 0.23, 0.2, 1.0)
		draw_arc(arc_center, 27.0, base_angle - 1.25, base_angle + 1.25, 18, Color(0.28, 0.88, 0.85, t_fade * 0.45), 7.0 * t_fade)
		draw_arc(arc_center, 25.0, base_angle - 1.15, base_angle + 1.15, 16, Color(0.71, 0.96, 0.90, t_fade), 4.5 * t_fade)
		draw_arc(arc_center, 21.0, base_angle - 0.85, base_angle + 0.85, 12, Color(1.0, 1.0, 1.0, t_fade * 0.95), 2.2)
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

func equip(id: String) -> void:
	weapon_states[weapon_id] = {"heat": heat, "locked": overheated, "since": since_shot, "cooling": weapon_cooling}
	weapon_id = id
	var specs: Dictionary = {"RIF01": [12, 2, 13, 0.25, 25, 1], "WPN01": [6, 4, 24, 0.55, 30, 4], "WPN02": [32, 5, 30, 0.85, 22, 1], "WPN03": [16, 2, 10, 0.35, 27, 1]}
	var values: Array = specs.get(id, specs.RIF01)
	weapon_damage = values[0]; weapon_cost = values[1]; weapon_heat = values[2]
	weapon_interval = values[3]; weapon_cooling = values[4]; pellet_count = values[5]
	var saved: Dictionary = weapon_states.get(id, {"heat": 0.0, "locked": false, "since": 10.0})
	heat = saved.heat; overheated = saved.locked; since_shot = saved.since
	shot_timer = maxf(shot_timer, weapon_interval)
