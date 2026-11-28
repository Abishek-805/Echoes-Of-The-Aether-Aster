extends Node

var failures: int = 0
var game: Node2D

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _ready() -> void:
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
	game.load_room("SLU02")
	for tick in range(30):
		await get_tree().physics_frame
	check(game.sluice_labels.size() == 3,"Three conductors must exist in the world")
	await move_to_x(320)
	await use()
	check(game.sequence.is_empty() and not game.state.flags.get("SLUICE_OPEN",false),"Wrong first conductor must reset locally")
	check(not get_tree().paused,"Conductor operation must keep gameplay running")
	await move_to_x(160)
	await use()
	check(game.sequence.size() == 1,"Arch accepts nearby interaction")
	await move_to_x(500)
	await use()
	check(game.sequence.size() == 2,"Bell accepts second interaction")
	await move_to_x(320)
	await use()
	check(game.state.flags.get("SLUICE_OPEN",false),"Physical conductor sequence must open Sluice route")
	check(not get_tree().paused,"Completion must leave gameplay running")
	game.load_room("SLU01")
	game.load_room("SLU02")
	check(game.sluice_labels[0].text.contains("CONNECTED"),"Solved conductor state survives room reload")
	print("PHYSICAL_P01 failures=",failures)
	get_tree().quit(1 if failures else 0)
