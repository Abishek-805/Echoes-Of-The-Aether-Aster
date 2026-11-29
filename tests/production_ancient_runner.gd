extends Node
## Regional Batch 3 integration runner (starts at Survey Vault Steps 11240, 282 with stories_enabled = false;
## not an unbroken full-campaign run). Exercises Survey Vault (P04, M09, VAULT_MAP), Warped Verge
## (P05 mismatch loop + match, M10, PATH-061/062), Veraya Fold (M11 WPN02, domain switch, PATH-067),
## Silent Gallery (M12), and Echo Reservoir (P06 alarm + stabilize, M13, PATH-078, B03 Colossus).

const Helper = preload("res://tests/input_runner_helper.gd")

var world: Node2D
var failures: int = 0
var phase: String = "init"
var milestones: Array[String] = []
const SAVE_PATH := "user://test_production_ancient_only.json"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(240, true).timeout.connect(func() -> void:
		push_error("Production ancient timeout phase=" + phase)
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

func run_checks() -> void:
	world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	world.save_path = SAVE_PATH
	get_tree().root.add_child(world)
	await get_tree().process_frame

	phase = "Survey Vault P04 & M09"
	world.player.position = Vector2(11240, 282)
	await get_tree().physics_frame
	print("B3_PHASE:", phase, " pos=", world.player.position)
	# Ascend Sealed Shelf balconies (y=112) -> M09
	await climb(112.0, [11240.0, 11268.0, 11296.0, 11330.0])
	if not check(world.player.position.y < 120.0, "Sealed Shelf ascent must reach y=112"): return finish()
	if not await walk_to(11480, 24.0, 94.0): return finish()
	await press("interact")
	if not check(world.flags.get("SHELF_OPEN", false), "M09 must open Sealed Shelf"): return finish()
	# Drop down to Display Hall (y=304) and solve P04 Receiver -> Archive -> Anchor
	if not await walk_to(11260): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 265.0), "Failed drop from Sealed Shelf to Display Hall"): return finish()
	for px: float in [11270.0, 11310.0, 11350.0]:
		if not await walk_to(px, 24.0, 286.0): return finish()
		await press("interact")
	if not check(world.flags.get("ARCHIVE_ALIGNED", false), "P04 ordered plates must unlock ARCHIVE_ALIGNED"): return finish()
	milestones.append("ARCHIVE_ALIGNED")
	if not await walk_to(11820, 30.0, 414.0): return finish()
	await press("interact")
	if not check(world.flags.get("VAULT_MAP", false) and world.flags.get("GOT_DAWN08", false), "Cartographic Vault must grant VAULT_MAP & DAWN08"): return finish()
	milestones.append("VAULT_MAP")

	# Climb out of Cartographic Vault to Warped Verge
	phase = "Warped Verge P05 & M10"
	print("B3_PHASE:", phase)
	await climb(272.0, [11910.0, 11940.0, 11960.0, 12010.0])
	if not await walk_to(12280, 24.0, 254.0): return finish()
	await press("interact") # Wrong Split Anchor door safely returns to WAR-JUNC (12240)
	if not check(not world.flags.get("TOPOLOGY_ALIGNED", false) and absf(world.player.position.x - 12240.0) < 20.0, "P05 wrong anchor must loop safely to WAR-JUNC"): return finish()
	if not await walk_to(12380, 24.0, 254.0): return finish()
	await press("interact") # Continuous Diamond match
	if not check(world.flags.get("TOPOLOGY_ALIGNED", false), "P05 continuous diamond must grant TOPOLOGY_ALIGNED"): return finish()
	milestones.append("TOPOLOGY_ALIGNED")
	await climb(144.0, [12200.0, 12230.0, 12265.0])
	if not await walk_to(12380, 24.0, 126.0): return finish()
	await press("interact") # M10 Unmapped Loop
	if not check(world.flags.get("LOOP_MARKED", false) and world.flags.get("GOT_MAP05", false), "M10 must grant LOOP_MARKED & MAP05"): return finish()
	if not await walk_to(12540, 24.0, 126.0): return finish()
	await press("interact") # PATH-062 Warped Verge -> Veraya Research Gallery
	if not check(world.player.position.x >= 12700.0 and str(world.player.get_meta("rewind_domain_id", "")) == "veraya-fold", "PATH-062 must cross into veraya-fold domain"): return finish()
	milestones.append("PATH_062")

	# Veraya Fold: return check via PATH-061 -> Re-enter -> Annex M11 (WPN02) -> PATH-067 to Silent Gallery
	phase = "Veraya Fold M11 & PATH-067"
	print("B3_PHASE:", phase)
	if not await walk_to(12780, 24.0, 254.0): return finish()
	await press("interact") # PATH-061 Veraya -> Warped Verge
	if not check(world.player.position.x < 12690.0, "PATH-061 return fold must arrive at WAR-FOLD"): return finish()
	await press("interact") # PATH-061 Warped Verge -> Veraya Atrium
	if not check(world.player.position.x > 12740.0, "PATH-061 forward fold must arrive at VER-ATRIUM"): return finish()
	milestones.append("PATH_061")
	if not await walk_to(13370): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 400.0), "Failed drop into Veraya Diagnostic Annex"): return finish()
	if not await walk_to(13240, 30.0, 414.0): return finish()
	await press("interact") # M11 Diagnostic Annex
	if not check(world.flags.get("OWN_WPN02", false) and world.flags.get("BP04", false), "M11 must award WPN02 & BP04"): return finish()
	milestones.append("M11_WPN02")
	# Climb up to Foreign Sky Terrace (y=176) & cross PATH-067 to Silent Gallery
	await climb(272.0, [13310.0, 13350.0, 13340.0, 13290.0])
	await climb(176.0, [13140.0, 13200.0])
	if not await walk_to(13340, 24.0, 158.0): return finish()
	await press("interact")
	if not check(world.player.position.x >= 13450.0 and str(world.player.get_meta("rewind_domain_id", "")) == "eldara-veraya-continuous", "PATH-067 must enter Eldara Silent Gallery"): return finish()
	milestones.append("PATH_067")

	# Silent Gallery M12 & Memory Gate
	phase = "Silent Gallery M12"
	print("B3_PHASE:", phase)
	await climb(160.0, [13540.0, 13570.0, 13610.0])
	if not await walk_to(13780, 24.0, 142.0): return finish()
	await press("interact") # M12 Keeper Shrine
	if not check(world.flags.get("KEEPER_PROMISE_SOLVED", false) and world.flags.get("GOT_MEM03", false), "M12 must solve Keeper Shrine"): return finish()
	world.flags["MEMORIAL_SEEN"] = true
	world._apply_world_gates()
	if not await walk_to(13540): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 260.0), "Failed drop from Silent Gallery Still Garden"): return finish()

	# Echo Reservoir P06, M13, PATH-078 & B03 Wayfinder Colossus
	phase = "Echo Reservoir P06, M13 & B03"
	print("B3_PHASE:", phase)
	if not await walk_to(14320): return finish()
	if not await walk_to(14460): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 530.0), "Failed drop into Reservoir Release Manifold"): return finish()
	if not await walk_to(14520, 30.0, 542.0): return finish()
	await press("interact") # Vault ON
	if not await walk_to(14600, 30.0, 542.0): return finish()
	await press("interact") # Safe Release ON
	if not await walk_to(14680, 30.0, 542.0): return finish()
	await press("interact") # Toggle Storage ON -> verify alarm rejects commit
	if not await walk_to(14730, 30.0, 542.0): return finish()
	await press("interact")
	if not check(not world.flags.get("RESERVOIR_STABLE", false), "P06 must reject commit when Full Storage is ON"): return finish()
	if not await walk_to(14680, 30.0, 542.0): return finish()
	await press("interact") # Storage OFF
	if not await walk_to(14730, 30.0, 542.0): return finish()
	await press("interact") # Commit P06
	if not check(world.flags.get("RESERVOIR_STABLE", false), "P06 must stabilize Echo Reservoir"): return finish()
	milestones.append("RESERVOIR_STABLE")
	# Overflow Alcove M13 & PATH-078 round trip
	if not await walk_to(14420, 30.0, 686.0): return finish()
	await press("interact")
	if not check(world.flags.get("OVERFLOW_ISOLATED", false) and world.flags.get("GOT_HP03", false), "M13 must isolate overflow & grant HP03"): return finish()
	if not await walk_to(14300, 30.0, 686.0): return finish()
	await press("interact") # Call PATH-078 shaft & shuttle (no teleportation!)
	if not await Helper.walk_to(get_tree(), world, 12144.0, 48.0, 700.0, 1600): return finish()
	for _up in range(320):
		await get_tree().physics_frame
		if world.player.position.y <= 472.0:
			break
	if not check(absf(world.player.position.x - 12144.0) < 48.0 and world.player.position.y <= 476.0, "PATH-078 must physically lift to Broken Promenade"): return finish()
	await press("interact") # Call shaft/shuttle back down for physical return
	if not check(await Helper.drop_through_to_y(get_tree(), world, 560.0), "Failed drop into PATH-078 overflow shaft"): return finish()
	for _down in range(260):
		await get_tree().physics_frame
		if world.player.position.y >= 690.0:
			break
	if not await Helper.walk_to(get_tree(), world, 14300.0, 36.0, 686.0, 1600): return finish()
	if not check(absf(world.player.position.x - 14300.0) < 40.0 and world.player.position.y >= 660.0, "PATH-078 physical return must reach Overflow Alcove"): return finish()
	milestones.append("PATH_078")
	# Climb back to Main Basin (y=560) & defeat B03 Wayfinder Colossus
	await climb(560.0, [14480.0, 14500.0, 14540.0])
	if not await walk_to(14800, 30.0, 542.0): return finish()
	if not check(await Helper.fight_boss(get_tree(), world, "B03", 3600), "B03 Colossus combat defeat failed"): return finish()
	if not check(world.flags.get("COLOSSUS_DOWN", false), "B03 defeat must grant COLOSSUS_DOWN"): return finish()
	milestones.append("B03_DEFEATED")
	finish()

func finish() -> void:
	Helper.release_all()
	print("PRODUCTION_ANCIENT failures=", failures, " phase=", phase, " milestones=", milestones)
	get_tree().quit(1 if failures else 0)
