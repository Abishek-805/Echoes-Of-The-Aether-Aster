extends CharacterBody2D
signal defeated(token: String, at: Vector2)
signal shockwave(at: Vector2, direction: float)
var target: CharacterBody2D
var hp: float = 320.0
var max_health: float = 320.0
var state: String = "guard"
var timer: float = 1.0
var token: String = "B01"
var chain: int = 0
var activation_range: float = 380.0
var arena_bounds: Rect2 = Rect2()
var art: AnimatedSprite2D
var hurt_flash: float = 0.0
var _deflect_flash: float = 0.0
var _phase2_announced: bool = false

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var shape := CollisionShape2D.new()
	var rectangle := RectangleShape2D.new()
	rectangle.size = Vector2(56, 80)
	shape.shape = rectangle
	add_child(shape)
	_setup_boss_art("res://art/runtime/boss_b01_warden.png")

func _setup_boss_art(sheet_path: String) -> void:
	if not ResourceLoader.exists(sheet_path):
		return
	if is_instance_valid(art):
		art.queue_free()
	var sheet: Texture2D = load(sheet_path)
	art = AnimatedSprite2D.new()
	art.position = Vector2(0, -6)
	var frames := SpriteFrames.new()
	var anims := [
		["idle",    0, 2, 4.0, true],
		["tell",    2, 2, 6.0, true],
		["attack",  4, 2, 10.0, false],
		["recover", 6, 2, 5.0, true],
		["hurt",    8, 2, 10.0, false],
		["defeat", 10, 2, 6.0, false],
	]
	for spec: Array in anims:
		var aname: String = spec[0]
		frames.add_animation(aname)
		frames.set_animation_speed(aname, float(spec[3]))
		frames.set_animation_loop(aname, bool(spec[4]))
		for idx in range(int(spec[2])):
			var tx := AtlasTexture.new()
			tx.atlas = sheet
			tx.region = Rect2((int(spec[1]) + idx) * 96, 0, 96, 96)
			frames.add_frame(aname, tx)
	art.sprite_frames = frames
	art.play("idle")
	add_child(art)

func _sync_boss_art(dt: float) -> void:
	hurt_flash = maxf(0.0, hurt_flash - dt)
	_deflect_flash = maxf(0.0, _deflect_flash - dt)
	if not is_instance_valid(art):
		return
	var anim := "idle"
	if hurt_flash > 0.0:
		anim = "hurt"
	elif state in ["tell", "second_tell"]:
		anim = "tell"
	elif state in ["slam", "charge"]:
		anim = "attack"
	elif state == "recover":
		anim = "recover"
	if art.animation != anim:
		art.play(anim)
	if is_instance_valid(target) and absf(target.position.x - position.x) > 8.0:
		art.flip_h = target.position.x < position.x
	art.modulate = Color(1.7, 0.7, 0.7) if hurt_flash > 0.0 else (Color("aeefff") if _deflect_flash > 0.0 else (Color("c8fff4") if state == "recover" else Color.WHITE))

func _target_in_arena() -> bool:
	if not is_instance_valid(target):
		return false
	if arena_bounds.has_area():
		return arena_bounds.has_point(target.global_position)
	return global_position.distance_to(target.global_position) <= activation_range

func _physics_process(dt: float) -> void:
	_sync_boss_art(dt)
	if not _target_in_arena():
		velocity.y = minf(650, velocity.y + dt * 900)
		velocity.x = 0
		move_and_slide()
		return
	timer -= dt
	velocity.y = minf(650, velocity.y + dt * 900)
	velocity.x = 0
	match state:
		"guard":
			if hp < max_health * 0.5 and not _phase2_announced:
				_phase2_announced = true
				var gf_p2 := get_node_or_null("/root/GameFeel")
				if gf_p2 != null:
					gf_p2.call("play_sfx", "boss_roar")
					gf_p2.call("spawn_burst", get_parent(), global_position, Color("56cdc4"), 16, 160.0, 4.0)
			if timer <= 0:
				state = "tell"
				timer = 1.0
				chain = 2 if hp < max_health * 0.5 else 1
				if hp < max_health * 0.5 and is_instance_valid(target) and is_on_floor():
					velocity.x = signf(target.position.x - position.x) * 140.0
					velocity.y = -210.0
		"tell":
			if timer <= 0:
				state = "slam"
				timer = 0.18
				shockwave.emit(position + Vector2(0, 35), -1.0)
				shockwave.emit(position + Vector2(0, 35), 1.0)
		"slam":
			if timer <= 0:
				chain -= 1
				state = "chain_pause" if chain > 0 else "recover"
				timer = 0.75 if chain > 0 else 1.4
		"chain_pause":
			if timer <= 0:
				state = "second_tell"
				timer = 1.0
		"second_tell":
			if timer <= 0:
				chain = 1
				state = "slam"
				timer = 0.18
				shockwave.emit(position + Vector2(0, 35), -1.0)
				shockwave.emit(position + Vector2(0, 35), 1.0)
		"recover":
			if timer <= 0:
				state = "guard"
				timer = 0.6
	_sync_boss_art(0.0)
	move_and_slide()
	queue_redraw()

func hit(amount: float, _impulse_x: float = 0.0) -> void:
	if hp <= 0.0 or is_queued_for_deletion():
		return
	if state != "recover":
		_deflect_flash = 0.16
		var gf := get_node_or_null("/root/GameFeel")
		if gf != null:
			gf.call("play_sfx", "immune_clang")
			gf.call("spawn_burst", get_parent(), global_position, Color("aef9eb"), 6, 95.0, 2.5)
		return
	hp = maxf(0, hp - amount)
	hurt_flash = 0.16
	_sync_boss_art(0.0)
	if hp <= 0:
		var gf_d := get_node_or_null("/root/GameFeel")
		if gf_d != null:
			gf_d.call("play_sfx", "boss_roar")
			gf_d.call("spawn_burst", get_parent(), global_position, Color("7ef0db"), 24, 190.0, 4.5)
			gf_d.call("hit_stop", 0.09, 0.04)
		defeated.emit(token, position)
		queue_free()

## Fallback vector draw (active when no sprite sheet exists) + crisp diegetic health bar.
func _draw() -> void:
	if is_instance_valid(art):
		if _target_in_arena() or hp < max_health:
			var frac := clampf(hp / maxf(1.0, max_health), 0.0, 1.0)
			draw_rect(Rect2(-26, -54, 52, 5), Color("111b2a"))
			draw_rect(Rect2(-25, -53, 50.0 * frac, 3), Color("56cdc4") if state == "recover" else Color("d95b5b"))
		return
	var outline := Color("152632")
	var stone := Color("638291")
	var recover_glow := state == "recover"
	var telling: bool = state in ["tell", "second_tell"]
	var lift: float = -34.0 if telling else 0.0
	draw_rect(Rect2(-28, -40, 56, 80), outline)
	draw_rect(Rect2(-23, -35, 46, 64), stone)
	draw_rect(Rect2(-18, -30, 7, 53), Color("a6b8ad"))
	draw_rect(Rect2(-8, -12, 16, 22), Color("aff5dc") if recover_glow else Color("91704f"))
	for x: float in [-38.0, 26.0]:
		draw_rect(Rect2(x, -10.0 + lift, 15, 42), outline)
		draw_rect(Rect2(x + 2.0, -6.0 + lift, 11, 30), stone)
	draw_rect(Rect2(-16, -40, 32, 12), outline)
	draw_line(Vector2(-10, -34), Vector2(10, -34), Color("56cdc4"), 3)
