extends Node
## Physical continuity check for the current production opening terrain.
## This intentionally follows the authored world instead of pinning legacy heights.

const Helper = preload("res://tests/input_runner_helper.gd")

var world
var player: CharacterBody2D
var failures := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(120, true).timeout.connect(func() -> void:
		push_error("Opening terrain continuity runner timed out at " + str(player.position if is_instance_valid(player) else Vector2.ZERO))
		get_tree().quit(1))
	call_deferred("run_checks")

func check(ok: bool, message: String) -> bool:
	if not ok:
		failures += 1
		push_error(message + " at=" + str(player.position))
	return ok

func walk_to(x: float, jumping := false) -> bool:
	var jump_ticks := 0
	var stalled := 0
	var prev_x := player.position.x
	for _tick in range(1600):
		if absf(player.position.x - x) < 8.0 and player.is_on_floor(): break
		var direction := "right" if player.position.x < x else "left"
		Input.action_release("left" if direction == "right" else "right")
		Input.action_press(direction)
		if jumping and player.is_on_floor() and jump_ticks == 0 and stalled >= 5:
			Input.action_press("jump")
			jump_ticks = 12
		await get_tree().physics_frame
		if jump_ticks > 0:
			jump_ticks -= 1
			if jump_ticks == 0: Input.action_release("jump")
		if absf(player.position.x - prev_x) < 0.25:
			stalled += 1
		else:
			stalled = 0
		prev_x = player.position.x
	get_node("/root/PlatformInput").release_actions()
	for _settle in range(12): await get_tree().physics_frame
	return check(absf(player.position.x - x) < 28.0, "Opening terrain route could not reach x=" + str(x))

func assert_supported(label: String) -> void:
	check(player.is_on_floor(), label + " must leave Aster supported by collision terrain")
	check(player.position.y < 700.0, label + " must not fall below the opening world")

func run_checks() -> void:
	world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	add_child(world)
	player = world.player
	for _ready_tick in range(30): await get_tree().physics_frame

	for point: Array in [[180.0, false], [250.0, true], [360.0, true], [1000.0, false],
		[1080.0, true], [1560.0, false], [1620.0, true], [2150.0, true], [2900.0, true]]:
		if not await walk_to(float(point[0]), bool(point[1])): break
		assert_supported("Authored opening waypoint " + str(point[0]))
		if is_equal_approx(float(point[0]), 1560.0):
			await Helper.press(get_tree(), "interact")
			check(world.flags.get("BRIDGE_OPEN", false), "Approaching the survey marker must open the town-to-wilds bridge")
	if player.position.x >= 2872.0:
		check(player.is_on_floor(), "Outer Wilds entry must remain grounded after the town-to-wilds route")
	print("AUTHORED_OPENING_TERRAIN failures=", failures, " at=", player.position)
	get_tree().quit(1 if failures else 0)
