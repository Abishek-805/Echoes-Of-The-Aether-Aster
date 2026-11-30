extends SceneTree
## Sustained rendered performance benchmark across biome traversal, combat particles,
## moving lifts, restored waterfalls/wildlife, Echo Rewind ribbon, Exploration Map pan/zoom,
## and save/destroy/reload continuity. Run with rendered display (not --headless).

const BENCH_SAVE := "user://benchmark_sustained_tmp.json"

func _initialize() -> void:
	call_deferred("_run")

func _sample_frames(frame_times_ms: Array[float], mem_peaks_mb: Array[float], count: int) -> void:
	var prev_us := Time.get_ticks_usec()
	for _i in range(count):
		await process_frame
		var now_us := Time.get_ticks_usec()
		frame_times_ms.append(float(now_us - prev_us) / 1000.0)
		prev_us = now_us
		mem_peaks_mb.append(float(OS.get_static_memory_usage()) / 1048576.0)

func _percentile(sorted_vals: Array[float], pct: float) -> float:
	if sorted_vals.is_empty():
		return 0.0
	var idx := clampi(int(round(pct * float(sorted_vals.size() - 1))), 0, sorted_vals.size() - 1)
	return sorted_vals[idx]

func _run() -> void:
	var world: Node2D = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = true
	world.stories_enabled = false
	world.save_path = BENCH_SAVE
	root.add_child(world)
	# Warmup 20 frames (excluded from percentile stats to avoid first-frame shader compile noise)
	for _w in range(20):
		await process_frame

	var times_ms: Array[float] = []
	var mem_samples: Array[float] = []

	# 1. Opening traverse & active rifle firing (Guild Town -> Outer Wilds foliage/birds)
	Input.action_press("right")
	Input.action_press("aim_right")
	Input.action_press("fire")
	await _sample_frames(times_ms, mem_samples, 180)
	Input.action_release("fire")
	Input.action_release("aim_right")
	Input.action_release("right")

	# 2. Restored Water Garden + Float Deck lift + particles/waterfalls/fish
	world.flags["SLUICE_OPEN"] = true
	world.flags["WARDEN_DOWN"] = true
	world.flags["B01_DEFEATED"] = true
	world.flags["GARDEN_RESTORED"] = true
	world._apply_world_gates()
	world.player.position = Vector2(8860, 542)
	world.camera.reset_smoothing()
	Input.action_press("right")
	await _sample_frames(times_ms, mem_samples, 120)
	Input.action_release("right")
	Input.action_press("left")
	await _sample_frames(times_ms, mem_samples, 60)
	Input.action_release("left")

	# 3. Active Boss Arena hazards + projectiles + camera trauma (Warden Court B01 simulation)
	world.player.position = Vector2(14800, 542)
	world.camera.reset_smoothing()
	Input.action_press("aim_right")
	Input.action_press("fire")
	await _sample_frames(times_ms, mem_samples, 150)
	Input.action_release("fire")
	Input.action_release("aim_right")

	# 4. Active Echo Rewind ribbon playback
	world.flags["REWIND_ACQUIRED"] = true
	world.player.rewind_unlocked = true
	world.player.energy = world.player.capacity
	Input.action_press("right")
	await _sample_frames(times_ms, mem_samples, 45)
	Input.action_release("right")
	world.player.rewind.begin(world.player)
	await _sample_frames(times_ms, mem_samples, 75)

	# 5. Exploration Map toggle + real terrain silhouette pan/zoom
	world._toggle_map()
	Input.action_press("right")
	await _sample_frames(times_ms, mem_samples, 45)
	Input.action_release("right")
	world._toggle_map()

	# 6. Save + Destroy + Reload benchmark
	var reload_t0 := Time.get_ticks_usec()
	world._save_progress()
	world.queue_free()
	await process_frame
	await process_frame
	var reloaded: Node2D = load("res://world/continuous_world.tscn").instantiate()
	reloaded.persistence_enabled = true
	reloaded.stories_enabled = false
	reloaded.save_path = BENCH_SAVE
	root.add_child(reloaded)
	await process_frame
	var reload_ms := float(Time.get_ticks_usec() - reload_t0) / 1000.0
	await _sample_frames(times_ms, mem_samples, 30)
	reloaded.queue_free()

	var dir := DirAccess.open("user://")
	if dir != null:
		for sfx: String in ["", ".backup", ".tmp"]:
			if dir.file_exists("benchmark_sustained_tmp.json" + sfx):
				dir.remove("benchmark_sustained_tmp.json" + sfx)

	var sorted := times_ms.duplicate()
	sorted.sort()
	var sum_ms := 0.0
	for v: float in times_ms:
		sum_ms += v
	var avg_ms := sum_ms / maxf(1.0, float(times_ms.size()))
	var peak_mem := 0.0
	for m: float in mem_samples:
		peak_mem = maxf(peak_mem, m)
	var out := {
		"frames_sampled": times_ms.size(),
		"warmup_excluded": 20,
		"avg_ms": snappedf(avg_ms, 0.01),
		"avg_fps": snappedf(1000.0 / maxf(0.01, avg_ms), 0.1),
		"p50_ms": snappedf(_percentile(sorted, 0.50), 0.01),
		"p95_ms": snappedf(_percentile(sorted, 0.95), 0.01),
		"p99_ms": snappedf(_percentile(sorted, 0.99), 0.01),
		"worst_ms": snappedf(sorted[-1], 0.01) if not sorted.is_empty() else 0.0,
		"save_destroy_reload_ms": snappedf(reload_ms, 0.01),
		"peak_static_mem_mb": snappedf(peak_mem, 0.01),
	}
	print("BENCHMARK_SUSTAINED=", JSON.stringify(out))
	quit(0)
