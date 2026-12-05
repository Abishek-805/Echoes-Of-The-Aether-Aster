extends Node2D
## Captures visual proof screenshots of the Phase VII Gameplay Development Laboratory,
## Movement Lab wall shafts/dash runway, Combat Lab, Animation Lab 23-clip stage, and Integration loop.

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
	await _wait(12)

	# 1. Movement Lab (dash runway + hitbox overlay)
	lab.player.position = Vector2(200, 282)
	await _snap("phase7_lab_01_movement.png")

	# 2. Movement Lab (wall-to-wall climbing shafts view)
	lab.player.position = Vector2(1040, 282)
	lab.camera.position = Vector2(1060, 180)
	await _snap("phase7_lab_02_wall_shafts.png")

	# 3. Combat Lab (Shard Repeater + targets)
	lab._switch_lab("Combat")
	await _wait(8)
	lab.player.equip("WPN01")
	lab.player.position = Vector2(180, 282)
	Input.action_press("fire")
	await _wait(3)
	Input.action_release("fire")
	await _snap("phase7_lab_03_combat.png")

	# 4. Animation Lab (Blade frame 3 crescent preview)
	lab._switch_lab("Animation")
	await _wait(6)
	lab._select_anim_clip("blade")
	lab.anim_paused = true
	lab.anim_sprite.pause()
	lab.anim_sprite.frame = 2
	await _snap("phase7_lab_04_animation.png")

	# 5. Enemy Lab (E02 Stonebound Guard)
	lab.selected_enemy_id = "E02"
	lab._switch_lab("Enemies")
	await _wait(10)
	await _snap("phase7_lab_05_enemies.png")

	# 6. Integration Arena
	lab._switch_lab("Integration")
	await _wait(10)
	await _snap("phase7_lab_06_integration.png")

	print("PHASE7_LAB_CAPTURED count=6")
	lab.queue_free()
	get_tree().quit(0)
