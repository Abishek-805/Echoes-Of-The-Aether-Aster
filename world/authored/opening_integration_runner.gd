extends Node2D

var player: CharacterBody2D
var failures := 0
var elapsed := 0

func _ready() -> void:
	get_tree().create_timer(120,true).timeout.connect(func() -> void: get_tree().quit(1))
	call_deferred("run_checks")

func _make_gate(rect: Rect2, _color: Color) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	return body

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message+" at "+str(player.position))

func walk_to(x: float, jumping := false) -> void:
	var jump_ticks := 0
	for tick in range(1000):
		if absf(player.position.x-x) < 7: break
		Input.action_release("left" if player.position.x < x else "right")
		Input.action_press("right" if player.position.x < x else "left")
		if jumping and player.is_on_floor() and jump_ticks == 0:
			Input.action_press("jump")
			jump_ticks = 12
		await get_tree().physics_frame
		if jump_ticks > 0:
			jump_ticks -= 1
			if jump_ticks == 0: Input.action_release("jump")
	get_node("/root/PlatformInput").release_actions()
	check(absf(player.position.x-x)<10,"Input route could not reach "+str(x))

func run_checks() -> void:
	var built := preload("res://world/authored/opening_builder.gd").build(self)
	# A real adjoining Hunter floor verifies there is no retained preview wall.
	_make_gate(Rect2(3200,304,200,80),Color.WHITE)
	player = load("res://actors/player/player.gd").new()
	player.position = Vector2(120,280)
	player.spawn = player.position
	player.set_meta("fall_limit_y",700)
	add_child(player)
	for tick in range(30): await get_tree().physics_frame
	await walk_to(180)
	await walk_to(685)
	Input.action_press("jump")
	await walk_to(640,true)
	Input.action_release("jump")
	for x in [616,568,520,470,530,590,650,710]:
		await walk_to(x,true)
		for tick in range(30): await get_tree().physics_frame
		print("TERRACE ",x," at=",player.position)
	check(player.position.y<60,"Guild roof must be reachable through supported terraces")
	await walk_to(1120)
	for tick in range(30): await get_tree().physics_frame
	check(player.position.y<170,"Maintenance deck must connect from Guild roof")
	Input.action_press("right")
	for tick in range(60): await get_tree().physics_frame
	Input.action_release("right")
	check(player.position.x<1180,"Closed maintenance gate must block walking")
	built.maintenance_gate.get_child(0).set_deferred("disabled",true)
	await get_tree().physics_frame
	await walk_to(1430)
	await walk_to(1510)
	for tick in range(45): await get_tree().physics_frame
	await walk_to(1630)
	await walk_to(2150,true)
	await walk_to(3280,true)
	check(not built.terrain.has_node("RightBoundary"),"Preview boundary must not seal the Hunter connection")
	# Revisit through the restored bridge, then enter and leave the lower utility street.
	built.brook_bridge.get_child(0).set_deferred("disabled",true)
	await get_tree().physics_frame
	await walk_to(1620,true)
	await walk_to(1500)
	await walk_to(1050)
	Input.action_press("down")
	Input.action_press("jump")
	for tick in range(8): await get_tree().physics_frame
	Input.action_release("jump")
	Input.action_release("down")
	for tick in range(30): await get_tree().physics_frame
	check(player.position.y>380,"Lower service passage must be a reachable route")
	await walk_to(1630)
	print("AUTHORED_OPENING_INTEGRATION failures=",failures," at=",player.position)
	get_tree().quit(1 if failures else 0)
