extends "res://tests/routes_runner_base.gd"
## Physically verifies all 28 Batch 3-4 secondary V4 connections (PATH-052..PATH-104),
## live E06 Armored Keeper armor-deflect/combat states, and all 14 canonical V4 checkpoints.

const LATE_28 := [
	"PATH-052", "PATH-054", "PATH-055", "PATH-057", "PATH-059", "PATH-060", "PATH-063", "PATH-064",
	"PATH-066", "PATH-068", "PATH-070", "PATH-072", "PATH-073", "PATH-075", "PATH-076", "PATH-077",
	"PATH-080", "PATH-082", "PATH-084", "PATH-087", "PATH-090", "PATH-092", "PATH-094", "PATH-096",
	"PATH-098", "PATH-100", "PATH-102", "PATH-104",
]

func _ready() -> void:
	save_file = "user://test_production_routes_late.json"
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(240, true).timeout.connect(func() -> void:
		push_error("Late routes runner timeout phase=" + phase)
		get_tree().quit(1))
	call_deferred("run_checks")

func run_checks() -> void:
	phase = "Chapter C: Batch 3 Routes & E06"
	print("ROUTES_LATE_PHASE:", phase)
	await _mount(false, true, Vector2(11240, 282), {"WARDEN_DOWN": true, "B01_DEFEATED": true, "SLUICE_OPEN": true, "WORKS_POWER": true})
	await _reach("SUR-STEPS", 48.0)
	if not await _reach("SUR-DISPLAY", 48.0): return finish()
	_verify_edge("PATH-052", 11240, 282, 11310, 282)
	await _exercise_enemy_states("SUR-GRD-01", "E06")
	await climb(112.0, [11240.0, 11268.0, 11296.0, 11330.0])
	if not await _reach("SUR-SHELF", 48.0): return finish()
	_verify_edge("PATH-054", 11310, 282, 11480, 96)
	if not await walk_to(11260): return finish()
	await Helper.drop_through_to_y(get_tree(), world, 265.0)
	for px: float in [11270.0, 11310.0, 11350.0]:
		await walk_to(px, 24.0, 286.0)
		await press("interact")
	check(_gate_locked(world._b3["vault_map_gate"]), "PATH-055 vault map gate must start locked before VAULT_MAP")
	if not await _reach("SUR-MAP", 48.0): return finish()
	await press("interact")
	if not await _reach("SUR-LOW", 48.0): return finish()
	_verify_edge("PATH-055", 11820, 412, 11920, 412)

	await climb(272.0, [11910.0, 11940.0, 11960.0, 12010.0])
	if not await _reach("WAR-LAND", 48.0): return finish()
	if not await walk_to(11988): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 405.0), "Failed descent to WAR-EDGE"): return finish()
	if not await _reach("WAR-EDGE", 48.0): return finish()
	_verify_edge("PATH-060", 12040, 254, 12140, 446)
	await climb(416.0, [12050.0])
	if not await walk_to(11910): return finish()
	await climb(272.0, [11910.0, 11940.0, 11960.0, 12010.0])
	if not await _reach("WAR-JUNC", 48.0): return finish()
	_verify_edge("PATH-057", 12040, 254, 12240, 254)
	await walk_to(12380, 24.0, 254.0)
	await press("interact")
	await climb(144.0, [12200.0, 12230.0, 12265.0])
	if not await _reach("WAR-LOOP", 48.0): return finish()
	await press("interact") # LOOP_MARKED
	_verify_edge("PATH-059", 12240, 254, 12380, 128)
	await walk_to(12540, 24.0, 126.0)
	await press("interact") # PATH-062 -> Veraya Fold

	if not await _reach("VER-ATRIUM", 48.0): return finish()
	if not await _reach("VER-GALLERY", 48.0): return finish()
	_verify_edge("PATH-063", 12832, 254, 13000, 254)
	await climb(176.0, [13140.0, 13200.0])
	if not await _reach("VER-SKY", 48.0): return finish()
	_verify_edge("PATH-064", 13000, 254, 13280, 160)
	if not await walk_to(13370): return finish()
	await Helper.drop_through_to_y(get_tree(), world, 400.0)
	if not await _reach("VER-ANNEX", 48.0): return finish()
	if not await _reach("VER-RETURN", 48.0): return finish()
	_verify_edge("PATH-066", 13200, 412, 12820, 412)
	await climb(272.0, [13310.0, 13350.0, 13340.0, 13290.0])
	await climb(176.0, [13140.0, 13200.0])
	await walk_to(13340, 24.0, 158.0)
	await press("interact")

	check(_gate_locked(world._b3["memorial_walk_gate"]), "PATH-072 memorial gate must stay sealed before MEMORIAL_SEEN")
	if not await _reach("SIL-HALL", 48.0): return finish()
	await climb(160.0, [13540.0, 13570.0, 13610.0])
	if not await _reach("SIL-GARDEN", 48.0): return finish()
	if not await _reach("SIL-SHRINE", 48.0): return finish()
	_verify_edge("PATH-070", 13660, 144, 13780, 144)
	await walk_to(13540)
	await Helper.drop_through_to_y(get_tree(), world, 260.0)
	if not await _reach("SIL-THEATRE", 48.0): return finish()
	_verify_edge("PATH-068", 13540, 282, 13800, 282)
	world.flags["MEMORIAL_SEEN"] = true
	world._apply_world_gates()
	if not await _reach("SIL-WALK", 48.0): return finish()
	_verify_edge("PATH-072", 13800, 282, 14100, 282)
	if not await _reach("RES-DECK", 48.0): return finish()
	_verify_edge("PATH-073", 14100, 282, 14320, 352)

	check(_gate_locked(world._b3["reservoir_court_gate"]), "PATH-076 reservoir court gate must stay locked before RESERVOIR_STABLE")
	await climb(240.0, [14380.0, 14430.0])
	if not await _reach("RES-SOURCE", 48.0): return finish()
	await walk_to(14460)
	await Helper.drop_through_to_y(get_tree(), world, 530.0)
	if not await _reach("RES-ROUTE", 48.0): return finish()
	_verify_edge("PATH-075", 14480, 224, 14600, 542)
	for rx6: float in [14520.0, 14600.0, 14730.0]:
		await walk_to(rx6, 30.0, 542.0)
		await press("interact")
	check(world.flags.get("RESERVOIR_STABLE", false), "P06 must stabilize Reservoir")
	if not await walk_to(14420, 30.0, 686.0): return finish()
	_verify_edge("PATH-077", 14320, 352, 14420, 686)
	await climb(560.0, [14480.0, 14500.0, 14540.0])
	world.player.hp = world.player.max_hp
	world.player.heal_charges = 3
	if not await walk_to(14800, 30.0, 542.0): return finish()
	if not check(await Helper.fight_boss(get_tree(), world, "B03", 3600), "B03 Colossus defeat failed"): return finish()
	if not await _reach("RES-COURT", 48.0): return finish()
	_verify_edge("PATH-076", 14600, 542, 14860, 542)
	if not await _reach("RES-EXIT", 48.0): return finish()
	await climb(304.0, [14980.0, 15000.0, 14980.0, 15000.0, 15020.0])
	if not await _reach("REW-VEST", 48.0): return finish()
	_verify_edge("PATH-080", 15000, 542, 15080, 282)

	phase = "Chapter D: Batch 4 Routes"
	print("ROUTES_LATE_PHASE:", phase)
	await _mount(false, true, Vector2(15065, 282), {"SLUICE_OPEN": true, "VAULT_MAP": true, "RESERVOIR_STABLE": true, "SHELF_OPEN": true, "TOPOLOGY_ALIGNED": true})
	check(_gate_locked(world._b4["keeper_exit_gate"]) and _gate_locked(world._b4["final_anchors_gate"]), "Keeper exit & final anchor gates must start locked")
	await press("interact")
	await walk_to(15080, 24.0, 286.0)
	await press("interact")
	await climb(208.0, [15100.0, 15135.0])
	await walk_to(15135, 24.0, 190.0)
	await press("interact")
	if not await walk_to(15230, 30.0, 286.0): return finish()
	if not check(await Helper.fight_boss(get_tree(), world, "B04", 3600), "B04 Keeper defeat failed"): return finish()
	if not await _reach("REW-KEEP", 48.0): return finish()
	if not await _reach("REW-RELIC", 48.0): return finish()
	_verify_edge("PATH-082", 15280, 282, 15440, 282)
	await walk_to(15495, 24.0, 286.0)
	await press("interact")
	await walk_to(15440, 24.0, 286.0)
	await press("interact")
	await walk_to(15600)
	await Helper.drop_through_to_y(get_tree(), world, 430.0)
	await walk_to(15540, 24.0, 446.0)
	await press("interact")
	await walk_to(15500, 24.0, 446.0)
	await walk_to(15280, 24.0, 446.0)
	await press("interact")
	await _do_rewind()
	if not await _reach("REW-TRAIN", 48.0): return finish()
	if not await _reach("REW-SERVICE", 48.0): return finish()
	_verify_edge("PATH-084", 15500, 446, 15620, 446)

	if not await _reach("FOL-LAND", 48.0): return finish()
	await walk_to(15830)
	await Helper.drop_through_to_y(get_tree(), world, 580.0)
	if not await _reach("FOL-ONE", 48.0): return finish()
	_verify_edge("PATH-087", 15720, 446, 15900, 606)
	await walk_to(16130)
	await Helper.drop_through_to_y(get_tree(), world, 900.0)
	for px10: float in [15880.0, 15950.0, 16040.0]:
		await walk_to(px10, 24.0, 926.0)
		await press("interact")
	await walk_to(16180, 24.0, 926.0)
	await press("interact")
	await walk_to(16260, 24.0, 926.0)
	await press("interact")
	await _do_rewind()
	if not await _reach("FOL-JUNC", 48.0): return finish()
	if not await _reach("FOL-NEST", 48.0): return finish()
	_verify_edge("PATH-090", 16000, 926, 16420, 926)

	await climb(752.0, [16060.0, 16100.0, 16150.0, 16230.0])
	if not await _reach("FOL-RIDGE", 48.0): return finish()
	await walk_to(16592, 24.0, 734.0)
	for _wl in range(520):
		await get_tree().physics_frame
		if world.player.position.y <= 298.0:
			break
	if not await _reach("FIN-WALK", 48.0): return finish()
	_verify_edge("PATH-092", 16420, 734, 16720, 282)

	await climb(224.0, [16780.0, 16840.0])
	if not await _reach("FIN-A", 48.0): return finish()
	await press("interact")
	await climb(112.0, [16904.0, 16952.0, 17014.0])
	if not await _reach("FIN-B", 48.0): return finish()
	_verify_edge("PATH-094", 16860, 206, 17060, 94)
	await press("interact")
	await Helper.drop_through_to_y(get_tree(), world, 420.0)
	if not await _reach("FIN-C", 48.0): return finish()
	await press("interact")
	await climb(304.0, [16900.0, 16864.0, 16780.0])
	if not await _reach("FIN-WALK", 48.0): return finish()
	_verify_edge("PATH-096", 17060, 446, 16720, 282)
	await walk_to(17000)
	await Helper.drop_through_to_y(get_tree(), world, 420.0)
	await climb(304.0, [17100.0, 17145.0, 17185.0, 17220.0])
	if not await _reach("FIN-CTRL", 48.0): return finish()
	_verify_edge("PATH-098", 17060, 446, 17260, 282)
	await press("interact")
	await climb(144.0, [17340.0, 17370.0, 17385.0, 17400.0])
	if not await _reach("FIN-NICHE", 48.0): return finish()
	_verify_edge("PATH-100", 17060, 94, 17420, 126)
	await Helper.drop_through_to_y(get_tree(), world, 260.0)
	if not await _reach("FIN-REST", 48.0): return finish()
	if not await _reach("GAT-ARENA", 48.0): return finish()
	_verify_edge("PATH-102", 17340, 282, 17760, 282)
	world.player.hp = world.player.max_hp
	world.player.heal_charges = 3
	if not check(await Helper.fight_boss(get_tree(), world, "B06", 3800), "B06 Guardian defeat failed"): return finish()
	if not await _reach("GAT-GATE", 48.0): return finish()
	world.flags["GATE_DIAGNOSED"] = true
	world._apply_world_gates()
	if not await _reach("GAT-BEACON", 48.0): return finish()
	_verify_edge("PATH-104", 18040, 282, 18160, 282)

	check(verified_routes.size() == 28, "Expected all 28 late secondary routes, got %d" % verified_routes.size())
	for req_path: String in LATE_28:
		check(verified_routes.has(req_path), "Missing late secondary connection: " + req_path)

	phase = "Chapter E: All 14 Canonical V4 Checkpoints"
	print("ROUTES_LATE_PHASE:", phase)
	var ready_flags := {
		"INTRO_DONE": true, "BRIEFED": true, "TUTORIAL_DONE": true, "BRIDGE_OPEN": true,
		"WARP": true, "WARP_SCENE_SEEN": true, "MAP_ALIGNED": true, "CAMP_RECORD_SEEN": true,
		"SLUICE_OPEN": true, "WARDEN_DOWN": true, "B01_DEFEATED": true, "WORKS_POWER": true,
		"ARCHIVE_ALIGNED": true, "VAULT_SCENE_SEEN": true, "VAULT_MAP": true,
		"TOPOLOGY_ALIGNED": true, "VERAYAN_RECORD_SEEN": true, "MEMORIAL_SEEN": true,
		"RESERVOIR_STABLE": true, "RESERVOIR_RECORD_SEEN": true, "COLOSSUS_DOWN": true, "B03_DEFEATED": true,
		"P07_WEST": true, "P07_EAST": true, "KEEPER_EXPOSED": true, "KEEPER_DOWN": true, "B04_DEFEATED": true,
		"P08_SYNCED": true, "REWIND_ACQUIRED": true, "REWIND_SCENE_SEEN": true, "REWIND_TRAINED": true,
		"NALORA_FRAGMENT_SEEN": true, "FOLDS_ALIGNED": true, "FINAL_WARNING_SEEN": true,
		"ANCHORS_STABLE": true, "B06_DEFEATED": true, "GUARDIAN_SCENE_SEEN": true,
		"GATE_DIAGNOSED": true, "ENDING_SEEN": true,
	}
	await _mount(false, true, null, ready_flags)
	var world_scene := preload("res://world/continuous_world.tscn")
	for cp_id: String in world.V4_CHECKPOINTS:
		var cp_pos: Vector2 = world._landmark_pos(cp_id)
		world.player.position = cp_pos
		world.player.hp = 60.0
		await get_tree().physics_frame
		await press("interact")
		if world.checkpoint != cp_id:
			await press("interact") # Pickups at RES-DECK/FOL-LAND/FIN-WALK/FIN-REST consume first [E]
		check(world.checkpoint == cp_id and world.player.hp == world.player.max_hp, "Resting at " + cp_id + " must set checkpoint and restore HP")
		world.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
		world = world_scene.instantiate()
		world.persistence_enabled = true
		world.stories_enabled = false
		world.save_path = save_file
		get_tree().root.add_child(world)
		await get_tree().process_frame
		await get_tree().physics_frame
		if check(world.checkpoint == cp_id and world.player.position.distance_to(cp_pos) < 16.0, "Reloading canonical V4 checkpoint " + cp_id + " failed"):
			verified_checkpoints.append(cp_id)
	check(verified_checkpoints.size() == 14, "All 14 canonical V4 checkpoints must rest/save/reload cleanly, got %d" % verified_checkpoints.size())
	finish()

func finish() -> void:
	Helper.release_all()
	print("PRODUCTION_ROUTES_LATE failures=", failures, " verified_routes=", verified_routes.size(), "/28 checkpoints=", verified_checkpoints.size(), "/14 combat=", combat_checks.keys())
	get_tree().quit(1 if failures else 0)
