extends Node2D
## Shared arena geometry, shared-combat glue, and hitbox/telemetry overlay
## helper for the internal Phase VII Gameplay Development Laboratory.

const CombatResolver = preload("res://systems/combat_resolver.gd")

static func add_box(parent: Node2D, center: Vector2, size: Vector2, layer: int = 1, one_way: bool = false, tint: Color = Color("324654"), tag: String = "") -> StaticBody2D:
	var body := StaticBody2D.new()
	body.position = center
	body.collision_layer = layer
	body.collision_mask = 0
	if tag != "":
		body.name = tag
	body.set_meta("lab_size", size)
	body.set_meta("lab_oneway", one_way)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	cs.shape = rect
	cs.one_way_collision = one_way
	body.add_child(cs)
	var poly := Polygon2D.new()
	var h := size * 0.5
	poly.polygon = PackedVector2Array([-h, Vector2(h.x, -h.y), h, Vector2(-h.x, h.y)])
	poly.color = tint
	body.add_child(poly)
	if one_way:
		var rim := Line2D.new()
		rim.points = PackedVector2Array([Vector2(-h.x, -h.y + 1.0), Vector2(h.x, -h.y + 1.0)])
		rim.width = 2.0
		rim.default_color = Color("7ce8d8")
		body.add_child(rim)
	parent.add_child(body)
	return body

static func add_world_label(parent: Node2D, at: Vector2, text: String, col: Color = Color("b6d8d4"), font_size: int = 9) -> Label:
	var lbl := Label.new()
	lbl.position = at
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.modulate = col
	parent.add_child(lbl)
	return lbl

static func resolve_shot(player: CharacterBody2D, origin: Vector2, dir: Vector2, projectiles: Array) -> void:
	projectiles.append(CombatResolver.create_projectile(player, origin, dir))

static func step_projectiles(arena: Node2D, player: CharacterBody2D, actors: Array, projectiles: Array, dt: float) -> Dictionary:
	var hits := 0
	var misses := 0
	var dmg_dealt := 0.0
	var space := arena.get_world_2d().direct_space_state if arena.get_world_2d() != null else null
	for i in range(projectiles.size() - 1, -1, -1):
		var pr: Dictionary = projectiles[i]
		pr["life"] -= dt
		var prev_pos: Vector2 = pr["pos"]
		var next_pos: Vector2 = prev_pos + (pr["vel"] as Vector2) * dt
		if space != null:
			var wall_q := PhysicsRayQueryParameters2D.create(prev_pos, next_pos, 1)
			wall_q.exclude = [player.get_rid()]
			if not space.intersect_ray(wall_q).is_empty():
				misses += 1
				projectiles.remove_at(i)
				continue
		pr["pos"] = next_pos
		var hit := false
		for raw_a in actors:
			if not is_instance_valid(raw_a):
				continue
			var a := raw_a as CharacterBody2D
			if a != null and (a.get("hp") == null or float(a.get("hp")) > 0.0) and CombatResolver.actor_hit_distance(a, next_pos) < 10.0:
				var push := signf((pr["vel"] as Vector2).x) * 80.0
				var hp_before := float(a.get("hp")) if a.get("hp") != null else 0.0
				if a.has_method("hit"):
					a.call("hit", pr["dmg"], push)
				var hp_after := float(a.get("hp")) if a.get("hp") != null else 0.0
				dmg_dealt += maxf(0.0, hp_before - hp_after)
				hits += 1
				var gf := player.get_node_or_null("/root/GameFeel")
				if gf != null:
					gf.call("play_sfx", "hit")
				hit = true
				break
		if hit:
			projectiles.remove_at(i)
		elif float(pr["life"]) <= 0.0:
			misses += 1
			projectiles.remove_at(i)
	return {"hits": hits, "misses": misses, "damage": dmg_dealt}

static func resolve_blade(arena: Node2D, player: CharacterBody2D, origin: Vector2, aim_dir: Vector2, actors: Array, pogo_crystals: Array, switch_nodes: Array = []) -> Dictionary:
	var space := arena.get_world_2d().direct_space_state if arena.get_world_2d() != null else null
	var res := CombatResolver.resolve_melee(space, player, origin, aim_dir, actors, pogo_crystals, switch_nodes)
	if bool(res["pogo"]):
		player.pogo_bounce(0.0, int(player.get("_blade_swing_id")))
	if bool(res["hit"]):
		var gf := player.get_node_or_null("/root/GameFeel")
		if gf != null:
			gf.call("play_sfx", "hit")
	elif aim_dir.y > 0.5 and space != null:
		var mq := PhysicsRayQueryParameters2D.create(origin, origin + Vector2(0, 34), 1)
		mq.exclude = [player.get_rid()]
		if not space.intersect_ray(mq).is_empty():
			var gf_m := player.get_node_or_null("/root/GameFeel")
			if gf_m != null:
				gf_m.call("play_sfx", "pogo_miss")
	return res

static func draw_debug_overlay(canvas: Node2D, player: CharacterBody2D, actors: Array, show_hitboxes: bool) -> void:
	if not show_hitboxes or not is_instance_valid(player):
		return
	var ppos := player.global_position
	canvas.draw_rect(Rect2(ppos - Vector2(9, 18), Vector2(18, 36)), Color(0.28, 0.96, 0.72, 0.85), false, 1.5)
	canvas.draw_line(ppos, ppos + player.velocity * 0.08, Color("ffd970"), 1.5)
	if player.get("blade_timer") != null and float(player.get("blade_timer")) > 0.12:
		var bdir: Vector2 = player.get("blade_dir")
		var hpos: Vector2 = ppos + Vector2(0.0, -5.0) + bdir * 27.0
		canvas.draw_circle(hpos, 31.0 if bdir.y > 0.5 else 27.0, Color(0.45, 0.95, 1.0, 0.45), false, 1.5)
	var locked: Variant = player.get("locked_target")
	if is_instance_valid(locked) and locked is Node2D:
		var lp := (locked as Node2D).global_position
		var ti: Dictionary = player.get("target_info") if player.get("target_info") is Dictionary else {}
		var aim_pt: Vector2 = ti.get("target_pt", lp + Vector2(0, -4))
		var muzzle_pt: Vector2 = ti.get("muzzle", CombatResolver.muzzle_position(ppos, (aim_pt - ppos).normalized()))
		canvas.draw_circle(lp, 20.0, Color(0.98, 0.86, 0.35, 0.9), false, 1.8)
		canvas.draw_circle(muzzle_pt, 2.5, Color("76ffe6"))
		canvas.draw_line(muzzle_pt, aim_pt, Color(0.45, 0.95, 1.0, 0.45), 1.2)
	for raw_a in actors:
		if not is_instance_valid(raw_a):
			continue
		var a := raw_a as CharacterBody2D
		if a == null:
			continue
		var half := CombatResolver.actor_half_extents(a)
		canvas.draw_rect(Rect2(a.global_position - half, half * 2.0), Color(0.98, 0.44, 0.44, 0.85), false, 1.5)
		if a.has_method("sees_target"):
			var sees := bool(a.call("sees_target"))
			canvas.draw_line(a.global_position, ppos, Color("8ce896") if sees else Color(0.9, 0.4, 0.4, 0.4), 1.0)
