extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/previews"))
	var packed := load("res://world/continuous_world.tscn") as PackedScene
	var world: Node2D = packed.instantiate()
	world.persistence_enabled = false
	root.add_child(world)
	for shot_spec: Array in [
		["guild_town", Vector2(260, 282)],
		["brook_crossing", Vector2(1880, 260)],
		["upper_canopy", Vector2(3100, -102)],
		["sluice_cavern", Vector2(6140, 542)],
		["folded_depths", Vector2(16000, 922)],
		["broken_gate", Vector2(17880, 282)],
	]:
		world.player.position = shot_spec[1]
		world.player.velocity = Vector2.ZERO
		world.camera.reset_smoothing()
		for _f in range(6):
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		if img != null:
			img.save_png("res://art/previews/cw_%s.png" % shot_spec[0])
	print("CAPTURE_DONE")
	quit(0)
