extends Node2D
## Captures visual proof screenshots for Phase VII-A Revision 2 across the
## Gameplay Development Laboratory: Movement, Tall Wall Shafts, Ledge Climb,
## Auto-Target Combat, Echo Rewind Lab, 24-Clip Animation Stage, and Integration.

const LabScene = preload("res://dev_lab/dev_lab_hub.tscn")

func _ready() -> void:
	call_deferred("_run")

func _wait(frames: int = 8) -> void:
	for _i in range(frames):
		await get_tree().physics_frame
	await get_tree().process_frame

func _snap(filename: String) -> void:
	await _wait(4)
	get_viewport().get_texture().get_image().save_png("res://art/previews/" + filename)

func _run() -> void:
	var lab: Node2D = LabScene.instantiate()
	add_child(lab)
	await _wait(10)

	# 1. Movement Lab (runway + jump/dash ticks)
	lab.warp_scenario("Jump Profiles")
	await _snap("phase7_lab_01_movement.png")

	# 2. Movement Lab (Two-Building Ledge & Wall Climb scenario + zoomed view)
	lab.warp_scenario("2-Bldg Ledge")
	lab.camera_zoom = 0.75
	lab.camera.zoom = Vector2(0.75, 0.75)
	lab.player.position = Vector2(2004, 156)
	lab.camera.position = Vector2(2110, 80)
	await _snap("phase7_lab_02_wall_shafts.png")
	lab.camera_zoom = 1.0
	lab.camera.zoom = Vector2.ONE

	# 3. Combat Lab (Auto-Aim Default + Muzzle Alignment + Retreat Shot + Enemies)
	lab._switch_lab("Combat")
	await _wait(8)
	lab.player.equip("RIF01")
	lab.player.apply_weapon_energy_model("model_d_enhanced")
	lab.player.targeting_mode = "auto"
	lab.player.position = Vector2(180, 282)
	lab.player.call("_refresh_auto_target", 1.0)
	Input.action_press("left")
	for _f in range(6):
		await get_tree().physics_frame
	Input.action_press("fire")
	await _wait(3)
	Input.action_release("fire")
	Input.action_release("left")
	await _snap("phase7_lab_03_combat.png")

	# 4. Guided Echo Rewind Lab (Rewind Ready [F] + History bar + trail + timed shutter)
	lab.warp_scenario("Guided Rewind")
	await _wait(6)
	Input.action_press("right")
	for _f in range(30):
		await get_tree().physics_frame
	Input.action_release("right")
	await _snap("phase7_lab_05_rewind.png")

	# 5. Animation Lab (Aster Blade frame 3 + hitbox align guide)
	lab._switch_lab("Animation")
	await _wait(6)
	lab._select_anim_clip("blade")
	lab.anim_paused = true
	lab.anim_sprite.pause()
	lab.anim_sprite.frame = 2
	await _snap("phase7_lab_04_animation.png")

	# 6. Player Flow Arena
	lab.warp_scenario("Player Flow")
	await _wait(8)
	await _snap("phase7_lab_06_integration.png")

	print("PHASE7_LAB_CAPTURED count=6")
	lab.queue_free()
	get_tree().quit(0)
