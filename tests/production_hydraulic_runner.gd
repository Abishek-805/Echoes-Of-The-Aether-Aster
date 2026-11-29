extends Node
## Regional Batch 2 integration runner (starts from Survey Camp with stories_enabled = false;
## not a standalone full-campaign playthrough). Uses tests/input_runner_helper.gd for input driving.

const Helper = preload("res://tests/input_runner_helper.gd")

var world: Node2D
var failures: int = 0
var phase: String = "init"
var milestones: Array[String] = []
const SAVE_PATH := "user://test_production_hydraulic_only.json"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(240, true).timeout.connect(func() -> void:
		push_error("Production hydraulic timeout phase=" + phase)
		get_tree().quit(1))
	call_deferred("run_checks")

func check(ok: bool, msg: String) -> bool:
	if not ok:
		failures += 1
		push_error(msg + " phase=" + phase + " at=" + str(world.player.position))
	return ok

func press(action: String) -> void:
	await Helper.press(get_tree(), action)

func walk_to(x: float, y_tol: float = 9999.0, target_y: float = 0.0, max_ticks: int = 1800) -> bool:
	return check(await Helper.walk_to(get_tree(), world, x, y_tol, target_y, max_ticks), "Walk failed toward x=" + str(x) + " target_y=" + str(target_y))

func climb_steps_to_y(target_floor_y: float, step_xs: Array) -> void:
	await Helper.climb_steps_to_y(get_tree(), world, target_floor_y, step_xs)

func _fight_boss(bid: String, max_frames: int = 3000) -> bool:
	return check(await Helper.fight_boss(get_tree(), world, bid, max_frames), "Input-driven combat must defeat " + bid)

func run_checks() -> void:
	world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	world.save_path = SAVE_PATH
	get_tree().root.add_child(world)
	await get_tree().process_frame

	# Start from Survey Camp past the opening milestone (MAP_ALIGNED prerequisite earned via sightlines)
	phase = "Survey to Sluice"
	world.player.position = Vector2(5040, 282)
	await get_tree().physics_frame
	await press("interact")
	if not await walk_to(5380): return finish()
	await press("interact")
	if not await walk_to(5540): return finish()
	await press("interact")
	if not check(world.flags.get("MAP_ALIGNED", false), "MAP_ALIGNED required before Sluice descent"): return finish()

	# Descend physically through Echo Sluice to Conduit Entry (y=368) & Feeder Loop (y=432 -> Root Arch Valve 5980, 414)
	print("HYD_PHASE:", phase, " pos=", world.player.position)
	if not await walk_to(5760): return finish()
	for _t in range(45):
		await get_tree().physics_frame
	phase = "P01 Feeder Loop"
	print("HYD_PHASE:", phase, " pos=", world.player.position)
	# Walk across Conduit Entry (5760, 368) -> step deck (5824, 432) -> Root Arch Valve (5980, 414)
	if not await walk_to(5980, 30.0, 414.0): return finish()
	await press("interact")
	if not check(world._sluice_conductors[0], "Root Arch Valve must pressurize first"): return finish()
	# Cross flush Waterwheel gantry (y=432) directly to Bell Feeder Valve (6480, 414)
	if not await walk_to(6480, 30.0, 414.0): return finish()
	await press("interact")
	if not check(world._sluice_conductors[1], "Bell Feeder Valve must pressurize second"): return finish()
	# Drop via east stair (6580) to Split Stone Regulator floor (y=560) and walk to Split Stone (6220, 542)
	if not await walk_to(6590): return finish()
	if not await walk_to(6220, 30.0, 542.0): return finish()
	await press("interact")
	if not check(world.flags.get("SLUICE_OPEN", false), "P01 ordered loop must open Sluice Bridge & water flow"): return finish()
	milestones.append("SLUICE_OPEN")

	# Test M05 Spillway & PATH-035 shortcut back to Hunter's Split
	phase = "M05 & PATH-035"
	print("HYD_PHASE:", phase, " pos=", world.player.position)
	# Ride 3-tier Sluice Lift at 5860 up to High Spillway (y=208 -> player center ~189)
	if not await walk_to(5860): return finish()
	for _wait in range(360):
		await get_tree().physics_frame
		if world.player.position.y <= 195.0:
			break
	if not await walk_to(5740): return finish()
	await press("interact")
	if not check(world.flags.get("SPILL_OPEN", false), "M05 valve must open SPILL_OPEN"): return finish()
	if not await walk_to(4300): return finish()
	if not check(world.player.position.x <= 4320.0 and world.player.position.y < 230.0, "PATH-035 viaduct must return west to Hunter's Split cleanly"): return finish()
	milestones.append("PATH_035")

	# Return east to Sluice Chasm across restored Sluice Bridge, rest at SLU-REST bench, then fight B01
	phase = "B01 Warden fight"
	print("HYD_PHASE:", phase, " pos=", world.player.position)
	if not await walk_to(5760): return finish()
	if not await walk_to(6600): return finish()
	if not await walk_to(7340): return finish()
	await press("interact")
	if not await walk_to(7700): return finish()
	if not await _fight_boss("B01"): return finish()
	if not check(world.flags.get("WARDEN_DOWN", false), "B01 defeat must grant WARDEN_DOWN"): return finish()
	milestones.append("B01_DEFEATED")

	# Cross Garden Outlet into Rootspan, rest at ROT-GARDEN bench (8860), activate M06
	phase = "Rootspan & M06 Garden"
	print("HYD_PHASE:", phase, " pos=", world.player.position)
	if not await walk_to(8760): return finish()
	for _w in range(280):
		await get_tree().physics_frame
		if world.player.position.y <= 550.0:
			break
	if not await walk_to(8860): return finish()
	await press("interact")
	if not await walk_to(9120): return finish()
	await press("interact")
	if not check(world.flags.get("GARDEN_RESTORED", false), "M06 valve must restore Forgotten Water Garden"): return finish()
	milestones.append("GARDEN_RESTORED")
	# Ride Float Deck lift at 8760 down to Underroot Culvert (y=752 -> center ~732) & walk west to SLU-SPLIT
	phase = "PATH-040 Underroot return"
	print("HYD_PHASE:", phase, " pos=", world.player.position)
	if not await walk_to(8760): return finish()
	for _w in range(320):
		await get_tree().physics_frame
		if world.player.position.y >= 720.0:
			break
	if not await walk_to(6480): return finish()
	if not check(world.player.position.x <= 6500.0 and world.player.position.y > 600.0, "PATH-040 Underroot Culvert must traverse west under Warden Court"): return finish()
	milestones.append("PATH_040")

	# Return via Float Deck up to Root Bridge (560), climb Trunk stairs -> Upper Canopy bypass -> Reliquary Works
	phase = "Reliquary Works P03 & PATH-049"
	print("HYD_PHASE:", phase, " pos=", world.player.position)
	if not await walk_to(8760): return finish()
	for _w in range(320):
		await get_tree().physics_frame
		if world.player.position.y <= 550.0:
			break
	await climb_steps_to_y(304.0, [8350.0, 8400.0, 8456.0, 8520.0, 8568.0, 8600.0])
	if not check(world.player.position.y < 320.0, "Rootspan stairwell climb must reach Trunk Gallery y=304"): return finish()
	await walk_to(8880)
	await climb_steps_to_y(208.0, [8900.0, 9096.0])
	if not check(world.player.position.y < 220.0, "Canopy climb must reach ROT-CANOPY y=208"): return finish()
	if not await walk_to(10640): return finish()
	# Rest at REL-WORK (10640, 282) then climb to Service Relay mezzanine (y=192) -> P03 Source -> Relay -> Receiver
	await press("interact")
	await climb_steps_to_y(192.0, [10640.0, 10668.0, 10690.0])
	if not await walk_to(10690): return finish()
	await press("interact")
	if not await walk_to(10745): return finish()
	await press("interact")
	if not await walk_to(10800): return finish()
	await press("interact")
	if not check(world.flags.get("WORKS_POWER", false), "P03 power routing must unlock Reliquary Works"): return finish()
	milestones.append("WORKS_POWER")

	# Descend to Foundry floor, take Crane Lift at 11120 up to Storage Loft (y=96), trigger M08 & PATH-049
	if not await walk_to(11120): return finish()
	for _w in range(600):
		await get_tree().physics_frame
		if world.player.position.y <= 82.0:
			break
	if not check(world.player.position.y <= 90.0, "Crane Lift must reach Storage Loft summit y=96"): return finish()
	if not await walk_to(10780): return finish()
	await press("interact")
	if not check(world.flags.get("LOFT_RELAY", false), "M08 Storage Loft relay must grant LOFT_RELAY"): return finish()
	if not await walk_to(9320): return finish()
	if not check(world.player.position.x <= 9340.0 and world.player.position.y < 120.0, "PATH-049 Canopy Rail must return straight over Rootspan canopy"): return finish()
	milestones.append("PATH_049")

	# Separate optional boss check: descend through canopy into Moss Hollow (M07), fight & defeat Mossbound Titan (B02)
	phase = "Optional B02 Mossbound Titan"
	print("HYD_PHASE:", phase, " pos=", world.player.position)
	if not await walk_to(9600): return finish()
	for _drop in range(12):
		if world.player.position.y >= 400.0:
			break
		Input.action_press("down")
		await press("jump")
		Input.action_release("down")
		for _f in range(18):
			await get_tree().physics_frame
	if not check(world.player.position.y >= 395.0, "Drop-through from canopy must reach Moss Hollow floor"): return finish()
	await walk_to(9600)
	await press("interact")
	if not check(world.flags.get("TITAN_MARKED", false), "M07 marker must mark Moss Hollow"): return finish()
	if not await walk_to(9760): return finish()
	if not await _fight_boss("B02", 2600): return finish()
	if not check(world.flags.get("TITAN_DOWN", false) and world.flags.get("GOT_MAP04", false), "Optional B02 Titan defeat must award TITAN_DOWN, MAP04 & alloy"): return finish()
	milestones.append("B02_TITAN_DEFEATED")
	finish()

func finish() -> void:
	Input.action_release("fire")
	Input.action_release("aim_right")
	Input.action_release("left")
	Input.action_release("right")
	Input.action_release("jump")
	print("PRODUCTION_HYDRAULIC failures=", failures, " phase=", phase, " milestones=", milestones)
	get_tree().quit(1 if failures else 0)
