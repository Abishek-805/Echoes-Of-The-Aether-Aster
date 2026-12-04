extends "res://actors/enemies/forager.gd"

signal marked_attack(at: Vector2, kind: String, delay: float, damage: float)

var archetype: String = "E01"
var variant_id: String = ""
var attack_damage: float = 12.0
var special_timer: float = 1.5
var locked_target: Vector2 = Vector2.ZERO
var fold_destination: Vector2 = Vector2.ZERO
var max_hp: float = 50.0
var home_pos: Vector2 = Vector2.ZERO
var _patrol_dir: float = 1.0
var _patrol_clock: float = 0.0
var _deflect_flash: float = 0.0
var _attack_anim_timer: float = 0.0

const ENEMY_SHEETS := {
	"E01": "res://art/runtime/enemy_e01_forager.png",
	"V02": "res://art/runtime/enemy_v02_forager.png",
	"E02": "res://art/runtime/enemy_e02_guard.png",
	"V01": "res://art/runtime/enemy_v01_metalguard.png",
	"E03": "res://art/runtime/enemy_e03_skitter.png",
	"E04": "res://art/runtime/enemy_e04_turret.png",
	"V03": "res://art/runtime/enemy_v03_prismarray.png",
	"E05": "res://art/runtime/enemy_e05_sentinel.png",
	"E06": "res://art/runtime/enemy_e06_keeper.png",
	"E07": "res://art/runtime/enemy_e07_leech.png",
	"E08": "res://art/runtime/enemy_e08_stalker.png",
	"V04": "res://art/runtime/enemy_v04_voruun.png",
}

func _ready() -> void:
	super._ready()
	max_hp = maxf(hp, 1.0)
	home_pos = position
	_configure_archetype_body()
	_mount_enemy_sheet()

func _configure_archetype_body() -> void:
	var shape_node := get_child(0) as CollisionShape2D if get_child_count() > 0 else null
	if shape_node != null and shape_node.shape is RectangleShape2D:
		var rect := shape_node.shape as RectangleShape2D
		if archetype in ["E02", "E05", "E06"]:
			rect.size = Vector2(30, 36)
		elif archetype == "E08":
			rect.size = Vector2(26, 34)
		elif archetype == "E04":
			rect.size = Vector2(24, 30)

func _mount_enemy_sheet() -> void:
	var key: String = variant_id if not variant_id.is_empty() and ENEMY_SHEETS.has(variant_id) else archetype
	var path: String = str(ENEMY_SHEETS.get(key, ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	if is_instance_valid(art):
		art.queue_free()
	var sheet: Texture2D = load(path)
	art = AnimatedSprite2D.new()
	var visual_scale := 1.0
	if archetype in ["E02", "E05", "E06"]:
		visual_scale = 1.28 if variant_id == "V01" else 1.20
	elif archetype == "E08":
		visual_scale = 1.22 if variant_id == "V04" else 1.15
	art.scale = Vector2(visual_scale, visual_scale)
	art.position = Vector2(0, -10.0 * visual_scale)
	var frames := SpriteFrames.new()
	for spec: Array in [
		["idle",    0, 2, 4.0, true],
		["move",    2, 3, 8.0, true],
		["tell",    5, 2, 7.0, true],
		["attack",  7, 2, 10.0, false],
		["recover", 9, 2, 4.0, true],
		["hurt",   11, 1, 10.0, false],
	]:
		var aname: String = spec[0]
		frames.add_animation(aname)
		frames.set_animation_speed(aname, float(spec[3]))
		frames.set_animation_loop(aname, bool(spec[4]))
		for idx in range(int(spec[2])):
			var tx := AtlasTexture.new()
			tx.atlas = sheet
			tx.region = Rect2((int(spec[1]) + idx) * 48, 0, 48, 48)
			frames.add_frame(aname, tx)
	art.sprite_frames = frames
	art.play("idle")
	add_child(art)

func _physics_process(dt: float) -> void:
	contact_damage = attack_damage
	_deflect_flash = maxf(0.0, _deflect_flash - dt)
	_attack_anim_timer = maxf(0.0, _attack_anim_timer - dt)
	if archetype == "E01":
		super._physics_process(dt)
		_update_visual()
		return
	hurt_flash = maxf(0.0, hurt_flash - dt)
	knockback_vx = move_toward(knockback_vx, 0.0, 680.0 * dt)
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
			_patrol_clock += dt
			if absf(position.x - home_pos.x) > 48.0 or not _has_ground_ahead(_patrol_dir):
				_patrol_dir *= -1.0
			velocity.x = _patrol_dir * 16.0 if _has_ground_ahead(_patrol_dir) else 0.0
			if distance < 240.0 and sees_target():
				state = "approach"
		"approach":
			if not sees_target():
				velocity.x = 0.0
				state = "patrol"
				move_and_slide()
				return
			var dir := signf(delta_to_target.x)
			velocity.x = dir * approach_speed if _has_ground_ahead(dir) else 0.0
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
				_attack_anim_timer = 0.25
				state = "recover"
				timer = 1.35 if variant_id == "V01" else (1.1 if archetype == "E02" else 1.3)
		"recover":
			velocity.x = 0.0
			if timer <= 0.0:
				state = "approach" if distance < 220.0 else "patrol"
	if absf(knockback_vx) > 4.0:
		velocity.x += knockback_vx
	move_and_slide()

func _tick_skitter(dt: float) -> void:
	timer -= dt
	velocity.y = minf(650.0, velocity.y + 900.0 * dt)
	var delta_to_target: Vector2 = target.position - position
	var distance: float = delta_to_target.length()
	match state:
		"patrol":
			_patrol_clock += dt
			if absf(position.x - home_pos.x) > 44.0 or not _has_ground_ahead(_patrol_dir):
				_patrol_dir *= -1.0
			velocity.x = _patrol_dir * 22.0 if _has_ground_ahead(_patrol_dir) else 0.0
			if distance < 220.0 and sees_target():
				state = "approach"
		"approach":
			if not sees_target():
				velocity.x = 0.0
				state = "patrol"
				move_and_slide()
				return
			var dir := signf(delta_to_target.x)
			velocity.x = dir * 55.0 if _has_ground_ahead(dir) else 0.0
			if distance < 145.0:
				locked_target = target.position
				committed = dir if not is_zero_approx(dir) else 1.0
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
				hit_in_lunge = false
		"leap":
			velocity.x = committed * 245.0
			if not hit_in_lunge and distance < 30.0 and sees_target():
				var kb_x: float = (committed if not is_zero_approx(committed) else signf(delta_to_target.x)) * 185.0
				target.damage(attack_damage, Vector2(kb_x, -135.0))
				hit_in_lunge = true
			if timer <= 0.0:
				state = "retreat"
				timer = 0.4
		"retreat":
			velocity.x = -committed * 75.0 if _has_ground_ahead(-committed) else 0.0
			if timer <= 0.0:
				state = "recover"
				timer = 0.7
		"recover":
			velocity.x = 0.0
			if timer <= 0.0:
				state = "patrol"
	if absf(knockback_vx) > 4.0:
		velocity.x += knockback_vx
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
			if special_timer <= 0.0 and distance < 380.0 and sees_target():
				special_timer = 2.8
				locked_target = target.position
				state = "tell"
				timer = 0.9
				marked_attack.emit(Vector2(locked_target.x, locked_target.y), "beam", timer, attack_damage)
				if variant_id == "V03":
					var second_y: float = position.y + (-48.0 if locked_target.y > position.y - 20.0 else 48.0)
					marked_attack.emit(Vector2(locked_target.x, second_y), "beam", timer + 0.75, attack_damage)
		"tell":
			if timer <= 0.0:
				_attack_anim_timer = 0.25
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
			_patrol_clock += dt
			if absf(position.x - home_pos.x) > 40.0 or not _has_ground_ahead(_patrol_dir):
				_patrol_dir *= -1.0
			velocity.x = _patrol_dir * 18.0 if _has_ground_ahead(_patrol_dir) else 0.0
			if distance < 240.0 and sees_target():
				state = "approach"
		"approach":
			if not sees_target():
				velocity.x = 0.0
				state = "patrol"
				move_and_slide()
				return
			var dir := signf(delta_to_target.x)
			velocity.x = dir * 35.0 if _has_ground_ahead(dir) else 0.0
			if absf(delta_to_target.x) < 135.0 and absf(delta_to_target.y) < 55.0:
				committed = dir if not is_zero_approx(dir) else 1.0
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
				hit_in_lunge = false
		"lunge":
			velocity.x = committed * 350.0
			if not hit_in_lunge and distance < 32.0 and sees_target():
				var kb_x2: float = (committed if not is_zero_approx(committed) else signf(delta_to_target.x)) * 220.0
				target.damage(attack_damage, Vector2(kb_x2, -135.0))
				hit_in_lunge = true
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
	_patrol_clock += dt
	special_timer = maxf(0.0, special_timer - dt)
	var delta_to_target: Vector2 = target.position - position
	var distance: float = delta_to_target.length()
	match state:
		"patrol", "approach":
			if sees_target() and distance < 260.0:
				state = "approach"
				var hover := Vector2(0.0, sin(_patrol_clock * 3.5) * 10.0)
				velocity = delta_to_target.normalized() * 34.0 + hover
			else:
				state = "patrol"
				velocity = Vector2(cos(_patrol_clock * 1.4) * 18.0, sin(_patrol_clock * 2.8) * 12.0)
			if distance < 100.0 and special_timer <= 0.0 and sees_target():
				state = "tell"
				timer = 0.8
				special_timer = 2.8
				velocity = Vector2.ZERO
				marked_attack.emit(target.position, "drain", timer, 8.0)
		"tell":
			velocity = Vector2.ZERO
			if timer <= 0.0:
				_attack_anim_timer = 0.25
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
			if distance < 270.0 and sees_target():
				state = "approach"
		"approach":
			var dir := signf(delta_to_target.x)
			velocity.x = dir * 38.0 if _has_ground_ahead(dir) else 0.0
			if distance < 185.0 and sees_target():
				locked_target = target.position
				committed = dir if not is_zero_approx(dir) else 1.0
				var min_fx: float = 80.0 if absf(home_pos.x) <= 640.0 else home_pos.x - 140.0
				var max_fx: float = 560.0 if absf(home_pos.x) <= 640.0 else home_pos.x + 140.0
				fold_destination = Vector2(clampf(locked_target.x - committed * (64.0 if variant_id == "V04" else 88.0), min_fx, max_fx), position.y)
				if test_move(Transform2D(0.0, fold_destination), Vector2.ZERO):
					fold_destination = position
				state = "tell"
				timer = 0.65 if variant_id == "V04" else 0.9
				marked_attack.emit(locked_target, "fold", timer, attack_damage)
			elif distance > 320.0 or not sees_target():
				state = "patrol"
		"tell":
			velocity.x = 0.0
			if timer <= 0.0:
				var gf := get_node_or_null("/root/GameFeel")
				if gf != null:
					gf.call("spawn_burst", get_parent(), global_position, Color("b46dd4"), 6, 90.0, 3.0)
					gf.call("play_sfx", "portal_fold")
				position = fold_destination
				if gf != null:
					gf.call("spawn_burst", get_parent(), global_position, Color("e6c8ff"), 6, 90.0, 3.0)
				state = "lunge"
				timer = 0.3
				hit_in_lunge = false
		"lunge":
			velocity.x = committed * 300.0
			if not hit_in_lunge and absf(target.position.x - position.x) < 28.0 and absf(target.position.y - position.y) < 40.0:
				var kb_x3: float = (committed if not is_zero_approx(committed) else signf(delta_to_target.x)) * 195.0
				target.damage(attack_damage, Vector2(kb_x3, -130.0))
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
		art.visible = true
		if absf(velocity.x) > 2.0:
			art.flip_h = velocity.x < 0.0
		elif is_instance_valid(target) and absf(target.position.x - position.x) > 6.0:
			art.flip_h = target.position.x < position.x
		var anim := "idle"
		if hurt_flash > 0.0:
			anim = "hurt"
		elif state == "tell":
			anim = "tell"
		elif _attack_anim_timer > 0.0 or state in ["leap", "lunge"]:
			anim = "attack"
		elif state in ["recover", "retreat"]:
			anim = "recover"
		elif absf(velocity.x) > 4.0:
			anim = "move"
		if art.sprite_frames != null and art.sprite_frames.has_animation(anim) and art.animation != anim:
			art.play(anim)
		var base_col := Color("f0d8ff") if variant_id in ["V02", "V04"] else Color.WHITE
		art.modulate = Color(2.0, 0.5, 0.5) if hurt_flash > 0.0 else (Color("aeefff") if _deflect_flash > 0.0 else (Color(1.4, 1.3, 0.85) if state == "tell" else base_col))
	queue_redraw()

func _draw() -> void:
	if is_instance_valid(art) and art.visible:
		if hp < max_hp and max_hp > 0.0:
			var frac := clampf(hp / max_hp, 0.0, 1.0)
			draw_rect(Rect2(-14, -36, 28, 4), Color("111b2a"))
			draw_rect(Rect2(-13, -35, 26.0 * frac, 2), Color("56cdc4") if state == "recover" else Color("e06a6a"))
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
	if (archetype == "E05" and state in ["tell", "lunge"]) or (archetype in ["E02", "E06"] and state != "recover"):
		_deflect_flash = 0.16
		var gf := get_node_or_null("/root/GameFeel")
		if gf != null:
			gf.call("play_sfx", "immune_clang")
			gf.call("spawn_burst", get_parent(), global_position, Color("aef9eb"), 5, 85.0, 2.5)
			gf.call("squash", self, Vector2(0.88, 1.12), 0.10)
		return
	super.hit(amount, impulse_x)
