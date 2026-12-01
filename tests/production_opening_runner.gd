extends Node
## Production-scene input run; no teleports, flag writes or collision overrides.
var world: Node2D
var failures := 0
var phase := "intro"
var milestones: Array[String] = []
const Helper = preload("res://tests/input_runner_helper.gd")
const SAVE_PATH := "user://test_production_opening_only.json"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(240,true).timeout.connect(func() -> void:
		push_error("Production opening timeout phase="+phase)
		get_tree().quit(1))
	call_deferred("run_checks")

func check(ok: bool, message: String) -> bool:
	if not ok:
		failures += 1
		push_error(message+" phase="+phase+" at="+str(world.player.position))
	return ok

func press(action: String) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame
	event = InputEventAction.new()
	event.action = action
	event.pressed = false
	Input.parse_input_event(event)
	await get_tree().process_frame

func dialogue() -> void:
	for step in range(40):
		if not world.story_sequence.busy: break
		await press("ui_accept")
	check(not world.story_sequence.busy,"Dialogue must finish through accept input")

func walk_to(x: float) -> bool:
	var previous_x: float = world.player.position.x
	var stalled := 0
	var jump_frames := 0
	for tick in range(1000):
		if world.story_sequence.busy: await dialogue()
		if absf(world.player.position.x-x)<6: break
		var action := "right" if world.player.position.x<x else "left"
		Input.action_release("left" if action=="right" else "right")
		Input.action_press(action)
		await get_tree().physics_frame
		if absf(world.player.position.x-previous_x)<0.2: stalled += 1
		else: stalled = 0
		previous_x = world.player.position.x
		if stalled > 8 and world.player.is_on_floor() and jump_frames == 0:
			Input.action_press("jump")
			jump_frames = 16
			stalled = 0
		if jump_frames > 0:
			jump_frames -= 1
			if jump_frames == 0: Input.action_release("jump")
	Input.action_release("left")
	Input.action_release("right")
	Input.action_release("jump")
	return check(absf(world.player.position.x-x)<10,"Walking route must reach target "+str(x))

func run_checks() -> void:
	world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.save_path = SAVE_PATH
	get_tree().root.add_child(world)
	await get_tree().process_frame
	await dialogue()
	if not check(world.flags.get("INTRO_DONE",false),"Opening conversation must award its own completion"): return finish()
	milestones.append("INTRO_DONE")
	phase="guild"
	if not await walk_to(440): return finish()
	await press("interact")
	await dialogue()
	if not check(world.flags.get("BRIEFED",false),"Guild briefing must be earned"): return finish()
	milestones.append("BRIEFED")
	phase="artificer"
	if not await walk_to(780): return finish()
	await press("interact")
	await dialogue()
	if not check(world.flags.get("TUTORIAL_DONE",false),"Artificer tutorial must be earned"): return finish()
	milestones.append("TUTORIAL_DONE")
	phase="brook mechanism"
	if not await walk_to(1560): return finish()
	await press("interact")
	if not check(world.flags.get("BRIDGE_OPEN",false),"Physical brook valve must open bridge"): return finish()
	milestones.append("BRIDGE_OPEN")
	phase="wilds"
	if not await walk_to(2450): return finish()
	phase="first encounter"
	Input.action_press("aim_right")
	Input.action_press("fire")
	for tick in range(300):
		await get_tree().physics_frame
		if world.pending_echoes.size()>0: break
	Input.action_release("fire")
	Input.action_release("aim_right")
	if not check(world.pending_echoes.size()>0,"Actual ranged fight must liberate an Echo"): return finish()
	var echo_at: Vector2 = world.pending_echoes.values()[0]
	if not await walk_to(echo_at.x): return finish()
	await press("interact")
	if not check(world.pending_echoes.is_empty(),"Nearby Echo must be physically collected"): return finish()
	milestones.append("FIRST_ECHO_RELEASED")
	phase="Hunter route"
	if not await walk_to(3380): return finish()
	phase="Warp approach"
	if not await walk_to(4240): return finish()
	await dialogue()
	if not check(world.flags.get("WARP_SCENE_SEEN",false),"Warp story must trigger along physical route"): return finish()
	if not check(world.flags.get("WARP",false),"Warp must commit actual transformed-world state"): return finish()
	milestones.append("WARP")
	phase="Survey Camp"
	if not await walk_to(4820): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 260.0), "Must descend from PATH-035 viaduct to investigate Survey Camp"): return finish()
	await press("interact")
	await dialogue()
	if not check(world.flags.get("CAMP_RECORD_SEEN",false),"Camp investigation must be reachable"): return finish()
	milestones.append("CAMP_RECORD_SEEN")

	# Rest at CAM-SHELTER bench so checkpoint recovery is tested later
	await press("interact")
	if not check(world.checkpoint == "CAM-SHELTER","Resting at CAM-SHELTER must set checkpoint"): return finish()

	# Verify post-Warp surface fracture prevents returning west to Guild Town (x < 3200)
	phase="Warp cut check"
	Input.action_press("left")
	for _t in range(420):
		await get_tree().physics_frame
		if world.player.position.x <= 3210.0:
			break
	Input.action_release("left")
	if not check(world.player.position.x >= 3190.0,"Warp fracture wall must block return to Guild Town"): return finish()
	milestones.append("TOWN_CUT_VERIFIED")

	# Plot Bell Sightline & Split Rock / Lost Pack (M04), then commit Survey Alignment Board
	phase="Survey reconstruction"
	if not await walk_to(5040): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 260.0), "Must descend from the Hunter return viaduct to the Survey Camp records"): return finish()
	await press("interact")
	if not check(world.flags.get("SIGHT_BELL",false),"Bell sightline must plot cleanly"): return finish()
	if not await walk_to(5380): return finish()
	await press("interact")
	if not check(world.flags.get("SIGHT_ROCK",false),"Split Rock sightline must plot cleanly"): return finish()
	if not await walk_to(5440): return finish()
	await press("interact")
	if not check(world.flags.get("M04_PACK_FOUND",false) and world.flags.get("GOT_MAP03",false),"M04 Lost Pack must yield DAWN04 & MAP03"): return finish()
	if not await walk_to(5540): return finish()
	await press("interact")
	if not check(world.flags.get("MAP_ALIGNED",false),"Survey alignment board must unlock MAP_ALIGNED after sightlines"): return finish()
	milestones.append("MAP_ALIGNED")

	# Walk legitimately past the unlocked maintenance ridge gate into Echo Sluice (SLU-ENTRY)
	phase="Echo Sluice arrival"
	if not await walk_to(5760): return finish()
	if not check(world.discovered.has("SLU-ENTRY") and world.current_region == "Echo Sluice","Physical route must arrive cleanly at Echo Sluice"): return finish()
	milestones.append("SLUICE_ARRIVED")

	# Verify checkpoint recovery returns player to CAM-SHELTER at full HP
	phase="Checkpoint recovery"
	world.player.damage(999.0)
	for _f in range(10):
		await get_tree().physics_frame
	if not check(world.player.position.distance_to(world._landmark_pos("CAM-SHELTER")) < 12.0 and world.player.hp == world.player.max_hp,"Defeat must recover Aster cleanly at active checkpoint"): return finish()
	milestones.append("CHECKPOINT_RECOVERED")
	finish()

func finish() -> void:
	Input.action_release("fire")
	Input.action_release("left")
	Input.action_release("right")
	print("PRODUCTION_OPENING failures=",failures," phase=",phase," milestones=",milestones)
	get_tree().quit(1 if failures else 0)
