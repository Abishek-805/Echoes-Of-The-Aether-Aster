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
	if root.get_node_or_null("PlatformInput") == null:
		var pi: Node = load("res://systems/platform_input.gd").new()
		pi.name = "PlatformInput"
		root.add_child(pi)
	if root.get_node_or_null("GameFeel") == null:
		var gf: Node = load("res://systems/game_feel.gd").new()
		gf.name = "GameFeel"
		root.add_child(gf)

	# 1. Verify SliceSave semantic backup protection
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
	root.add_child(world)
	await physics_frame
	await physics_frame

	check(world.solid_tiles.get_used_cells().size() > 800, "Solid TileMapLayer must be populated across 16 regions")
	check(world.oneway_tiles.get_used_cells().size() > 40, "One-way TileMapLayer must be populated")
	check(world.actors.size() >= 10, "Continuous world must spawn enemies and all 6 bosses")
	check(world.lifts.size() == 2, "Continuous world must spawn both moving maintenance lifts")

	var p: CharacterBody2D = world.player
	for _i in range(40):
		await physics_frame
	check(p.is_on_floor(), "Aster must land on Guild Town solid tiles")

	# 3. Verify directional pogo bounce off Brook Crossing Pogo Crystal
	var crystal_pos: Vector2 = world.pogo_crystals[0]["pos"]
	p.position = crystal_pos + Vector2(0.0, -24.0)
	p.velocity = Vector2(0.0, 40.0)
	await physics_frame
	Input.action_press("down")
	Input.action_press("melee")
	var bounced := false
	for _f in range(3):
		await physics_frame
		if p.velocity.y < -250.0:
			bounced = true
			break
	Input.action_release("melee")
	Input.action_release("down")
	check(bounced, "Down-slash on Pogo Crystal must bounce Aster upward; vy=%s" % p.velocity.y)

	# 4. Verify persistent non-farmable crate break
	var crate_count_before: int = world.crates.size()
	var crate_id: String = world.crates[0]["id"]
	world.crates[0]["hp"] = 1
	p.blade_timer = 0.0
	p.position = world.crates[0]["pos"] + Vector2(-24.0, 0.0)
	p.facing = 1.0
	await physics_frame
	Input.action_press("melee")
	for _f in range(3):
		await physics_frame
	Input.action_release("melee")
	check(world.crates.size() == crate_count_before - 1 and world.flags.get(crate_id, false), "Breaking crate must set persistent flag " + crate_id)

	# 5. Verify Sanctuary Bench, bridge valve, and vertical explored_cells
	p.hp = 50.0
	p.heal_charges = 1
	p.position = world.LANDMARKS["TOW-MEM"]["pos"]
	await physics_frame
	world._interact()
	check(p.hp == p.max_hp and p.heal_charges == 3, "Sanctuary Bench must restore HP and heal charges")

	p.position = Vector2(1560.0, 282.0)
	await physics_frame
	world._interact()
	check(world.flags.get("BRIDGE_OPEN", false), "Brook Bridge valve must open bridge and maintenance gate")

	p.position = Vector2(3100.0, -98.0)
	await process_frame
	p.position = Vector2(16000.0, 922.0)
	await process_frame
	check(world.explored_cells.size() >= 2, "ExploredTerrainMap must record multi-elevation world cells")

	print("CONTINUOUS_WORLD_CONTRACT failures=", failures)
	quit(1 if failures else 0)
