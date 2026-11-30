extends SceneTree

const Save = preload("res://systems/slice_save.gd")
var failures: int = 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	var production_path := "user://aster_continuous_v2.json"
	var production_existed := FileAccess.file_exists(production_path)
	var production_hash := FileAccess.get_sha256(production_path) if production_existed else ""
	if root.get_node_or_null("PlatformInput") == null:
		var pi: Node = load("res://systems/platform_input.gd").new()
		pi.name = "PlatformInput"
		root.add_child(pi)
	if root.get_node_or_null("GameFeel") == null:
		var gf: Node = load("res://systems/game_feel.gd").new()
		gf.name = "GameFeel"
		root.add_child(gf)

	# 1. Semantic save backup protection
	var test_save := "user://test_semantic_save.json"
	Save.write_state({"hp": 100.0, "energy": 60.0, "checkpoint": "TOW-MEM", "flags": {}}, test_save)
	Save.write_state({"hp": 80.0, "energy": 40.0, "checkpoint": "OUT-AQUA", "flags": {}}, test_save)
	var bad_file := FileAccess.open(test_save, FileAccess.WRITE)
	bad_file.store_string(JSON.stringify({"version": 1, "state": {"hp": -50.0, "energy": 10.0, "checkpoint": "TOW-MEM"}}))
	bad_file.close()
	Save.write_state({"hp": 90.0, "energy": 50.0, "checkpoint": "TOW-MEM", "flags": {}}, test_save)
	var backup_txt := FileAccess.get_file_as_string(test_save + ".backup")
	check(backup_txt.find("-50") == -1, "Semantic save guard must not overwrite .backup with invalid hp=-50 primary")

	# 2. Load Continuous World
	var packed := load("res://world/continuous_world.tscn") as PackedScene
	var world: Node2D = packed.instantiate()
	world.persistence_enabled = false
	world.save_path = "user://test_continuous_world_contract.json"
	world.stories_enabled = false
	root.add_child(world)
	await physics_frame
	await physics_frame

	var p: CharacterBody2D = world.player
	check(str(p.get_meta("rewind_domain_id", "")) == "eldara-veraya-continuous", "P2-018: Rewind domain must be eldara-veraya-continuous")
	check(world.BENCHES.size() == 14, "P2-019: All 14 Sanctuary Benches must be registered")

	# P2-001: No solid wall blocking X=12800
	var space := world.get_world_2d().direct_space_state
	var ray_12800 := PhysicsRayQueryParameters2D.create(Vector2(12700, 240), Vector2(12900, 240), 1)
	check(space.intersect_ray(ray_12800).is_empty(), "P2-001: Route at X=12800 must be open, not blocked by solid wall")

	# P2-002 / P2-003 / P2-004: B04 & Rewind Pedestal in Rewind Sanctuary, gated on B04
	var b04_found := false
	var b06_node: CharacterBody2D = null
	for a: CharacterBody2D in world.actors:
		if is_instance_valid(a) and a.get("boss_id") == "B04":
			b04_found = a.position.x > 15000.0 and a.position.y < 400.0
		if is_instance_valid(a) and a.get("boss_id") == "B06":
			b06_node = a
	check(b04_found, "P2-004: Reliquary Keeper B04 must be in Rewind Sanctuary (x>15000, y<400)")
	var rewind_pk: Dictionary = {}
	for pk: Dictionary in world.pickups:
		if pk["kind"] == "rewind":
			rewind_pk = pk
	check(not rewind_pk.is_empty() and rewind_pk["pos"].x > 15000.0, "P2-002: Rewind Pedestal must be in Rewind Sanctuary")
	p.position = rewind_pk["pos"]
	await physics_frame
	world._interact()
	check(not world.flags.get("REWIND_ACQUIRED", false), "P2-003: Rewind must remain sealed until B04 is defeated")

	# P2-007: Remote boss B06 must stay inactive when Aster is at Guild Town
	p.position = Vector2(120.0, 282.0)
	for _i in range(70):
		await physics_frame
	check(b06_node != null and b06_node.state == "guard" and world.hazards.is_empty(), "P2-007: Remote boss B06 must not attack when Aster is in Guild Town")

	# P2-010: Sluice puzzle requires all 3 distinct plinths
	p.position = world.SLUICE_PLINTHS[0]
	await physics_frame
	world._interact()
	world._interact()
	world._interact()
	check(not world.flags.get("SLUICE_OPEN", false), "P2-010: Pressing E 3x at one plinth must not solve Sluice")
	p.position = world.SLUICE_PLINTHS[1]
	await physics_frame
	world._interact()
	p.position = world.SLUICE_PLINTHS[2]
	await physics_frame
	world._interact()
	check(world.flags.get("SLUICE_OPEN", false), "P2-010: Lighting all 3 physical Sluice plinths must open Sluice")

	# P2-011: Projectile stops against solid terrain wall
	world.projectiles.clear()
	world._on_player_shot(Vector2(30.0, 280.0), Vector2(-1.0, 0.0))
	for _i in range(10):
		await physics_frame
	check(world.projectiles.is_empty(), "P2-011: Projectile fired into left wall must collide and despawn")

	# P2-013: Distinct hazard types preserve kind & geometry
	world.hazards.clear()
	world._spawn_hazard(Vector2(500, 280), "beam", 0.5, 20.0)
	world._spawn_hazard(Vector2(600, 280), "pool", 0.5, 20.0)
	check(world.hazards.size() == 2 and world.hazards[0]["kind"] == "beam" and world.hazards[1]["kind"] == "pool" and world.hazards[0]["radius"] != world.hazards[1]["radius"], "P2-013: Boss hazards must preserve distinct kind and geometry")

	# P2-008 / P2-015: Pending Echoes, heal_charges, rewind_cooldown persist
	world.persistence_enabled = true
	world.pending_echoes["TEST-ECHO-01"] = Vector2(2400.0, 282.0)
	p.heal_charges = 2
	p.rewind.cooldown = 5.5
	world._save_progress()
	world.pending_echoes.clear()
	p.heal_charges = 3
	p.rewind.cooldown = 0.0
	world._load_progress()
	check(world.pending_echoes.has("TEST-ECHO-01") and p.heal_charges == 2 and is_equal_approx(p.rewind.cooldown, 5.5), "P2-008/P2-015: Pending Echoes, heal_charges, and rewind_cooldown must persist across save/load")

	check(FileAccess.file_exists(production_path)==production_existed and (not production_existed or FileAccess.get_sha256(production_path)==production_hash),"Contract must not modify the production save")

	# P4-001: GATE_DIAGNOSED must NOT be set when player first approaches gate without defeating B06
	world.flags.erase("B06_DEFEATED")
	world.flags.erase("GATE_DIAGNOSED")
	p.position = Vector2(18160.0, 282.0)
	await physics_frame
	world._interact()
	check(not world.flags.get("GATE_DIAGNOSED",false), "P4-001: GATE_DIAGNOSED must not be set before B06 defeated")

	# P4-002: Survey Camp P02 map reconstruction requires plotting both geographical sightlines before board commit
	world.flags.erase("MAP_ALIGNED")
	world.flags.erase("SIGHT_BELL")
	world.flags.erase("SIGHT_ROCK")
	world.flags.erase("ARCHIVE_ALIGNED")
	p.position = world.CAM_BOARD_POS
	await physics_frame
	world._interact()
	check(not world.flags.get("MAP_ALIGNED",false), "P4-002: Survey board must not align map before Bell & Split Rock sightlines are plotted")
	for s: Dictionary in world.CAM_SIGHTINGS:
		p.position = s.pos
		await physics_frame
		world._interact()
	p.position = world.CAM_BOARD_POS
	await physics_frame
	world._interact()
	check(world.flags.get("MAP_ALIGNED",false) and not world.flags.get("GOT_MAP03",false), "P4-002: Plotting sightlines then committing board must grant MAP_ALIGNED without leaking optional M04 MAP03")
	p.position = world.M04_LOST_PACK_POS
	await physics_frame
	world._interact()
	check(world.flags.get("M04_PACK_FOUND",false) and world.flags.get("GOT_MAP03",false), "P4-002: Inspecting Lost Survey Pack (M04) must grant M04_PACK_FOUND and GOT_MAP03")

	# P4-002b: Survey Vault plates require Receiver -> Archive -> Anchor order and reset on wrong order
	world._vault_plate_step = 0
	p.position = world.SURVEY_VAULT_PLATES[1]
	await physics_frame
	world._interact()
	check(world._vault_plate_step == 0 and not world.flags.get("ARCHIVE_ALIGNED",false), "P4-002b: Wrong plate order must reset sequence")
	for vp: Vector2 in world.SURVEY_VAULT_PLATES:
		p.position = vp
		await physics_frame
		world._interact()
	check(world.flags.get("ARCHIVE_ALIGNED",false), "P4-002b: Receiver->Archive->Anchor order must set ARCHIVE_ALIGNED")

	# P4-003: Real P09 Return-Path Terrace Layer-5 Rewind shutter traversal (not 3 independent pedestals)
	var Batch34 = load("res://world/authored/batch34_mechanisms.gd")
	world.flags["REWIND_ACQUIRED"] = true
	world.flags["SLUICE_OPEN"] = true
	world.flags["VAULT_MAP"] = true
	world.flags["RESERVOIR_STABLE"] = true
	p.rewind_unlocked = true
	world.flags.erase("REWIND_TRAINED")
	world.rewind_trials.erase("P09")
	p.rewind.clear_history(p)
	p.set_physics_process(true)
	# Insufficient EE check (energy=10 < rewind_cost=25) & closed shutter check
	p.position = Batch34.P09_PAD_POS
	for _r in range(18):
		p.rewind.record(p, 0.016)
	p.position = Batch34.P09_SWITCH_POS
	await physics_frame
	world._interact()
	await physics_frame
	check(bool(world.rewind_trials.get("P09", {}).get("switch_on", false)) and not world._b4.p09_shutter.get_child(0).disabled, "P4-003: Activating P09 switch must close Layer-5 shutter")
	p.energy = 10.0
	check(not p.rewind.begin(p) and not world.flags.get("REWIND_TRAINED", false), "P4-003: Rewind must refuse when EE < 25")
	# Reset lane refills EE and reopens shutter
	p.position = Batch34.P09_WEST_RESET_POS
	await physics_frame
	world._interact()
	check(not bool(world.rewind_trials.get("P09", {}).get("switch_on", false)) and p.energy >= 28.0, "P4-003: Reset terminal must clear switch and restore EE")
	# Real recorded walk from Pad -> Switch -> close shutter -> real Echo Rewind [F] through Layer-5 shutter
	p.rewind.clear_history(p)
	p.position = Batch34.P09_PAD_POS
	await physics_frame
	for step_i in range(22):
		p.position = Batch34.P09_PAD_POS.lerp(Batch34.P09_SWITCH_POS, float(step_i) / 21.0)
		p.rewind.record(p, 0.05)
	p.position = Batch34.P09_SWITCH_POS
	await physics_frame
	world._interact()
	check(bool(world.rewind_trials.get("P09", {}).get("switch_on", false)), "P4-003: P09 switch must arm and close shutter")
	check(p.rewind.begin(p), "P4-003: Real Echo Rewind must begin once EE >= 25 and history valid")
	for _t in range(60):
		await physics_frame
		if not p.rewind.playing:
			break
	Batch34.update_tick(world)
	check(world.flags.get("REWIND_TRAINED", false) and world._b4.p09_shutter.get_child(0).disabled, "P4-003: Rewinding across closed Layer-5 shutter must grant REWIND_TRAINED and open shutter")
	p.set_physics_process(false)

	# P4-004: All 6 bosses (B01..B06 with AnimatedSprite2D), all E01..E08 archetypes and V01..V04 variants mount sprites cleanly
	var found_variants: Array[String] = []
	var found_archetypes: Array[String] = []
	for a: CharacterBody2D in world.actors:
		if a.get("archetype") != null:
			var arch := str(a.get("archetype"))
			if not found_archetypes.has(arch):
				found_archetypes.append(arch)
			check(is_instance_valid(a.get("art")), "P4-004: Enemy %s (%s) must mount AnimatedSprite2D sprite sheet" % [str(a.get("token")), arch])
		if a.get("variant_id") != null and not str(a.get("variant_id")).is_empty():
			found_variants.append(str(a.get("variant_id")))
			check(is_instance_valid(a.get("art")), "P4-004: Variant %s must mount AnimatedSprite2D sprite sheet" % str(a.get("variant_id")))
			a.queue_redraw()
	for eid in ["E01", "E02", "E03", "E04", "E05", "E06", "E07", "E08"]:
		check(found_archetypes.has(eid), "P4-004: Canonical enemy archetype missing: " + eid)
	for vid in ["V01", "V02", "V03", "V04"]:
		check(found_variants.has(vid), "P4-004: Canonical enemy variant missing: " + vid)
	var found_bosses: Array[String] = []
	for bid in ["B01","B02","B03","B04","B05","B06"]:
		for boss: CharacterBody2D in world.actors:
			if boss.has_method("hit") and boss.get("boss_id") == bid:
				found_bosses.append(bid)
				check(is_instance_valid(boss.get("art")), "P4-004: Boss %s must mount dedicated AnimatedSprite2D" % bid)
				boss.queue_redraw()
				await process_frame
	check(found_bosses.size() == 6, "P4-004: All 6 bosses must spawn and draw without error")

	# P4-005: Ordered Sluice P01 reset on out-of-order + Batch 2 P03 Relay & M05/M06/M08 shortcuts
	world.flags.erase("SLUICE_OPEN")
	world._sluice_conductors.fill(false)
	p.position = world.SLUICE_PLINTHS[1]
	await physics_frame
	world._interact()
	check(not world._sluice_conductors[1] and not world.flags.get("SLUICE_OPEN",false), "P4-005: Operating Bell Feeder before Root Arch must reset P01 sequence")
	world.flags["SLUICE_OPEN"] = true
	world.flags["B01_DEFEATED"] = true
	p.position = world.WORKS_ARCHIVE_SPUR
	await physics_frame
	world._interact()
	check(world._works_step == 0 and not world.flags.get("WORKS_POWER",false), "P4-006: Dead Archive Spur in P03 must reset relay without unlocking Works")
	for wp: Vector2 in world.WORKS_RELAY_NODES:
		p.position = wp
		await physics_frame
		world._interact()
	check(world.flags.get("WORKS_POWER",false) and not world._works_door.visible, "P4-006: Valid P03 routing must energize Works and open Foundry door")
	p.position = world.M05_SPILLWAY_POS
	await physics_frame
	world._interact()
	p.position = world.M06_GARDEN_VALVE_POS
	await physics_frame
	world._interact()
	p.position = world.M08_LOFT_RELAY_POS
	await physics_frame
	world._interact()
	check(world.flags.get("SPILL_OPEN",false) and world.flags.get("GARDEN_RESTORED",false) and world.flags.get("LOFT_RELAY",false), "P4-006: M05/M06/M08 mechanisms must grant shortcut states")
	check(not world._spillway_gate.visible and not world._underroot_gate.visible and not world._loft_rail_gate.visible, "P4-006: Shortcut gates PATH-035/040/049 must open once unlocked")

	# P4-007: Early-world optional M02 (MAP01/BP01), M03 (DAWN02/MAP02), AR01..03, DAWN01..03, MEM01 & LAST_SURVEY / HUNTERS_RETURN
	p.position = Batch34.M02_SPUR_POS
	await physics_frame
	world._interact()
	check(world._m02_step == 0 and not world.flags.get("M02_CACHE_OPEN", false), "P4-007: Dead Archive Spur in M02 must reset locally")
	var pre_cool: float = p.weapon_cooling
	for mp: Vector2 in Batch34.M02_NODES:
		p.position = mp
		await physics_frame
		world._interact()
	check(world.flags.get("M02_CACHE_OPEN", false) and world.flags.get("GOT_MAP01", false) and world.flags.get("BP01", false) and p.weapon_cooling > pre_cool, "P4-007: M02 cache must grant MAP01, BP01 and cooling boost")
	p.position = Batch34.M03_DECOY_POS
	await physics_frame
	world._interact()
	check(world._m03_step == 0 and not world.flags.get("M03_BLIND_FOUND", false), "P4-007: M03 false trail decoy must reset trail")
	for tp: Vector2 in Batch34.M03_TAGS:
		p.position = tp
		await physics_frame
		world._interact()
	check(world.flags.get("M03_BLIND_FOUND", false) and world.flags.get("GOT_DAWN02", false) and world.flags.get("GOT_MAP02", false), "P4-007: M03 trail must grant DAWN02 & MAP02")
	for pk_pos: Vector2 in [Vector2(760, 48), Vector2(1040, 416), Vector2(1940, 384), Vector2(2860, 282), Vector2(4760, 282), Vector2(4960, 282)]:
		p.position = pk_pos
		await physics_frame
		world._interact()
	check(world.flags.get("GOT_AR01", false) and world.flags.get("GOT_DAWN01", false) and world.flags.get("GOT_MEM01", false) and world.flags.get("GOT_AR02", false) and world.flags.get("GOT_DAWN03", false) and world.flags.get("GOT_AR03", false), "P4-007: Early-world continuous pickups must collect cleanly")
	world.flags["GOT_DAWN04"] = true
	world.flags["GOT_DAWN05"] = true
	world.flags["GOT_DAWN06"] = true
	world.flags["GOT_DAWN07"] = true
	world.flags["GOT_DAWN08"] = true
	Batch34.sync_side_stories(world)
	check(world.flags.get("SIDE_HUNTERS_RETURN_DONE", false) and world.flags.get("SIDE_LAST_SURVEY_DONE", false), "P4-007: HUNTERS_RETURN and LAST_SURVEY must complete dynamically in continuous world")

	for suffix in ["", ".backup", ".tmp"]:
		if FileAccess.file_exists(world.save_path+suffix): DirAccess.remove_absolute(world.save_path+suffix)
	print("CONTINUOUS_WORLD_CONTRACT failures=", failures)
	quit(1 if failures else 0)
