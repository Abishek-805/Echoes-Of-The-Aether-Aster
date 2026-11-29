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
		await walk(90)
		await use()
		await travel("SLU02")
		phase="Sluice conductors"
		for x: float in [160.0,500.0,320.0]:
			await walk(x)
			await use()
		check(game.state.flags.get("SLUICE_OPEN",false),"Physical conductors must unlock Warden")
	if failures==0:
		await travel("SLU03")
		await walk(90)
		await fight_warden()
	if failures==0: await travel("ROT01")
	print("CAMPAIGN_PHYSICAL_CHAPTER1 failures=",failures," room=",game.current," phase=",phase)
	get_tree().quit(1 if failures else 0)

func fight_warden() -> void:
	phase = "live Warden fight"
	var tell_count := 0
	var recovery_hits := 0
	var boss: CharacterBody2D
	for actor: CharacterBody2D in game.actors:
		if str(actor.token) == "B01":
			boss = actor
			break
	check(is_instance_valid(boss), "Sluice Warden should spawn in the SLU03 arena")
	if not is_instance_valid(boss):
		return
	var prior_state: String = str(boss.state)
	var fire_held: bool = false
	var heal_held: bool = false
	var heal_release_frames: int = 0
	var jump_frames: int = 0
	for frame in range(3000):
		if not is_instance_valid(boss):
			break
		if str(boss.state) == "tell" and prior_state != "tell":
			tell_count += 1
		if str(boss.state) == "recover" and prior_state != "recover":
			recovery_hits += 1
		if str(boss.state) == "recover":
			if not fire_held:
				Input.action_press("fire")
				fire_held = true
		else:
			if fire_held:
				Input.action_release("fire")
				fire_held = false
		if not heal_held and game.player.hp <= 70.0 and game.player.heal_charges > 0 and game.player.heal_timer <= 0.0 and str(boss.state) in ["recover", "guard"]:
			Input.action_press("heal")
			heal_held = true
			heal_release_frames = 2
		elif heal_held:
			heal_release_frames -= 1
			if heal_release_frames <= 0:
				Input.action_release("heal")
				heal_held = false
		for hazard: Dictionary in game.hazards:
			if str(hazard.get("kind", "")) == "wave" and float(hazard.get("dir", 0.0)) < 0.0 and float(hazard.at.x) - game.player.position.x < 130.0 and float(hazard.at.x) > game.player.position.x:
				if game.player.is_on_floor() and jump_frames == 0:
					Input.action_press("jump")
					jump_frames = 2
				break
		if jump_frames > 0:
			jump_frames -= 1
			if jump_frames == 0:
				Input.action_release("jump")
		prior_state = str(boss.state)
		if not is_instance_valid(boss):
			break
		await get_tree().physics_frame
	if fire_held:
		Input.action_release("fire")
	if heal_held:
		Input.action_release("heal")
	if jump_frames > 0:
		Input.action_release("jump")
	check(not is_instance_valid(boss) and game.state.flags.get("WARDEN_DOWN", false), "Live recovery-window attacks should defeat the Sluice Warden and advance the route")
	check(tell_count >= 3 and recovery_hits >= 3, "The Warden playtest should exercise repeated tells and punish windows")
	check(game.player.hp > 0.0, "Reading and jumping the shockwave tells should keep the player alive through the fight")

	print("CHAPTER1_WARDEN hp=",game.player.hp," energy=",game.player.energy," charges=",game.player.heal_charges," tells=",tell_count)
