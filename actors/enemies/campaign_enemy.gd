extends "res://actors/enemies/forager.gd"

signal marked_attack(at: Vector2, kind: String, delay: float, damage: float)

var archetype: String = "E01"
var variant_id: String = ""
var attack_damage: float = 12.0
var special_timer: float = 1.5
var locked_target: Vector2 = Vector2.ZERO
var fold_destination: Vector2 = Vector2.ZERO

func _physics_process(dt: float) -> void:
	contact_damage = attack_damage
	if archetype == "E01":
		super._physics_process(dt)
		return
	if not is_instance_valid(target):
		return
	match archetype:
		"E02", "E06":
			_tick_guard_construct(dt)
		"E03":
			_tick_skitter(dt)
		"E04":
			_tick_prism_turret(dt)
		"E05":
			_tick_sentinel(dt)
		"E07":
			_tick_leech(dt)
		"E08":
			_tick_fold_stalker(dt)
		_:
			super._physics_process(dt)
	_update_visual()

func _tick_guard_construct(dt: float) -> void:
	timer -= dt
	velocity.y = minf(650.0, velocity.y + 900.0 * dt)
	var delta_to_target: Vector2 = target.position - position
	var distance: float = delta_to_target.length()
	var attack_range: float = 90.0 if archetype == "E02" else 112.0
	var approach_speed: float = 35.0 if archetype == "E02" else 25.0
	match state:
		"patrol":
			velocity.x = 0.0
			if distance < 240.0:
				state = "approach"
		"approach":
			velocity.x = signf(delta_to_target.x) * approach_speed
			if absf(delta_to_target.x) < attack_range and absf(delta_to_target.y) < 55.0:
				committed = signf(delta_to_target.x)
				if is_zero_approx(committed):
					committed = 1.0
				state = "tell"
				timer = 0.8 if archetype == "E02" else 1.0
				marked_attack.emit(target.position, "wave", timer, attack_damage)
			elif distance > 300.0:
				state = "patrol"
				velocity.x = 0.0
		"tell":
			velocity.x = 0.0
			if timer <= 0.0:
				state = "recover"
				timer = 1.35 if variant_id == "V01" else (1.1 if archetype == "E02" else 1.3)
		"recover":
			velocity.x = 0.0
			if timer <= 0.0:
				state = "approach" if distance < 220.0 else "patrol"
	move_and_slide()

func _tick_skitter(dt: float) -> void:
	timer -= dt
	velocity.y = minf(650.0, velocity.y + 900.0 * dt)
	var delta_to_target: Vector2 = target.position - position
	var distance: float = delta_to_target.length()
	match state:
		"patrol":
			velocity.x = 0.0
			if distance < 220.0:
				state = "approach"
		"approach":
			velocity.x = signf(delta_to_target.x) * 55.0
			if distance < 145.0:
				locked_target = target.position
				committed = signf(delta_to_target.x)
				if is_zero_approx(committed):
					committed = 1.0
				state = "tell"
				timer = 0.75
				marked_attack.emit(locked_target, "pool", timer, attack_damage)
			elif distance > 270.0:
				state = "patrol"
		"tell":
			velocity.x = 0.0
			if timer <= 0.0:
				state = "leap"
				timer = 0.38
				velocity.y = -235.0
		"leap":
			velocity.x = committed * 245.0
			if timer <= 0.0:
				state = "retreat"
				timer = 0.4
		"retreat":
			velocity.x = -committed * 75.0
			if timer <= 0.0:
				state = "recover"
				timer = 0.7
		"recover":
			velocity.x = 0.0
			if timer <= 0.0:
				state = "patrol"
	move_and_slide()

func _tick_prism_turret(dt: float) -> void:
	timer -= dt
	special_timer = maxf(0.0, special_timer - dt)
	velocity.x = 0.0
	velocity.y = minf(650.0, velocity.y + 900.0 * dt)
	var distance: float = target.position.distance_to(position)
	match state:
		"patrol", "guard":
			state = "guard"
			if special_timer <= 0.0 and distance < 380.0:
				special_timer = 2.8
				locked_target = target.position
				state = "tell"
				timer = 0.9
				marked_attack.emit(Vector2(locked_target.x, locked_target.y), "beam", timer, attack_damage)
				if variant_id == "V03":
					var second_y: float = clampf(locked_target.y + (62.0 if locked_target.y < 240.0 else -62.0), 150.0, 295.0)
					marked_attack.emit(Vector2(locked_target.x, second_y), "beam", timer + 0.75, attack_damage)
		"tell":
			if timer <= 0.0:
				state = "recover"
				timer = 1.0
		"recover":
			if timer <= 0.0:
				state = "guard"
	move_and_slide()

func _tick_sentinel(dt: float) -> void:
	timer -= dt
	velocity.y = minf(650.0, velocity.y + 900.0 * dt)
	var delta_to_target: Vector2 = target.position - position
	var distance: float = delta_to_target.length()
	match state:
		"patrol":
			velocity.x = 0.0
			if distance < 240.0:
				state = "approach"
		"approach":
			velocity.x = signf(delta_to_target.x) * 35.0
			if absf(delta_to_target.x) < 135.0 and absf(delta_to_target.y) < 55.0:
				committed = signf(delta_to_target.x)
				if is_zero_approx(committed):
					committed = 1.0
				state = "tell"
				timer = 0.65
				marked_attack.emit(target.position, "charge", timer, attack_damage)
			elif distance > 300.0:
				state = "patrol"
				velocity.x = 0.0
		"tell":
			velocity.x = 0.0
			if timer <= 0.0:
				state = "lunge"
				timer = 0.34
		"lunge":
			velocity.x = committed * 350.0
			if timer <= 0.0:
				state = "recover"
				timer = 1.1
				velocity.x = 0.0
		"recover":
			velocity.x = 0.0
			if timer <= 0.0:
				state = "approach" if distance < 220.0 else "patrol"
	move_and_slide()

func _tick_leech(dt: float) -> void:
	timer -= dt
	special_timer = maxf(0.0, special_timer - dt)
	velocity.y = minf(650.0, velocity.y + 900.0 * dt)
	var delta_to_target: Vector2 = target.position - position
	var distance: float = delta_to_target.length()
	match state:
		"patrol", "approach":
			state = "approach"
			velocity = delta_to_target.normalized() * 28.0
			if distance < 100.0 and special_timer <= 0.0:
				state = "tell"
				timer = 0.8
				special_timer = 2.8
				velocity = Vector2.ZERO
				marked_attack.emit(target.position, "drain", timer, 8.0)
		"tell":
			velocity = Vector2.ZERO
			if timer <= 0.0:
				state = "recover"
				timer = 0.7
		"recover":
			velocity = Vector2.ZERO
			if timer <= 0.0:
				state = "approach"
	move_and_slide()

func _tick_fold_stalker(dt: float) -> void:
	timer -= dt
	velocity.y = minf(650.0, velocity.y + 900.0 * dt)
	var delta_to_target: Vector2 = target.position - position
	var distance: float = delta_to_target.length()
	match state:
		"patrol":
			velocity.x = 0.0
			if distance < 270.0:
				state = "approach"
		"approach":
			velocity.x = signf(delta_to_target.x) * 38.0
			if distance < 185.0:
				locked_target = target.position
				committed = signf(delta_to_target.x)
				if is_zero_approx(committed):
					committed = 1.0
				fold_destination = Vector2(clampf(locked_target.x - committed * 90.0, 80.0, 560.0), locked_target.y)
				state = "tell"
				timer = 0.9
				marked_attack.emit(locked_target, "fold", timer, attack_damage)
			elif distance > 320.0:
				state = "patrol"
		"tell":
			velocity.x = 0.0
			if timer <= 0.0:
				position = fold_destination
				state = "lunge"
				timer = 0.3
				hit_in_lunge = false
		"lunge":
			velocity.x = committed * 300.0
			if not hit_in_lunge and absf(target.position.x - position.x) < 28.0 and absf(target.position.y - position.y) < 40.0:
				target.damage(attack_damage)
				hit_in_lunge = true
			if timer <= 0.0:
				state = "recover"
				timer = 1.0
		"recover":
			velocity.x = 0.0
			if timer <= 0.0:
				state = "patrol"
	move_and_slide()

func _update_visual() -> void:
	if is_instance_valid(art):
		if archetype != "E01":
			art.visible = false
		else:
			art.visible = true
			art.flip_h = velocity.x < 0.0
			var base_col := Color("d6a4ff") if variant_id == "V02" else Color.WHITE
			art.modulate = Color(2.0, 0.5, 0.5) if hurt_flash > 0.0 else (Color(1.5, 1.5, 0.8) if state == "tell" else base_col)
	queue_redraw()

func _draw() -> void:
	if archetype == "E01" and is_instance_valid(art) and art.visible:
		if variant_id == "V02":
			draw_circle(Vector2(0, -14), 3.5, Color("c47aff"))
		return
	var tell_col: bool = state == "tell"
	var rec_col: bool = state == "recover"
	match archetype:
		"E02", "E06":
			var body_c := Color("8ca2b0") if variant_id == "V01" else (Color("567d89") if archetype == "E02" else Color("6e5d8f"))
			if tell_col: body_c = Color("f6d57a")
			elif rec_col: body_c = Color("86e8d4")
			draw_rect(Rect2(-14, -18, 28, 30), Color("16222c"))
			draw_rect(Rect2(-11, -15, 22, 24), body_c)
			draw_rect(Rect2(-8, -11, 16, 4), Color("7ef0db"))
			if variant_id == "V01":
				draw_rect(Rect2(-15, -18, 5, 26), Color("d5e2ea"))
		"E03":
			var sc := Color("88b86a") if not tell_col else Color("f6d57a")
			draw_colored_polygon(PackedVector2Array([Vector2(0,-12), Vector2(14,4), Vector2(-14,4)]), sc)
			draw_circle(Vector2(0, -4), 3.0, Color("e6ffb4"))
		"E04":
			var tc := Color("4ea8b8") if variant_id != "V03" else Color("f09c5a")
			if tell_col: tc = Color("ffe88a")
			draw_rect(Rect2(-10, -22, 20, 32), Color("1d303c"))
			draw_circle(Vector2(0, -10), 7.0, tc)
			if variant_id == "V03":
				draw_circle(Vector2(0, -18), 3.5, Color("aef9eb"))
		"E05":
			var sent := Color("b46e52") if not tell_col else Color("ff9f70")
			draw_rect(Rect2(-13, -16, 26, 26), Color("281a18"))
			draw_rect(Rect2(-10, -13, 20, 20), sent)
			draw_line(Vector2(-12, -2), Vector2(12, -2), Color("ffd89a"), 2.5)
		"E07":
			var lc := Color("56b596") if not tell_col else Color("aef9eb")
			draw_circle(Vector2(0, -4), 10.0, Color("1c3a32"))
			draw_circle(Vector2(0, -4), 7.0, lc)
		"E08":
			var st := Color("7d48b8") if variant_id != "V04" else Color("d856ff")
			if tell_col: st = Color("ffb4f0")
			draw_colored_polygon(PackedVector2Array([Vector2(0,-18), Vector2(12,-2), Vector2(7,12), Vector2(-7,12), Vector2(-12,-2)]), st)
			draw_circle(Vector2(0, -5), 3.5, Color("f0d8ff"))
		_:
			super._draw()

func hit(amount: float, impulse_x: float = 0.0) -> void:
	if archetype == "E05" and state in ["tell", "lunge"]:
		return
	if archetype in ["E02", "E06"] and state != "recover":
		return
	super.hit(amount, impulse_x)
