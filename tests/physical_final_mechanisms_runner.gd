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
	game.load_room("REW03")
	for tick in range(30): await get_tree().physics_frame
	await move_to_x(155)
	await use()
	check(not game.state.flags.get("REWIND_ACQUIRED",false),"Missing world states must block relic")
	for flag in ["SLUICE_OPEN","ARCHIVE_ALIGNED","RESERVOIR_STABLE","KEEPER_DOWN"]:
		game.state.flags[flag] = true
	for x in [155,320,490]:
		await move_to_x(x)
		await use()
	check(game.player.rewind_unlocked and game.state.flags.get("REWIND_ACQUIRED",false),"Physical synchronization grants Rewind")
	game.load_room("FOL03")
	for tick in range(30): await get_tree().physics_frame
	await move_to_x(320)
	await use()
	check(not game.state.flags.get("FOLDS_ALIGNED",false),"Partial anchor matching does not open corridor")
	await move_to_x(490)
	await use()
	await use()
	check(game.state.flags.get("FOLDS_ALIGNED",false),"Matching geometric halves opens corridor")
	game.load_room("FIN02")
	for tick in range(30): await get_tree().physics_frame
	await move_to_x(490)
	await use()
	check(not game.state.flags.get("ANCHORS_STABLE",false),"Missing stabilizers block final receiver")
	game.load_room("FIN01")
	for tick in range(30): await get_tree().physics_frame
	for x in [155,320,490]:
		await move_to_x(x)
		await use()
	check(game.state.allowed("STABILIZER_0 & STABILIZER_1 & STABILIZER_2"),"All physical stabilizers lock independently")
	game.load_room("FIN02")
	for tick in range(30): await get_tree().physics_frame
	for x in [490,155,320,490]:
		await move_to_x(x)
		await use()
	check(game.state.flags.get("ANCHORS_STABLE",false),"Open release and receiver stabilize final approach")
	game.load_room("GAT03")
	for tick in range(30): await get_tree().physics_frame
	await move_to_x(490)
	await use()
	check(not game.state.flags.get("SIGNAL_SENT",false),"Guardian and diagnosis prerequisites must block distress")
	game.state.flags.GUARDIAN_DOWN = true
	game.state.flags.GATE_DIAGNOSED = true
	var energy: float = game.player.energy
	for x in [320,490]:
		await move_to_x(x)
		await use()
	check(not game.state.flags.get("SIGNAL_SENT",false),"Connected broken transit load blocks distress")
	await move_to_x(155)
	await use()
	await move_to_x(490)
	await use()
	check(game.state.flags.get("SIGNAL_SENT",false),"Reserve beacon sends packet after isolation")
	check(game.player.energy == energy,"Beacon uses reserve not player energy")
	check(not game.state.flags.get("GATE_REPAIRED",false),"Gate remains broken")
	game.load_room("GAT03")
	check(game.field_mechanism.labels[0].text.contains("COMPLETE"),"Distress completion survives reentry")
	print("PHYSICAL_P08_P12 failures=",failures)
	get_tree().quit(1 if failures else 0)
