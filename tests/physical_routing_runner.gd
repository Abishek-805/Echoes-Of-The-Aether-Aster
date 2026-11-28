extends Node

var failures: int = 0
var game: Node2D

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _ready() -> void:
	get_tree().create_timer(90.0,true,false,true).timeout.connect(func() -> void:
		push_error("Physical field mechanisms timed out")
		get_tree().quit(1))
	call_deferred("run_checks")

func move_to_x(target: float) -> void:
	var action := "right" if game.player.position.x < target else "left"
	Input.action_press(action)
	for tick in range(300):
		await get_tree().physics_frame
		if absf(game.player.position.x-target) < 8.0:
			break
	Input.action_release(action)
	await get_tree().physics_frame
	check(absf(game.player.position.x-target) < 12.0,"Physical movement must reach conductor")

func use() -> void:
	Input.action_press("interact")
	for tick in range(2):
		await get_tree().physics_frame
	Input.action_release("interact")
	await get_tree().physics_frame

func run_checks() -> void:
	game = load("res://world/campaign.tscn").instantiate()
	game.persistence_enabled = false
	game.stories_enabled = false
	get_tree().root.add_child(game)
	for entry in [["WAR02","TOPOLOGY_ALIGNED"],["RES02","RESERVOIR_STABLE"],["REW01","KEEPER_EXPOSED"]]:
		game.load_room(entry[0])
		game.player.immunity = 1000.0
		for tick in range(30):
			await get_tree().physics_frame
		check(is_instance_valid(game.field_mechanism),"Physical mechanism spawned")
		if entry[0] == "WAR02":
			await move_to_x(155)
			await use()
			check(game.player.position.x < 110,"Unstable doorway must loop safely")
			check(not game.state.flags.get(entry[1],false),"Wrong doorway cannot progress")
			await move_to_x(320)
			await use()
		elif entry[0] == "RES02":
			await move_to_x(155)
			await use()
			await move_to_x(320)
			await use()
			check(not game.state.flags.get(entry[1],false),"Full storage feed must prevent stabilization")
			await move_to_x(490)
			await use()
		else:
			await move_to_x(490)
			await use()
			check(not game.state.flags.get(entry[1],false),"Inspecting diagram cannot isolate conductors")
			await move_to_x(155)
			await use()
			check(not game.state.flags.get(entry[1],false),"Both shield conductors must be isolated")
			await move_to_x(320)
			await use()
		check(game.state.flags.get(entry[1],false),"Physical mechanism should complete "+entry[0])
		check(not get_tree().paused,"Mechanism should leave world running")
		game.load_room(entry[0])
		check(game.field_mechanism.labels[0].text.contains("COMPLETE"),"Solved state persists on reentry")
	print("PHYSICAL_P05_P07 failures=",failures)
	get_tree().quit(1 if failures else 0)
