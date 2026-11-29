extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/previews"))
	var packed := load("res://world/continuous_world.tscn") as PackedScene
	var world: Node2D = packed.instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	root.add_child(world)
	for shot_spec: Array in [
		["cw_guild_town", Vector2(260, 282)],
		["p4_guild_town_visual", Vector2(440, 282)],
		["p4_artificer_visual", Vector2(820, 282)],
		["p4_outer_wilds_visual", Vector2(1880, 260)],
		["p4_hunters_reach_visual", Vector2(3980, 200)],
		["p4_survey_camp_visual", Vector2(4860, 282)],
		["cw_upper_canopy", Vector2(3100, -102)],
		["cw_sluice_cavern", Vector2(6140, 542)],
		["cw_folded_depths", Vector2(16000, 922)],
		["cw_broken_gate", Vector2(17880, 282)],
	]:
		world.player.position = shot_spec[1]
		world.player.velocity = Vector2.ZERO
		if is_instance_valid(world.camera):
			world.camera.reset_smoothing()
		for _f in range(8):
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		if img != null:
			img.save_png("res://art/previews/%s.png" % shot_spec[0])
	print("CAPTURE_DONE")
	quit(0)
