extends Node
var game: Node2D
var failures := 0
func _ready() -> void:
	get_tree().create_timer(100,true).timeout.connect(func() -> void: get_tree().quit(1))
	call_deferred("run_checks")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func walk(x: float) -> void:
	var action := "right" if x>game.player.position.x else "left"
	Input.action_press(action)
	var jump_ticks := 0
	for tick in range(1600):
		await get_tree().physics_frame
		if jump_ticks > 0:
			jump_ticks -= 1
			if jump_ticks == 0: Input.action_release("jump")
		if game.player.is_on_floor() and game.player.is_on_wall() and jump_ticks == 0:
			Input.action_press("jump")
			jump_ticks = 20
		check(game.player.wall_lock==0,"Required path used a wall jump")
		if absf(game.player.position.x-x)<4: break
	Input.action_release(action)
	Input.action_release("jump")
	check(absf(game.player.position.x-x)<8,"Could not traverse to "+str(x)+" at "+str(game.player.position))
func use() -> void:
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	await get_tree().physics_frame
func run_checks() -> void:
	game = load("res://world/continuous_opening.tscn").instantiate()
	game.persistence_enabled = false
	game.stories_enabled = false
	game.combat_enabled = false
	add_child(game)
	game.warp_occurred = true
	game.campaign_state.flags.WARDEN_DOWN = true
	game.player.position = Vector2(8520,282)
	var identity: int = game.player.get_instance_id()
	for tick in range(20): await get_tree().physics_frame
	await walk(9400)
	await walk(10000)
	await walk(10500)
	await use()
	check(game.checkpoint=="REL-WORK","Workshop checkpoint not selected")
	await walk(11000)
	await use()
	check(not game.campaign_state.flags.get("WORKS_POWER",false),"Disconnected circuit incorrectly powered Works")
	await walk(10600)
	await use()
	await walk(10800)
	await use()
	await walk(11000)
	await use()
	check(game.campaign_state.flags.get("WORKS_POWER",false),"Receiver did not energize footbridge")
	await walk(11800)
	await walk(10500)
	await walk(8520)
	check(game.player.get_instance_id()==identity,"Terrain travel replaced the player")
	var path := "user://rootspan_route_test.json"
	game.persistence_enabled = true
	check(game.save_progress(path)==OK,"Could not save Works power")
	game.persistence_enabled = false
	game.campaign_state.flags.erase("WORKS_POWER")
	check(game.load_progress(path),"Could not reload Works state")
	check(game.campaign_state.flags.get("WORKS_POWER",false),"Works flag lost on reload")
	for suffix in ["", ".tmp", ".backup"]: DirAccess.remove_absolute(path+suffix)
	print("CONTINUOUS_ROOTSPAN failures=",failures)
	get_tree().quit(1 if failures else 0)
