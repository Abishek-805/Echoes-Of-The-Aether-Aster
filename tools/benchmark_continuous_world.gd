extends SceneTree
## Measures rendered frame times, active nodes/projectiles, static memory,
## and save-file JSON byte size across heavy regions of continuous_world.tscn.

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://world/continuous_world.tscn") as PackedScene
	var world: Node2D = packed.instantiate()
	world.persistence_enabled = true
	world.stories_enabled = false
	world.save_path = "user://benchmark_probe.json"
	root.add_child(world)
	for _w in range(6):
		await process_frame

	var regions: Array = [
		["Guild Town", Vector2(440, 282)],
		["Rootspan", Vector2(9020, 542)],
		["Veraya Fold", Vector2(12960, 254)],
		["Folded Depths", Vector2(16000, 926)],
		["Warp-Broken Gate", Vector2(17920, 282)],
	]
	for spec: Array in regions:
		world.player.position = spec[1]
		world.player.velocity = Vector2.ZERO
		if is_instance_valid(world.camera):
			world.camera.reset_smoothing()
		for _warm in range(10):
			await process_frame
		var max_ms := 0.0
		var sum_ms := 0.0
		var samples := 60
		for _i in range(samples):
			var t0 := Time.get_ticks_usec()
			await process_frame
			var dt_ms := float(Time.get_ticks_usec() - t0) / 1000.0
			sum_ms += dt_ms
			max_ms = maxf(max_ms, dt_ms)
		print("BENCH_REGION region=", spec[0], " avg_ms=", snappedf(sum_ms / samples, 0.01), " max_ms=", snappedf(max_ms, 0.01), " actors=", world.actors.size(), " total_nodes=", get_node_count())

	world._save_progress()
	var fa := FileAccess.open("user://benchmark_probe.json", FileAccess.READ)
	var save_bytes := fa.get_length() if fa != null else 0
	if fa != null:
		fa.close()
	var mem_mb := snappedf(float(OS.get_static_memory_usage()) / (1024.0 * 1024.0), 0.1)
	var peak_mb := snappedf(float(OS.get_static_memory_peak_usage()) / (1024.0 * 1024.0), 0.1)
	print("BENCH_SUMMARY mem_mb=", mem_mb, " peak_mb=", peak_mb, " save_bytes=", save_bytes)
	quit(0)
