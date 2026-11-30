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
		["p4_sluice_waterwheel", Vector2(6220, 542)],
		["p4_sluice_warden", Vector2(7680, 542)],
		["p4_rootspan_canopy", Vector2(9050, 192)],
		["p4_water_garden", Vector2(9020, 542)],
		["p4_moss_hollow_b02", Vector2(9760, 412)],
		["p4_reliquary_foundry", Vector2(10880, 282)],
		["cw_upper_canopy", Vector2(3100, -102)],
		["cw_sluice_cavern", Vector2(6140, 542)],
		["cw_folded_depths", Vector2(16000, 922)],
		["cw_broken_gate", Vector2(17880, 282)],
		# Batch 3: Ancient Civilization (Survey Vault -> Echo Reservoir)
		["p4_survey_vault", Vector2(11480, 282)],
		["p4_warped_verge", Vector2(12240, 254)],
		["p4_veraya_fold", Vector2(12960, 254)],
		["p4_veraya_annex", Vector2(13120, 412)],
		["p4_silent_gallery", Vector2(13780, 282)],
		["p4_echo_reservoir", Vector2(14540, 520)],
		["p4_reservoir_b03", Vector2(14840, 520)],
		# Batch 4: Rewind Sanctuary -> Warp-Broken Gate
		["p4_rewind_sanctuary", Vector2(15260, 282)],
		["p4_p09_shutter_lane", Vector2(15400, 446)],
		["p4_folded_depths_junc", Vector2(15960, 926)],
		["p4_devourer_nest_b05", Vector2(16400, 926)],
		["p4_final_approach", Vector2(17020, 282)],
		["p4_broken_gate_b06", Vector2(17920, 282)],
		["p4_outer_cache_m02", Vector2(2590, 158)],
		["p4_hunters_blind_m03", Vector2(3740, 110)],
		["p4_e04_turret", Vector2(10900, 80)],
		["p4_e06_keeper", Vector2(11460, 282)],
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
	# Restored Batch 2-3 visual comparison (SLUICE_OPEN, GARDEN_RESTORED, WORKS_POWER, RESERVOIR_STABLE)
	world.flags["SLUICE_OPEN"] = true
	world.flags["GARDEN_RESTORED"] = true
	world.flags["WORKS_POWER"] = true
	world.flags["RESERVOIR_STABLE"] = true
	world._apply_world_gates()
	for restored_spec: Array in [
		["p4_sluice_waterwheel_active", Vector2(6220, 542)],
		["p4_water_garden_restored", Vector2(9020, 542)],
		["p4_reliquary_powered", Vector2(10880, 282)],
		["p4_echo_reservoir_active", Vector2(14540, 520)],
	]:
		world.player.position = restored_spec[1]
		world.player.velocity = Vector2.ZERO
		if is_instance_valid(world.camera):
			world.camera.reset_smoothing()
		for _f in range(10):
			await process_frame
		await RenderingServer.frame_post_draw
		var img2: Image = root.get_texture().get_image()
		if img2 != null:
			img2.save_png("res://art/previews/%s.png" % restored_spec[0])
	# Capture production Metroidvania exploration map with partial fog intact
	for mx: int in range(48, 59):
		for my: int in range(2, 6):
			world.explored_cells["%d,%d" % [mx, my]] = true
	world.discovered["SLU-WARD"] = true
	world.discovered["ROT-BRIDGE"] = true
	world.discovered["ROT-GARDEN"] = true
	world.discovered["ROT-CANOPY"] = true
	world.player.position = Vector2(9020, 542)
	world.flags["SPILL_OPEN"] = true
	world.flags["WARDEN_DOWN"] = true
	world._toggle_map()
	for _mf in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var map_img: Image = root.get_texture().get_image()
	if map_img != null:
		map_img.save_png("res://art/previews/p4_map_preview.png")
	world._toggle_map()
	print("CAPTURE_DONE")
	quit(0)
