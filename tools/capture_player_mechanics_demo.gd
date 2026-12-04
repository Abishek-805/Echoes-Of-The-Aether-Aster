extends Node2D

const Helper = preload("res://tests/input_runner_helper.gd")

var world: Node2D
var player: CharacterBody2D
var frame_idx: int = 0

func _ready() -> void:
	get_tree().create_timer(150, true).timeout.connect(func() -> void: get_tree().quit(1))
	call_deferred("_run")

func _snap(tag: String, ticks: int = 4) -> void:
	for _i in range(ticks):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		frame_idx += 1
		img.save_png("res://art/previews/pm_motion_%02d_%s.png" % [frame_idx, tag])
	print("MOTION_CAPTURE frame=%02d tag=%s pos=%s loco=%s act=%s anim=%s" % [
		frame_idx, tag, str(player.position.round()),
		player.get_locomotion_state(), player.get_action_state(), str(player.art.animation if is_instance_valid(player.art) else "")
	])

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/previews"))
	world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	world.save_path = "user://tmp_pm_demo.json"
	add_child(world)
	player = world.player
	for _f in range(20):
		await get_tree().physics_frame

	# 1. Responsive run + turn + fire
	await Helper.walk_to(get_tree(), world, 220.0)
	Input.action_press("right")
	for _f in range(12):
		await get_tree().physics_frame
	await _snap("run", 2)
	Input.action_release("right")
	Input.action_press("left")
	await get_tree().physics_frame
	await _snap("turn", 2)
	Input.action_release("left")

	# 2. Switchback staircase traversal -> Guild Roof
	await Helper.walk_to(get_tree(), world, 685.0)
	Input.action_press("jump")
	await Helper.walk_to(get_tree(), world, 640.0)
	Input.action_release("jump")
	for sx: float in [616.0, 568.0, 520.0, 470.0]:
		Input.action_press("jump")
		await Helper.walk_to(get_tree(), world, sx)
		Input.action_release("jump")
		for _t in range(10):
			await get_tree().physics_frame
	await _snap("switchback_climb", 2)
	for sx2: float in [530.0, 590.0, 650.0]:
		Input.action_press("jump")
		await Helper.walk_to(get_tree(), world, sx2)
		Input.action_release("jump")
		for _t in range(10):
			await get_tree().physics_frame
	await Helper.walk_to(get_tree(), world, 760.0)
	await _snap("guild_roof", 2)

	# 3. Dodge dash + Directional melee + Upward fire (with BP01..BP04 unlocked)
	for k: String in ["BP01", "BP02", "BP03", "BP04", "BP06", "OWN_WPN02"]:
		world.flags[k] = true
	world._sync_player_upgrades()
	Input.action_press("right")
	await Helper.press(get_tree(), "dodge")
	await _snap("dodge", 2)
	Input.action_release("right")
	for _t in range(16):
		await get_tree().physics_frame
	Input.action_press("aim_up")
	Input.action_press("fire")
	await _snap("fire_up", 3)
	Input.action_release("fire")
	Input.action_release("aim_up")

	# 4. Undercroft entry & exit (TownStreetSpan drop-through -> ServicePassage)
	await Helper.walk_to(get_tree(), world, 1050.0)
	Input.action_press("down")
	await Helper.press(get_tree(), "jump")
	Input.action_release("down")
	for _t in range(28):
		await get_tree().physics_frame
	await _snap("undercroft", 2)
	await Helper.walk_to(get_tree(), world, 1620.0)

	# 5. Brook pogo crystal + downward blade pogo
	world.flags["BRIDGE_OPEN"] = true
	world._apply_world_gates()
	await Helper.walk_to(get_tree(), world, 1790.0)
	Input.action_press("right")
	Input.action_press("jump")
	for _t in range(16):
		await get_tree().physics_frame
	Input.action_release("jump")
	Input.action_press("down")
	Input.action_press("melee")
	for _t in range(6):
		await get_tree().physics_frame
	await _snap("pogo_crystal", 2)
	Input.action_release("melee")
	Input.action_release("down")
	Input.action_release("right")
	for _t in range(30):
		await get_tree().physics_frame

	# 6. Wall slide & wall jump against LeftBoundary at x=0
	player.position = Vector2(28, 120)
	player.velocity = Vector2(0, 120)
	Input.action_press("left")
	for _t in range(12):
		await get_tree().physics_frame
	await _snap("wall_slide", 2)
	Input.action_release("left")
	Input.action_press("jump")
	for _t in range(5):
		await get_tree().physics_frame
	await _snap("wall_jump", 2)
	Input.action_release("jump")
	for _t in range(30):
		await get_tree().physics_frame

	# 7. Combat melee + damage knockback + heal + Rewind
	await Helper.walk_to(get_tree(), world, 240.0)
	Input.action_press("melee")
	for _t in range(3):
		await get_tree().physics_frame
	await _snap("blade_slash", 2)
	Input.action_release("melee")
	for _t in range(20):
		await get_tree().physics_frame
	player.damage(25.0, Vector2(-180.0, -110.0))
	for _t in range(2):
		await get_tree().physics_frame
	await _snap("hurt_knockback", 2)
	for _t in range(25):
		await get_tree().physics_frame
	player.begin_heal()
	for _t in range(10):
		await get_tree().physics_frame
	await _snap("heal_channel", 2)
	for _t in range(45):
		await get_tree().physics_frame

	player.rewind_unlocked = true
	player.energy = player.capacity
	player.rewind.clear_history(player)
	Input.action_press("right")
	for _t in range(32):
		await get_tree().physics_frame
	Input.action_release("right")
	Input.action_press("rewind")
	for _t in range(6):
		await get_tree().physics_frame
	await _snap("rewind_playback", 2)
	Input.action_release("rewind")

	Helper.release_all()
	print("PLAYER_MECHANICS_DEMO_COMPLETE frames=", frame_idx)
	get_tree().quit(0)
