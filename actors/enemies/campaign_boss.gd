extends "res://actors/enemies/warden.gd"

signal marked_attack(at: Vector2, kind: String, delay: float, damage: float)

var boss_id: String = "B01"
var attack_count: int = 0
var phase: int = 1
var committed: float = 1.0
var current_attack: String = ""
var _charge_hit: bool = false
var _last_phase: int = 1

func _ready() -> void:
	super._ready()
	match boss_id:
		"B01":
			pass # mounted by super._ready()
		"B02":
			_setup_boss_art("res://art/runtime/boss_b02_titan.png")
		"B03":
			_setup_boss_art("res://art/runtime/boss_b03_colossus.png")
		"B04":
			_setup_boss_art("res://art/runtime/boss_b04_keeper.png")
		"B05":
			_setup_boss_art("res://art/runtime/boss_b05_devourer.png")
		"B06":
			_setup_boss_art("res://art/runtime/boss_b06_guardian.png")
		_:
			if is_instance_valid(art):
				art.queue_free()
				art = null

func _physics_process(dt: float) -> void:
	_sync_boss_art(dt)
	if not _target_in_arena():
		velocity.y = minf(650.0, velocity.y + 900.0 * dt)
		velocity.x = 0.0
		move_and_slide()
		return
	if boss_id == "B01":
		super._physics_process(dt)
		return

	_update_phase()
	timer -= dt
	velocity.y = minf(650.0, velocity.y + 900.0 * dt)
	velocity.x = 0.0
	match state:
		"guard":
			if timer <= 0.0:
				_begin_attack()
		"tell":
			if timer <= 0.0:
				if current_attack == "charge":
					state = "charge"
					timer = 0.34
					_charge_hit = false
				else:
					_enter_recovery()
		"charge":
			velocity.x = committed * 350.0
			if not _charge_hit and is_instance_valid(target) and absf(global_position.x - target.global_position.x) < 20.0 and absf(global_position.y - target.global_position.y) < 24.0:
				_charge_hit = true
				if target.has_method("damage"):
					var push_x := signf(target.global_position.x - global_position.x)
					if is_zero_approx(push_x):
						push_x = committed
					target.damage(12.0, Vector2(push_x * 235.0, -145.0))
			if is_on_wall() and timer < 0.25:
				_enter_recovery()
			elif timer <= 0.0:
				_enter_recovery()
		"recover":
			if timer <= 0.0:
				state = "guard"
				timer = 0.6 if boss_id != "B06" else 0.55
	_sync_boss_art(0.0)
	move_and_slide()
	queue_redraw()

func _update_phase() -> void:
	if max_health <= 0.0:
		return
	if boss_id == "B06":
		if hp <= max_health * 0.35:
			phase = 3
		elif hp <= max_health * 0.70:
			phase = 2
	else:
		phase = 2 if hp <= max_health * 0.55 else 1
	if phase > _last_phase:
		_last_phase = phase
		var gf := get_node_or_null("/root/GameFeel")
		if gf != null:
			gf.call("play_sfx", "boss_roar")
			gf.call("spawn_burst", get_parent(), global_position, Color("f6d57a") if boss_id != "B06" else Color("c47aff"), 18, 170.0, 4.0)

func _begin_attack() -> void:
	attack_count += 1
	current_attack = _select_attack()
	state = "tell"
	timer = 1.0
	var damage: float = 24.0 if boss_id == "B06" else 20.0
	var delay: float = 1.0
	if boss_id == "B04":
		delay = 0.9
	elif boss_id == "B06" and phase == 3:
		delay = 2.0

	var target_position: Vector2 = target.position
	if current_attack == "charge":
		committed = signf(target_position.x - position.x)
		if is_zero_approx(committed):
			committed = 1.0
	marked_attack.emit(target_position, current_attack, delay, damage)

	# Final phase / phase-2 boss escalation behaviors
	if boss_id == "B06" and phase == 3 and attack_count % 2 == 0:
		var mid_x: float = arena_bounds.get_center().x if arena_bounds.has_area() else (position.x if absf(position.x) > 640.0 else 320.0)
		var offset: float = -90.0 if target_position.x > mid_x else 90.0
		marked_attack.emit(target_position + Vector2(offset, 0.0), "fold", 2.25, damage)
	elif phase >= 2 and boss_id == "B03" and attack_count % 2 == 0:
		marked_attack.emit(target_position + Vector2(78.0, 0.0), "beam", delay + 0.55, damage * 0.85)
	elif phase >= 2 and boss_id == "B02" and attack_count % 2 == 0:
		marked_attack.emit(target_position + Vector2(-64.0, 0.0), "pool", delay + 0.45, damage * 0.75)
	elif phase >= 2 and boss_id == "B04" and current_attack != "charge" and arena_bounds.has_area():
		position.x = clampf(target_position.x + (-110.0 if target_position.x > arena_bounds.get_center().x else 110.0), arena_bounds.position.x + 36.0, arena_bounds.end.x - 36.0)
	elif phase >= 2 and boss_id == "B05" and current_attack == "pool" and arena_bounds.has_area():
		position.x = clampf(target_position.x + (-96.0 if target_position.x > arena_bounds.get_center().x else 96.0), arena_bounds.position.x + 36.0, arena_bounds.end.x - 36.0)

func _select_attack() -> String:
	match boss_id:
		"B02":
			if hp < max_health * 0.40 and attack_count % 2 == 0:
				return "ceiling"
			return "wave" if attack_count % 2 == 1 else "ceiling"
		"B03":
			var colossus_attacks: Array[String] = ["fold", "ceiling", "beam", "charge"]
			return colossus_attacks[(attack_count - 1) % colossus_attacks.size()]
		"B04":
			return "charge" if attack_count % 2 == 1 else "ceiling"
		"B05":
			var devourer_attacks: Array[String] = ["pool", "charge", "ceiling"]
			return devourer_attacks[(attack_count - 1) % devourer_attacks.size()]
		"B06":
			if phase == 1:
				var containment_attacks: Array[String] = ["beam", "ceiling"]
				return containment_attacks[(attack_count - 1) % containment_attacks.size()]
			if phase == 2:
				var fold_attacks: Array[String] = ["fold", "charge"]
				return fold_attacks[(attack_count - 1) % fold_attacks.size()]
			var last_phase_attacks: Array[String] = ["pool", "beam", "ceiling"]
			return last_phase_attacks[(attack_count - 1) % last_phase_attacks.size()]
	return "ceiling"

func _enter_recovery() -> void:
	state = "recover"
	timer = 1.6 if boss_id in ["B03", "B04", "B06"] else (1.5 if boss_id == "B05" else 1.3)
	velocity.x = 0.0

## Unique visual identity per boss — overrides the B01 warden base draw.
func _draw() -> void:
	if boss_id in ["B01", "B02", "B03", "B04", "B05", "B06"] and is_instance_valid(art):
		if _target_in_arena() or hp < max_health:
			var frac := clampf(hp / maxf(1.0, max_health), 0.0, 1.0)
			draw_rect(Rect2(-26, -54, 52, 5), Color("111b2a"))
			draw_rect(Rect2(-25, -53, 50.0 * frac, 3), Color("56cdc4") if state == "recover" else Color("d95b5b"))
			if state != "recover":
				draw_arc(Vector2(0, -6), 36.0, 0.0, TAU, 24, Color(0.55, 0.88, 0.95, 0.28), 2.0)
			if phase >= 2:
				draw_arc(Vector2(0, -6), 44.0, 0.0, TAU, 20, Color("f6d57a") if phase == 2 else Color("d47aff"), 1.5)
		return
	var telling: bool = state in ["tell", "second_tell"]
	var recovering: bool = state == "recover"
	var ratio: float = hp / max(max_health, 1.0)
	match boss_id:
		"B01":
			# Sluice Warden — hydraulic golem (blue-teal, ram arms)
			var outline := Color("152632")
			var stone   := Color("638291")
			var lift: float = -34.0 if telling else 0.0
			draw_rect(Rect2(-28, -40, 56, 80), outline)
			draw_rect(Rect2(-23, -35, 46, 64), stone)
			draw_rect(Rect2(-18, -30, 7, 53), Color("a6b8ad"))
			draw_rect(Rect2(-8, -12, 16, 22), Color("aff5dc") if recovering else Color("91704f"))
			for x: float in [-38.0, 26.0]:
				draw_rect(Rect2(x, -10.0 + lift, 15, 42), outline)
				draw_rect(Rect2(x + 2.0, -6.0 + lift, 11, 30), stone)
			draw_rect(Rect2(-16, -40, 32, 12), outline)
			draw_line(Vector2(-10, -34), Vector2(10, -34), Color("56cdc4"), 3)

		"B02":
			# Mossbound Titan — giant root mass (green-brown, expanding spore burst on tell)
			var bark  := Color("3d2d1a")
			var moss  := Color("4a6b2e")
			var spore := Color("8dbe5a")
			draw_rect(Rect2(-36, -52, 72, 100), bark)
			draw_rect(Rect2(-28, -44, 56, 80), moss)
			# Gnarled root arms
			for side: float in [-1.0, 1.0]:
				var arm_x: float = side * 36.0
				var arm_lift: float = -16.0 if telling else 0.0
				draw_line(Vector2(arm_x, -20.0), Vector2(arm_x + side * 20.0, -40.0 + arm_lift), bark, 8)
				draw_line(Vector2(arm_x, -20.0), Vector2(arm_x + side * 10.0, -52.0 + arm_lift), moss, 5)
			# Spore sac core
			draw_circle(Vector2(0, -16), 14.0, spore if recovering else Color("2e4a1a"))
			# Health cracks
			if ratio < 0.5:
				draw_line(Vector2(-10, -30), Vector2(5, 0), bark, 2)
				draw_line(Vector2(8, -20), Vector2(-6, 10), bark, 2)

		"B03":
			# Wayfinder Colossus — ancient machine (grey-gold, rotating sensor dome)
			var metal  := Color("5a6670")
			var gold   := Color("c8a840")
			var sensor := Color("ffe090") if recovering else Color("6b5a20")
			draw_rect(Rect2(-34, -56, 68, 112), Color("2a3038"))
			draw_rect(Rect2(-28, -48, 56, 96), metal)
			# Shoulder plates
			draw_rect(Rect2(-46, -40, 16, 32), metal)
			draw_rect(Rect2(30, -40, 16, 32), metal)
			# Dome head with rotating ring on tell
			draw_circle(Vector2(0, -48), 18.0, gold)
			draw_circle(Vector2(0, -48), 11.0, sensor)
			if telling:
				draw_arc(Vector2(0, -48), 20.0, 0.0, PI, 12, gold, 3.0)
			# Gold trim lines
			for y: float in [-32.0, -8.0, 16.0]:
				draw_line(Vector2(-28, y), Vector2(28, y), gold, 2)

		"B04":
			# Reliquary Keeper — energy shield guardian (cyan barrier pulses on tell)
			var slate   := Color("1e3040")
			var crystal := Color("3ae8d8")
			var shield  := Color(0.22, 0.90, 0.84, 0.35 if not telling else 0.65)
			draw_rect(Rect2(-24, -44, 48, 88), slate)
			draw_rect(Rect2(-18, -38, 36, 72), Color("2b4a5e"))
			# Gem core
			draw_colored_polygon(PackedVector2Array([
				Vector2(0, -24), Vector2(14, 0), Vector2(0, 24), Vector2(-14, 0)
			]), crystal if recovering else Color("1a6a60"))
			# Shield ring
			draw_arc(Vector2(0, 0), 32.0, 0, TAU, 24, shield, 4.0)
			if telling:
				draw_arc(Vector2(0, 0), 40.0, 0, TAU, 24, Color(0.22, 0.90, 0.84, 0.25), 2.0)
			# Relic brackets
			for side: float in [-1.0, 1.0]:
				draw_rect(Rect2(side * 24.0 - 6.0, -44.0, 12, 16), crystal)

		"B05":
			# Rift Devourer — warped creature (purple-void, body distorts on tell)
			var void_dark  := Color("1a0d2e")
			var rift_purp  := Color("7b3fc8")
			var rift_core  := Color("bf6eff") if recovering else Color("4a2080")
			var warp: float = 6.0 if telling else 0.0
			# Writhing amorphous body (polygon shifts on tell)
			draw_colored_polygon(PackedVector2Array([
				Vector2(0, -48), Vector2(28 + warp, -20), Vector2(36, 16),
				Vector2(16, 48), Vector2(-16, 48), Vector2(-36, 16),
				Vector2(-28 - warp, -20)
			]), rift_purp)
			draw_colored_polygon(PackedVector2Array([
				Vector2(0, -36), Vector2(18, -10), Vector2(22, 20),
				Vector2(0, 36), Vector2(-22, 20), Vector2(-18, -10)
			]), void_dark)
			# Void eye cluster
			for ei: int in range(3):
				var angle: float = TAU * float(ei) / 3.0 + (0.5 if telling else 0.0)
				var ep := Vector2(cos(angle), sin(angle)) * 10.0
				draw_circle(ep, 5.0, rift_core)
			# Rift tendrils
			for side: float in [-1.0, 1.0]:
				draw_line(Vector2(side * 36.0, 16.0), Vector2(side * 54.0, 36.0 - warp), rift_purp, 3)

		"B06":
			# Fold Guardian — crystalline spatial entity (white-indigo, phases with HP)
			var indigo  := Color("2d1f6e")
			var crystal := Color("c8d4ff")
			var core_c  := Color("ffffff") if recovering else (Color("9988ee") if phase == 3 else (Color("7766cc") if phase == 2 else Color("5544aa")))
			# Outer crystal shell (hexagonal)
			var hex_r: float = 36.0
			var hex_verts := PackedVector2Array()
			for hi: int in range(6):
				var a: float = TAU * float(hi) / 6.0
				hex_verts.append(Vector2(cos(a), sin(a)) * hex_r)
			draw_colored_polygon(hex_verts, indigo)
			var hex_outline := hex_verts.duplicate()
			hex_outline.append(hex_verts[0])
			draw_polyline(hex_outline, crystal, 2.0)
			# Inner float crystal
			var inner_r: float = 20.0 - float(3 - phase) * 3.0
			var inner_verts := PackedVector2Array()
			for hi: int in range(6):
				var a: float = TAU * float(hi) / 6.0 + (0.3 if telling else 0.0)
				inner_verts.append(Vector2(cos(a), sin(a)) * inner_r)
			draw_colored_polygon(inner_verts, core_c)
			# Phase shards at corners for phase 2+
			if phase >= 2:
				for hi: int in range(3):
					var a: float = TAU * float(hi) / 3.0
					var sp := Vector2(cos(a), sin(a)) * 46.0
					draw_colored_polygon(PackedVector2Array([
						sp, sp + Vector2(6, -10), sp + Vector2(-6, -10)
					]), crystal)
		_:
			# Fallback generic visual for any unrecognised boss_id
			draw_rect(Rect2(-24, -40, 48, 80), Color("445566"))
			draw_circle(Vector2(0, 0), 12.0, Color("aef9eb") if recovering else Color("665544"))
