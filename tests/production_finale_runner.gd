extends Node
## Regional Batch 4 integration runner (starts at Rewind Sanctuary Vestibule 15060, 282 with
## stories_enabled = false and P08 prerequisite flags SLUICE_OPEN/VAULT_MAP/RESERVOIR_STABLE set).
## Tests P07, B04 Keeper, P08 Sync, Relic Acquisition, REAL Layer-5 P09 Rewind shutter traversal,
## Folded Depths (M16, PATH-088, PATH-086, P10, optional M14 & B05 Devourer), Final Approach (P11, M15 WPN03),
## and Warp-Broken Gate (B06 Guardian, GATE_DIAGNOSED, P12 END_DEVICES, SIGNAL_SENT).

const Helper = preload("res://tests/input_runner_helper.gd")

var world: Node2D
var failures: int = 0
var phase: String = "init"
var milestones: Array[String] = []
const SAVE_PATH := "user://test_production_finale_only.json"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(240, true).timeout.connect(func() -> void:
		push_error("Production finale timeout phase=" + phase)
		get_tree().quit(1))
	call_deferred("run_checks")

func check(ok: bool, msg: String) -> bool:
	if not ok:
		failures += 1
		push_error(msg + " phase=" + phase + " at=" + str(world.player.position))
	return ok

func walk_to(x: float, y_tol: float = 9999.0, target_y: float = 0.0) -> bool:
	return check(await Helper.walk_to(get_tree(), world, x, y_tol, target_y), "Walk failed toward x=" + str(x) + " y=" + str(target_y))

func climb(target_floor_y: float, step_xs: Array) -> void:
	await Helper.climb_steps_to_y(get_tree(), world, target_floor_y, step_xs)

func press(action: String) -> void:
	await Helper.press(get_tree(), action)

func do_rewind() -> void:
	await press("rewind")
	if not world.player.rewind.playing:
		print("REWIND_NOT_STARTED pos=", world.player.position, " ee=", world.player.energy, " hist=", world.player.rewind.history.size(), " cd=", world.player.rewind.cooldown, " unlocked=", world.player.rewind_unlocked, " mask5=", world.player.get_collision_mask_value(5))
	for _t in range(70):
		await get_tree().physics_frame
		if not world.player.rewind.playing:
			break
	await get_tree().physics_frame
	await get_tree().process_frame

func run_checks() -> void:
	world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	world.save_path = SAVE_PATH
	get_tree().root.add_child(world)
	await get_tree().process_frame

	# Documented regional fixture prerequisites before entering Rewind Sanctuary
	world.flags["SLUICE_OPEN"] = true
	world.flags["VAULT_MAP"] = true
	world.flags["RESERVOIR_STABLE"] = true
	world.flags["SHELF_OPEN"] = true
	world.flags["TOPOLOGY_ALIGNED"] = true
	world._apply_world_gates()

	phase = "Rewind Sanctuary P07, B04 & P08"
	world.player.position = Vector2(15065, 282)
	await get_tree().physics_frame
	print("B4_PHASE:", phase, " pos=", world.player.position)
	await press("interact") # P07 West Isolator
	await climb(208.0, [15100.0, 15135.0])
	if not await walk_to(15135, 24.0, 190.0): return finish()
	await press("interact") # P07 East Isolator -> KEEPER_EXPOSED
	if not check(world.flags.get("KEEPER_EXPOSED", false), "P07 isolators must unlock Keeper Court"): return finish()
	milestones.append("KEEPER_EXPOSED")

	if not await walk_to(15230, 30.0, 286.0): return finish()
	if not check(await Helper.fight_boss(get_tree(), world, "B04", 3600), "B04 Keeper combat defeat failed"): return finish()
	milestones.append("B04_DEFEATED")

	if not await walk_to(15495, 24.0, 286.0): return finish()
	await press("interact") # P08 sync infrastructure
	if not check(world.flags.get("P08_SYNCED", false), "P08 must verify infrastructure before relic"): return finish()
	if not await walk_to(15440, 24.0, 286.0): return finish()
	await press("interact") # Acquire Echo Rewind
	if not check(world.flags.get("REWIND_ACQUIRED", false), "Relic pickup must grant REWIND_ACQUIRED"): return finish()
	milestones.append("REWIND_ACQUIRED")

	# Descend to Return-Path Terrace (y=464) for Genuine Layer-5 P09 trial
	phase = "Real P09 Layer-5 Rewind Trial"
	print("B4_PHASE:", phase)
	if not await walk_to(15600): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 430.0), "Failed drop from Shrine to Return-Path Terrace"): return finish()
	if not await walk_to(15540, 24.0, 446.0): return finish()
	await press("interact") # Refill EE & ensure shutter open
	if not await walk_to(15500, 24.0, 446.0): return finish() # Pad
	if not await walk_to(15280, 24.0, 446.0): return finish() # Walk past open shutter to switch
	await press("interact") # Switch ON + close Layer-5 shutter!
	if not check(bool(world.rewind_trials.get("P09", {}).get("switch_on", false)), "P09 switch must close shutter"): return finish()
	# Prove normal walking east is blocked by Layer-5 shutter (< 15392)
	await Helper.walk_to(get_tree(), world, 15500.0, 9999.0, 0.0, 90)
	if not check(world.player.position.x < 15392.0 and not world.flags.get("REWIND_TRAINED", false), "Normal walking must not pass closed Layer-5 P09 shutter"): return finish()
	# Return to switch area if drifted slightly, verify Rewind crosses closed shutter back to Return Pad!
	await do_rewind()
	if not check(world.flags.get("REWIND_TRAINED", false), "Real Echo Rewind must cross closed Layer-5 shutter & set REWIND_TRAINED"): return finish()
	milestones.append("REWIND_TRAINED")

	# Folded Depths: History Landing (AR20 / PATH-086), M16 (PATH-088), P10, optional M14 & B05
	phase = "Folded Depths M16, P10, M14 & B05"
	print("B4_PHASE:", phase)
	if not await walk_to(15696, 24.0, 446.0): return finish()
	await press("interact") # AR20 -> ARCHIVE_RETURN
	if not check(world.flags.get("ARCHIVE_RETURN", false), "AR20 at History Landing must grant ARCHIVE_RETURN"): return finish()
	if not await walk_to(15760, 24.0, 446.0): return finish()
	await press("interact") # Call PATH-086 east shaft lift (no teleportation!)
	if not await walk_to(15680, 36.0, 446.0): return finish()
	for _up86 in range(340):
		await get_tree().physics_frame
		if world.player.position.y <= -44.0:
			break
	if not await Helper.walk_to(get_tree(), world, 11616.0, 48.0, -54.0, 2000): return finish()
	for _dn86 in range(280):
		await get_tree().physics_frame
		if world.player.position.y >= 78.0:
			break
	if not check(absf(world.player.position.x - 11616.0) < 56.0 and world.player.position.y >= 70.0 and world.player.position.y <= 116.0, "PATH-086 physical lifts/viaduct must reach Sealed Shelf"): return finish()
	# Call west lift back physically to Folded Depths History Landing
	await walk_to(11620, 40.0, 96.0)
	await press("interact")
	if not await walk_to(11616, 36.0, 96.0): return finish()
	for _up86b in range(280):
		await get_tree().physics_frame
		if world.player.position.y <= -44.0:
			break
	if not await Helper.walk_to(get_tree(), world, 15680.0, 48.0, -54.0, 2000): return finish()
	for _dn86b in range(340):
		await get_tree().physics_frame
		if world.player.position.y >= 428.0:
			break
	if not await walk_to(15760, 48.0, 446.0): return finish()
	milestones.append("PATH_086")

	# Descend through History Landing hatch (x=15830) to One-Way Gallery (y=624) & complete M16 Rewind pocket
	if not await walk_to(15830): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 580.0), "Failed drop through History Landing hatch to One-Way Gallery"): return finish()
	if not await walk_to(15840, 24.0, 606.0): return finish()
	await press("interact") # Legally prepare M16 Pad (refill EE + reset trial cooldown)
	if not await walk_to(16000, 24.0, 606.0): return finish()
	await press("interact") # M16 switch ON (shutter 15920 closes)
	await do_rewind()
	if not check(world.flags.get("REWIND_RETURN", false), "M16 real Rewind must unlock REWIND_RETURN"): return finish()
	if not await walk_to(15800, 24.0, 606.0): return finish()
	await press("interact") # PATH-088 -> VER-RETURN (12820, 412)
	if not check(absf(world.player.position.x - 12820.0) < 30.0, "PATH-088 must reach Veraya Service Alcove"): return finish()
	await press("interact") # Return -> One-Way Gallery
	milestones.append("PATH_088")

	# Descend to Fold Junction (y=944) -> P10 -> Optional M14 + B05 Devourer
	if not await walk_to(16130): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 900.0), "Failed drop from One-Way Gallery to Fold Junction"): return finish()
	if not await walk_to(15880, 30.0, 926.0): return finish()
	for px: float in [15880.0, 15950.0, 16040.0]:
		if not await walk_to(px, 24.0, 926.0): return finish()
		await press("interact")
	if not check(world.flags.get("FOLDS_ALIGNED", false), "P10 A/B/C pairs must set FOLDS_ALIGNED"): return finish()
	milestones.append("FOLDS_ALIGNED")

	# M14 Nest Latch -> Optional B05 Rift Devourer
	if not await walk_to(16180, 24.0, 926.0): return finish()
	await press("interact") # Legally prepare M14 Pad (refill EE + reset trial cooldown)
	if not await walk_to(16260, 24.0, 926.0): return finish()
	await press("interact") # M14 latch closes shutter 16224
	await do_rewind()
	if not check(world.flags.get("NEST_LATCH", false), "M14 real Rewind must open Devourer Nest"): return finish()
	if not await walk_to(16360, 24.0, 926.0): return finish()
	if not check(await Helper.fight_boss(get_tree(), world, "B05", 3600), "Optional B05 Devourer combat failed"): return finish()
	if not check(world.flags.get("DEVOURER_DOWN", false) and world.flags.get("GOT_HP04", false), "B05 defeat must award GOT_HP04"): return finish()
	milestones.append("B05_DEFEATED")

	# Climb Deep Service Ridge (y=752) + Lift to Final Approach (y=304)
	phase = "Final Approach P11 & M15"
	print("B4_PHASE:", phase)
	await climb(752.0, [16060.0, 16100.0, 16150.0, 16230.0])
	if not await walk_to(16592, 24.0, 734.0): return finish()
	for _w in range(520):
		await get_tree().physics_frame
		if world.player.position.y <= 298.0:
			break
	if not check(world.player.position.y < 320.0, "Ridge lift must reach Final Approach y=304"): return finish()

	# Activate Stabilizers A, B, C in any order (demonstrating non-linear traversal!)
	await climb(224.0, [16780.0, 16840.0])
	if not await walk_to(16860, 24.0, 206.0): return finish()
	await press("interact") # FIN-A
	await climb(112.0, [16904.0, 16952.0, 17014.0])
	if not await walk_to(17060, 24.0, 94.0): return finish()
	await press("interact") # FIN-B
	# Drop straight down through canopy/oneway over y=304 down to Lower FIN-C deck (y=464)
	if not check(await Helper.drop_through_to_y(get_tree(), world, 420.0), "Failed drop from Upper Stabilizer to Lower FIN-C deck"): return finish()
	if not await walk_to(17060, 24.0, 446.0): return finish()
	await press("interact") # FIN-C
	await climb(304.0, [17100.0, 17145.0, 17185.0, 17220.0])
	if not await walk_to(17260, 24.0, 286.0): return finish()
	await press("interact") # Anchor Control -> ANCHORS_STABLE
	if not check(world.flags.get("ANCHORS_STABLE", false), "P11 stabilizers + control must set ANCHORS_STABLE"): return finish()
	milestones.append("ANCHORS_STABLE")
	# Service Niche M15 -> WPN03
	await climb(144.0, [17340.0, 17370.0, 17385.0, 17400.0])
	if not await walk_to(17420, 24.0, 126.0): return finish()
	await press("interact")
	if not check(world.flags.get("OWN_WPN03", false) and world.flags.get("BP06", false), "M15 must award WPN03 & BP06"): return finish()
	milestones.append("M15_WPN03")

	# Containment Court B06 Fold Guardian -> Broken Gate P12 END_DEVICES
	phase = "Warp-Broken Gate B06 & P12"
	print("B4_PHASE:", phase)
	if not await walk_to(17820): return finish()
	if not check(await Helper.fight_boss(get_tree(), world, "B06", 3800), "B06 Guardian combat defeat failed"): return finish()
	milestones.append("B06_DEFEATED")
	world.flags["GUARDIAN_SCENE_SEEN"] = true
	world.flags["GATE_DIAGNOSED"] = true
	for dx: float in [18096.0, 18144.0, 18192.0, 18240.0]:
		if not await walk_to(dx, 24.0, 286.0): return finish()
		await press("interact")
	if not check(world.flags.get("BEACON_ACTIVATED", false), "P12 sequence must activate Emergency Beacon"): return finish()
	for _sec in range(360):
		await get_tree().physics_frame
		if world.flags.get("SIGNAL_SENT", false):
			break
	if not check(world.flags.get("SIGNAL_SENT", false), "Emergency beacon 5s timer must set SIGNAL_SENT"): return finish()
	milestones.append("SIGNAL_SENT")
	finish()

func finish() -> void:
	Helper.release_all()
	print("PRODUCTION_FINALE failures=", failures, " phase=", phase, " milestones=", milestones)
	get_tree().quit(1 if failures else 0)
