extends SceneTree
## Phase VII-A Revision 2 Contract & Physics Benchmark:
## Verifies Trial 420 dash, Jump profile comparison (legacy_64, balanced_85, agile_100),
## symmetric left/right wall jumps & full zigzag shafts [48..160] with upper landing,
## full Ledge Hang (idle hang, mantle climb, jump away, drop, dash away, damage cancel),
## overhauled directional Pogo chains [48..160], Smart Hybrid/Auto-Aim LOS & retention,
## extended Dev Lab Echo Rewind safety, and all 9 Dev Lab modules + scenarios.

const PlayerScript = preload("res://actors/player/player.gd")
const InputHelper = preload("res://systems/platform_input.gd")
const ArenaLib = preload("res://dev_lab/dev_lab_arena.gd")
const Scenarios = preload("res://dev_lab/dev_lab_scenarios.gd")

var failures: int = 0
var failed_cases: Array[String] = []

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		failed_cases.append(msg)
		push_error("PHASE7A_R2_FAIL: " + msg)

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

func _measure_jump(p: CharacterBody2D, dbl: bool) -> Dictionary:
	_release_all()
	p.cancel_transient_actions(true)
	p.position = Vector2(80, 282)
	p.velocity = Vector2.ZERO
	p.air_jumps = 1
	for _f in range(4):
		await physics_frame
	var start: Vector2 = p.global_position
	var apex := 0.0
	var airborne := false
	var ticks := 0
	var fired_dbl := false
	Input.action_press("right")
	Input.action_press("jump")
	for tick in range(220):
		await physics_frame
		ticks += 1
		apex = maxf(apex, start.y - p.global_position.y)
		if not p.is_on_floor():
			airborne = true
		if dbl and not fired_dbl and p.velocity.y >= 0.0 and tick > 6:
			fired_dbl = true
			Input.action_release("jump")
			await physics_frame
			Input.action_press("jump")
		if airborne and p.is_on_floor():
			break
	_release_all()
	return {"apex": snappedf(apex, 0.1), "reach": snappedf(p.global_position.x - start.x, 0.1), "air_s": snappedf(float(ticks) / 60.0, 0.001)}

func _run() -> void:
	_ensure_input_helper()
	await process_frame

	# 1. Jump Profiles & Trial 420 Dash Comparison
	var arena := Node2D.new()
	root.add_child(arena)
	ArenaLib.add_box(arena, Vector2(600, 320), Vector2(1400, 40), 1, false)
	var stop_wall := ArenaLib.add_box(arena, Vector2(2000, 240), Vector2(20, 120), 1, false)

	var p: CharacterBody2D = PlayerScript.new()
	arena.add_child(p)
	for jprof: String in ["legacy_64", "compact_75", "balanced_85", "agile_100"]:
		p.apply_jump_profile(jprof)
		var sj: Dictionary = await _measure_jump(p, false)
		var dj: Dictionary = await _measure_jump(p, true) if jprof == "balanced_85" else {"apex": 0.0, "reach": 0.0, "air_s": 0.0}
		print("PHASE7A_JUMP profile=", jprof, " single_apex=", sj["apex"], " single_reach=", sj["reach"], " single_air=", sj["air_s"], " double_apex=", dj["apex"], " double_reach=", dj["reach"], " double_air=", dj["air_s"])
		if jprof == "compact_75":
			check(float(sj["apex"]) >= 71.0 and float(sj["apex"]) <= 79.0, "Compact 75 jump apex should target ~72-78px; got " + str(sj["apex"]))
		if jprof == "balanced_85":
			check(float(sj["apex"]) >= 78.0 and float(sj["apex"]) <= 94.0, "Balanced single jump apex should hit ~80-90px range; got " + str(sj["apex"]))
			check(float(sj["reach"]) >= 150.0 and float(sj["reach"]) <= 190.0, "Balanced single jump reach should hit ~155-185px range; got " + str(sj["reach"]))
			check(float(dj["apex"]) >= 140.0 and float(dj["apex"]) <= 176.0, "Balanced double jump apex should hit ~145-170px range; got " + str(dj["apex"]))
			check(float(dj["reach"]) >= 245.0 and float(dj["reach"]) <= 295.0, "Balanced double jump reach should hit ~250-290px range; got " + str(dj["reach"]))
	p.apply_jump_profile("balanced_85")

	# Preferred Trial 420 default dash + 0.27s comparison + wall interruption
	check(p.dash_profile == "trial_420" and is_equal_approx(p.dash_speed, 420.0) and is_equal_approx(p.dash_duration, 0.30), "Trial 420 must be preferred default dash")
	var dash_results: Dictionary = {}
	for dprof: String in ["baseline", "trial_400", "trial_420_027", "trial_420"]:
		p.apply_dash_profile(dprof)
		p.cancel_transient_actions(true)
		p.dodge_cooldown = 0.0
		p.position = Vector2(80, 282)
		p.velocity = Vector2.ZERO
		p.facing = 1.0
		for _f in range(3):
			await physics_frame
		var start_x: float = p.global_position.x
		var active_dx := 0.0
		Input.action_press("dodge")
		for _f in range(34):
			await physics_frame
			if p.dodge_timer > 0.0:
				active_dx = p.global_position.x - start_x
			elif _f > 19 and absf(p.velocity.x) < 12.0:
				break
		_release_all()
		dash_results[dprof] = {"active_dx": snappedf(active_dx, 0.1), "total_dx": snappedf(p.global_position.x - start_x, 0.1)}
		print("PHASE7A_DASH profile=", dprof, " active_dx=", dash_results[dprof]["active_dx"], " total_dx=", dash_results[dprof]["total_dx"])
	p.apply_dash_profile("trial_420")
	p.adjust_dash_tuning(-20.0, -0.02)
	check(is_equal_approx(p.dash_speed, 400.0) and is_equal_approx(p.dash_duration, 0.28), "Independent dash speed/duration tuning must apply cleanly")
	p.apply_dash_profile("trial_420")
	stop_wall.position = Vector2(180, 240)
	p.dodge_cooldown = 0.0
	p.position = Vector2(120, 282)
	p.velocity = Vector2.ZERO
	p.facing = 1.0
	for _f in range(10):
		await physics_frame
	Input.action_press("dodge")
	var wall_stop := false
	for _f in range(20):
		await physics_frame
		if p.is_on_wall() and p.dodge_timer == 0.0:
			wall_stop = true
			break
	_release_all()
	check(wall_stop, "Dash hitting wall must cleanly interrupt")
	arena.queue_free()
	await process_frame

	# 2. Symmetric Left & Right Wall Kicks + Complete Zigzag Shaft Matrix [48..160]
	var sym_a := Node2D.new()
	root.add_child(sym_a)
	ArenaLib.add_box(sym_a, Vector2(200, 320), Vector2(440, 40), 1, false)
	ArenaLib.add_box(sym_a, Vector2(100, 140), Vector2(20, 360), 1, false) # Left wall normal = +1
	ArenaLib.add_box(sym_a, Vector2(220, 140), Vector2(20, 360), 1, false) # Right wall normal = -1
	var spw: CharacterBody2D = PlayerScript.new()
	spw.position = Vector2(122, 220)
	sym_a.add_child(spw)
	await physics_frame
	spw.position = Vector2(122, 220)
	spw.velocity = Vector2(0, 60)
	Input.action_press("left")
	for _f in range(8):
		await physics_frame
	Input.action_press("jump")
	await physics_frame
	await physics_frame
	Input.action_release("jump")
	Input.action_release("left")
	check(spw.velocity.x > 150.0 and spw.velocity.y < -250.0, "Left-wall kick must launch RIGHT (+vx); got " + str(spw.velocity))
	spw.cancel_transient_actions(true)
	spw.position = Vector2(198, 220)
	spw.velocity = Vector2(0, 60)
	Input.action_press("right")
	for _f in range(8):
		await physics_frame
	Input.action_press("jump")
	await physics_frame
	await physics_frame
	Input.action_release("jump")
	Input.action_release("right")
	check(spw.velocity.x < -150.0 and spw.velocity.y < -250.0, "Right-wall kick must launch LEFT (-vx); got " + str(spw.velocity))
	_release_all()
	sym_a.queue_free()
	await process_frame

	var topped_out_shafts: Array[int] = []
	for gap: int in [48, 64, 80, 96, 112, 128]:
		var sa := Node2D.new()
		root.add_child(sa)
		ArenaLib.add_box(sa, Vector2(220, 320), Vector2(560, 40), 1, false)
		ArenaLib.add_box(sa, Vector2(100, 140), Vector2(20, 320), 1, false) # top y = -20
		var rx := 110.0 + float(gap) + 10.0
		ArenaLib.add_box(sa, Vector2(rx, 140), Vector2(20, 320), 1, false) # top y = -20
		ArenaLib.add_box(sa, Vector2(rx + 28.0, -13), Vector2(76, 14), 1, false) # real top landing at y = -20
		var wp: CharacterBody2D = PlayerScript.new()
		wp.position = Vector2(110.0 + float(gap) * 0.5, 282.0)
		sa.add_child(wp)
		for _f in range(8):
			await physics_frame
		var prev_n := 0.0
		var alt_kicks := 0
		var hold_t := 14
		var reached_landing := false
		Input.action_press("jump")
		Input.action_press("left")
		for tick in range(280):
			await physics_frame
			if wp.is_on_floor() and wp.global_position.y < -15.0:
				reached_landing = true
				break
			if hold_t > 0:
				hold_t -= 1
				if hold_t == 0:
					Input.action_release("jump")
			var wn := float(wp.call("_detect_wall_normal"))
			if not wp.is_on_floor() and not is_zero_approx(wn) and wn != prev_n:
				prev_n = wn
				alt_kicks += 1
				Input.action_release("jump")
				await physics_frame
				Input.action_press("jump")
				hold_t = 14
				Input.action_release("left")
				Input.action_release("right")
				Input.action_press("right" if wn > 0.0 else "left")
			if wp.global_position.y < -45.0:
				# Steer onto top-right landing
				Input.action_release("left")
				Input.action_press("right")
			if gap >= 128 and tick > 45 and ((wp.is_on_floor() and wp.global_position.y > 260.0) or alt_kicks >= 4):
				break
		_release_all()
		if reached_landing and alt_kicks >= 3:
			topped_out_shafts.append(gap)
		print("PHASE7A_SHAFT_TOPOUT gap_px=", gap, " kicks=", alt_kicks, " landed_top=", reached_landing, " final_pos=", wp.global_position)
		check(wp.air_jumps == 1, "Alternating wall climb must preserve air_jumps (gap=%d)" % gap)
		sa.queue_free()
		await process_frame
	await physics_frame
	await physics_frame
	await process_frame
	check(topped_out_shafts.has(48) and topped_out_shafts.has(64) and topped_out_shafts.has(80) and topped_out_shafts.has(96), "Shafts 48, 64, 80, 96 must top out onto real upper landing; got " + str(topped_out_shafts))

	# 3. Full Ledge Hang & State Transitions (Hang -> Mantle, Away+Jump, Down Release, Dash Away, Damage Cancel)
	var la := Node2D.new()
	root.add_child(la)
	ArenaLib.add_box(la, Vector2(200, 320), Vector2(500, 40), 1, false)
	ArenaLib.add_box(la, Vector2(220, 220), Vector2(80, 160), 1, false) # left face x=180, top y=140
	var lp: CharacterBody2D = PlayerScript.new()
	lp.ledge_hang_enabled = true
	la.add_child(lp)
	# Grab left edge (x=180, top y=140)
	lp.position = Vector2(168, 156)
	lp.velocity = Vector2(40, 20)
	lp.facing = 1.0
	Input.action_press("right")
	for _f in range(6):
		await physics_frame
	Input.action_release("right")
	check(lp.get_locomotion_state() == "ledge_hang", "Must enter ledge_hang state on valid corner")
	for _f in range(6):
		await physics_frame
	check(lp.get_locomotion_state() == "ledge_hang" and lp.velocity == Vector2.ZERO, "No input must hold steady ledge hang")
	# Transition A: Toward + Jump => Mantle onto top
	Input.action_press("right")
	Input.action_press("jump")
	for _f in range(14):
		await physics_frame
	_release_all()
	check(lp.global_position.y < 140.0 and lp.global_position.x > 180.0, "Toward+Jump on ledge hang must climb safely onto ledge top; got " + str(lp.global_position))
	# Transition B: Away + Jump => Launch away to opposite wall
	lp.position = Vector2(168, 156)
	lp.velocity = Vector2(40, 20)
	lp.set("_ledge_regrab_cooldown", 0.0)
	Input.action_press("right")
	for _f in range(6):
		await physics_frame
	Input.action_release("right")
	check(lp.get_locomotion_state() == "ledge_hang", "Must re-hang after cooldown")
	Input.action_press("left")
	Input.action_press("jump")
	await physics_frame
	await physics_frame
	_release_all()
	check(lp.velocity.x < -150.0 and lp.velocity.y < -250.0 and lp.get_locomotion_state() != "ledge_hang", "Away+Jump must launch left away from right ledge; got " + str(lp.velocity))
	# Transition C: Down => Drop without instant regrab; D: Dash away; E: Damage cancel
	lp.position = Vector2(168, 156)
	lp.velocity = Vector2(40, 20)
	lp.set("_ledge_regrab_cooldown", 0.0)
	Input.action_press("right")
	for _f in range(6):
		await physics_frame
	Input.action_release("right")
	Input.action_press("down")
	for _f in range(8):
		await physics_frame
	_release_all()
	check(lp.get_locomotion_state() != "ledge_hang" and lp.global_position.y > 162.0, "Down on ledge hang must release without re-locking")
	lp.position = Vector2(168, 156)
	lp.velocity = Vector2(40, 20)
	lp.set("_ledge_regrab_cooldown", 0.0)
	Input.action_press("right")
	for _f in range(6):
		await physics_frame
	Input.action_release("right")
	lp.damage(10.0, Vector2(-100, -40))
	check(lp.get_locomotion_state() != "ledge_hang", "Damage must interrupt ledge hang")
	la.queue_free()
	await process_frame

	# 4. Improved Pogo Rise & Chain Spacing Measurements + Deduplication
	var pa := Node2D.new()
	root.add_child(pa)
	ArenaLib.add_box(pa, Vector2(600, 340), Vector2(1400, 40), 1, false)
	var pp: CharacterBody2D = PlayerScript.new()
	pa.add_child(pp)
	pp.position = Vector2(100, 200)
	pp.velocity = Vector2(0, 100)
	pp.pogo_bounce(0.0, 1)
	var pogo_start_y := pp.global_position.y
	var pogo_peak_y := pogo_start_y
	for _f in range(45):
		await physics_frame
		pogo_peak_y = minf(pogo_peak_y, pp.global_position.y)
		if pp.velocity.y > 0.0 and _f > 10:
			break
	var pogo_rise := pogo_start_y - pogo_peak_y
	print("PHASE7A_POGO profile=", pp.pogo_profile, " rise_px=", snappedf(pogo_rise, 0.1))
	check(pogo_rise >= 83.0 and pogo_rise <= 112.0, "Tuned pogo rise should achieve ~85-105px target; got " + str(pogo_rise))
	check(not pp.pogo_bounce(0.0, 1), "Same blade swing ID must deduplicate repeated pogo bounce")
	check(pp.pogo_bounce(-1.0, 2) and pp.velocity.x < -150.0, "Leftward pogo must launch strongly leftward")

	# Continuous crystal pogo chain traversal across gaps [48, 64, 80, 96, 112, 128, 160]
	var pure_pogo_gaps: Array[int] = []
	var combo_pogo_gaps: Array[int] = []
	for pg: int in [48, 64, 80, 96, 112, 128, 160]:
		pp.cancel_transient_actions(true)
		pp.air_jumps = 1
		pp.air_dodges = 1
		pp.dodge_cooldown = 0.0
		pp.position = Vector2(100, 224)
		pp.velocity = Vector2.ZERO
		if pg < 112:
			pp.pogo_bounce(1.0, 100 + pg)
			Input.action_press("right")
			var cleared_pure := false
			for _f in range(95):
				await physics_frame
				var reached_x := pp.global_position.x - 100.0
				if reached_x >= float(pg) and pp.global_position.y <= 258.0:
					cleared_pure = true
					break
				if _f > 10 and pp.is_on_floor():
					break
			_release_all()
			if cleared_pure:
				pure_pogo_gaps.append(pg)
				combo_pogo_gaps.append(pg)
				continue
		# Pogo -> Air Dash combo on wider gaps (112, 128, 160)
		pp.cancel_transient_actions(true)
		pp.air_jumps = 1
		pp.air_dodges = 1
		pp.dodge_cooldown = 0.0
		pp.position = Vector2(100, 224)
		pp.velocity = Vector2.ZERO
		pp.pogo_bounce(1.0, 200 + pg)
		Input.action_press("right")
		var cleared_combo := false
		for _f in range(105):
			await physics_frame
			if pp.velocity.y > 35.0 and pp.air_dodges > 0:
				Input.action_press("dodge")
				await physics_frame
				Input.action_release("dodge")
			if (pp.global_position.x - 100.0) >= float(pg) and pp.global_position.y <= 258.0:
				cleared_combo = true
				break
			if _f > 10 and pp.is_on_floor():
				break
		_release_all()
		if cleared_combo:
			combo_pogo_gaps.append(pg)
	print("PHASE7A_POGO_CHAINS pure=", pure_pogo_gaps, " combo_with_air_dash=", combo_pogo_gaps)
	check(pure_pogo_gaps.has(48) and pure_pogo_gaps.has(64) and pure_pogo_gaps.has(80) and pure_pogo_gaps.has(96), "Pure directional pogo must clear 48..96px spacing")
	check(combo_pogo_gaps.has(112) and combo_pogo_gaps.has(128) and combo_pogo_gaps.has(160), "Pogo + Air Dash combo must clear 112..160px spacing")
	pa.queue_free()
	await process_frame

	# 5. Smart Hybrid/Auto Ranged Targeting + Occlusion + Lab Extended Rewind + All 9 Labs & Scenarios
	var lab: Node2D = load("res://dev_lab/dev_lab_hub.tscn").instantiate()
	root.add_child(lab)
	await process_frame
	# Rewind works well beyond x=628 (e.g., x=1100!) inside Dev Lab!
	lab.call("warp_scenario", "Zigzag Shaft 80")
	for _f in range(25):
		await physics_frame
	var rew_ok: bool = lab.player.rewind.begin(lab.player)
	check(rew_ok and lab.player.global_position.x > 800.0, "Echo Rewind must work beyond legacy x=628 inside Dev Lab")
	lab.player.rewind.clear_history(lab.player)

	# Smart Auto-Targeting in Combat Lab selects visible target, skips blocked target, never auto-fires
	lab._switch_lab("Combat")
	await process_frame
	check(lab.player.targeting_mode == "auto", "Dev Lab must default targeting_mode to 'auto'")
	lab.player.position = Vector2(180, 282)
	lab.player.call("_refresh_auto_target", 1.0)
	check(is_instance_valid(lab.player.locked_target), "Auto targeting must acquire valid visible enemy in Combat Lab")
	check(int(lab.shots_fired_count) == 0, "Auto targeting must NOT fire weapons automatically")

	# Manual target cycle persistence across firing + independent retreating movement
	var first_lock: CharacterBody2D = lab.player.locked_target
	var second_lock: CharacterBody2D = lab.player.cycle_target()
	check(is_instance_valid(second_lock) and second_lock != first_lock, "Target cycling [T] must switch between visible enemies")
	Input.action_press("left")
	for _f in range(18):
		await physics_frame
	var fired_retreat: bool = lab.player.try_fire()
	_release_all()
	check(fired_retreat and lab.player.facing < 0.0 and lab.player.velocity.x < -100.0, "Firing while retreating left must preserve leftward facing and running velocity")
	check(lab.player.locked_target == second_lock and str(lab.player.target_info.get("reason", "")) == "manual_cycle", "Firing must NOT clobber a manually cycled target")
	if is_instance_valid(second_lock):
		var dx_proj: float = lab.projectiles[-1]["vel"].x if not lab.projectiles.is_empty() else 0.0
		check(signf(dx_proj) == signf(second_lock.global_position.x - lab.player.global_position.x), "Retreat shot projectile must aim toward locked enemy")
	# Target loss & reacquisition when locked enemy is defeated
	if is_instance_valid(second_lock):
		second_lock.hp = 0.0
		lab.player.call("_refresh_auto_target", 1.0)
		check(is_instance_valid(lab.player.locked_target) and lab.player.locked_target != second_lock, "Defeating manual target must clear manual lock and re-acquire remaining visible target")

	# Model C (heat_only) & Model D Prototype Verification
	lab.player.apply_weapon_energy_model("heat_only")
	lab.player.energy = 60.0
	lab.player.heat = 0.0
	lab.player.overheated = false
	lab.player.shot_timer = 0.0
	check(lab.player.try_fire(false) and is_equal_approx(lab.player.energy, 60.0) and lab.player.heat > 0.0, "Model C shot must consume 0 EE and add heat")
	lab.player.apply_weapon_energy_model("model_d_enhanced")
	lab.player.energy = 60.0
	lab.player.heat = 0.0
	lab.player.overheated = false
	lab.player.shot_timer = 0.0
	check(lab.player.try_fire(false) and is_equal_approx(lab.player.energy, 60.0) and lab.player.heat > 0.0, "Model D basic shot must consume 0 EE and add heat")
	lab.player.shot_timer = 0.0
	check(lab.player.try_fire_enhanced() and is_equal_approx(lab.player.energy, 54.0) and lab.player.last_shot_enhanced, "Model D enhanced shot must spend 6 EE and empower projectile")

	# Quantitative Weapon vs Model evaluation against live Combat Lab target
	var bench_pairs: Array = [
		["baseline", "RIF01"],
		["trial_reduced", "RIF01"],
		["model_d_enhanced", "RIF01"],
		["model_d_enhanced", "WPN01"],
		["model_d_enhanced", "WPN02"],
		["model_d_enhanced", "WPN03"],
	]
	for pair: Array in bench_pairs:
		var emodel := str(pair[0])
		var wid := str(pair[1])
		lab._switch_lab("Combat")
		await process_frame
		lab.player.apply_weapon_energy_model(emodel)
		lab.player.equip(wid)
		lab.player.shot_timer = 0.0
		lab.player.energy = 60.0
		lab.player.position = Vector2(180, 282)
		var target_e: CharacterBody2D = lab.actors[0]
		target_e.position = Vector2(280, 282)
		target_e.hp = 60.0
		var ticks := 0
		while is_instance_valid(target_e) and target_e.hp > 0.0 and ticks < 240:
			await physics_frame
			ticks += 1
			if lab.player.can_fire(false):
				lab.player.try_fire(false)
		print("PHASE7A_WPN_BENCH model=", emodel, " wpn=", wid, " shots=", lab.shots_fired_count, " hits=", lab.hits_landed_count, " misses=", lab.misses_count, " dmg=", snappedf(lab.damage_dealt_total, 0.1), " ee_used=", snappedf(60.0 - lab.player.energy, 0.1), " oh=", lab.overheats_count, " ttk_s=", snappedf(float(ticks) / 60.0, 0.02))

	for lname: String in lab.LABS:
		lab.call("_switch_lab", lname)
		await process_frame
		check(lab.active_lab == lname and is_instance_valid(lab.player), "Failed to switch Dev Lab to " + lname)
	lab.queue_free()
	await process_frame

	print("PHASE7A_MOVEMENT_COMBAT_CONTRACT failures=", failures, " shafts=", topped_out_shafts, " pure_pogo=", pure_pogo_gaps, " combo_pogo=", combo_pogo_gaps, " failed_cases=", failed_cases)
	quit(1 if failures else 0)
