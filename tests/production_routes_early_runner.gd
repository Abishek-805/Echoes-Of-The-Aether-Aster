extends "res://tests/routes_runner_base.gd"
## Physically verifies all 26 Batch 1-2 secondary V4 connections (PATH-007..PATH-048)
## plus live E04 Turret combat states in Reliquary Works.

const EARLY_26 := [
	"PATH-007", "PATH-009", "PATH-010", "PATH-012", "PATH-013", "PATH-016", "PATH-019", "PATH-020",
	"PATH-022", "PATH-024", "PATH-025", "PATH-027", "PATH-028", "PATH-029", "PATH-030", "PATH-032",
	"PATH-033", "PATH-034", "PATH-037", "PATH-039", "PATH-041", "PATH-042", "PATH-044", "PATH-045",
	"PATH-047", "PATH-048",
]

func _ride_sluice_lift_to_entry(start_top_y: float = 432.0) -> bool:
	var expected_player_y: float = start_top_y - 18.0
	if not await walk_to(5900.0, 24.0, expected_player_y):
		return false
	if not check(absf(world.player.position.y - expected_player_y) <= 20.0 and world.player.is_on_floor(), "Must begin Sluice lift sequence at expected feeder elevation y=" + str(expected_player_y)):
		return false
	var target_lift: Dictionary = {}
	for lf: Dictionary in world.lifts:
		if absf(lf["body"].position.x - 5860.0) < 16.0:
			target_lift = lf
			break
	if not check(not target_lift.is_empty(), "Sluice 3-tier lift at x=5860 must exist"):
		return false
	var prev_top: float = float(target_lift["body"].position.y) - 7.0
	var aligned := false
	var wait_lift_y := prev_top
	var align_min: float = start_top_y + 10.0 if start_top_y < 520.0 else 544.0
	var align_max: float = start_top_y + 42.0 if start_top_y < 520.0 else 564.0
	for _w in range(420):
		await get_tree().physics_frame
		var top_y: float = float(target_lift["body"].position.y) - 7.0
		var rising: bool = top_y <= prev_top + 0.01
		prev_top = top_y
		if rising and top_y >= align_min and top_y <= align_max:
			aligned = true
			wait_lift_y = top_y
			break
	if not check(aligned, "Sluice lift did not align near boarding elevation y=" + str(start_top_y)):
		return false
	Input.action_press("left")
	for _b in range(60):
		await get_tree().physics_frame
		if absf(world.player.position.x - 5860.0) < 10.0:
			break
	Input.action_release("left")
	if not check(absf(world.player.position.x - 5860.0) < 28.0 and world.player.is_on_floor(), "Aster failed to board Sluice lift at x=5860"):
		return false
	var board_ref_y: float = minf(wait_lift_y - 18.0, expected_player_y)
	var reached_top := false
	for _r in range(360):
		if world.player.position.x > 5868.0:
			Input.action_press("left")
		elif world.player.position.x < 5852.0:
			Input.action_press("right")
		else:
			Input.action_release("left")
			Input.action_release("right")
		await get_tree().physics_frame
		if world.player.position.y <= 354.0:
			reached_top = true
			break
	Helper.release_all()
	if not check(reached_top and world.player.position.y < board_ref_y - 40.0, "Sluice lift did not carry Aster to upper deck elevation"):
		return false
	Input.action_press("left")
	for _e in range(90):
		await get_tree().physics_frame
		if world.player.position.x <= 5800.0 and world.player.is_on_floor():
			break
	Helper.release_all()
	for _s in range(12):
		if world.player.is_on_floor():
			break
		await get_tree().physics_frame
	return check(world.player.position.x <= 5816.0 and absf(world.player.position.y - 350.0) <= 14.0 and world.player.is_on_floor(),
		"Aster failed to exit Sluice lift onto SLU-ENTRY landing y=350")

func _tower_landing(x: float, surface_y: float) -> void:
	for tick in range(500):
		if absf(world.player.position.x - x) < 6.0 and world.player.is_on_floor():
			break
		var direction := "right" if world.player.position.x < x else "left"
		Input.action_release("left" if direction == "right" else "right")
		Input.action_press(direction)
		if world.player.is_on_floor() and tick % 25 == 0 and absf(world.player.position.x - x) >= 48.0:
			Input.action_press("jump")
		if tick % 25 == 15:
			Input.action_release("jump")
		await get_tree().physics_frame
	get_node("/root/PlatformInput").release_actions()
	for _stop in range(90):
		if world.player.is_on_floor():
			break
		await get_tree().physics_frame
	check(absf(world.player.position.x - x) < 16.0, "Skyhunt route did not reach stair landing x=" + str(x))
	check(world.player.is_on_floor(), "Skyhunt route did not land on stair flight at x=" + str(x))
	check(world.player.position.y + 18.0 <= surface_y + 16.0, "Skyhunt route did not climb to stair landing y=" + str(surface_y))

func _ready() -> void:
	save_file = "user://test_production_routes_early.json"
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(400, true).timeout.connect(func() -> void:
		push_error("Early routes runner timeout phase=" + phase)
		get_tree().quit(1))
	call_deferred("run_checks")

func run_checks() -> void:
	phase = "Chapter A: Opening/Hunter/Camp"
	print("ROUTES_EARLY_PHASE:", phase)
	await _mount(true, true)
	if not await walk_to(440): return finish()
	await press("interact") # BRIEFED
	if not await walk_to(780): return finish()
	await press("interact") # TUTORIAL_DONE
	if not await walk_to(994, 48.0, 282.0): return finish()
	Input.action_press("right")
	Input.action_press("jump")
	for _jf in range(18):
		await get_tree().physics_frame
	Input.action_release("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_press("jump")
	for _jf2 in range(36):
		await get_tree().physics_frame
		if world.player.position.x >= 1140.0 and world.player.is_on_floor():
			break
	Input.action_release("jump")
	Input.action_release("right")
	if world.player.position.y < 240.0:
		if not await walk_to(1160): return finish()
		await Helper.drop_through_to_y(get_tree(), world, 240.0)
	if not await _reach("OUT-TRAIL"): return finish()
	if not await walk_to(1560): return finish()
	await press("interact") # BRIDGE_OPEN
	if not await _reach("OUT-BROOK"): return finish()
	_verify_landmark_edge("PATH-007")

	if not await _reach("OUT-BELL"): return finish()
	_begin_route("PATH-009","jump")
	if not await walk_to(2220): return finish()
	Input.action_press("jump")
	if not await walk_to(2300): return finish()
	Input.action_release("jump")
	if not await _reach("OUT-CACHE", 48.0): return finish()
	_verify_landmark_edge("PATH-009","jump")
	for nx: float in [2538.0, 2568.0, 2644.0]:
		if not await walk_to(nx, 36.0, 158.0): return finish()
		await press("interact")
	check(world.flags.get("M02_CACHE_OPEN", false), "M02 must open M02_CACHE_OPEN")
	if not await walk_to(2150): return finish()
	if not await walk_to(2050): return finish()
	Input.action_press("down")
	await Helper.press(get_tree(),"jump")
	Input.action_release("down")
	if not await walk_to(1900): return finish()
	if not await walk_to(1630): return finish()
	if not await _reach("OUT-TRAIL",48.0): return finish()
	_verify_landmark_edge("PATH-010")

	if not await _reach("OUT-AQUA"): return finish()
	if not await _reach("HUN-TRAIL", 64.0): return finish()
	_verify_landmark_edge("PATH-012")
	if not await walk_to(4040, 48.0, 224.0): return finish()
	if not await _reach("HUN-SPLIT", 48.0): return finish()
	_verify_landmark_edge("PATH-013")
	await _tower_landing(4144.0, 208.0)
	await _tower_landing(3936.0, 112.0)
	await _tower_landing(4144.0, 16.0)
	await _tower_landing(3936.0, -80.0)
	if not await _reach("HUN-TOWER", 48.0): return finish()
	if not await walk_to(3830): return finish()
	await Helper.drop_through_to_y(get_tree(), world, 200.0)
	if not await _reach("HUN-FRACT", 48.0): return finish()
	_verify_landmark_edge("PATH-016")

	check(_gate_locked(world._rootspan_crown_seal), "PATH-020 Rootspan crown seal must start locked before B01")
	if not await walk_to(4320): return finish()
	check(world.flags.get("WARP", false), "Crossing Warp Fracture must set WARP")
	if not check(await Helper.drop_through_to_y(get_tree(), world, 260.0), "Drop from Hunter viaduct to Camp Descent"): return finish()
	if not await _reach("HUN-DESC"): return finish()
	if not await _reach("CAM-SHELTER"): return finish()
	_verify_landmark_edge("PATH-019")
	if not await _reach("CAM-TENT"): return finish()
	if not await _reach("CAM-CROSS"): return finish()
	_verify_landmark_edge("PATH-022")
	if not await _reach("CAM-PACK"): return finish()
	if not await _reach("CAM-TENT"): return finish()
	_verify_landmark_edge("PATH-024")

	check(_gate_locked(world._camp_ridge_gate), "PATH-025 camp ridge gate must lock before MAP_ALIGNED")
	await walk_to(5040, 30.0, 282.0)
	await press("interact")
	await walk_to(5380, 30.0, 282.0)
	await press("interact")
	await walk_to(5540, 30.0, 282.0)
	await press("interact")
	check(_gate_open(world._camp_ridge_gate), "Camp ridge gate must open on MAP_ALIGNED")
	if not await _reach("CAM-CROSS"): return finish()
	if not await _reach("CAM-RIDGE"): return finish()
	_verify_landmark_edge("PATH-025")
	if "--opening-only" in OS.get_cmdline_user_args():
		print("PRODUCTION_ROUTES_OPENING failures=", failures, " verified_routes=", verified_routes.size())
		get_tree().quit(1 if failures else 0)
		return

	phase = "Chapter B: Sluice/Rootspan/Reliquary + E04"
	print("ROUTES_EARLY_PHASE:", phase)
	await _mount(false, true, Vector2(5760, 352), {"MAP_ALIGNED": true})
	check(_gate_locked(world._warden_gate) and _gate_locked(world._rootspan_crown_seal) and _gate_locked(world._works_door), "Hydraulic & Foundry gates must start locked")

	if not await walk_to(5860): return finish()
	for _w in range(360):
		await get_tree().physics_frame
		if world.player.position.y <= 195.0:
			break
	if not await _reach("SLU-SPILL", 48.0): return finish()
	_verify_landmark_edge("PATH-034")
	if not check(await Helper.drop_through_to_y(get_tree(), world, 330.0), "Drop through High Spillway to SLU-ENTRY"): return finish()
	if not await walk_to(5760, 64.0, 352.0): return finish()

	if not await _reach("SLU-ROOT", 48.0): return finish()
	_verify_landmark_edge("PATH-027")
	await press("interact")
	if not await _ride_sluice_lift_to_entry(): return finish()
	if not await _reach("SLU-ENTRY",48.0): return finish()
	_begin_route("PATH-028")
	if not await _reach("SLU-BELL", 48.0): return finish()
	_verify_landmark_edge("PATH-028")
	if not await _ride_sluice_lift_to_entry(): return finish()
	if not await _reach("SLU-ENTRY", 48.0): return finish()
	if not await _reach("SLU-ROOT", 48.0): return finish()
	_begin_route("PATH-029")
	if not await walk_to(6480, 30.0, 414.0): return finish()
	await press("interact")
	if not await walk_to(6590): return finish()
	if not await _reach("SLU-SPLIT", 48.0): return finish()
	_verify_landmark_edge("PATH-029")
	# PATH-030 is a separate Bell-to-Split descent, not evidence reused from Root.
	if not await _ride_sluice_lift_to_entry(560.0): return finish()
	if not await _reach("SLU-ENTRY",48.0): return finish()
	if not await _reach("SLU-BELL",48.0): return finish()
	_begin_route("PATH-030")
	if not await walk_to(6590): return finish()
	if not await _reach("SLU-SPLIT",48.0): return finish()
	_verify_landmark_edge("PATH-030")
	await press("interact")
	check(world.flags.get("SLUICE_OPEN", false), "P01 Sluice valves must unlock Sluice Bridge")

	if not await walk_to(7340): return finish()
	await press("interact")
	if not await walk_to(7700): return finish()
	if not check(await Helper.fight_boss(get_tree(), world, "B01", 3200), "B01 Warden defeat failed"): return finish()
	check(_gate_open(world._warden_gate) and _gate_open(world._rootspan_crown_seal), "B01 defeat must open Warden Gate & Crown Seal")
	if not await _reach("SLU-WARD", 48.0): return finish()
	if not await _reach("SLU-OUTLET", 48.0): return finish()
	_verify_landmark_edge("PATH-032")
	if not await _reach("ROT-BRIDGE", 56.0): return finish()
	_verify_landmark_edge("PATH-033")

	if not await walk_to(8760): return finish()
	for _w2 in range(280):
		await get_tree().physics_frame
		if world.player.position.y <= 550.0:
			break
	await climb(304.0, [8350.0, 8400.0, 8456.0, 8520.0, 8568.0, 8600.0])
	await walk_to(8880)
	await climb(208.0, [8900.0, 9096.0])
	if not await _reach("ROT-CANOPY", 48.0): return finish()
	await climb(144.0, [9016.0, 8960.0])
	if not await _reach("ROT-FORK", 48.0): return finish()
	_verify_landmark_edge("PATH-037")
	# Cross PATH-020 high canopy walkway (-32) west -> HUN-SPLIT (x=4248 clear of 4224 tower wall)
	await climb(88.0, [8920.0])
	await climb(32.0, [8920.0])
	await climb(-32.0, [8920.0])
	if not await walk_to(4248, 48.0, -50.0, 2400): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 175.0), "Drop from PATH-020 canopy to Spillway deck"): return finish()
	if not await walk_to(4184, 48.0, 224.0): return finish()
	# Traverse PATH-020 physically in canonical direction a=HUN-SPLIT -> b=ROT-FORK across the canopy deck
	_begin_route("PATH-020")
	await _tower_landing(4144.0, 208.0)
	await _tower_landing(3936.0, 112.0)
	await _tower_landing(4144.0, 16.0)
	await _tower_landing(3936.0, -80.0)
	if not await walk_to(8940.0, 64.0, -50.0, 3200): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 110.0), "Drop from PATH-020 canopy to ROT-FORK"): return finish()
	if not await _reach("ROT-FORK", 48.0): return finish()
	_verify_landmark_edge("PATH-020")
	print("ROUTES_EARLY_PHASE:PATH-020 verified")
	await _mount(false, true, Vector2(9050, 192), {"MAP_ALIGNED": true, "SLUICE_OPEN": true, "WARDEN_DOWN": true, "B01_DEFEATED": true})
	if not await _reach("ROT-CANOPY", 48.0): return finish()

	if not await walk_to(9600): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 400.0), "Failed drop to Moss Hollow"): return finish()
	if not await _reach("ROT-HOLLOW", 48.0): return finish()
	_verify_landmark_edge("PATH-041")
	if not await walk_to(8860, 48.0, 542.0): return finish()
	# Traverse PATH-042 physically a=ROT-GATE -> b=ROT-HOLLOW before restoring garden
	print("ROUTES_EARLY_PHASE:PATH-042 start")
	_begin_route("PATH-042")
	await climb(432.0, [9460.0, 9505.0, 9550.0])
	if not await _reach("ROT-HOLLOW", 48.0): return finish()
	_verify_landmark_edge("PATH-042")
	print("ROUTES_EARLY_PHASE:PATH-042 verified")

	await walk_to(9120)
	await press("interact") # GARDEN_RESTORED
	if not await walk_to(8760): return finish()
	for _w3 in range(320):
		await get_tree().physics_frame
		if world.player.position.y >= 720.0:
			break
	if not await _reach("ROT-TUNNEL", 48.0): return finish()
	_verify_landmark_edge("PATH-039")
	if not await walk_to(8760): return finish()
	for _w4 in range(320):
		await get_tree().physics_frame
		if world.player.position.y <= 550.0:
			break
	if not await walk_to(8860, 30.0, 542.0): return finish()
	print("ROUTES_EARLY_PHASE:PATH-044 start")
	_begin_route("PATH-044")
	await climb(304.0, [8350.0, 8400.0, 8456.0, 8520.0, 8568.0, 8600.0])
	await walk_to(8880)
	await climb(208.0, [8900.0, 9096.0])
	if not await walk_to(10380, 48.0, 282.0): return finish()
	_verify_landmark_edge("PATH-044")
	if not await _reach("REL-WORK", 48.0): return finish()
	_verify_landmark_edge("PATH-045")

	check(_gate_locked(world._works_door), "Reliquary works door must stay sealed before WORKS_POWER")
	await climb(192.0, [10640.0, 10668.0, 10690.0])
	for rx: float in [10690.0, 10745.0, 10800.0]:
		await walk_to(rx)
		await press("interact")
	check(world.flags.get("WORKS_POWER", false), "P03 must unlock WORKS_POWER")
	if not await _reach("REL-GOLEM", 48.0): return finish()
	_verify_landmark_edge("PATH-047")
	if not await walk_to(11120): return finish()
	for _w5 in range(600):
		await get_tree().physics_frame
		if world.player.position.y <= 82.0:
			break
	if not await _reach("REL-LOFT", 48.0): return finish()
	_verify_landmark_edge("PATH-048")
	await _exercise_enemy_states("REL-TUR-01", "E04")

	check(verified_routes.size() == 26, "Expected all 26 early secondary routes, got %d" % verified_routes.size())
	for req_path: String in EARLY_26:
		check(verified_routes.has(req_path), "Missing early secondary connection: " + req_path)
	finish()

func finish() -> void:
	Helper.release_all()
	print("PRODUCTION_ROUTES_EARLY failures=", failures, " verified_routes=", verified_routes.size(), "/26 combat=", combat_checks.keys())
	get_tree().quit(1 if failures else 0)
