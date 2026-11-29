extends SceneTree
## Contract reproducing BUG-401 (non-bool Rewind keys invalidating SaveValidator)
## and BUG-403 (strict Rewind challenge attempt validation + save/destroy/reload across P09/M14/M16/END).

var failures: int = 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)

func _mount(save_file: String, load_save: bool) -> Node2D:
	var packed := load("res://world/continuous_world.tscn") as PackedScene
	var world: Node2D = packed.instantiate()
	world.save_path = save_file
	world.persistence_enabled = true
	world.stories_enabled = false
	if not load_save:
		var abs_path := ProjectSettings.globalize_path(save_file)
		for p: String in [abs_path, abs_path + ".backup", abs_path + ".tmp"]:
			if FileAccess.file_exists(p):
				DirAccess.remove_absolute(p)
		world.checkpoint = "REW-SANCTUM"
	root.add_child(world)
	await process_frame
	world.player.set_physics_process(true)
	return world

func _reload_world(world: Node2D, save_file: String) -> Node2D:
	world._save_progress()
	var valid_written: bool = world._valid_save({
		"schema_version": 2,
		"beacon_transmit_seconds": world.beacon_transmit_seconds,
		"checkpoint": world.checkpoint,
		"flags": world.flags,
		"discovered": world.discovered,
		"explored_cells": world.explored_cells,
		"pending_echoes": {},
		"sluice_conductors": world._sluice_conductors,
		"day_seconds": world.day_seconds,
		"hp": world.player.hp,
		"max_hp": world.player.max_hp,
		"heal_charges": world.player.heal_charges,
		"energy": world.player.energy,
		"rewind_cooldown": world.player.rewind.cooldown,
		"weapon": world.player.weapon_id,
		"capacity": world.player.capacity,
		"weapon_states": world._weapon_snapshot(),
		"released_echoes": world.player.released,
	})
	check(valid_written, "BUG-401: Runtime world flags/state failed SaveValidator.validate()!")
	world.queue_free()
	await process_frame
	return await _mount(save_file, true)

func _record_walk(world: Node2D, from_pos: Vector2, to_pos: Vector2, steps: int = 24) -> void:
	var p: CharacterBody2D = world.player
	p.position = from_pos
	p.rewind.clear_history(p)
	await physics_frame
	for i in range(steps):
		p.position = from_pos.lerp(to_pos, float(i) / float(steps - 1))
		p.rewind.record(p, 0.04)

func _run() -> void:
	var Batch34 = load("res://world/authored/batch34_mechanisms.gd")
	var save_file := "user://rewind_save_contract_test.json"
	var world: Node2D = await _mount(save_file, false)
	var p: CharacterBody2D = world.player

	# 1. Obtain Rewind & verify save/reload immediately
	world.flags["SLUICE_OPEN"] = true
	world.flags["VAULT_MAP"] = true
	world.flags["RESERVOIR_STABLE"] = true
	world.flags["B04_DEFEATED"] = true
	world.flags["P08_SYNCED"] = true
	world.flags["REWIND_ACQUIRED"] = true
	p.rewind_unlocked = true
	world = await _reload_world(world, save_file)
	p = world.player
	check(world.flags.get("REWIND_ACQUIRED", false) and p.rewind_unlocked, "Post-Rewind acquisition save/reload failed")

	# 2. Incomplete P09 challenge: arm switch -> save -> reload must remain valid AND shutter must reset open!
	p.energy = 60.0
	await _record_walk(world, Batch34.P09_PAD_POS, Batch34.P09_SWITCH_POS)
	world._interact() # Arm P09 switch
	world = await _reload_world(world, save_file)
	p = world.player
	check(not world.flags.get("REWIND_TRAINED", false), "Incomplete P09 must not finish on reload")
	check(world._b4.p09_shutter.get_child(0).disabled, "Incomplete P09 shutter must reset open on checkpoint reload")

	# 3. BUG-403 Anti-cheat: unrelated Rewind completely east of shutter must NOT solve P09 even with switch on!
	p.rewind_unlocked = true
	p.energy = 80.0
	await _record_walk(world, Batch34.P09_PAD_POS, Batch34.P09_SWITCH_POS)
	world._interact() # Arm switch at 15280
	# Now overwrite history by walking locally on Pad side (not crossing shutter!) and rewind there
	p.rewind.clear_history(p)
	await _record_walk(world, Vector2(15560, 446), Batch34.P09_PAD_POS)
	check(p.rewind.begin(p), "Control rewind on Pad side failed to begin")
	for _f in range(60):
		await physics_frame
		if not p.rewind.playing:
			break
	Batch34.update_tick(world)
	check(not world.flags.get("REWIND_TRAINED", false), "BUG-403: Unrelated Rewind not crossing P09 shutter 15392 must NOT solve P09")

	# 4. Real P09 traversal across closed shutter 15392 -> REWIND_TRAINED persists across save/reload!
	p.energy = 80.0
	p.rewind.cooldown = 0.0
	p.rewind.clear_history(p)
	if world.get("rewind_trials") is Dictionary:
		world.get("rewind_trials").erase("P09")
	world._apply_world_gates()
	await _record_walk(world, Batch34.P09_PAD_POS, Batch34.P09_SWITCH_POS)
	world._interact()
	check(p.rewind.begin(p), "Real P09 Rewind failed to begin")
	for _f in range(60):
		await physics_frame
		if not p.rewind.playing:
			break
	Batch34.update_tick(world)
	check(world.flags.get("REWIND_TRAINED", false), "Real P09 traversal must set REWIND_TRAINED")
	world = await _reload_world(world, save_file)
	p = world.player
	check(world.flags.get("REWIND_TRAINED", false), "REWIND_TRAINED must survive save/destroy/reload")

	# 5. Incomplete M16 + Real M16 across shutter 15920 -> save/reload!
	p.rewind_unlocked = true
	p.energy = 80.0
	p.rewind.cooldown = 0.0
	await _record_walk(world, Batch34.M16_PAD_POS, Batch34.M16_SWITCH_POS)
	world._interact()
	world = await _reload_world(world, save_file)
	p = world.player
	check(not world.flags.get("REWIND_RETURN", false), "Incomplete M16 must not complete on reload")
	p.rewind_unlocked = true
	p.energy = 80.0
	p.rewind.cooldown = 0.0
	await _record_walk(world, Batch34.M16_PAD_POS, Batch34.M16_SWITCH_POS)
	world._interact()
	check(p.rewind.begin(p), "Real M16 Rewind failed to begin")
	for _f in range(60):
		await physics_frame
		if not p.rewind.playing:
			break
	Batch34.update_tick(world)
	check(world.flags.get("REWIND_RETURN", false), "Real M16 traversal must set REWIND_RETURN")
	world = await _reload_world(world, save_file)
	p = world.player
	check(world.flags.get("REWIND_RETURN", false), "REWIND_RETURN must survive save/destroy/reload")

	# 6. Incomplete M14 + Real M14 across shutter 16224 -> save/reload!
	p.rewind_unlocked = true
	p.energy = 80.0
	p.rewind.cooldown = 0.0
	await _record_walk(world, Batch34.M14_PAD_POS, Batch34.M14_SWITCH_POS)
	world._interact()
	world = await _reload_world(world, save_file)
	p = world.player
	check(not world.flags.get("NEST_LATCH", false), "Incomplete M14 must not complete on reload")
	p.rewind_unlocked = true
	p.energy = 80.0
	p.rewind.cooldown = 0.0
	await _record_walk(world, Batch34.M14_PAD_POS, Batch34.M14_SWITCH_POS)
	world._interact()
	check(p.rewind.begin(p), "Real M14 Rewind failed to begin")
	for _f in range(60):
		await physics_frame
		if not p.rewind.playing:
			break
	Batch34.update_tick(world)
	check(world.flags.get("NEST_LATCH", false), "Real M14 traversal must set NEST_LATCH")
	world = await _reload_world(world, save_file)
	p = world.player
	check(world.flags.get("NEST_LATCH", false), "NEST_LATCH must survive save/destroy/reload")

	# 7. Final Beacon & END_COMPLETE save/destroy/reload
	world.flags["FOLDS_ALIGNED"] = true
	world.flags["ANCHORS_STABLE"] = true
	world.flags["B06_DEFEATED"] = true
	world.flags["GUARDIAN_SCENE_SEEN"] = true
	world.flags["GATE_DIAGNOSED"] = true
	world.flags["BEACON_ACTIVATED"] = true
	world.flags["SIGNAL_SENT"] = true
	world.flags["END_COMPLETE"] = true
	world.checkpoint = "GAT-APPROACH"
	world = await _reload_world(world, save_file)
	check(world.flags.get("SIGNAL_SENT", false) and world.flags.get("END_COMPLETE", false) and world.checkpoint == "GAT-APPROACH", "Beacon & END_COMPLETE must survive save/destroy/reload")

	world.queue_free()
	await process_frame
	print("REWIND_SAVE_CONTRACT failures=", failures)
	quit(1 if failures else 0)
