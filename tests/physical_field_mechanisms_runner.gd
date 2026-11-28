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
	for entry in [["CAM03","MAP_ALIGNED"],["REL02","WORKS_POWER"],["SUR02","ARCHIVE_ALIGNED"]]:
		game.load_room(entry[0])
		for tick in range(30):
			await get_tree().physics_frame
		check(is_instance_valid(game.field_mechanism),"Field mechanism spawned")
		if entry[0] == "CAM03":
			await move_to_x(155)
			await use()
			await move_to_x(320)
			await use()
			await use()
			await move_to_x(490)
			await use()
			await use()
		elif entry[0] == "REL02":
			await move_to_x(490)
			await use()
			check(not game.state.flags.get(entry[1],false),"Disconnected circuit cannot complete")
			await move_to_x(155)
			await use()
			await use()
			await move_to_x(320)
			await use()
			await move_to_x(490)
			await use()
		else:
			await move_to_x(490)
			await use()
			check(game.field_mechanism.plates.is_empty(),"Wrong plate resets locally")
			for x in [155,320,490]:
				await move_to_x(x)
				await use()
		check(game.state.flags.get(entry[1],false),"Physical mechanism should complete "+entry[0])
		check(not get_tree().paused,"World mechanisms must not pause gameplay")
		game.load_room(entry[0])
		check(game.field_mechanism.labels[0].text.contains("COMPLETE"),"Solved state survives reload")
	print("PHYSICAL_P02_P04 failures=",failures)
	get_tree().quit(1 if failures else 0)
