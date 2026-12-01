extends SceneTree

## Fast rendered capture sweep for the Phase VI Opening Benchmark:
## Title Screen, Guild Town, Guild Undercroft, Outer Wilds, Hunter's Reach, and Regional Map.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/previews"))

	# 1. Title Screen
	var title_scene := load("res://ui/title.tscn") as PackedScene
	var title := title_scene.instantiate()
	root.add_child(title)
	for _tf in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var timg: Image = root.get_texture().get_image()
	if timg != null:
		timg.save_png("res://art/previews/p4_title_screen.png")
	title.queue_free()
	await process_frame

	# 2. Opening Benchmark World Shots
	var packed := load("res://world/continuous_world.tscn") as PackedScene
	var world: Node2D = packed.instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	root.add_child(world)

	for shot: Array in [
		["p4_guild_town_visual", Vector2(290, 282)],
		["p4_artificer_visual", Vector2(820, 282)],
		["p6_guild_undercroft", Vector2(1060, 412)],
		["p4_outer_wilds_visual", Vector2(1900, 282)],
		["p4_outer_cache_m02", Vector2(2560, 158)],
		["p4_hunters_reach_visual", Vector2(3400, 282)],
		["p4_hunters_blind_m03", Vector2(3720, 110)],
		["p6_skyhunt_warp", Vector2(4160, 240)],
	]:
		world.player.position = shot[1]
		world.player.velocity = Vector2.ZERO
		if is_instance_valid(world.camera):
			world.camera.reset_smoothing()
		for _f in range(8):
			await process_frame
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		if img != null:
			img.save_png("res://art/previews/%s.png" % shot[0])

	# 3. Regional Exploration Map centered on Opening Benchmark
	for mx: int in range(0, 24):
		for my: int in range(-1, 5):
			world.explored_cells["%d,%d" % [mx, my]] = true
	for lm_id: String in ["TOW-MEM", "TOW-GUILD", "TOW-YARD", "OUT-TRAIL", "OUT-BROOK", "OUT-CACHE", "HUN-TRAIL", "HUN-TOWER"]:
		world.discovered[lm_id] = true
	world.player.position = Vector2(1900, 282)
	world.flags["BRIDGE_OPEN"] = true
	world._toggle_map()
	for _mf in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	var map_img: Image = root.get_texture().get_image()
	if map_img != null:
		map_img.save_png("res://art/previews/p4_map_preview.png")
	world._toggle_map()

	print("OPENING_BENCHMARK_CAPTURED ok")
	quit(0)
