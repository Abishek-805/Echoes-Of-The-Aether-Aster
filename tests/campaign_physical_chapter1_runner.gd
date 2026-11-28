extends Node
var game: Node2D
var failures := 0
var phase := "setup"
func _ready() -> void:
	get_tree().create_timer(180, true).timeout.connect(func() -> void:
		push_error("Chapter route timed out: "+phase)
		get_tree().quit(1))
	call_deferred("run_checks")
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label+" phase="+phase+" room="+game.current+" at="+str(game.player.position))
func walk(x: float) -> void:
	for i in range(300):
		if absf(game.player.position.x-x)<7: break
		var action := "right" if game.player.position.x<x else "left"
		Input.action_release("left" if action=="right" else "right")
		Input.action_press(action)
		await get_tree().physics_frame
	PlatformInput.release_actions()
	check(absf(game.player.position.x-x)<12,"Must physically reach interaction")
func use() -> void:
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	await get_tree().physics_frame
func travel(destination: String) -> void:
	phase = "travel to "+destination
	var side := "right"
	for edge: Dictionary in game.connections(game.current):
		if edge.to == destination: side = edge.side
	await walk(585 if side=="right" else 35)
	# A nearby evidence marker may consume the first interaction. Read it, then
	# use the doorway; never bypass its progression check by calling travel_to.
	for attempt in range(4):
		await use()
		if game.modal.visible:
			for child: Node in game.modal_box.get_children():
				if child is Button and not child.disabled and child.text.begins_with(destination+" ·"):
					child.pressed.emit()
					break
		if game.current == destination: break
	await get_tree().physics_frame
	check(game.current==destination,"Physical doorway choice must reach destination")
func run_checks() -> void:
	game = load("res://world/campaign.tscn").instantiate()
	game.persistence_enabled = false
	game.stories_enabled = false
	get_tree().root.add_child(game)
	game.load_room("OUT02")
	PlatformInput.pointer_aim = false
	for i in range(30): await get_tree().physics_frame
	phase = "first Forager"
	Input.action_press("fire")
	for i in range(240):
		await get_tree().physics_frame
		if game.state.pending.size()>0: break
	Input.action_release("fire")
	check(game.state.pending.size()==1,"Forager defeat must leave Echo")
	for pickup: Dictionary in game.pickups:
		if pickup.get("kind","")=="echo":
			await walk(pickup.at.x)
			await use()
			break
	check(game.state.flags.get("FIRST_RELEASE",false),"Physical Echo release must unlock route")
	for next: String in ["OUT03","HUN01","HUN02","HUN03","CAM01","CAM02","CAM03"]:
		await travel(next)
		if failures>0: break
	if failures==0:
		phase="survey alignment"
		for entry: Array in [[155,1],[320,2],[490,2]]:
			await walk(entry[0])
			for i in range(entry[1]): await use()
		check(game.state.flags.get("MAP_ALIGNED",false),"Physical map pins must unlock Sluice")
	if failures==0:
		await travel("SLU01")
		await travel("SLU02")
		phase="Sluice conductors"
		for x: float in [160.0,500.0,320.0]:
			await walk(x)
			await use()
		check(game.state.flags.get("SLUICE_OPEN",false),"Physical conductors must unlock Warden")
	if failures==0: await travel("SLU03")
	print("CAMPAIGN_PHYSICAL_CHAPTER1 failures=",failures," room=",game.current," phase=",phase)
	get_tree().quit(1 if failures else 0)
