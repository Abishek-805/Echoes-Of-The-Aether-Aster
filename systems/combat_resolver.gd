extends RefCounted
## Shared Phase VII-A Combat, Projectile, Auto-Targeting & Pogo Resolution module.
## Used identically by both production worlds (`continuous_world.gd`) and the
## Gameplay Development Laboratory (`dev_lab_hub.gd`) so hitboxes, projectile speeds,
## weapon ranges, line-of-sight checks, and pogo bounces never diverge.

const WEAPON_PROJECTILE_SPECS := {
	"RIF01": {"speed": 440.0, "radius": 3.5, "color": Color("aef9eb"), "life": 0.90},
	"WPN01": {"speed": 390.0, "radius": 3.0, "color": Color("f6b26b"), "life": 0.52},
	"WPN02": {"speed": 720.0, "radius": 4.2, "color": Color("d88cff"), "life": 0.85},
	"WPN03": {"speed": 480.0, "radius": 4.5, "color": Color("ffd970"), "life": 1.05},
}

static func weapon_range(weapon_id: String) -> float:
	var spec: Dictionary = WEAPON_PROJECTILE_SPECS.get(weapon_id, WEAPON_PROJECTILE_SPECS["RIF01"])
	return float(spec["speed"]) * float(spec["life"])

static func muzzle_position(origin: Vector2, dir: Vector2) -> Vector2:
	var n := dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	return origin + Vector2(n.x * 16.0, -7.0 + n.y * 10.0)

static func resolve_muzzle_and_aim(origin: Vector2, target_pos: Vector2) -> Dictionary:
	## Solves barrel muzzle position -> target ray iteratively so close-range and vertical
	## shots never offset from the player body center instead of the weapon barrel.
	var shoulder := origin + Vector2(0.0, -5.0)
	var rough_dir := (target_pos - shoulder)
	rough_dir = rough_dir.normalized() if rough_dir.length_squared() > 0.001 else Vector2.RIGHT
	var muzzle := muzzle_position(origin, rough_dir)
	var to_t := target_pos - muzzle
	var aim_dir := to_t.normalized() if to_t.length_squared() > 0.001 else rough_dir
	muzzle = muzzle_position(origin, aim_dir)
	to_t = target_pos - muzzle
	aim_dir = to_t.normalized() if to_t.length_squared() > 0.001 else aim_dir
	return {"muzzle": muzzle, "aim_dir": aim_dir, "dist": muzzle.distance_to(target_pos)}

static func _predicted_target_point(
	space: PhysicsDirectSpaceState2D,
	player: CharacterBody2D,
	a: CharacterBody2D,
	base_tpos: Vector2,
	proj_speed: float,
	lead_moving: bool
) -> Vector2:
	if not lead_moving or a.velocity.length_squared() < 25.0 or proj_speed <= 1.0:
		return base_tpos
	var dist := player.global_position.distance_to(base_tpos)
	var t_lead := clampf(dist / proj_speed, 0.0, 0.28)
	var pred := base_tpos + a.velocity * t_lead
	var excludes: Array[RID] = [player.get_rid(), a.get_rid()]
	if has_line_of_sight(space, base_tpos, pred, excludes):
		return pred
	return base_tpos

static func actor_half_extents(a: CharacterBody2D) -> Vector2:
	return Vector2(26.0, 40.0) if a.get("boss_id") != null else Vector2(16.0, 18.0)

static func actor_hit_distance(a: CharacterBody2D, pt: Vector2) -> float:
	var half := actor_half_extents(a)
	var closest := Vector2(
		clampf(pt.x, a.global_position.x - half.x, a.global_position.x + half.x),
		clampf(pt.y, a.global_position.y - half.y, a.global_position.y + half.y)
	)
	return closest.distance_to(pt)

static func has_line_of_sight(space: PhysicsDirectSpaceState2D, from_pt: Vector2, to_pt: Vector2, excludes: Array[RID]) -> bool:
	if space == null:
		return true
	var ray := PhysicsRayQueryParameters2D.create(from_pt, to_pt, 1)
	ray.exclude = excludes
	return space.intersect_ray(ray).is_empty()

static func _enemy_priority(a: CharacterBody2D) -> float:
	if a.get("boss_id") != null:
		return 1.0
	var arch := str(a.get("archetype")) if a.get("archetype") != null else ""
	if arch in ["E04", "V03", "E05", "E06"]:
		return 0.85
	if arch in ["E07", "E08", "V04"]:
		return 0.78
	return 0.6

static func select_ranged_target(
	space: PhysicsDirectSpaceState2D,
	player: CharacterBody2D,
	actors: Array,
	preferred_dir: Vector2,
	current_lock: Variant = null,
	allow_off_axis: bool = true,
	lead_moving: bool = true
) -> Dictionary:
	## Evaluates visible, alive candidates within equipped weapon range via:
	## S = 0.45*D + 0.30*A + 0.15*P + 0.10*L
	## Checks LOS using each candidate's actual barrel muzzle and computes true muzzle-to-target aim_dir.
	var lock_actor: CharacterBody2D = (current_lock as CharacterBody2D) if (current_lock != null and is_instance_valid(current_lock)) else null
	var wid := str(player.get("weapon_id"))
	var w_spec: Dictionary = WEAPON_PROJECTILE_SPECS.get(wid, WEAPON_PROJECTILE_SPECS["RIF01"])
	var proj_speed := float(w_spec["speed"])
	var w_range := weapon_range(wid)
	var ideal_range := clampf(w_range * 0.45, 70.0, 220.0)
	var aim_ref := preferred_dir.normalized() if preferred_dir.length_squared() > 0.01 else Vector2(float(player.get("facing")), 0.0)
	var ppos := player.global_position
	var shoulder := ppos + Vector2(0.0, -5.0)
	var best_actor: CharacterBody2D = null
	var best_score: float = -1.0
	var best_metrics: Dictionary = {}
	var lock_score: float = -1.0
	var candidates: Array[Dictionary] = []
	var alive_count: int = 0
	var in_range_count: int = 0
	var coarse_limit_sq: float = (w_range + 48.0) * (w_range + 48.0)

	for raw_a in actors:
		if not is_instance_valid(raw_a):
			continue
		var a := raw_a as CharacterBody2D
		if a == null or (a.get("hp") != null and float(a.get("hp")) <= 0.0):
			continue
		alive_count += 1
		if ppos.distance_squared_to(a.global_position) > coarse_limit_sq:
			continue
		var base_tpos := a.global_position + Vector2(0.0, -4.0)
		var target_pt := _predicted_target_point(space, player, a, base_tpos, proj_speed, lead_moving)
		var geom := resolve_muzzle_and_aim(ppos, target_pt)
		var muzzle: Vector2 = geom["muzzle"]
		var aim_dir: Vector2 = geom["aim_dir"]
		var dist := float(geom["dist"])
		if dist > w_range or dist < 4.0:
			continue
		in_range_count += 1
		if not allow_off_axis and aim_dir.dot(aim_ref) < 0.25:
			continue
		var excludes: Array[RID] = [player.get_rid(), a.get_rid()]
		# Verify both shoulder->muzzle (barrel not buried inside wall) and muzzle->target LOS
		if not has_line_of_sight(space, shoulder, muzzle, excludes):
			continue
		if not has_line_of_sight(space, muzzle, target_pt, excludes):
			continue
		var d_norm := 1.0 - clampf(absf(dist - ideal_range) / maxf(1.0, w_range), 0.0, 1.0)
		var a_norm := clampf(0.5 + 0.5 * aim_dir.dot(aim_ref), 0.0, 1.0)
		var p_norm := _enemy_priority(a)
		var l_norm := 1.0 if a == lock_actor else 0.0
		var score := 0.45 * d_norm + 0.30 * a_norm + 0.15 * p_norm + 0.10 * l_norm
		var entry := {
			"target": a,
			"aim_dir": aim_dir,
			"muzzle": muzzle,
			"target_pt": target_pt,
			"score": score,
			"D": d_norm,
			"A": a_norm,
			"P": p_norm,
			"L": l_norm,
			"dist": dist,
			"reason": "auto_score",
		}
		candidates.append(entry)
		if a == lock_actor:
			lock_score = score
		if score > best_score:
			best_score = score
			best_actor = a
			best_metrics = entry

	# Target retention hysteresis: keep current lock unless a new target is genuinely superior (+0.08)
	if lock_actor != null and lock_score > 0.0 and best_actor != lock_actor and (best_score - lock_score) < 0.08:
		for entry: Dictionary in candidates:
			if entry["target"] == lock_actor:
				entry["reason"] = "retained_hysteresis"
				return entry
	if best_metrics.is_empty():
		var diag := "no_enemies" if alive_count == 0 else ("out_of_range" if in_range_count == 0 else "no_los")
		return {"reason": diag}
	return best_metrics

static func diagnose_targeting_state(space: PhysicsDirectSpaceState2D, player: CharacterBody2D, actors: Array) -> String:
	if str(player.get("targeting_mode")) == "manual":
		return "manual_mode"
	var w_range := weapon_range(str(player.get("weapon_id")))
	var ppos := player.global_position
	var shoulder := ppos + Vector2(0.0, -5.0)
	var alive_count := 0
	var in_range_count := 0
	for raw_a in actors:
		if not is_instance_valid(raw_a):
			continue
		var a := raw_a as CharacterBody2D
		if a == null or (a.get("hp") != null and float(a.get("hp")) <= 0.0):
			continue
		alive_count += 1
		var tpos := a.global_position + Vector2(0.0, -4.0)
		var geom := resolve_muzzle_and_aim(ppos, tpos)
		if float(geom["dist"]) <= w_range:
			in_range_count += 1
			var ex: Array[RID] = [player.get_rid(), a.get_rid()]
			if has_line_of_sight(space, shoulder, geom["muzzle"], ex) and has_line_of_sight(space, geom["muzzle"], tpos, ex):
				return "target_ready"
	if alive_count == 0:
		return "no_enemies"
	if in_range_count == 0:
		return "out_of_range"
	return "no_los"

static func cycle_ranged_target(
	space: PhysicsDirectSpaceState2D,
	player: CharacterBody2D,
	actors: Array,
	preferred_dir: Vector2,
	current_lock: Variant = null
) -> CharacterBody2D:
	var lock_actor: CharacterBody2D = (current_lock as CharacterBody2D) if (current_lock != null and is_instance_valid(current_lock)) else null
	var w_range := weapon_range(str(player.get("weapon_id")))
	var ppos := player.global_position
	var shoulder := ppos + Vector2(0.0, -5.0)
	var valid: Array[CharacterBody2D] = []
	for raw_a in actors:
		if not is_instance_valid(raw_a):
			continue
		var a := raw_a as CharacterBody2D
		if a == null or (a.get("hp") != null and float(a.get("hp")) <= 0.0):
			continue
		var tpos := a.global_position + Vector2(0.0, -4.0)
		var geom := resolve_muzzle_and_aim(ppos, tpos)
		var muzzle: Vector2 = geom["muzzle"]
		var ex: Array[RID] = [player.get_rid(), a.get_rid()]
		if float(geom["dist"]) <= w_range and has_line_of_sight(space, shoulder, muzzle, ex) and has_line_of_sight(space, muzzle, tpos, ex):
			valid.append(a)
	if valid.is_empty():
		return null
	valid.sort_custom(func(x: CharacterBody2D, y: CharacterBody2D) -> bool:
		return ppos.distance_squared_to(x.global_position) < ppos.distance_squared_to(y.global_position))
	var idx := valid.find(lock_actor)
	return valid[(idx + 1) % valid.size()]

static func create_projectile(player: CharacterBody2D, origin: Vector2, dir: Vector2, enhanced: bool = false) -> Dictionary:
	var wid := str(player.get("weapon_id"))
	var spec: Dictionary = WEAPON_PROJECTILE_SPECS.get(wid, WEAPON_PROJECTILE_SPECS["RIF01"])
	var is_enh := enhanced or bool(player.get("last_shot_enhanced"))
	var barrel_pos := muzzle_position(origin, dir)
	var spd := float(spec["speed"]) * (1.35 if is_enh else 1.0)
	var dmg := float(player.get("weapon_damage")) * (1.60 if is_enh else 1.0)
	var rad := float(spec["radius"]) * (1.35 if is_enh else 1.0)
	var col: Color = Color("7efeff") if is_enh else (spec["color"] as Color)
	return {
		"pos": barrel_pos,
		"start": barrel_pos,
		"vel": dir.normalized() * spd,
		"life": float(spec["life"]),
		"dmg": dmg,
		"radius": rad,
		"col": col,
		"kind": wid,
		"enhanced": is_enh,
	}

static func resolve_melee(
	space: PhysicsDirectSpaceState2D,
	player: CharacterBody2D,
	origin: Vector2,
	aim_dir: Vector2,
	actors: Array,
	pogo_crystals: Array,
	extra_targets: Array = []
) -> Dictionary:
	var hit_center := origin + Vector2(0.0, -5.0) + aim_dir * 27.0
	var is_down := aim_dir.y > 0.5
	var hit_radius := 31.0 if is_down else 27.0
	var hit_any := false
	var did_pogo := false
	var enemies_hit := 0
	var crystals_hit := 0
	var switches_hit := 0
	var hit_positions: Array[Vector2] = []
	var bounced_this_swing := false

	for c: Dictionary in pogo_crystals:
		var cpos: Vector2 = c["pos"]
		if cpos.distance_to(hit_center) < (35.0 if is_down else 32.0):
			c["flash"] = 0.25
			hit_any = true
			crystals_hit += 1
			hit_positions.append(cpos)
			if is_down and not bounced_this_swing:
				bounced_this_swing = true
				did_pogo = true

	for ext: Dictionary in extra_targets:
		var epos: Vector2 = ext.get("pos", Vector2.ZERO)
		if epos.distance_to(hit_center) < 34.0:
			ext["triggered"] = true
			hit_any = true
			switches_hit += 1
			hit_positions.append(epos)
			if is_down and bool(ext.get("pogoable", false)) and not bounced_this_swing:
				bounced_this_swing = true
				did_pogo = true

	var dmg := 24.0 if bool(player.get("_dash_strike_active")) else 18.0
	for raw_a in actors:
		if not is_instance_valid(raw_a):
			continue
		var a := raw_a as CharacterBody2D
		if a == null or (a.get("hp") != null and float(a.get("hp")) <= 0.0):
			continue
		if actor_hit_distance(a, hit_center) < hit_radius:
			if space != null and not has_line_of_sight(space, origin, a.global_position, [player.get_rid(), a.get_rid()]):
				continue
			var push := signf(a.global_position.x - origin.x) * 140.0
			if a.has_method("hit"):
				a.call("hit", dmg, push)
			hit_any = true
			enemies_hit += 1
			hit_positions.append(a.global_position)
			if is_down and not bounced_this_swing:
				bounced_this_swing = true
				did_pogo = true

	return {
		"hit": hit_any,
		"pogo": did_pogo,
		"hit_center": hit_center,
		"enemies_hit": enemies_hit,
		"crystals_hit": crystals_hit,
		"switches_hit": switches_hit,
		"hit_positions": hit_positions,
	}
