extends SceneTree
## Audits all 105 V4 canonical connections from data/world_phase4_blueprint.json against continuous_world.gd:
## validates both endpoints exist in runtime landmarks, gated progression edges enforce closed -> open transitions,
## and PATH-078 / PATH-086 use physical lift/viaduct infrastructure without instant player teleportation.

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)

func _has_landmark(world: Node2D, id: String) -> bool:
	for lm_dict: Dictionary in [
		world.LANDMARKS,
		world.RegionsExt.EXTRA_LANDMARKS,
		world.AncientBuilder.BATCH3_LANDMARKS,
		world.FinaleBuilder.BATCH4_LANDMARKS,
	]:
		if lm_dict.has(id):
			return true
	return false

func _run() -> void:
	var bp_raw := FileAccess.get_file_as_string("res://data/world_phase4_blueprint.json")
	var bp: Dictionary = JSON.parse_string(bp_raw)
	var connections: Array = bp.get("connections", [])
	check(connections.size() == 105, "Expected 105 canonical connections in blueprint, got %d" % connections.size())

	var packed := load("res://world/continuous_world.tscn") as PackedScene
	var world: Node2D = packed.instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	root.add_child(world)
	await process_frame

	for edge: Dictionary in connections:
		var a := str(edge.get("a", ""))
		var b := str(edge.get("b", ""))
		check(_has_landmark(world, a) and _has_landmark(world, b), "%s missing endpoint landmark (%s <-> %s)" % [edge.get("id", ""), a, b])
		var pos_a: Vector2 = world._landmark_pos(a)
		var pos_b: Vector2 = world._landmark_pos(b)
		check(pos_a != pos_b, "%s collapsed endpoints at %s" % [edge.get("id", ""), str(pos_a)])

	# Verify physical lifts & tunnels exist for PATH-078 & PATH-086 (no instant teleportation)
	var lift_tags: Array[String] = []
	for lf: Dictionary in world.lifts:
		lift_tags.append(str(lf.get("tag", "")))
	for req_tag: String in ["path078_shaft", "path078_rail", "path086_west", "path086_rail", "path086_east"]:
		check(lift_tags.has(req_tag), "Missing physical maintenance lift/rail tag: " + req_tag)
	var b34_src := FileAccess.get_file_as_string("res://world/authored/batch34_mechanisms.gd")
	check(b34_src.find("p.position = PATH078") == -1 and b34_src.find("p.position = PATH086") == -1, "BUG-402: PATH-078 and PATH-086 must not assign p.position directly")

	# Verify gated locks start sealed and unlock cleanly once prerequisites are satisfied
	world.flags.clear()
	world._apply_world_gates()
	await process_frame
	check(not world._b3.path078_shaft_gate.get_child(0).disabled and not world._b3.path078_east_gate.get_child(0).disabled, "PATH-078 shaft/tunnel must start sealed")
	check(not world._b3.path086_west_gate.get_child(0).disabled and not world._b3.path086_east_gate.get_child(0).disabled, "PATH-086 viaduct shafts must start sealed")

	world.flags["RESERVOIR_STABLE"] = true
	world.flags["OVERFLOW_ISOLATED"] = true
	world.flags["REWIND_TRAINED"] = true
	world.flags["SHELF_OPEN"] = true
	world.flags["ARCHIVE_RETURN"] = true
	world._apply_world_gates()
	await process_frame
	check(world._b3.path078_shaft_gate.get_child(0).disabled and world._b3.path078_east_gate.get_child(0).disabled, "PATH-078 must unlock when RESERVOIR_STABLE & OVERFLOW_ISOLATED")
	check(world._b3.path086_west_gate.get_child(0).disabled and world._b3.path086_east_gate.get_child(0).disabled, "PATH-086 must unlock when REWIND_TRAINED & SHELF_OPEN & ARCHIVE_RETURN")

	world.queue_free()
	await process_frame
	print("NETWORK_PATHS_CONTRACT failures=", failures, " paths=", connections.size())
	quit(1 if failures else 0)
