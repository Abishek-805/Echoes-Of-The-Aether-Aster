extends Node
var game: Node2D
var failures := 0
func _ready() -> void:
	get_tree().create_timer(90).timeout.connect(func() -> void: get_tree().quit(1))
	call_deferred("run_checks")
func walk(x: float) -> void:
	var action := "right" if x>game.player.position.x else "left"
	Input.action_press(action)
	for frame in range(1000):
		await get_tree().physics_frame
		if absf(game.player.position.x-x)<4: break
	Input.action_release(action)
	if absf(game.player.position.x-x)>8:
		failures += 1
		push_error("Failed walk "+str(x)+" at "+str(game.player.position))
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
	game.player.position = Vector2(5100,282)
	for frame in range(20): await get_tree().physics_frame
	var identity: int = game.player.get_instance_id()
	for entry: Array in [[5150,1],[5350,2],[5550,2]]:
		await walk(entry[0])
		for count in range(entry[1]): await use()
	if not game.campaign_state.flags.get("MAP_ALIGNED",false): failures += 1
	await walk(6340)
	await use()
	if game.campaign_state.flags.get("SLUICE_OPEN",false): failures += 1
	for x in [6100,6340,6580]:
		await walk(x)
		await use()
	if not game.campaign_state.flags.get("SLUICE_OPEN",false): failures += 1
	await walk(7320)
	await walk(5100)
	if game.player.get_instance_id()!=identity: failures += 1
	game.persistence_enabled = true
	var path := "user://continuous_sluice_test.json"
	if game.save_progress(path)!=OK: failures += 1
	game.persistence_enabled = false
	game.campaign_state.flags.erase("MAP_ALIGNED")
	game.campaign_state.flags.erase("SLUICE_OPEN")
	if not game.load_progress(path): failures += 1
	if not game.campaign_state.flags.get("MAP_ALIGNED",false) or not game.campaign_state.flags.get("SLUICE_OPEN",false): failures += 1
	for suffix in ["", ".tmp", ".backup"]: DirAccess.remove_absolute(path+suffix)
	print("CONTINUOUS_SLUICE failures=",failures)
	get_tree().quit(1 if failures else 0)

