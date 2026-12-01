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
var _route_samples: Array[Dictionary] = []
var _route_cursor: int = 0
var _motion_epoch: int = 0
var _last_sample_at := Vector2.INF
var _active_route: Dictionary = {}

func _physics_process(dt: float) -> void:
	if not is_instance_valid(world) or not is_instance_valid(world.player):
		return
	var player: CharacterBody2D = world.player
	var at: Vector2 = player.global_position
	var rewinding: bool = player.rewind.playing
	# A normal physics tick cannot travel farther than the measured speed bound.
	# Discontinuous fixture moves and checkpoint resets invalidate a route interval.
	if _last_sample_at != Vector2.INF and at.distance_to(_last_sample_at) > maxf(64.0, player.velocity.length() * dt + 24.0):
		if not rewinding:
			_motion_epoch += 1
	_last_sample_at = at
	_route_samples.append({"at":at,"frame":Engine.get_physics_frames(),"epoch":_motion_epoch,
		"jump":Input.is_action_pressed("jump") and not player.is_on_floor(),"rewind":rewinding,
		"flags":world.flags.duplicate()})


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
	_route_samples.clear()
	_route_cursor = 0
	_motion_epoch = 0
	_last_sample_at = world.player.global_position
	_active_route.clear()
	if world.player.has_signal("died"):
		world.player.died.connect(func() -> void: _motion_epoch += 1)
	await get_tree().physics_frame
	await dialogue()

func _begin_route(path_id: String, method: String = "traverse", waypoints: Array[Vector2] = []) -> void:
	_active_route = {"id":path_id,"cursor":_route_samples.size(),"method":method,"waypoints":waypoints}

static func assess_route(samples: Array[Dictionary], a: Vector2, b: Vector2, required: Array, method: String = "traverse", waypoints: Array = [], tolerance: float = 64.0) -> Dictionary:
	var result := {"ok":false,"reason":"missing endpoints","start":-1,"end":-1}
	if samples.size() < 2 or a.distance_to(b) < 16.0 or tolerance > 96.0:
		return result
	# The live end of this interval must be the destination, not an earlier visit.
	if samples[-1].at.distance_to(b) > tolerance:
		result.reason = "current route interval does not end at destination"
		return result
	var start := -1
	for i in range(samples.size()-1):
		if samples[i].at.distance_to(a) <= tolerance and samples[i].at.distance_to(b) > tolerance:
			start = i
	if start < 0:
		return result
	var epoch: int = samples[start].epoch
	var saw_jump := false
	var saw_rewind := false
	var next_waypoint := 0
	for flag: String in required:
		if not samples[start].flags.get(flag,false):
			result.reason = "prerequisite missing at route start: " + flag
			return result
	for i in range(start,samples.size()):
		var sample: Dictionary = samples[i]
		if int(sample.epoch) != epoch:
			result.reason = "teleport or respawn crossed route interval"
			return result
		if i > start and int(sample.frame) <= int(samples[i-1].frame):
			result.reason = "route frames are not strictly increasing"
			return result
		saw_jump = saw_jump or bool(sample.get("jump",false))
		saw_rewind = saw_rewind or bool(sample.get("rewind",false))
		if next_waypoint < waypoints.size() and sample.at.distance_to(waypoints[next_waypoint]) <= tolerance:
			next_waypoint += 1
	if next_waypoint != waypoints.size() or (method == "jump" and not saw_jump) or (method == "rewind" and not saw_rewind):
		result.reason = "required waypoint or traversal method missing"
		return result
	result.merge({"ok":true,"reason":"","start":start,"end":samples.size()-1},true)
	return result

func _verify_landmark_edge(path_id: String, method: String = "traverse", waypoints: Array[Vector2] = []) -> void:
	var atlas: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/continuous_world_v4.json"))
	for edge: Dictionary in atlas.edges:
		if str(edge.id) == path_id:
			var a: Vector2 = world._landmark_pos(str(edge.a))
			var b: Vector2 = world._landmark_pos(str(edge.b))
			_verify_route_interval(path_id,a,b,edge.get("requires",[]),method,waypoints,64.0)
			return
	check(false,"Unknown route ID " + path_id)

func _verify_edge(path_id: String, ax: float, ay: float, bx: float, by: float, required_flag: String = "", tol: float = 64.0) -> void:
	_verify_route_interval(path_id,Vector2(ax,ay),Vector2(bx,by),[] if required_flag.is_empty() else [required_flag],"traverse",[],tol)

func _verify_route_interval(path_id: String, a: Vector2, b: Vector2, prerequisites: Array, method: String, waypoints: Array, tolerance: float) -> void:
	var cursor := _route_cursor
	if not _active_route.is_empty():
		if not check(_active_route.id == path_id,"Route interval ID mismatch"): return
		cursor = int(_active_route.cursor)
		method = str(_active_route.method)
		waypoints = _active_route.waypoints
	var interval: Array[Dictionary] = _route_samples.slice(cursor)
	var evidence := assess_route(interval,a,b,prerequisites,method,waypoints,tolerance)
	if check(evidence.ok,"Route %s failed: %s a=%s b=%s interval=%d..%d" % [path_id,evidence.reason,a,b,cursor,_route_samples.size()]):
		verified_routes[path_id] = {"a":a,"b":b,"start_frame":interval[evidence.start].frame,
			"end_frame":interval[evidence.end].frame,"method":method,"waypoints":waypoints,"tolerance":tolerance}
	# Retain the shared endpoint only. Earlier movement is no longer eligible
	# evidence, and long route runners do not retain every flag snapshot forever.
	_route_samples = _route_samples.slice(maxi(0,_route_samples.size()-1))
	_route_cursor = 0
	_active_route.clear()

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
