extends Node

var game: Node2D
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _ready() -> void:
	get_tree().create_timer(100).timeout.connect(func() -> void:
		push_error("Upper loop physical test timed out")
		get_tree().quit(1))
	call_deferred("run_checks")

func walk(x: float, limit := 650) -> void:
	var action := "right" if game.player.position.x < x else "left"
	Input.action_press(action)
	for frame in range(limit):
		await get_tree().physics_frame
		if absf(game.player.position.x-x) < 3:
			break
	Input.action_release(action)

func jump_to(x: float, height: float) -> void:
	Input.action_press("jump")
	Input.action_press("right")
	for frame in range(60):
		await get_tree().physics_frame
		check(game.player.wall_lock == 0.0, "Upper route must not require a wall jump")
		if game.player.position.x >= x:
			break
	Input.action_release("right")
	# Keep the jump held through its apex; release only on landing.
	for frame in range(70):
		await get_tree().physics_frame
		if game.player.is_on_floor():
			break
	Input.action_release("jump")
	await get_tree().physics_frame
	check(game.player.is_on_floor() and absf(game.player.position.y-height) < 3,
		"Upper ledge landing failed x=%s expected_y=%s actual=%s" % [x,height,game.player.position])

func climb() -> void:
	await walk(685)
	for target: Vector2 in [Vector2(740,250),Vector2(820,218),Vector2(900,186),Vector2(980,154)]:
		await jump_to(target.x,target.y)
	await walk(1140)
	check(absf(game.player.position.y-154) < 3,"Approach must remain on elevated maintenance deck")

func run_checks() -> void:
	game = load("res://world/continuous_opening.tscn").instantiate()
	game.stories_enabled = false
	game.persistence_enabled = false
	add_child(game)
	for frame in range(30):
		await get_tree().physics_frame
	var identity: int = game.player.get_instance_id()
	await climb()
	await walk(1250,90)
	check(game.player.position.x < 1172 and not game.flow_restored,"Closed gate must block ordinary upper-deck walking")
	await walk(1050)
	Input.action_press("down")
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	Input.action_release("down")
	for frame in range(60):
		await get_tree().physics_frame
	await walk(1550)
	Input.action_press("interact")
	for frame in range(3):
		await get_tree().physics_frame
	Input.action_release("interact")
	check(game.flow_restored,"Valve interaction must open upper maintenance gate")
	await walk(685)
	await climb()
	await walk(1480)
	check(game.player.position.x > 1450 and absf(game.player.position.y-154) < 3,"Open gate must permit upper-deck traversal")
	await walk(1805)
	for frame in range(60):
		await get_tree().physics_frame
	check(game.player.is_on_floor() and game.player.position.y > 270,"Descending upper loop must rejoin the lower route")
	check(game.player.get_instance_id() == identity,"Upper loop must preserve the same Aster")
	print("CONTINUOUS_UPPER_LOOP failures=",failures," position=",game.player.position)
	get_tree().quit(1 if failures else 0)
