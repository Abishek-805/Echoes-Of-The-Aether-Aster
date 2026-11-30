extends SceneTree
## Verifies all 8 enemy archetypes (E01..E08), all 4 canonical variants (V01..V04),
## their 12-frame AnimatedSprite2D sheets, E08/V04 continuous-world fold destination bounds,
## and B06 phase-3 arena-relative hazard offsets inside continuous_world.tscn.

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)

func _run() -> void:
	var packed := load("res://world/continuous_world.tscn") as PackedScene
	var world: Node2D = packed.instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	root.add_child(world)
	await process_frame

	var seen_arch := {}
	var seen_var := {}
	var b06: CharacterBody2D = null
	var v04: CharacterBody2D = null
	var v03: CharacterBody2D = null
	var v01: CharacterBody2D = null

	for a: CharacterBody2D in world.actors:
		if a.get("boss_id") == "B06":
			b06 = a
		var arch_val: Variant = a.get("archetype")
		if arch_val != null:
			var arch := str(arch_val)
			seen_arch[arch] = true
			var art: AnimatedSprite2D = a.get("art")
			check(is_instance_valid(art) and art.sprite_frames != null, "Missing sprite sheet on enemy " + arch)
			if is_instance_valid(art) and art.sprite_frames != null:
				for anim: String in ["idle", "move", "tell", "attack", "recover", "hurt"]:
					check(art.sprite_frames.has_animation(anim), "Enemy %s missing anim '%s'" % [arch, anim])
			var vid := str(a.get("variant_id"))
			if not vid.is_empty():
				seen_var[vid] = a
				match vid:
					"V01": v01 = a
					"V03": v03 = a
					"V04": v04 = a

	for eid in ["E01", "E02", "E03", "E04", "E05", "E06", "E07", "E08"]:
		check(seen_arch.has(eid), "Missing archetype in continuous_world: " + eid)
	for vid in ["V01", "V02", "V03", "V04"]:
		check(seen_var.has(vid), "Missing variant in continuous_world: " + vid)

	# V01 armored state vs vulnerable recover window
	check(v01 != null, "V01 missing")
	if v01 != null:
		var pre_hp: float = v01.hp
		v01.state = "patrol"
		v01.hit(20.0, 0.0)
		check(v01.hp == pre_hp, "V01 Metalbound Guard must deflect damage while guarding")
		v01.state = "recover"
		v01.hit(20.0, 0.0)
		check(v01.hp < pre_hp, "V01 Metalbound Guard must take damage during recover window")

	# V02 double_lunge contract
	if seen_var.has("V02"):
		check(bool(seen_var["V02"].double_lunge), "V02 Saturated Forager must have double_lunge = true")

	# V03 dual-beam prism array emission
	if v03 != null:
		var beams: Array[Vector2] = []
		v03.marked_attack.connect(func(at: Vector2, _kind: String, _d: float, _dmg: float) -> void: beams.append(at))
		world.player.position = v03.position + Vector2(-90.0, 0.0)
		v03.state = "guard"
		v03.special_timer = 0.0
		v03._physics_process(0.016)
		check(beams.size() == 2, "V03 Prism Array must emit 2 beams on tell, got %d" % beams.size())

	# V04 Voruun Scout continuous-world fold destination bounds (never warp to legacy x=560!)
	if v04 != null:
		world.player.position = v04.position + Vector2(-60.0, 0.0)
		v04.state = "approach"
		await physics_frame
		v04._physics_process(0.016)
		check(absf(v04.fold_destination.x - v04.home_pos.x) <= 160.0 and v04.fold_destination.x > 10000.0,
			"V04/E08 fold_destination must stay within continuous arena bounds, got " + str(v04.fold_destination))

	# B06 Phase-3 arena-relative offset check (both sides of arena center 17820)
	if b06 != null:
		var emits: Array[Vector2] = []
		b06.marked_attack.connect(func(at: Vector2, _k: String, _d: float, _dmg: float) -> void: emits.append(at))
		var mid: float = b06.arena_bounds.get_center().x
		b06.phase = 3
		b06.attack_count = 1 # next attack_count will be 2 (even -> triggers offset!)
		world.player.position = Vector2(mid + 60.0, b06.position.y)
		b06._begin_attack()
		var off1: float = emits[1].x - emits[0].x if emits.size() >= 2 else 0.0
		emits.clear()
		b06.attack_count = 3 # next attack_count = 4 (even -> triggers offset!)
		world.player.position = Vector2(mid - 60.0, b06.position.y)
		b06._begin_attack()
		var off2: float = emits[1].x - emits[0].x if emits.size() >= 2 else 0.0
		check(off1 < 0.0 and off2 > 0.0, "B06 phase-3 offset must mirror around arena center %.1f (got %.1f, %.1f)" % [mid, off1, off2])

	world.queue_free()
	await process_frame
	print("ENEMY_VARIANT_ARENA_CONTRACT failures=", failures)
	quit(1 if failures else 0)
