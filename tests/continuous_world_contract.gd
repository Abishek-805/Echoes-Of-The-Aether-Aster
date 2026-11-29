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
	for suffix in ["", ".backup", ".tmp"]:
		if FileAccess.file_exists(world.save_path+suffix): DirAccess.remove_absolute(world.save_path+suffix)
	print("CONTINUOUS_WORLD_CONTRACT failures=", failures)
	quit(1 if failures else 0)
