extends Node
## Shared physical traversal, gate-lock assertion, and enemy state harness for route runners.

const Helper = preload("res://tests/input_runner_helper.gd")

var world: Node2D
var failures: int = 0
var phase: String = "init"
var verified_routes: Dictionary = {}
var verified_checkpoints: Array[String] = []
var combat_checks: Dictionary = {}
var save_file: String = "user://test_production_routes.json"
var _visited_points: Array[Vector2] = []

func _physics_process(_dt: float) -> void:
	if is_instance_valid(world) and is_instance_valid(world.player):
		var pos: Vector2 = world.player.global_position
		if _visited_points.is_empty() or _visited_points[-1].distance_to(pos) >= 16.0:
			_visited_points.append(pos)

func check(ok: bool, msg: String) -> bool:
	if not ok:
		failures += 1
		var at_str := str(world.player.position) if is_instance_valid(world) and is_instance_valid(world.player) else "none"
		push_error(msg + " phase=" + phase + " at=" + at_str)
	return ok

func press(action: String) -> void:
	await Helper.press(get_tree(), action)
	await dialogue()

func dialogue() -> void:
	if is_instance_valid(world) and is_instance_valid(world.story_sequence):
		await Helper.dialogue(get_tree(), world)

func walk_to(x: float, y_tol: float = 9999.0, target_y: float = 0.0, max_ticks: int = 1800) -> bool:
	return check(await Helper.walk_to(get_tree(), world, x, y_tol, target_y, max_ticks), "Walk failed toward x=" + str(x) + " y=" + str(target_y))

func climb(target_floor_y: float, step_xs: Array) -> void:
	await Helper.climb_steps_to_y(get_tree(), world, target_floor_y, step_xs)

func _mount(stories: bool = false, fresh: bool = true, spawn_at: Variant = null, initial_flags: Dictionary = {}) -> void:
	if is_instance_valid(world):
		world.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame
	if fresh:
		var dir := DirAccess.open("user://")
		if dir != null:
			var base := save_file.get_file()
			for sfx: String in ["", ".backup", ".tmp"]:
				if dir.file_exists(base + sfx):
					dir.remove(base + sfx)
	world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = true
	world.stories_enabled = stories
	world.save_path = save_file
	get_tree().root.add_child(world)
	await get_tree().process_frame
	if not initial_flags.is_empty():
		for k: String in initial_flags:
			world.flags[k] = initial_flags[k]
		world._apply_world_gates()
	if spawn_at is Vector2:
		world.player.position = spawn_at
		world.player.spawn = spawn_at
	_visited_points.clear()
	if is_instance_valid(world) and is_instance_valid(world.player):
		_visited_points.append(world.player.global_position)
	await get_tree().physics_frame
	await dialogue()

func _verify_edge(path_id: String, ax: float, ay: float, bx: float, by: float, required_flag: String = "", tol: float = 200.0) -> void:
	var a := Vector2(ax, ay)
	var b := Vector2(bx, by)
	check(a.distance_to(b) >= 16.0, "Edge " + path_id + " endpoints collapsed")
	if required_flag != "":
		check(world.flags.get(required_flag, false), "Edge " + path_id + " missing prerequisite flag " + required_flag)
	var live_pos: Vector2 = world.player.global_position if is_instance_valid(world) and is_instance_valid(world.player) else Vector2.INF
	if _visited_points.is_empty() and live_pos != Vector2.INF:
		_visited_points.append(live_pos)
	var first_a := -1
	var best_a_dist := INF
	var last_b := -1
	var best_b_dist := INF
	for i: int in range(_visited_points.size()):
		var pt := _visited_points[i]
		var da := pt.distance_to(a)
		if da < best_a_dist:
			best_a_dist = da
		if first_a == -1 and da <= tol:
			first_a = i
		var db := pt.distance_to(b)
		if db < best_b_dist:
			best_b_dist = db
		if db <= tol:
			last_b = i
	if live_pos != Vector2.INF:
		var live_db := live_pos.distance_to(b)
		if live_db < best_b_dist:
			best_b_dist = live_db
		if live_db <= tol:
			last_b = maxi(last_b, _visited_points.size())
	check(first_a != -1 and last_b != -1 and last_b >= first_a,
		"Edge %s not physically traversed a=%s (idx=%d, min_d=%.1f) -> b=%s (idx=%d, min_d=%.1f)" % [path_id, str(a), first_a, best_a_dist, str(b), last_b, best_b_dist])
	verified_routes[path_id] = {"a": a, "b": b, "min_a_dist": best_a_dist, "min_b_dist": best_b_dist, "samples": _visited_points.size()}

func _reach(lm_id: String, y_tol: float = 48.0, max_ticks: int = 1800) -> bool:
	var target: Vector2 = world._landmark_pos(lm_id)
	return check(await Helper.walk_to(get_tree(), world, target.x, y_tol, target.y, max_ticks), "Failed reaching landmark " + lm_id + " " + str(target))

func _gate_locked(gate: StaticBody2D) -> bool:
	return is_instance_valid(gate) and not gate.get_child(0).disabled

func _gate_open(gate: StaticBody2D) -> bool:
	return is_instance_valid(gate) and gate.get_child(0).disabled

func _find_enemy(token: String) -> CharacterBody2D:
	for raw_a in world.actors:
		if not is_instance_valid(raw_a):
			continue
		var a := raw_a as CharacterBody2D
		if a != null and str(a.get("token")) == token:
			return a
	return null

func _exercise_enemy_states(token: String, archetype: String) -> void:
	var e := _find_enemy(token)
	if not check(e != null, "Expected live enemy " + token + " (" + archetype + ")"):
		return
	var seen := {"tell": false, "attack": false, "recover": false, "hurt": false, "deflect": false}
	world.player.position = e.position + Vector2(-72.0 if e.position.x > 11000.0 else 72.0, 0.0)
	world.player.hp = world.player.max_hp
	world.player.energy = world.player.capacity
	for _f in range(260):
		await get_tree().physics_frame
		if not is_instance_valid(e):
			break
		var st := str(e.get("state"))
		if st == "tell":
			seen["tell"] = true
		elif st in ["attack", "lunge"] or float(e.get("_attack_anim_timer")) > 0.0:
			seen["attack"] = true
		elif st == "recover":
			seen["recover"] = true
		if archetype == "E06" and st != "recover" and float(e.get("_deflect_flash")) <= 0.0:
			world.player.position = e.position + Vector2(-24.0, 0.0)
			world.player.facing = 1.0
			await Helper.press(get_tree(), "melee")
			for _df in range(6):
				await get_tree().physics_frame
				if not is_instance_valid(e) or float(e.get("_deflect_flash")) > 0.0:
					seen["deflect"] = true
					break
		if is_instance_valid(e) and float(e.get("_deflect_flash")) > 0.0:
			seen["deflect"] = true
		if seen["tell"] and seen["attack"] and seen["recover"] and (archetype != "E06" or seen["deflect"]):
			break
	if is_instance_valid(e):
		for _k in range(180):
			if not is_instance_valid(e):
				break
			world.player.hp = world.player.max_hp
			if archetype == "E06" and str(e.get("state")) != "recover":
				await get_tree().physics_frame
				continue
			world.player.position = e.position + Vector2(-24.0, 0.0)
			world.player.facing = 1.0
			await Helper.press(get_tree(), "melee")
			for _hf in range(8):
				await get_tree().physics_frame
				if not is_instance_valid(e) or float(e.get("hurt_flash")) > 0.0:
					seen["hurt"] = true
			if archetype == "E04" and is_instance_valid(e):
				world.player.position = e.position + Vector2(-60.0, 0.0)
				world.player.facing = 1.0
				Input.action_press("aim_right")
				await Helper.press(get_tree(), "fire")
				Input.action_release("aim_right")
	check(seen["tell"] and seen["attack"], archetype + " live tell & attack states observed: " + str(seen))
	check(seen["recover"], archetype + " live recover state observed: " + str(seen))
	check(seen["hurt"] or not is_instance_valid(e), archetype + " live hurt/defeat observed: " + str(seen))
	if archetype == "E06":
		check(seen["deflect"], "E06 frontal shield deflect observed: " + str(seen))
	combat_checks[archetype] = seen

func _do_rewind() -> void:
	await Helper.press(get_tree(), "rewind")
	for _f in range(70):
		await get_tree().physics_frame
		if not world.player.rewind.playing:
			break
	await get_tree().process_frame
