extends Node2D
## Shared arena geometry, combat resolution, and hitbox/telemetry overlay
## helper for the internal Phase VII Gameplay Development Laboratory.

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

static func resolve_shot(arena: Node2D, player: CharacterBody2D, origin: Vector2, dir: Vector2, actors: Array, pogo_crystals: Array, tracers: Array) -> void:
	var spd := 440.0
	var col := Color("aef9eb")
	var dist := 420.0
	match player.weapon_id:
		"WPN01":
			spd = 390.0; col = Color("f6b26b"); dist = 240.0
		"WPN02":
			spd = 720.0; col = Color("d88cff"); dist = 540.0
		"WPN03":
			spd = 480.0; col = Color("ffd970"); dist = 460.0
	var space := arena.get_world_2d().direct_space_state
	var start := origin + Vector2(dir.x * 16.0, -7.0 + dir.y * 10.0)
	var end_pt := start + dir * dist
	var wall_q := PhysicsRayQueryParameters2D.create(start, end_pt, 1)
	wall_q.exclude = [player.get_rid()]
	var wall_hit: Dictionary = space.intersect_ray(wall_q) if space != null else {}
	if not wall_hit.is_empty():
		end_pt = wall_hit.position

	var best_actor: Node2D = null
	var best_t: float = start.distance_to(end_pt)
	for raw_a in actors:
		if not is_instance_valid(raw_a):
			continue
		var a := raw_a as Node2D
		var half := Vector2(28.0, 42.0) if a.get("boss_id") != null else Vector2(18.0, 20.0)
		var rect := Rect2(a.global_position - half, half * 2.0)
		var seg := end_pt - start
		var proj := clampf((a.global_position - start).dot(dir), 0.0, best_t)
		var closest := start + dir * proj
		if rect.has_point(closest) or rect.grow(4.0).has_point(closest):
			best_t = proj
			best_actor = a
			end_pt = closest
	if best_actor != null:
		if best_actor.has_method("hit"):
			best_actor.call("hit", player.weapon_damage, signf(dir.x) * 80.0)
		var gf := player.get_node_or_null("/root/GameFeel")
		if gf != null:
			gf.call("play_sfx", "hit")
	tracers.append({"a": start, "b": end_pt, "col": col, "life": 0.12})

static func resolve_blade(arena: Node2D, player: CharacterBody2D, origin: Vector2, aim_dir: Vector2, actors: Array, pogo_crystals: Array, switch_nodes: Array = []) -> Dictionary:
	var hit_center := origin + Vector2(0.0, -5.0) + aim_dir * 26.0
	var hit_any := false
	var did_pogo := false
	var pogo_count := 0
	var enemy_hits := 0
	for c: Dictionary in pogo_crystals:
		if (c["pos"] as Vector2).distance_to(hit_center) < 34.0:
			c["flash"] = 0.25
			hit_any = true
			pogo_count += 1
			if aim_dir.y > 0.5 and not did_pogo:
				did_pogo = true
				player.pogo_bounce()
	for s_node: Dictionary in switch_nodes:
		if (s_node["pos"] as Vector2).distance_to(hit_center) < 34.0:
			s_node["triggered"] = true
			hit_any = true
	var space := arena.get_world_2d().direct_space_state
	for raw_a in actors:
		if not is_instance_valid(raw_a):
			continue
		var a := raw_a as CharacterBody2D
		if a == null:
			continue
		var half := Vector2(26.0, 40.0) if a.get("boss_id") != null else Vector2(18.0, 20.0)
		var closest := Vector2(
			clampf(hit_center.x, a.global_position.x - half.x, a.global_position.x + half.x),
			clampf(hit_center.y, a.global_position.y - half.y, a.global_position.y + half.y)
		)
		if closest.distance_to(hit_center) < 28.0:
			if space != null:
				var ray := PhysicsRayQueryParameters2D.create(origin, a.global_position, 1)
				ray.exclude = [player.get_rid(), a.get_rid()]
				if not space.intersect_ray(ray).is_empty():
					continue
			var push := signf(a.global_position.x - origin.x) * 140.0
			var dmg := 24.0 if bool(player.get("_dash_strike_active")) else 18.0
			if a.has_method("hit"):
				a.call("hit", dmg, push)
			hit_any = true
			enemy_hits += 1
			if aim_dir.y > 0.5 and not did_pogo:
				did_pogo = true
				player.pogo_bounce()
	if hit_any:
		var gf := player.get_node_or_null("/root/GameFeel")
		if gf != null:
			gf.call("play_sfx", "hit")
	return {"hit": hit_any, "pogo": did_pogo, "pogo_count": pogo_count, "enemy_hits": enemy_hits}

static func draw_debug_overlay(canvas: Node2D, player: CharacterBody2D, actors: Array, show_hitboxes: bool) -> void:
	if not show_hitboxes or not is_instance_valid(player):
		return
	var ppos := player.global_position
	canvas.draw_rect(Rect2(ppos - Vector2(9, 18), Vector2(18, 36)), Color(0.28, 0.96, 0.72, 0.85), false, 1.5)
	canvas.draw_line(ppos, ppos + player.velocity * 0.08, Color("ffd970"), 1.5)
	if player.get("blade_timer") != null and float(player.get("blade_timer")) > 0.12:
		var bdir: Vector2 = player.get("blade_dir")
		var hpos: Vector2 = ppos + Vector2(0.0, -5.0) + bdir * 26.0
		canvas.draw_circle(hpos, 26.0, Color(0.45, 0.95, 1.0, 0.45), false, 1.5)
	for raw_a in actors:
		if not is_instance_valid(raw_a):
			continue
		var a := raw_a as Node2D
		var half := Vector2(28.0, 42.0) if a.get("boss_id") != null else Vector2(16.0, 18.0)
		canvas.draw_rect(Rect2(a.global_position - half, half * 2.0), Color(0.98, 0.44, 0.44, 0.85), false, 1.5)
		if a.has_method("sees_target"):
			var sees := bool(a.call("sees_target"))
			canvas.draw_line(a.global_position, ppos, Color("8ce896") if sees else Color(0.9, 0.4, 0.4, 0.4), 1.0)
