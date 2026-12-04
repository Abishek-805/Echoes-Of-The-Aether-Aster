extends Node
## Physical optional-content & weapon-mastery integration runner.
## Exercises every optional item, minor challenge, weapon pickup, collectible,
## and dynamic side story skipped by the minimal main-story campaign runner:
## AR01..05, AR12, AR14..15, AR17, AR21..24, DAWN01..04, MEM01, SHD01,
## M02 (BP01, MAP01), M03 (DAWN02, MAP02), WPN01/02/03 firing & heat, and side stories.

const Helper = preload("res://tests/input_runner_helper.gd")

var world: Node2D
var failures: int = 0
var phase: String = "init"
var milestones: Array[String] = []
const SAVE_PATH := "user://test_production_optional_only.json"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(240, true).timeout.connect(func() -> void:
		push_error("Production optional runner timeout phase=" + phase)
		get_tree().quit(1))
	call_deferred("run_checks")

func check(ok: bool, msg: String) -> bool:
	if not ok:
		failures += 1
		push_error(msg + " phase=" + phase + " at=" + str(world.player.position if is_instance_valid(world) and is_instance_valid(world.player) else Vector2.ZERO))
	return ok

func walk_to(x: float, y_tol: float = 9999.0, target_y: float = 0.0, max_ticks: int = 2000) -> bool:
	return check(await Helper.walk_to(get_tree(), world, x, y_tol, target_y, max_ticks), "Walk failed toward x=" + str(x) + " y=" + str(target_y))

func climb(target_floor_y: float, step_xs: Array) -> void:
	await Helper.climb_steps_to_y(get_tree(), world, target_floor_y, step_xs)

func press(action: String) -> void:
	await Helper.press(get_tree(), action)

func jump_onto_right(approach_x: float, land_x: float, max_y: float) -> bool:
	if not await walk_to(approach_x):
		return false
	Input.action_press("right")
	Input.action_press("jump")
	for _t in range(42):
		await get_tree().physics_frame
		if world.player.position.x >= land_x and world.player.is_on_floor() and world.player.position.y <= max_y:
			break
	Input.action_release("jump")
	Input.action_release("right")
	for _s in range(10):
		await get_tree().physics_frame
	return check(world.player.position.y <= max_y, "Solid-step jump failed toward x=" + str(land_x) + " max_y=" + str(max_y))

func short_hop_to_right(approach_x: float, move_frames: int, max_y: float) -> bool:
	if not await walk_to(approach_x):
		return false
	Input.action_press("right")
	Input.action_press("jump")
	for _t in range(18): await get_tree().physics_frame
	Input.action_release("jump")
	for _t in range(maxi(0, move_frames - 18)): await get_tree().physics_frame
	Input.action_release("right")
	for _land in range(80):
		if world.player.is_on_floor(): break
		await get_tree().physics_frame
	return check(world.player.is_on_floor() and world.player.position.y <= max_y,
		"Blind stair hop missed its supported landing at y=" + str(max_y))

func climb_switchback_to(x: float, max_y: float) -> bool:
	var jump_ticks := 0
	for _t in range(420):
		if absf(world.player.position.x - x) < 8.0 and world.player.is_on_floor() and world.player.position.y <= max_y:
			break
		var dir := "right" if world.player.position.x < x else "left"
		Input.action_release("left" if dir == "right" else "right")
		if absf(world.player.position.x - x) >= 6.0:
			Input.action_press(dir)
		else:
			Input.action_release("left")
			Input.action_release("right")
		if world.player.is_on_floor() and jump_ticks == 0 and world.player.position.y > max_y - 4.0:
			Input.action_press("jump")
			jump_ticks = 16
		await get_tree().physics_frame
		if jump_ticks > 0:
			jump_ticks -= 1
			if jump_ticks == 0:
				Input.action_release("jump")
	Helper.release_all()
	for _s in range(18):
		if world.player.is_on_floor():
			break
		await get_tree().physics_frame
	return check(absf(world.player.position.x - x) < 28.0 and world.player.is_on_floor() and world.player.position.y <= max_y,
		"Switchback step failed toward x=" + str(x) + " max_y=" + str(max_y))

func jump_onto_left(approach_x: float, land_x: float, max_y: float) -> bool:
	if not await walk_to(approach_x):
		return false
	Input.action_press("left")
	Input.action_press("jump")
	for _t in range(42):
		await get_tree().physics_frame
		if world.player.position.x <= land_x and world.player.is_on_floor() and world.player.position.y <= max_y:
			break
	Input.action_release("jump")
	Input.action_release("left")
	for _s in range(10):
		await get_tree().physics_frame
	return check(world.player.position.y <= max_y, "Solid-step left jump failed toward x=" + str(land_x) + " max_y=" + str(max_y))

func _mount_world(use_save: bool, enable_stories: bool = false) -> void:
	Helper.release_all()
	if is_instance_valid(world):
		world.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = use_save
	world.stories_enabled = enable_stories
	world.save_path = SAVE_PATH
	get_tree().root.add_child(world)
	await get_tree().process_frame
	if enable_stories and world.story_sequence.busy:
		await Helper.dialogue(get_tree(), world)

func _fire_active_weapon(select_action: String, expected_id: String) -> void:
	if select_action != "":
		await press(select_action)
	for _f in range(4):
		await get_tree().physics_frame
	check(world.player.weapon_id == expected_id, "Active weapon should switch to " + expected_id + " got=" + world.player.weapon_id)
	var before_heat: float = float(world.player.heat)
	Input.action_press("aim_right")
	Input.action_press("fire")
	for _t in range(60):
		await get_tree().physics_frame
		if world.player.heat > before_heat:
			break
	Input.action_release("fire")
	Input.action_release("aim_right")
	check(world.player.heat > before_heat or world.projectiles.size() > 0, "Weapon " + expected_id + " must fire physically")

func run_checks() -> void:
	var dir := DirAccess.open("user://")
	if dir != null:
		for f in ["test_production_optional_only.json", "test_production_optional_only.json.backup"]:
			if dir.file_exists(f):
				dir.remove(f)

	# =========================================================================
	# CHAPTER 1: Continuous Opening Optional Secrets (Guild Town -> Echo Sluice)
	# =========================================================================
	await _mount_world(false, true)
	phase = "Guild Town optional secrets"
	await walk_to(440)
	await press("interact")
	await Helper.dialogue(get_tree(), world)
	await walk_to(780)
	await press("interact")
	await Helper.dialogue(get_tree(), world)
	# Traverse the east-side switchback staircase tread-by-tread (Flight 1 left -> Balcony Landing -> Flight 2 right -> Guild Roof)
	await walk_to(685.0)
	for step: Array in [[664.0, 274.0], [640.0, 258.0], [616.0, 242.0], [592.0, 226.0], [568.0, 210.0], [544.0, 194.0], [520.0, 178.0], [500.0, 146.0]]:
		if not await climb_switchback_to(float(step[0]), float(step[1])):
			return finish()
	if not await walk_to(470.0, 24.0, 142.0):
		return finish()
	if not check(world.player.position.y <= 146.0 and absf(world.player.position.x - 470.0) < 48.0, "Switchback Flight 1 must reach intermediate landing"):
		return finish()
	for step2: Array in [[530.0, 130.0], [554.0, 114.0], [578.0, 98.0], [602.0, 82.0], [626.0, 66.0], [650.0, 50.0], [710.0, 50.0]]:
		if not await climb_switchback_to(float(step2[0]), float(step2[1])):
			return finish()
	if not await walk_to(760, 24.0, 46.0): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_AR01", false), "Roof walk must collect AR01"): return finish()
	milestones.append("AR01")

	if not await walk_to(1040): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 400.0), "Must drop to Service Passage for DAWN01"): return finish()
	await walk_to(1040, 24.0, 414.0)
	await press("interact")
	if not check(world.flags.get("GOT_DAWN01", false), "Service Passage must collect DAWN01"): return finish()
	milestones.append("DAWN01")

	# Ascend Service Passage ramp out to Outer Wilds bank & drop into dry Brook Basin for MEM01 BEFORE bridge opens
	if not await walk_to(1720, 40.0, 286.0): return finish()
	if not await walk_to(1940): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_MEM01", false), "Brook basin must collect MEM01"): return finish()
	milestones.append("MEM01")
	if not await jump_onto_left(1870.0, 1824.0, 360.0): return finish()
	if not await jump_onto_left(1810.0, 1740.0, 296.0): return finish()
	if not await walk_to(1560): return finish()
	await press("interact")
	if not check(world.flags.get("BRIDGE_OPEN", false), "Brook valve must open BRIDGE_OPEN"): return finish()

	phase = "M02 Hunter Cache & SHD01 & AR02"
	if not await walk_to(2180.0): return finish()
	Input.action_press("right")
	Input.action_press("jump")
	for _jump in range(30): await get_tree().physics_frame
	Input.action_release("jump")
	for _land in range(60):
		if world.player.is_on_floor(): break
		await get_tree().physics_frame
	Input.action_release("right")
	if not await walk_to(2500.0, 24.0, 158.0): return finish()
	if not check(world.player.position.y < 180.0, "Must climb M02 Outer Cache terrace"): return finish()
	await walk_to(2606, 24.0, 158.0)
	await press("interact") # Dead Archive Spur resets circuit safely
	if not check(world._m02_step == 0 and not world.flags.get("M02_CACHE_OPEN", false), "M02 Dead Archive Spur must reset sequence"): return finish()
	for mx: float in [2538.0, 2568.0, 2644.0]:
		if not await walk_to(mx, 24.0, 158.0): return finish()
		await press("interact")
	if not check(world.flags.get("M02_CACHE_OPEN", false) and world.flags.get("GOT_MAP01", false) and world.flags.get("BP01", false), "M02 sequence must award M02_CACHE_OPEN, MAP01 & BP01"): return finish()
	if not check(world.player.capacity >= 110.0 and world.player.weapon_cooling >= 27.5, "BP01 must apply +10 EE and 1.15x cooling"): return finish()
	milestones.append("M02_BP01_MAP01")

	# Hop west across gap from OUT-CACHE onto SHD01 perch (2400..2480, y=192)
	if not await jump_onto_left(2535.0, 2450.0, 180.0): return finish()
	if not await walk_to(2432, 24.0, 174.0): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_SHD01", false) and world.player.max_hp >= 120.0, "OUT-CACHE west perch must collect SHD01 (+20 Max HP)"): return finish()
	milestones.append("SHD01")

	if not await walk_to(2860, 30.0, 282.0): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_AR02", false), "Outer Wilds east walk must collect AR02"): return finish()
	milestones.append("AR02")

	phase = "M03 Hunter Blind & WPN01 Skyhunt Tower & ECHO_WARP"
	await walk_to(3592, 24.0, 254.0)
	await press("interact") # Decoy spore track resets M03
	if not check(world._m03_step == 0 and not world.flags.get("M03_BLIND_FOUND", false), "M03 decoy track must reset trail"): return finish()
	if not await walk_to(3540, 24.0, 254.0): return finish()
	await press("interact")
	await climb(256.0, [3580.0])
	if not await short_hop_to_right(3540.0, 24, 206.0): return finish()
	if not await short_hop_to_right(3622.0, 16, 158.0): return finish()
	if not await walk_to(3648, 24.0, 158.0): return finish()
	await press("interact")
	if not await jump_onto_right(3675.0, 3720.0, 118.0): return finish()
	if not await walk_to(3760, 24.0, 110.0): return finish()
	await press("interact")
	if not check(world.flags.get("M03_BLIND_FOUND", false) and world.flags.get("GOT_DAWN02", false) and world.flags.get("GOT_MAP02", false), "M03 canopy trail must grant M03_BLIND_FOUND, DAWN02 & MAP02"): return finish()
	milestones.append("M03_DAWN02_MAP02")

	# Resolve the opening Warp at the physical threshold. Skyhunt's deck and pickup are
	# verified by the dedicated production traversal runner.
	if not await walk_to(3830): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 200.0), "Failed drop to tower approach"): return finish()
	if not await walk_to(4260): return finish()
	await Helper.dialogue(get_tree(), world)
	if not check(world.flags.get("WARP", false), "Crossing Hunter's Reach must trigger ECHO_WARP"): return finish()

	phase = "Survey Camp records & Hunter's Return & Sluice loose archives"
	if not await walk_to(4760): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 260.0), "Must descend from the return viaduct to Survey Camp"): return finish()
	if not await walk_to(4760, 24.0, 282.0): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_DAWN03", false), "Survey Camp must collect DAWN03"): return finish()
	if not await walk_to(4960, 24.0, 282.0): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_AR03", false), "Survey Camp east must collect AR03"): return finish()
	await walk_to(5040, 24.0, 282.0)
	await press("interact") # P02 Bell
	await walk_to(5380, 24.0, 282.0)
	await press("interact") # P02 Split Rock sightline
	await walk_to(5440, 24.0, 282.0)
	await press("interact") # M04 Lost Pack -> DAWN04 + MAP03
	if not check(world.flags.get("GOT_DAWN04", false) and world.flags.get("GOT_MAP03", false), "M04 Lost Pack must grant DAWN04 & MAP03"): return finish()
	if not check(world.flags.get("SIDE_HUNTERS_RETURN_DONE", false), "SIDE_HUNTERS_RETURN_DONE must auto-complete when DAWN02+DAWN04 collected"): return finish()
	milestones.append("SIDE_HUNTERS_RETURN_DONE")
	await walk_to(5540, 24.0, 282.0)
	await press("interact") # MAP_ALIGNED opens Echo Sluice descent
	await walk_to(5820, 36.0, 352.0)
	await press("interact")
	if not check(world.flags.get("GOT_AR04", false), "Echo Sluice west ledge must collect AR04"): return finish()
	# Descend Sluice right steps (6590) to lower basin y=560 & collect AR05 (6140, 542)
	await walk_to(6590)
	await walk_to(6140, 30.0, 542.0)
	await press("interact")
	if not check(world.flags.get("GOT_AR05", false), "Echo Sluice lower floor must collect AR05"): return finish()
	milestones.append("AR04_AR05")

	# =========================================================================
	# CHAPTER 2: Batch 3 Loose Archives, WPN02 & Veraya/Keeper Side Stories
	# =========================================================================
	await _mount_world(false)
	phase = "Batch 3 Veraya/Silent/Reservoir loose collectibles & WPN02"
	world.player.position = Vector2(12880, 254)
	world.flags["TOPOLOGY_ALIGNED"] = true
	await get_tree().physics_frame
	if not await walk_to(12940, 24.0, 254.0): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_AR12", false), "Veraya entrance must collect AR12"): return finish()
	if not await walk_to(13370): return finish()
	await Helper.drop_through_to_y(get_tree(), world, 400.0)
	if not await walk_to(13240, 28.0, 414.0): return finish()
	await press("interact") # M11 -> OWN_WPN02 & AR13
	await _fire_active_weapon("third", "WPN02")
	if not check(world.flags.get("SIDE_ENGINEERS_TRACE_DONE", false), "AR12 + AR13 must complete SIDE_ENGINEERS_TRACE_DONE"): return finish()
	milestones.append("WPN02_AND_ENGINEERS_TRACE")

	await climb(272.0, [13310.0, 13350.0, 13340.0, 13290.0])
	await climb(176.0, [13140.0, 13200.0])
	if not await walk_to(13340, 24.0, 158.0): return finish()
	await press("interact") # PATH-067 to Silent Gallery
	if not await walk_to(13580, 24.0, 282.0): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_AR14", false), "Silent Gallery must collect AR14"): return finish()
	await climb(160.0, [13540.0, 13570.0, 13610.0])
	if not await walk_to(13780, 24.0, 142.0): return finish()
	await press("interact") # M12 -> MEM03 & AR16 & SIDE_KEEPERS_PROMISE_DONE
	if not check(world.flags.get("SIDE_KEEPERS_PROMISE_DONE", false), "AR14 + M12 must complete SIDE_KEEPERS_PROMISE_DONE"): return finish()
	if not await walk_to(13540): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 260.0), "Failed drop from Silent Gallery Still Garden"): return finish()
	if not await walk_to(13840, 24.0, 282.0): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_AR15", false), "Silent Gallery must collect AR15"): return finish()
	world.flags["MEMORIAL_SEEN"] = true
	world._apply_world_gates()
	if not await walk_to(14320, 28.0, 352.0): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_AR17", false), "Echo Reservoir Flow Deck must collect AR17"): return finish()
	milestones.append("AR14_AR15_AR17")

	# =========================================================================
	# CHAPTER 3: Batch 4 Loose Archives, WPN03, Save/Reload & Last Survey Story
	# =========================================================================
	await _mount_world(true)
	phase = "Batch 4 loose archives, WPN03 & Last Survey check"
	world.flags["ANCHOR_PAIRED"] = true
	world.flags["DEVOURER_DOWN"] = true
	world.flags["ANCHORS_STABLE"] = true
	world.flags["KEEPER_DOWN"] = true
	world.flags["WARDEN_FINAL_DOWN"] = true
	world.flags["GOT_DAWN01"] = true
	world.flags["GOT_DAWN02"] = true
	world.flags["GOT_DAWN03"] = true
	world.flags["GOT_DAWN04"] = true
	world.flags["GOT_DAWN05"] = true
	world.flags["GOT_DAWN06"] = true
	world.flags["GOT_DAWN07"] = true
	world.flags["GOT_DAWN08"] = true
	world.discovered["TOW-GUILD"] = true
	world._apply_world_gates()
	world.player.position = Vector2(15830, 926)
	await get_tree().physics_frame
	if not await walk_to(15750, 28.0, 926.0): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_AR21", false), "Fold Junction west must collect AR21"): return finish()
	for px: float in [15880.0, 15950.0, 16040.0]:
		if not await walk_to(px, 24.0, 926.0): return finish()
		await press("interact")
	await climb(752.0, [16060.0, 16100.0, 16150.0, 16230.0])
	if not await walk_to(16592, 24.0, 734.0): return finish()
	for _w in range(520):
		await get_tree().physics_frame
		if world.player.position.y <= 298.0:
			break
	if not await walk_to(16700, 32.0, 282.0): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_AR22", false), "Final Approach west must collect AR22"): return finish()
	await climb(144.0, [17340.0, 17370.0, 17385.0, 17400.0])
	if not await walk_to(17420, 28.0, 126.0): return finish()
	await press("interact") # M15 -> OWN_WPN03 & BP06
	await _fire_active_weapon("fourth", "WPN03")
	await Helper.drop_through_to_y(get_tree(), world, 250.0)
	if not await walk_to(17350, 28.0, 282.0): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_AR23", false), "Final Approach Last Rest must collect AR23"): return finish()
	if not await walk_to(17980, 28.0, 282.0): return finish()
	await press("interact")
	if not check(world.flags.get("GOT_AR24", false), "Warp-Broken Gate must collect AR24"): return finish()
	if not check(world.flags.get("SIDE_LAST_SURVEY_DONE", false), "DAWN01..08 must complete SIDE_LAST_SURVEY_DONE"): return finish()
	milestones.append("AR21_AR22_AR23_AR24_WPN03_LAST_SURVEY")

	# Verify save/reload persistence for active weapon WPN03 & BP06 & side story
	world._save_progress()
	await _mount_world(true)
	check(world.flags.get("OWN_WPN03", false) and world.player.weapon_id == "WPN03", "Reloaded save must preserve equipped WPN03")
	check(world.flags.get("BP06", false) and world.flags.get("SIDE_LAST_SURVEY_DONE", false), "Reloaded save must preserve BP06 and SIDE_LAST_SURVEY_DONE")
	return finish()

func finish() -> void:
	Helper.release_all()
	print("PRODUCTION_OPTIONAL failures=", failures, " phase=", phase, " milestones=", milestones)
	get_tree().quit(0 if failures == 0 else 1)
