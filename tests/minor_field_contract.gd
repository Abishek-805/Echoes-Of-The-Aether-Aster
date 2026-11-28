extends SceneTree
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var game = load("res://world/campaign.tscn").instantiate()
	game.persistence_enabled = false
	game.stories_enabled = false
	root.add_child(game)
	await physics_frame
	game.player.set_physics_process(false)
	for id: String in game.MINOR_PUZZLES:
		var record: Dictionary = game.MINOR_PUZZLES[id]
		game.load_room(record.room)
		var device = game.minor_mechanism
		check(is_instance_valid(device),id+" field device missing")
		if record.has("requires"):
			device.operate(0)
			check(device.values[0] == 0,id+" operated without prerequisite")
			game.state.flags[record.requires] = true
		device.operate(2)
		check(not game.state.flags.get(record.flag,false),id+" unlocked from incorrect test")
		for index in range(3):
			game.player.position = device.positions[index]
			check(device.use_nearby(),id+" proximity operation failed")
		check(game.state.flags.get(record.flag,false),id+" field mechanism did not complete")
		game.load_room(record.room)
		check(game.minor_mechanism.labels[0].text.contains("COMPLETE"),id+" solved state not preserved")
	game.load_room("OUT04")
	game.state.flags.erase("M02_CACHE_OPEN")
	game.player.position = Vector2(50,282)
	check(not game.minor_mechanism.use_nearby(),"Remote player operated cache mechanism")
	game.player.position = Vector2(175,282)
	Input.action_press("interact")
	await process_frame
	await process_frame
	Input.action_release("interact")
	check(game.minor_mechanism.values[0] == 1,"Live E input did not operate source diverter")
	print("MINOR_FIELD_CONTRACT failures=",failures)
	quit(1 if failures else 0)
