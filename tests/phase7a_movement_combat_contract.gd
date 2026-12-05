extends SceneTree
## Verifies Phase VII-A player movement, dash tuning, wall-to-wall zigzag climbing
## across [48, 64, 80, 96, 112, 128, 160] px shafts, single-wall climb prevention,
## ledge mantle & dash-strike prototypes, weapon EE models, and Dev Lab hub modules.

const PlayerScript = preload("res://actors/player/player.gd")
const InputHelper = preload("res://systems/platform_input.gd")
const ArenaLib = preload("res://dev_lab/dev_lab_arena.gd")

var failures: int = 0
var failed_cases: Array[String] = []

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		failed_cases.append(msg)
		push_error("PHASE7A_FAIL: " + msg)

func _initialize() -> void:
	call_deferred("_run")

func _ensure_input_helper() -> void:
	if root.get_node_or_null("PlatformInput") == null:
		var ih := InputHelper.new()
		ih.name = "PlatformInput"
		root.add_child(ih)

func _release_all() -> void:
	var pi := root.get_node_or_null("PlatformInput")
	if pi != null and pi.has_method("release_actions"):
		pi.call("release_actions")

func _run() -> void:
	_ensure_input_helper()
	await process_frame

	# 1. Measure Dash Profiles & Wall Interruption
	var dash_arena := Node2D.new()
	root.add_child(dash_arena)
	ArenaLib.add_box(dash_arena, Vector2(400, 320), Vector2(1000, 40), 1, false)
	var stop_wall := ArenaLib.add_box(dash_arena, Vector2(210, 240), Vector2(20, 120), 1, false)
	stop_wall.position.x = 2000.0

	var p: CharacterBody2D = PlayerScript.new()
	dash_arena.add_child(p)
	var dash_results: Dictionary = {}
	for prof: String in ["baseline", "trial_400", "trial_420"]:
		p.apply_dash_profile(prof)
		p.cancel_transient_actions(true)
		p.dodge_cooldown = 0.0
		p.position = Vector2(80, 282)
		p.velocity = Vector2.ZERO
		p.facing = 1.0
		for _f in range(15):
			await physics_frame
		var start_x: float = p.global_position.x
		var active_dx := 0.0
		Input.action_press("dodge")
		for _f in range(32):
			await physics_frame
			if p.dodge_timer > 0.0:
				active_dx = p.global_position.x - start_x
		_release_all()
		var dx: float = p.global_position.x - start_x
		dash_results[prof] = {"active_dx": snappedf(active_dx, 0.1), "total_dx": snappedf(dx, 0.1)}
		print("PHASE7A_DASH profile=", prof, " speed=", p.dash_speed, " dur=", p.dash_duration, " active_dx=", dash_results[prof]["active_dx"], " total_dx=", dash_results[prof]["total_dx"])

	check(float(dash_results["baseline"]["active_dx"]) >= 55.0 and float(dash_results["baseline"]["active_dx"]) <= 82.0, "Baseline active dash dx out of expected ~68px range")
	check(float(dash_results["trial_400"]["active_dx"]) >= 98.0 and float(dash_results["trial_400"]["active_dx"]) <= 125.0, "Trial 400 active dash dx should cleanly measure ~112px")
	check(float(dash_results["trial_420"]["active_dx"]) > float(dash_results["trial_400"]["active_dx"]), "Trial 420 dash should exceed Trial 400")

	# Wall-hit dash interruption test
	p.apply_dash_profile("trial_400")
	p.dodge_cooldown = 0.0
	p.position = Vector2(120, 282)
	p.velocity = Vector2.ZERO
	p.facing = 1.0
	stop_wall.position = Vector2(180, 240)
	for _f in range(10):
		await physics_frame
	Input.action_press("dodge")
	var interrupted := false
	for _f in range(20):
		await physics_frame
		if p.is_on_wall() and p.dodge_timer == 0.0:
			interrupted = true
			break
	_release_all()
	check(interrupted, "Dashing head-on into solid wall must interrupt dodge cleanly")
	dash_arena.queue_free()
	await process_frame

	# 2. Wall-to-Wall Climbing Shaft Matrix: [48, 64, 80, 96, 112, 128, 160]
	var playable_gaps: Array[int] = []
	for gap: int in [48, 64, 80, 96, 112, 128, 160]:
		var sa := Node2D.new()
		root.add_child(sa)
		ArenaLib.add_box(sa, Vector2(200, 320), Vector2(500, 40), 1, false)
		ArenaLib.add_box(sa, Vector2(100, 80), Vector2(20, 440), 1, false)
		ArenaLib.add_box(sa, Vector2(110 + 10 + gap, 80), Vector2(20, 440), 1, false)
		var wp: CharacterBody2D = PlayerScript.new()
		wp.position = Vector2(110.0 + float(gap) * 0.5, 282.0)
		sa.add_child(wp)
		for _f in range(10):
			await physics_frame
		var base_y: float = wp.global_position.y
		var min_y: float = base_y
		var push_dir := -1.0
		var prev_normal := 0.0
		var alt_kicks := 0
		var hold_ticks := 0
		# Initial full jump toward left wall
		Input.action_press("jump")
		hold_ticks = 14
		Input.action_press("left")
		for tick in range(260):
			await physics_frame
			min_y = minf(min_y, wp.global_position.y)
			if hold_ticks > 0:
				hold_ticks -= 1
				if hold_ticks == 0:
					Input.action_release("jump")
			var wall_n := float(wp.call("_detect_wall_normal"))
			if not wp.is_on_floor() and not is_zero_approx(wall_n) and wall_n != prev_normal:
				prev_normal = wall_n
				alt_kicks += 1
				Input.action_release("jump")
				await physics_frame
				min_y = minf(min_y, wp.global_position.y)
				Input.action_press("jump")
				hold_ticks = 14
				push_dir = wall_n
				Input.action_release("left")
				Input.action_release("right")
				Input.action_press("right" if push_dir > 0.0 else "left")
			elif wp.is_on_floor() and tick > 15:
				break
		_release_all()
		var climb := base_y - min_y
		if alt_kicks >= 3 and climb >= 130.0:
			playable_gaps.append(gap)
		print("PHASE7A_WALL_SHAFT gap_px=", gap, " alt_kicks=", alt_kicks, " climb_px=", snappedf(climb, 0.1), " air_jumps_left=", wp.air_jumps)
		check(wp.air_jumps == 1, "Alternating wall jumps must preserve double jump (gap=%d)" % gap)
		sa.queue_free()
		await process_frame

	check(playable_gaps.has(64) and playable_gaps.has(80) and playable_gaps.has(96) and playable_gaps.has(112), "Core zigzag shaft widths 64, 80, 96, 112 must climb reliably; got " + str(playable_gaps))

	# 3. Single-wall climb prevention check (after 1st kick, repeated same-wall kicks must NOT keep climbing)
	var sw := Node2D.new()
	root.add_child(sw)
	ArenaLib.add_box(sw, Vector2(200, 320), Vector2(500, 40), 1, false)
	ArenaLib.add_box(sw, Vector2(100, 80), Vector2(20, 440), 1, false)
	var sp: CharacterBody2D = PlayerScript.new()
	sp.position = Vector2(130, 282)
	sw.add_child(sp)
	for _f in range(10):
		await physics_frame
	var start_single_y: float = sp.global_position.y
	var kick1_peak_y: float = start_single_y
	var after_repeats_min_y: float = start_single_y
	Input.action_press("left")
	for k in range(5):
		Input.action_press("jump")
		await physics_frame
		Input.action_release("jump")
		for _f in range(24):
			await physics_frame
			if k <= 1:
				kick1_peak_y = minf(kick1_peak_y, sp.global_position.y)
			else:
				after_repeats_min_y = minf(after_repeats_min_y, sp.global_position.y)
	_release_all()
	var repeat_gain := kick1_peak_y - after_repeats_min_y
	print("PHASE7A_SINGLE_WALL_CLIMB kick1_climb=", snappedf(start_single_y - kick1_peak_y, 0.1), " extra_repeat_gain=", snappedf(repeat_gain, 0.1))
	check(repeat_gain < 24.0, "Single bare wall must prevent infinite upward ratcheting after initial kick")
	sw.queue_free()
	await process_frame

	# 4. Weapon EE Models + Dash Strike + Ledge Mantle Prototypes
	var cp: CharacterBody2D = PlayerScript.new()
	root.add_child(cp)
	await process_frame
	for anim_c: String in ["ledge_mantle", "blade", "dodge", "run", "wall_slide", "wall_jump"]:
		check(is_instance_valid(cp.art) and cp.art.sprite_frames.has_animation(anim_c), "Missing clip: " + anim_c)

	# Measure sustained shots with 60 EE before exhaustion across Models A, B, C
	for model_id: String in ["baseline", "trial_reduced", "heat_only"]:
		cp.apply_weapon_energy_model(model_id)
		var counts: Dictionary = {}
		for wid: String in ["RIF01", "WPN01", "WPN02", "WPN03"]:
			cp.equip(wid)
			cp.energy = 60.0
			cp.heat = 0.0
			cp.overheated = false
			cp.shot_timer = 0.0
			var shots := 0
			for _s in range(65):
				cp.heat = 0.0
				cp.overheated = false
				cp.shot_timer = 0.0
				if cp.try_fire():
					shots += 1
				else:
					break
			counts[wid] = shots
		print("PHASE7A_WEAPON_MODEL model=", model_id, " shots_per_60ee=", counts)
		if model_id == "baseline":
			check(int(counts["RIF01"]) == 30 and int(counts["WPN02"]) == 12, "Baseline weapon endurance mismatch")
		elif model_id == "trial_reduced":
			check(int(counts["RIF01"]) == 60 and int(counts["WPN01"]) == 30 and int(counts["WPN02"]) == 20, "Reduced trial model endurance mismatch")
	cp.apply_weapon_energy_model("trial_reduced")

	# Dash Strike prototype check (opt-in only)
	check(not cp.dash_strike_enabled, "dash_strike_enabled must default false to preserve dodge/melee lock")
	cp.dash_strike_enabled = true
	cp.dodge_timer = 0.2
	cp.blade_timer = 0.0
	check(cp.can_melee(), "dash_strike_enabled prototype should allow melee during dodge")
	cp.queue_free()
	await process_frame

	# 5. Gameplay Dev Lab hub instantiation & 8-tab sweep
	var lab: Node2D = load("res://dev_lab/dev_lab_hub.tscn").instantiate()
	root.add_child(lab)
	await process_frame
	for lname: String in lab.LABS:
		lab.call("_switch_lab", lname)
		await process_frame
		check(lab.active_lab == lname and is_instance_valid(lab.player), "Failed to switch Dev Lab to " + lname)
	lab.queue_free()
	await process_frame

	print("PHASE7A_MOVEMENT_COMBAT_CONTRACT failures=", failures, " playable_shafts=", playable_gaps, " dash=", dash_results)
	quit(1 if failures else 0)
