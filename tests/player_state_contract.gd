extends SceneTree

const Player = preload("res://actors/player/player.gd")
const InputHelper = preload("res://systems/platform_input.gd")

var failures: int = 0
var failed_cases: Array[String] = []

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		failed_cases.append(msg)
		push_error("PLAYER_STATE_FAIL: " + msg)

func _initialize() -> void:
	call_deferred("_run")

func _ensure_input_helper() -> void:
	if root.get_node_or_null("PlatformInput") == null:
		var ih := InputHelper.new()
		ih.name = "PlatformInput"
		root.add_child(ih)

func _make_box(pos: Vector2, size: Vector2, layer: int, one_way: bool = false, mat: String = "") -> StaticBody2D:
	var b := StaticBody2D.new()
	b.position = pos
	b.collision_layer = layer
	b.collision_mask = 0
	if not mat.is_empty():
		b.set_meta("surface_material", mat)
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = size
	cs.shape = rect
	cs.one_way_collision = one_way
	b.add_child(cs)
	return b

func _run() -> void:
	_ensure_input_helper()
	await process_frame

	# 1. Incomplete death-state reset (drop-through, dodge, melee, Rewind)
	var p: CharacterBody2D = Player.new()
	root.add_child(p)
	p.set_physics_process(false)
	p.spawn = Vector2(100, 200)
	p.position = Vector2(100, 200)
	p.rewind_unlocked = true

	# Verify all 22 expected animation clips loaded cleanly
	for anim_name: String in [
		"idle", "run", "turn", "jump", "fall", "double_jump", "land",
		"wall_slide", "wall_jump", "dodge", "blade", "blade_up", "blade_down",
		"pogo", "fire", "fire_up", "fire_down", "hurt", "heal", "echo_release",
		"rewind", "defeat",
	]:
		check(is_instance_valid(p.art) and p.art.sprite_frames.has_animation(anim_name), "Missing Aster animation clip: " + anim_name)

	# Death during drop-through + wall_lock + hurt
	p.drop_timer = 0.35
	p.set_collision_mask_value(4, false)
	p.wall_lock = 0.14
	p.hurt_flash = 0.15
	p.air_jumps = 0
	p.air_dodges = 0
	p.defeat()
	check(p.collision_mask == 25, "defeat() must restore canonical collision_mask=25 (layers 1, 4, 5), got " + str(p.collision_mask))
	check(p.drop_timer == 0.0 and p.get_collision_mask_value(4), "Death during drop-through must reset drop_timer and restore Layer 4 mask")
	check(p.wall_lock == 0.0 and p.hurt_flash == 0.0 and p.air_jumps == 1 and p.air_dodges == 1, "defeat() must clear wall_lock/hurt_flash and restore air_jumps/air_dodges")
	check(p.immunity > 0.0, "defeat() must grant intentional post-respawn immunity")

	# Death during dodge
	p.dodge_timer = 0.18
	p.defeat()
	check(p.dodge_timer == 0.0 and p.velocity == Vector2.ZERO and p.position == p.spawn, "Death during dodge must clear dodge_timer and velocity")

	# Death during melee
	p.blade_timer = 0.30
	p.defeat()
	check(p.blade_timer == 0.0, "Death during melee must clear blade_timer")

	# Death during Rewind
	p.rewind.playing = true
	p.rewind.saved_shutter_collision = true
	p.set_collision_mask_value(5, false)
	p.defeat()
	check(not p.rewind.playing and p.get_collision_mask_value(5), "Death during Rewind must exit Rewind and restore Layer 5 shutter collision mask")

	# 2. Action compatibility & Rewind guards (dodge+melee blocked, Rewind during heal/combat/wall preserves cooldown/heat)
	p.immunity = 0.0
	p.dodge_timer = 0.2
	p.blade_timer = 0.0
	p.set_physics_process(true)
	Input.action_press("melee")
	await physics_frame
	Input.action_release("melee")
	check(p.blade_timer == 0.0, "Dodge + melee overlap must be blocked while dodge is active")
	p.dodge_timer = 0.0

	p.set_physics_process(false)
	p.hp = 50.0
	p.heal_charges = 2
	p.energy = 80.0
	p.heat = 72.0
	p.overheated = true
	p.shot_timer = 0.4
	p.dodge_cooldown = 0.38
	p.drop_timer = 0.25
	p.set_collision_mask_value(4, false)
	p.wall_lock = 0.12
	p.blade_timer = 0.25
	p.begin_heal() # blocked while blade_timer > 0, check heal_timer == 0
	p.blade_timer = 0.0
	p.heal_timer = 0.5
	p.blade_timer = 0.25
	p.rewind.clear_history(p)
	# Failed Rewind (insufficient history) must NOT cancel active heal!
	check(not p.rewind.begin(p) and p.heal_timer == 0.5, "Failed Rewind must not cancel active healing")
	for i in range(20):
		p.position = Vector2(100.0 + float(i), 200.0)
		p.rewind.record(p, 1.0 / 60.0)
	check(p.rewind.begin(p), "Rewind must start when valid history and EE exist")
	check(p.heal_timer == 0.0 and p.heal_charges == 2 and p.blade_timer == 0.0 and p.dodge_timer == 0.0 and p.drop_timer == 0.0 and p.wall_lock == 0.0 and p.get_collision_mask_value(4), "Rewind begin must cancel transient actions/wall_lock without spending heal charge and restore Layer 4 mask")
	check(is_equal_approx(p.heat, 72.0) and p.overheated and p.dodge_cooldown > 0.3 and p.shot_timer > 0.3, "Rewind must not reset weapon heat or cooldowns")
	p.rewind.clear_history(p)
	check(p.get_collision_mask_value(5), "Clearing Rewind history must restore Layer 5 shutter collision mask")
	p.queue_free()
	await process_frame

	# 3. Solid ground Down+Jump vs One-way drop-through & stacked platforms & footstep materials
	var arena := Node2D.new()
	root.add_child(arena)
	arena.add_child(_make_box(Vector2(200, 300), Vector2(400, 32), 1, false, "stone"))
	arena.add_child(_make_box(Vector2(200, 220), Vector2(200, 12), 8, true, "wood"))
	arena.add_child(_make_box(Vector2(200, 150), Vector2(200, 12), 8, true, "wood"))
	var p2: CharacterBody2D = Player.new()
	p2.position = Vector2(200, 260)
	arena.add_child(p2)
	for _f in range(25):
		await physics_frame
	check(p2.is_on_floor(), "Player must stand on solid Layer 1 floor")
	check(p2._footstep_kind() == "step_stone", "Surface material metadata 'stone' must select step_stone")
	var solid_y: float = p2.position.y
	Input.action_press("down")
	Input.action_press("jump")
	for _f in range(6):
		await physics_frame
	Input.action_release("jump")
	Input.action_release("down")
	check(p2.position.y < solid_y - 12.0 and p2.drop_timer == 0.0 and p2.get_collision_mask_value(4), "Down+Jump on solid ground must perform normal jump without drop-through")

	# Stacked one-way drop-through + wood footsteps
	p2.position = Vector2(200, 122)
	p2.velocity = Vector2.ZERO
	for _f in range(25):
		await physics_frame
	check(p2.is_on_floor() and p2.position.y < 140.0, "Player must stand on top stacked one-way deck")
	check(p2._footstep_kind() == "step_wood", "Surface material metadata 'wood' must select step_wood")
	Input.action_press("down")
	Input.action_press("jump")
	for _f in range(4):
		await physics_frame
	Input.action_release("jump")
	Input.action_release("down")
	for _f in range(36):
		await physics_frame
	check(p2.position.y > 240.0 and p2.get_collision_mask_value(4), "Down+Jump on stacked one-way deck must traverse downward and restore Layer 4 mask")

	# 4. Wall-jump coyote grace & intentional wall-slide
	arena.add_child(_make_box(Vector2(80, 180), Vector2(24, 240), 1, false, "stone"))
	p2.position = Vector2(102, 140)
	p2.velocity = Vector2(0, 140)
	Input.action_press("left")
	for _f in range(8):
		await physics_frame
	check(p2._is_wall_sliding and p2.velocity.y <= 75.1, "Pressing into wall while falling must activate wall-slide clamp")
	Input.action_release("left")
	for _f in range(2):
		await physics_frame
	check(not p2._is_wall_sliding, "Releasing wall direction must disengage wall-slide")
	Input.action_press("jump")
	await physics_frame
	await physics_frame
	Input.action_release("jump")
	check(p2.velocity.x > 100.0 and p2.velocity.y < -200.0, "Wall-coyote grace should allow reliable wall jump right after releasing wall")
	arena.queue_free()
	await process_frame

	# 5. Damage knockback (applied on hit, rejected under immunity / rewind)
	var p3: CharacterBody2D = Player.new()
	root.add_child(p3)
	p3.set_physics_process(false)
	p3.hp = 100.0
	p3.immunity = 0.0
	p3.drop_timer = 0.25
	p3.set_collision_mask_value(4, false)
	p3.damage(10.0, Vector2(-180.0, -110.0))
	check(p3.hp == 90.0 and p3.knockback_vel.x < -100.0, "Valid damage hit must apply directional knockback")
	check(p3.drop_timer == 0.0 and p3.get_collision_mask_value(4), "Damage interrupting drop-through must restore Layer 4 collision mask")
	p3.knockback_vel = Vector2.ZERO
	p3.damage(10.0, Vector2(180.0, -110.0))
	check(p3.hp == 90.0 and p3.knockback_vel == Vector2.ZERO, "Immunity must reject both damage and knockback")
	p3.immunity = 0.0
	p3.rewind.playing = true
	p3.damage(10.0, Vector2(180.0, -110.0))
	check(p3.hp == 90.0 and p3.knockback_vel == Vector2.ZERO, "Active Rewind must reject both damage and knockback")
	p3.queue_free()
	await process_frame

	# 6. Continuous world: multi-target pogo deduplication, BP01-BP06 canonical effects & idempotent sync, dialogue/pause/map/inventory input safety
	var world: Node2D = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	world.save_path = "user://test_player_state_contract.json"
	root.add_child(world)
	await process_frame

	# Multi-target pogo bounce deduplication
	var wp: CharacterBody2D = world.player
	wp.set_physics_process(false)
	wp.position = Vector2(200, 100)
	wp.velocity = Vector2(0, 150)
	world.pogo_crystals.clear()
	world.pogo_crystals.append({"pos": Vector2(200, 128), "flash": 0.0})
	world.pogo_crystals.append({"pos": Vector2(208, 128), "flash": 0.0})
	world.camera.trauma = 0.0
	world._on_player_blade(wp.global_position, Vector2(0.0, 1.0))
	check(is_equal_approx(wp.velocity.y, wp.pogo_velocity) and wp.velocity.y <= -380.0 and is_equal_approx(world.camera.trauma, 0.38), "Multi-crystal downward blade swing must bounce at tuned pogo velocity and apply pogo trauma only once (0.14 + 0.24 = 0.38, not 0.52)")

	# Dialogue / Pause / Map / Inventory input release safety + consistent weapon names
	Input.action_press("right")
	Input.action_press("fire")
	world.stories_enabled = true
	check(world.play_story("CIN01_TOWN"), "Should launch story sequence cleanly")
	check(not Input.is_action_pressed("right") and not Input.is_action_pressed("fire"), "Story start must release held gameplay actions")
	Input.action_press("jump")
	world.story_sequence.finish_scene()
	check(not Input.is_action_pressed("jump") and world.flags.get("INTRO_DONE", false), "Story finish must persist flags and prevent jump carry-over")
	world.stories_enabled = false

	Input.action_press("right")
	world._toggle_pause()
	check(not Input.is_action_pressed("right"), "Pause open must release held actions")
	Input.action_press("left")
	world._toggle_pause()
	check(not Input.is_action_pressed("left"), "Pause close must release held actions")

	world._open_inventory()
	var gear_names: Array[String] = []
	for ch: Node in world._modal_panel.get_child(0).get_children():
		if ch.has_meta("gear_choice") and ch is Button:
			gear_names.append((ch as Button).text)
	check(not gear_names.is_empty() and gear_names[0].begins_with("Pulse Carbine"), "Gear inventory must show player-facing weapon name 'Pulse Carbine' instead of 'RIF01'")
	world._close_modal()

	# Canonical blueprint upgrades + idempotent sync + weapon switch + save/reload
	for k: String in ["BP01", "BP02", "BP03", "BP04", "BP05", "BP06", "GOT_HP01", "GOT_SHD01"]:
		world.flags[k] = true
	world.flags["OWN_WPN01"] = true
	world.flags["OWN_WPN02"] = true
	wp.hp = 63.0
	wp.energy = 41.0
	world._sync_player_upgrades()
	world._sync_player_upgrades()
	check(is_equal_approx(wp.damage_multiplier, 0.9), "BP02 must set damage_multiplier=0.9")
	check(is_equal_approx(wp.weapon_cooling, 25.0 * 1.15), "BP01 must apply non-compounding 1.15x cooling on RIF01")
	check(is_equal_approx(wp.weapon_damage, roundf(12.0 * 1.15)), "BP03 must apply +15% rounded ranged damage")
	check(is_equal_approx(wp.weapon_heat, roundf(13.0 * 0.9)), "BP04 must apply -10% rounded heat per shot")
	check(is_equal_approx(wp.capacity, 150.0), "BP01..03 (+30) + BP05 (+20) must equal 150 EE capacity")
	check(is_equal_approx(wp.rewind_cost, 22.0) and is_equal_approx(wp.rewind_delay, 12.0), "BP06 must set rewind_cost=22 and rewind_delay=12")
	check(is_equal_approx(wp.hp, 63.0) and is_equal_approx(wp.energy, 41.0), "Repeated upgrade sync must not grant arbitrary healing or energy refills")

	world._equip_weapon("WPN02")
	check(is_equal_approx(wp.weapon_damage, roundf(32.0 * 1.15)) and is_equal_approx(wp.weapon_cooling, 22.0 * 1.15), "Weapon switch must preserve BP01/BP03/BP04 modifiers")
	check(wp.weapon_states.has("RIF01") and is_equal_approx(float(wp.weapon_states["RIF01"].cooling), 25.0 * 1.15), "Unequipped weapon cooling must retain BP01 bonus")

	world.persistence_enabled = true
	world._save_progress()
	world.queue_free()
	await process_frame

	var world2: Node2D = load("res://world/continuous_world.tscn").instantiate()
	world2.persistence_enabled = true
	world2.stories_enabled = false
	world2.save_path = "user://test_player_state_contract.json"
	root.add_child(world2)
	await process_frame
	var wp2: CharacterBody2D = world2.player
	check(wp2.weapon_id == "WPN02" and is_equal_approx(wp2.damage_multiplier, 0.9) and is_equal_approx(wp2.rewind_cost, 22.0), "All blueprint effects must survive save and reload")
	check(is_equal_approx(wp2.weapon_damage, roundf(32.0 * 1.15)) and is_equal_approx(wp2.weapon_heat, roundf(30.0 * 0.9)), "Reloaded equipped weapon must retain BP03 and BP04 bonuses")

	world2.queue_free()
	await process_frame
	for suffix in ["", ".backup", ".tmp"]:
		if FileAccess.file_exists("user://test_player_state_contract.json" + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_player_state_contract.json" + suffix))

	print("PLAYER_STATE_CONTRACT failures=", failures, " failed_cases=", failed_cases)
	quit(1 if failures else 0)
