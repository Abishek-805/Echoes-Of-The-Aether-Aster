extends Node
var failures: int = 0
var game: Node2D
const TEST_SAVE := "user://continuous_opening_test.json"

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _ready() -> void:
	get_tree().create_timer(80.0).timeout.connect(func() -> void:
		push_error("Continuous terrain physical runner timed out")
		get_tree().quit(1))
	call_deferred("run_checks")

func walk_to(x: float) -> void:
	var action := "right" if x > game.player.position.x else "left"
	Input.action_press(action)
	for frame in range(1600):
		await get_tree().physics_frame
		if absf(game.player.position.x - x) < 4:
			break
	Input.action_release(action)
	check(absf(game.player.position.x - x) < 6, "Physical route could not reach x=%s" % x)

func use() -> void:
	Input.action_press("interact")
	for frame in range(3):
		await get_tree().physics_frame
	Input.action_release("interact")
	await get_tree().physics_frame

func run_checks() -> void:
	game = load("res://world/continuous_opening.tscn").instantiate()
	game.stories_enabled = false
	game.persistence_enabled = false
	game.combat_enabled = false
	add_child(game)
	for frame in range(30):
		await get_tree().physics_frame
	var instance: int = game.player.get_instance_id()
	check(game.player.is_on_floor(), "Real player must settle on continuous terrain")
	check(not game.discovered.has("OUT-AQUA"), "Unvisited aqueduct must remain hidden")
	await walk_to(1250)
	await use()
	check(game.checkpoint == "OUT-TRAIL", "Rest interaction must update geographic checkpoint")
	await walk_to(1550)
	await use()
	check(game.flow_restored and game.bridge.visible and not game.shortcut.visible, "Valve must physically expose bridge and maintenance shortcut")
	await walk_to(2920)
	await use()
	check(game.player.get_instance_id() == instance, "Crossing region must preserve real player instance")
	check(game.discovered.has("OUT-AQUA") and game.discovered.has("TOW-MEM"), "Discovery must track physically visited landmarks")
	game.persistence_enabled = true
	check(game.save_progress(TEST_SAVE) == OK, "Pilot progress must save")
	game.persistence_enabled = false
	await walk_to(1550)
	game.flow_restored = false
	game.discovered.clear()
	check(game.load_progress(TEST_SAVE), "Checkpoint and discovery must load")
	check(game.checkpoint == "OUT-AQUA" and game.flow_restored and game.discovered.has("TOW-MEM"), "Load must preserve permanent mechanism and map state")
	await walk_to(100)
	check(game.player.get_instance_id() == instance, "Return route must preserve player instance")
	Input.action_press("map")
	for frame in range(3):
		await get_tree().process_frame
	Input.action_release("map")
	check(game.map_panel.visible and get_tree().paused, "Map must pause terrain")
	get_tree().paused = false
	for suffix: String in ["", ".tmp", ".backup"]:
		DirAccess.remove_absolute(TEST_SAVE + suffix)
	print("CONTINUOUS_OPENING_PHYSICAL failures=", failures, " player_instance=", instance, " x=", game.player.position.x)
	get_tree().quit(1 if failures else 0)
