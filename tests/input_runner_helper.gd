extends RefCounted
## Shared physical input-driving helpers for Batch 2-4 and unified campaign runners.
## Never uses teleportation, direct flag writes, collision overrides, or synthetic boss wins.

static func release_all() -> void:
	for act: String in ["left", "right", "up", "down", "jump", "fire", "aim_right", "aim_left", "melee", "heal", "interact", "rewind", "dodge", "ui_accept"]:
		Input.action_release(act)

static func press(tree: SceneTree, action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	if action in ["rewind", "melee", "heal", "jump", "dodge"]:
		await tree.physics_frame
		await tree.physics_frame
	else:
		await tree.process_frame
		await tree.process_frame
	ev = InputEventAction.new()
	ev.action = action
	ev.pressed = false
	Input.parse_input_event(ev)
	await tree.process_frame

static func dialogue(tree: SceneTree, world: Node2D) -> void:
	for _s in range(36):
		if not world.story_sequence.busy:
			break
		await press(tree, "ui_accept")

static func walk_to(tree: SceneTree, world: Node2D, x: float, y_tol: float = 9999.0, target_y: float = 0.0, max_ticks: int = 1800) -> bool:
	var prev_x: float = world.player.position.x
	var stalled: int = 0
	var jump_frames: int = 0
	for _t in range(max_ticks):
		if world.story_sequence.busy:
			await dialogue(tree, world)
		if absf(world.player.position.x - x) < 8.0 and (y_tol > 1000.0 or absf(world.player.position.y - target_y) < y_tol):
			break
		var act := "right" if world.player.position.x < x else "left"
		Input.action_release("left" if act == "right" else "right")
		Input.action_press(act)
		await tree.physics_frame
		if absf(world.player.position.x - prev_x) < 0.25:
			stalled += 1
		else:
			stalled = 0
		prev_x = world.player.position.x
		if stalled > 6 and world.player.is_on_floor() and jump_frames == 0:
			Input.action_press("jump")
			jump_frames = 16
			stalled = 0
		if jump_frames > 0:
			jump_frames -= 1
			if jump_frames == 0:
				Input.action_release("jump")
	Input.action_release("left")
	Input.action_release("right")
	Input.action_release("jump")
	for _stop in range(8):
		await tree.physics_frame
	var x_ok := absf(world.player.position.x - x) < 24.0
	var y_ok := y_tol > 1000.0 or absf(world.player.position.y - target_y) <= y_tol
	return x_ok and y_ok

static func climb_steps_to_y(tree: SceneTree, world: Node2D, target_floor_y: float, step_xs: Array) -> void:
	for sx: float in step_xs:
		await walk_to(tree, world, sx)
		for _g in range(45):
			if world.player.is_on_floor():
				break
			await tree.physics_frame
		var feet_y: float = world.player.position.y + 18.0
		if feet_y > target_floor_y + 4.0 and world.player.is_on_floor():
			Input.action_press("jump")
			for _j in range(28):
				await tree.physics_frame
			Input.action_release("jump")
			for _land in range(60):
				await tree.physics_frame
				if world.player.is_on_floor():
					break

static func drop_through_to_y(tree: SceneTree, world: Node2D, min_y: float, max_drops: int = 12) -> bool:
	for _d in range(max_drops):
		if world.player.position.y >= min_y:
			return true
		Input.action_press("down")
		await tree.physics_frame
		await press(tree, "jump")
		for _h in range(6):
			await tree.physics_frame
		Input.action_release("down")
		for _f in range(28):
			await tree.physics_frame
			if world.player.is_on_floor() and world.player.position.y >= min_y:
				return true
	return world.player.position.y >= min_y

static func find_boss(world: Node2D, bid: String) -> CharacterBody2D:
	for raw_a in world.actors:
		if not is_instance_valid(raw_a):
			continue
		var a := raw_a as CharacterBody2D
		if a != null and a.has_method("hit") and str(a.get("boss_id")) == bid:
			return a
	return null

static func fight_boss(tree: SceneTree, world: Node2D, bid: String, max_frames: int = 3600) -> bool:
	var boss := find_boss(world, bid)
	if boss == null:
		return false
	for _tick in range(max_frames):
		if not is_instance_valid(boss) or world.flags.get(bid + "_DEFEATED", false):
			break
		if world.player.hp < 55.0 and world.player.heal_charges > 0:
			await press(tree, "heal")
		if not is_instance_valid(boss) or world.flags.get(bid + "_DEFEATED", false):
			break
		var jump_needed: bool = str(boss.get("state")) == "charge" and absf(boss.global_position.x - world.player.global_position.x) < 105.0
		for hz: Dictionary in world.hazards:
			if hz.get("kind") == "wave" and absf(hz.pos.x - world.player.position.x) < 75.0:
				jump_needed = true
		if jump_needed and world.player.is_on_floor():
			Input.action_press("jump")
			for _j in range(10):
				await tree.physics_frame
			Input.action_release("jump")
		if not is_instance_valid(boss) or world.flags.get(bid + "_DEFEATED", false):
			break
		if boss.arena_bounds.has_area() and not boss.arena_bounds.has_point(world.player.global_position):
			var center_x: float = boss.arena_bounds.get_center().x
			var back_act := "right" if world.player.global_position.x < center_x else "left"
			Input.action_release("left" if back_act == "right" else "right")
			Input.action_press(back_act)
			Input.action_release("fire")
		elif str(boss.get("state")) == "recover":
			var desired_x: float = boss.position.x - 44.0
			var dx: float = world.player.position.x - desired_x
			if absf(dx) > 12.0:
				var move_act := "right" if dx < 0.0 else "left"
				Input.action_release("left" if move_act == "right" else "right")
				Input.action_press(move_act)
			else:
				Input.action_release("left")
				Input.action_release("right")
				if world.player.facing < 0.0:
					Input.action_press("right")
			var aim_act := "aim_right" if boss.position.x >= world.player.position.x else "aim_left"
			Input.action_release("aim_left" if aim_act == "aim_right" else "aim_right")
			Input.action_press(aim_act)
			if world.player.blade_timer <= 0.0 and signf(boss.position.x - world.player.position.x) == world.player.facing:
				await press(tree, "melee")
			if not is_instance_valid(boss) or world.flags.get(bid + "_DEFEATED", false):
				break
			if world.player.energy >= 8.0 and not world.player.overheated:
				Input.action_press("fire")
			else:
				Input.action_release("fire")
		else:
			Input.action_release("fire")
			Input.action_release("aim_right")
			Input.action_release("aim_left")
			var evade_dir := 0.0
			var min_ax: float = boss.arena_bounds.position.x + 36.0 if boss.arena_bounds.has_area() else boss.position.x - 110.0
			var max_ax: float = boss.arena_bounds.end.x - 36.0 if boss.arena_bounds.has_area() else boss.position.x + 110.0
			for hz: Dictionary in world.hazards:
				if hz.get("kind") != "wave" and absf(hz.pos.x - world.player.position.x) < 42.0:
					if world.player.position.x < boss.position.x - 16.0 and world.player.position.x > min_ax:
						evade_dir = -1.0
					elif world.player.position.x < max_ax:
						evade_dir = 1.0
					break
			if evade_dir < 0.0:
				Input.action_release("right")
				Input.action_press("left")
			elif evade_dir > 0.0:
				Input.action_release("left")
				Input.action_press("right")
			else:
				Input.action_release("left")
				Input.action_release("right")
		await tree.physics_frame
	release_all()
	return world.flags.get(bid + "_DEFEATED", false)
