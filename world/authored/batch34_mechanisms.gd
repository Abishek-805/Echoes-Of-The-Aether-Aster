extends RefCounted
## Batch 3-4 Mechanism Controller for Echoes of the Aether: Aster.
## Handles P04..P11, M09..M16, real Layer-5 Rewind shutter mastery (P09/M14/M16),
## fixed interplanetary/regional endpoints (PATH-061/062/067/078/086/088), domain transitions,
## SideStoryTracker live evaluation, and visual indicators without bloating continuous_world.gd.

const SideStoryTracker = preload("res://systems/side_story_tracker.gd")

# --- Early-World Optional Shrine Positions (M02 Outer Wilds, M03 Hunter's Reach) ---
const M02_NODES := [Vector2(2538, 158), Vector2(2568, 158), Vector2(2644, 158)] # Source -> Service Relay -> Receiver
const M02_SPUR_POS := Vector2(2606, 158) # Dead Archive Spur (resets M02 circuit)
const M03_TAGS := [Vector2(3540, 254), Vector2(3648, 158), Vector2(3760, 110)] # Tag 1 -> Boot Scuff -> Hunter Blind
const M03_DECOY_POS := Vector2(3592, 254) # Animal trail decoy (resets M03 trail)

# --- Canon Mechanism Positions ---
const M09_SHELF_POS := Vector2(11480, 96)
const PATH086_TOP_POS := Vector2(11620, 96)
const SUR_MAP_POS := Vector2(11820, 412)

const WAR_P05_NODES := [Vector2(12280, 254), Vector2(12380, 254), Vector2(12480, 254)] # 1=Continuous Diamond
const M10_LOOP_POS := Vector2(12380, 128)
const PATH062_WAR_POS := Vector2(12540, 128)
const WAR_FOLD_POS := Vector2(12640, 254)
const PATH078_WAR_POS := Vector2(12140, 446)

const VER_ATRIUM_FOLD_POS := Vector2(12780, 254)
const PATH062_VER_POS := Vector2(13000, 254)
const M11_ANNEX_POS := Vector2(13240, 412)
const VER_SKY_FOLD_POS := Vector2(13340, 160)
const PATH088_VER_POS := Vector2(12820, 412)

const SIL_WARP_ARRIVAL := Vector2(13500, 282)
const M12_SHRINE_POS := Vector2(13780, 144)

const RES_P06_VAULT_POS := Vector2(14520, 542)
const RES_P06_RELEASE_POS := Vector2(14600, 542)
const RES_P06_STORAGE_POS := Vector2(14680, 542)
const RES_P06_COMMIT_POS := Vector2(14730, 542)
const M13_OVERFLOW_POS := Vector2(14420, 686)
const PATH078_RES_POS := Vector2(14300, 686)

const P07_ISOLATOR_WEST := Vector2(15065, 282)
const P07_ISOLATOR_EAST := Vector2(15135, 192)
const P08_SYNC_POS := Vector2(15495, 282)

const P09_WEST_RESET_POS := Vector2(15220, 446)
const P09_SWITCH_POS := Vector2(15280, 446)
const P09_PAD_POS := Vector2(15500, 446)
const P09_RECHARGE_POS := Vector2(15540, 446)

const PATH086_FOL_POS := Vector2(15760, 446)
const M16_PAD_POS := Vector2(15840, 606)
const PATH088_FOL_POS := Vector2(15800, 606)
const M16_SWITCH_POS := Vector2(16000, 606)
const M16_RESET_POS := Vector2(16060, 606)

const P10_RESET_BAIT_POS := Vector2(15820, 926)
const P10_NODES := [Vector2(15880, 926), Vector2(15950, 926), Vector2(16040, 926)]
const M14_PAD_POS := Vector2(16180, 926)
const M14_SWITCH_POS := Vector2(16260, 926)

const P11_STAB_A_POS := Vector2(16860, 206)
const P11_STAB_B_POS := Vector2(17060, 94)
const P11_STAB_C_POS := Vector2(17060, 446)
const P11_CONTROL_POS := Vector2(17260, 282)
const M15_NICHE_POS := Vector2(17420, 126)

static func update_tick(world: Node2D) -> void:
	var p: CharacterBody2D = world.player
	var flags: Dictionary = world.flags
	var b3: Dictionary = world._b3
	var b4: Dictionary = world._b4

	# Switch rewind domain identity when inside Veraya Fold (x=12700..13424) vs Eldara
	var desired_domain := "veraya-fold" if (p.position.x >= 12700.0 and p.position.x <= 13424.0) else "eldara-veraya-continuous"
	if str(p.get_meta("rewind_domain_id", "")) != desired_domain:
		p.set_meta("rewind_domain_id", desired_domain)
		p.rewind.clear_history(p)

	# Genuine Layer-5 Rewind Shutter Trials (P09, M16, M14) tracked in transient world.rewind_trials:
	# Never store ints in world.flags (SaveValidator enforces strict bool flags).
	var rt: Dictionary = world.rewind_trials
	if flags.get("REWIND_ACQUIRED", false) and not flags.get("REWIND_TRAINED", false):
		if _trial_crossed(rt, "P09", p, 15392.0, false, 15455.0, 15640.0, 380.0, 470.0):
			flags["REWIND_TRAINED"] = true
			rt.erase("P09")
			world._apply_world_gates()
			world._sfx("heal")
			world._burst(p.position, Color("aef9eb"), 16)
			world._save_progress()
			world.hud.show_zone("Echo Rewind Mastery Verified — Lower Service Route Open")
		elif not p.rewind.playing and bool(rt.get("P09", {}).get("switch_on", false)) and int(p.rewind.last_attempt.get("id", 0)) > int(rt.get("P09", {}).get("attempt_id", 0)):
			rt["P09"]["attempt_id"] = int(p.rewind.last_attempt.get("id", 0))
			world.hud.show_zone("Rewind must traverse closed shutter (x=15392) back to Return Pad")

	if not flags.get("REWIND_RETURN", false):
		if _trial_crossed(rt, "M16", p, 15920.0, true, 15740.0, 15904.0, 540.0, 630.0):
			flags["REWIND_RETURN"] = true
			rt.erase("M16")
			world._apply_world_gates()
			world._sfx("pickup")
			world._save_progress()
			world.hud.show_zone("Service Alcove Return (PATH-088) Unlocked")
		elif not p.rewind.playing and bool(rt.get("M16", {}).get("switch_on", false)) and int(p.rewind.last_attempt.get("id", 0)) > int(rt.get("M16", {}).get("attempt_id", 0)):
			rt["M16"]["attempt_id"] = int(p.rewind.last_attempt.get("id", 0))
			world.hud.show_zone("Rewind must traverse closed M16 shutter west into the alcove")

	if not flags.get("NEST_LATCH", false):
		if _trial_crossed(rt, "M14", p, 16224.0, true, 16120.0, 16216.0, 860.0, 960.0):
			flags["PREDATOR_LATCH_SOLVED"] = true
			flags["NEST_LATCH"] = true
			rt.erase("M14")
			world._apply_world_gates()
			world._sfx("pickup")
			world._save_progress()
			world.hud.show_zone("Devourer Nest Latch Solved — Optional Nest Open")
		elif not p.rewind.playing and bool(rt.get("M14", {}).get("switch_on", false)) and int(p.rewind.last_attempt.get("id", 0)) > int(rt.get("M14", {}).get("attempt_id", 0)):
			rt["M14"]["attempt_id"] = int(p.rewind.last_attempt.get("id", 0))
			world.hud.show_zone("Rewind must traverse closed M14 latch west to open Nest")

	# Update dynamic visuals & Layer-5 shutters
	if not b3.is_empty():
		var vglow: Node2D = b3.get("vault_glow")
		if is_instance_valid(vglow):
			vglow.visible = bool(flags.get("ARCHIVE_ALIGNED", false))
		var stable := bool(flags.get("RESERVOIR_STABLE", false))
		var alarm: Node2D = b3.get("res_alarm")
		if is_instance_valid(alarm):
			alarm.visible = not stable
		for wn: Node2D in b3.get("res_wet", []):
			if is_instance_valid(wn):
				wn.visible = stable
	if not b4.is_empty():
		world._set_gate_open(b4.get("p09_shutter"), not bool(rt.get("P09", {}).get("switch_on", false)) or bool(flags.get("REWIND_TRAINED", false)))
		world._set_gate_open(b4.get("m16_shutter"), not bool(rt.get("M16", {}).get("switch_on", false)) or bool(flags.get("REWIND_RETURN", false)))
		world._set_gate_open(b4.get("m14_shutter"), not bool(rt.get("M14", {}).get("switch_on", false)) or bool(flags.get("NEST_LATCH", false)))

static func _trial_crossed(rt: Dictionary, tid: String, p: CharacterBody2D, shutter_x: float, dest_is_west: bool, dmin_x: float, dmax_x: float, dmin_y: float, dmax_y: float) -> bool:
	var trial: Dictionary = rt.get(tid, {})
	if not bool(trial.get("switch_on", false)) or p.rewind.playing:
		return false
	var att: Dictionary = p.rewind.last_attempt
	if not bool(att.get("completed", false)) or int(att.get("id", 0)) <= int(trial.get("attempt_id", 0)):
		return false
	var start_pos: Vector2 = att.get("start_pos", Vector2.ZERO)
	var end_pos: Vector2 = att.get("end_pos", Vector2.ZERO)
	var min_x: float = float(att.get("min_x", start_pos.x))
	var max_x: float = float(att.get("max_x", start_pos.x))
	var crossed: bool = (start_pos.x > shutter_x + 8.0 and end_pos.x < shutter_x - 8.0 and min_x < shutter_x - 8.0 and max_x > shutter_x + 8.0) if dest_is_west else (start_pos.x < shutter_x - 8.0 and end_pos.x > shutter_x + 8.0 and min_x < shutter_x - 8.0 and max_x > shutter_x + 8.0)
	if not crossed:
		return false
	return end_pos.x >= dmin_x and end_pos.x <= dmax_x and end_pos.y >= dmin_y and end_pos.y <= dmax_y

static func _nearest_m02_target(at: Vector2) -> int:
	# Return 0..2 for nearest M02 node, 3 for Dead Archive Spur, or -1 if out of range.
	var best_idx := -1
	var best_dist := 26.0
	for idx in range(M02_NODES.size()):
		var d := at.distance_to(M02_NODES[idx])
		if d < best_dist:
			best_dist = d
			best_idx = idx
	if at.distance_to(M02_SPUR_POS) < best_dist:
		best_idx = 3
	return best_idx

static func prompt_for(world: Node2D) -> String:
	var at: Vector2 = world.player.position
	var flags: Dictionary = world.flags
	if not flags.get("M02_CACHE_OPEN", false):
		const M02_NAMES := ["Source Diverter", "Service Relay", "Cache Receiver"]
		var m02_hit := _nearest_m02_target(at)
		if m02_hit >= 0 and m02_hit < 3 and m02_hit >= world._m02_step:
			return "[E] Align %s (%d/3)" % [M02_NAMES[m02_hit], world._m02_step + 1]
		if m02_hit == 3:
			return "[E] Examine Severed Conduit Spur"
	if not flags.get("M03_BLIND_FOUND", false):
		const M03_NAMES := ["Examine Hunter Trail Cairn (1/3)", "Follow Boot-Scuffed Cairn (2/3)", "Open Covered Hunter Blind (3/3)"]
		for idx in range(M03_TAGS.size()):
			if at.distance_to(M03_TAGS[idx]) < 36.0 and idx >= world._m03_step:
				return "[E] " + M03_NAMES[idx]
		if at.distance_to(M03_DECOY_POS) < 30.0:
			return "[E] Inspect Torn Animal Track (Wrong Trail)"
	if not flags.get("SHELF_OPEN", false) and at.distance_to(M09_SHELF_POS) < 40.0:
		return "[E] Open Sealed Archive Shelf (M09)"
	if at.distance_to(PATH086_TOP_POS) < 40.0 and flags.get("REWIND_TRAINED", false) and flags.get("SHELF_OPEN", false) and flags.get("ARCHIVE_RETURN", false):
		return "[E] Call West Archive Lift to High Viaduct (PATH-086)"
	if not flags.get("VAULT_MAP", false) and at.distance_to(SUR_MAP_POS) < 42.0:
		return "[E] Inspect Cartographic Vault Map" if flags.get("ARCHIVE_ALIGNED", false) else "Vault Sealed — Align Survey Display (P04)"
	if not flags.get("TOPOLOGY_ALIGNED", false):
		var labels := ["Inspect Split Crest Anchor", "Inspect Continuous Diamond Anchor", "Inspect Ring Crest Anchor"]
		for idx in range(WAR_P05_NODES.size()):
			if at.distance_to(WAR_P05_NODES[idx]) < 36.0:
				return "[E] " + labels[idx]
	if not flags.get("LOOP_MARKED", false) and at.distance_to(M10_LOOP_POS) < 40.0:
		return "[E] Trace Paired Anchor Loop (M10)"
	if at.distance_to(PATH062_WAR_POS) < 40.0 and flags.get("LOOP_MARKED", false) and flags.get("TOPOLOGY_ALIGNED", false):
		return "[E] Cross Spatial Fold to Veraya Gallery (PATH-062)"
	if at.distance_to(WAR_FOLD_POS) < 44.0 and flags.get("TOPOLOGY_ALIGNED", false):
		return "[E] Cross Stable Fold to Veraya Atrium (PATH-061)"
	if at.distance_to(VER_ATRIUM_FOLD_POS) < 44.0 and flags.get("TOPOLOGY_ALIGNED", false):
		return "[E] Return to Eldara Warped Verge (PATH-061)"
	if at.distance_to(PATH062_VER_POS) < 40.0 and flags.get("LOOP_MARKED", false) and flags.get("TOPOLOGY_ALIGNED", false):
		return "[E] Return to Unmapped Loop (PATH-062)"
	if not flags.get("M11_DONE", false) and at.distance_to(M11_ANNEX_POS) < 42.0:
		return "[E] Align Verayan Diagnostic Array (M11 · WPN02)"
	if at.distance_to(VER_SKY_FOLD_POS) < 44.0 and flags.get("TOPOLOGY_ALIGNED", false):
		return "[E] Cross Return Fold to Silent Gallery (PATH-067)"
	if at.distance_to(SIL_WARP_ARRIVAL) < 42.0 and flags.get("TOPOLOGY_ALIGNED", false):
		return "[E] Return Fold to Veraya Sky Terrace (PATH-067)"
	if not flags.get("KEEPER_PROMISE_SOLVED", false) and at.distance_to(M12_SHRINE_POS) < 42.0:
		return "[E] Match Seren Inscription at Shrine (M12)"
	if not flags.get("RESERVOIR_STABLE", false):
		if at.distance_to(RES_P06_VAULT_POS) < 34.0:
			return "[E] Toggle Vault Power (%s)" % ("ON" if flags.get("P06_VAULT", false) else "OFF")
		if at.distance_to(RES_P06_RELEASE_POS) < 34.0:
			return "[E] Toggle Safe Release (%s)" % ("ON" if flags.get("P06_RELEASE", false) else "OFF")
		if at.distance_to(RES_P06_STORAGE_POS) < 34.0:
			return "[E] Toggle Full Storage Sluice (%s)" % ("ON" if flags.get("P06_STORAGE_ON", false) else "OFF")
		if at.distance_to(RES_P06_COMMIT_POS) < 38.0:
			return "[E] Engage Manifold Lock (P06)"
	if not flags.get("OVERFLOW_ISOLATED", false) and at.distance_to(M13_OVERFLOW_POS) < 42.0:
		return "[E] Isolate Overflow Valve (M13)" if flags.get("RESERVOIR_STABLE", false) else "Overflow Pressurized — Stabilize Reservoir First"
	if at.distance_to(PATH078_RES_POS) < 40.0 and flags.get("RESERVOIR_STABLE", false) and flags.get("OVERFLOW_ISOLATED", false):
		return "[E] Call Overflow Rail Shuttle West (PATH-078)"
	if at.distance_to(PATH078_WAR_POS) < 40.0 and flags.get("RESERVOIR_STABLE", false) and flags.get("OVERFLOW_ISOLATED", false):
		return "[E] Call Hydraulic Shaft Lift Up (PATH-078)"
	if not flags.get("KEEPER_EXPOSED", false):
		if at.distance_to(P07_ISOLATOR_WEST) < 38.0 and not flags.get("P07_WEST", false):
			return "[E] Isolate West Shield Conductor (P07 1/2)"
		if at.distance_to(P07_ISOLATOR_EAST) < 38.0 and not flags.get("P07_EAST", false):
			return "[E] Isolate East Shield Conductor (P07 2/2)"
	if not flags.get("P08_SYNCED", false) and at.distance_to(P08_SYNC_POS) < 36.0:
		return "[E] Synchronize Sanctuary Relic Infrastructure (P08)"
	if flags.get("REWIND_ACQUIRED", false) and not flags.get("REWIND_TRAINED", false):
		if at.distance_to(P09_RECHARGE_POS) < 36.0:
			return "[E] Stabilize Echo Pad & Reset Corridor"
		if at.distance_to(P09_SWITCH_POS) < 36.0 and not bool(world.rewind_trials.get("P09", {}).get("switch_on", false)):
			return "[E] Throw Containment Switch (Seals Shutter)"
		if at.distance_to(P09_WEST_RESET_POS) < 36.0:
			return "[E] Open Shutter & Recharge"
	if at.distance_to(PATH086_FOL_POS) < 40.0 and flags.get("REWIND_TRAINED", false) and flags.get("SHELF_OPEN", false) and flags.get("ARCHIVE_RETURN", false):
		return "[E] Call East Archive Lift to High Viaduct (PATH-086)"
	if at.distance_to(PATH088_FOL_POS) < 40.0 and flags.get("REWIND_TRAINED", false) and flags.get("REWIND_RETURN", false):
		return "[E] Cross Service Fold to Veraya Alcove (PATH-088)"
	if at.distance_to(PATH088_VER_POS) < 40.0 and flags.get("REWIND_TRAINED", false) and flags.get("REWIND_RETURN", false):
		return "[E] Cross Service Fold to Folded Depths (PATH-088)"
	if not flags.get("REWIND_RETURN", false):
		if at.distance_to(M16_PAD_POS) < 36.0:
			return "[E] Prime Gallery Echo Pad"
		if at.distance_to(M16_SWITCH_POS) < 36.0 and not bool(world.rewind_trials.get("M16", {}).get("switch_on", false)):
			return "[E] Engage M16 Gallery Latch (Seals West Alcove)"
		if at.distance_to(M16_RESET_POS) < 36.0:
			return "[E] Unlatch M16 Shutter & Refill EE"
	if not flags.get("FOLDS_ALIGNED", false):
		if at.distance_to(P10_RESET_BAIT_POS) < 32.0:
			return "[E] Probe Unmatched Anchor Pair"
		for idx in range(P10_NODES.size()):
			if at.distance_to(P10_NODES[idx]) < 36.0 and idx >= world._p10_step:
				return "[E] Attune Anchor Crest (%d/3)" % (world._p10_step + 1)
	if not flags.get("NEST_LATCH", false):
		if at.distance_to(M14_PAD_POS) < 36.0:
			return "[E] Prime Nest Echo Pad"
		if at.distance_to(M14_SWITCH_POS) < 36.0 and not bool(world.rewind_trials.get("M14", {}).get("switch_on", false)):
			return "[E] Engage M14 Nest Latch (Seals Nest Shutter)"
	if not flags.get("ANCHORS_STABLE", false):
		if at.distance_to(P11_STAB_A_POS) < 38.0 and not flags.get("STAB_A", false):
			return "[E] Stabilize Western Anchor (P11-A)"
		if at.distance_to(P11_STAB_B_POS) < 38.0 and not flags.get("STAB_B", false):
			return "[E] Stabilize Upper Anchor (P11-B)"
		if at.distance_to(P11_STAB_C_POS) < 38.0 and not flags.get("STAB_C", false):
			return "[E] Stabilize Lower Anchor (P11-C)"
		if at.distance_to(P11_CONTROL_POS) < 42.0:
			return "[E] Open Release Line & Energize Control (P11)"
	if not flags.get("M15_DONE", false) and at.distance_to(M15_NICHE_POS) < 42.0:
		return "[E] Align Service Conduit Receiver (M15 · WPN03)"
	return ""

static func try_interact(world: Node2D) -> bool:
	var p: CharacterBody2D = world.player
	var at: Vector2 = p.position
	var flags: Dictionary = world.flags

	# Outer Wilds M02 Hunter Cache (Source -> Service Relay -> Receiver, isolate Dead Archive Spur)
	if not flags.get("M02_CACHE_OPEN", false):
		var m02_hit := _nearest_m02_target(at)
		if m02_hit == 3:
			world._m02_step = 0
			world._sfx("hurt")
			world.hud.show_zone("Dead Archive Spur Overload — Route Source -> Service Relay -> Receiver")
			return true
		if m02_hit >= 0:
			if m02_hit == world._m02_step:
				world._m02_step += 1
				world._sfx("pickup")
				world._burst(M02_NODES[m02_hit], Color("56cdc4"), 8)
				if world._m02_step >= 3:
					flags["M02_CACHE_OPEN"] = true
					flags["CACHE_OPEN"] = true
					flags["GOT_MAP01"] = true
					flags["BP01"] = true
					world._sync_player_upgrades()
					sync_side_stories(world)
					world._sfx("heal")
					world._save_progress()
					world.hud.show_zone("Hunter Cache Open (M02) · Acquired MAP01 & BP01 (+15% Cooling, +10 EE)")
				else:
					world.hud.show_zone("M02 Relay Step %d/3 Routed" % world._m02_step)
			else:
				world._m02_step = 0
				world._sfx("hurt")
				world.hud.show_zone("Sequence mismatch — start at Source Diverter")
			return true

	# Hunter's Reach M03 Hunter Blind Trail (3 tags ascending into canopy blind)
	if not flags.get("M03_BLIND_FOUND", false):
		if at.distance_to(M03_DECOY_POS) < 30.0:
			world._m03_step = 0
			world._sfx("hurt")
			world.hud.show_zone("False spore track — look for boot scuffs ascending west")
			return true
		for idx in range(M03_TAGS.size()):
			if at.distance_to(M03_TAGS[idx]) < 36.0:
				if idx == world._m03_step:
					world._m03_step += 1
					world._sfx("pickup")
					world._burst(M03_TAGS[idx], Color("cfa858"), 8)
					if world._m03_step >= 3:
						flags["M03_BLIND_FOUND"] = true
						flags["GOT_DAWN02"] = true
						flags["GOT_MAP02"] = true
						sync_side_stories(world)
						world._sfx("heal")
						world._save_progress()
						world.hud.show_zone("Hunter Blind Found (M03) · Acquired DAWN02 & MAP02")
					else:
						world.hud.show_zone("Hunter Trail Clue %d/3 Followed" % world._m03_step)
				else:
					world._m03_step = 0
					world._sfx("hurt")
					world.hud.show_zone("Lost the trail — start at lower Split Trail Tag")
				return true

	# Survey Vault M09, PATH-086 & SUR-MAP
	if not flags.get("SHELF_OPEN", false) and at.distance_to(M09_SHELF_POS) < 40.0:
		flags["SHELF_OPEN"] = true
		world._sfx("pickup")
		world._burst(M09_SHELF_POS, Color("56cdc4"), 10)
		world._save_progress()
		world.hud.show_zone("Sealed Shelf Unlocked (M09) · Rewind Shaft Awaits")
		return true
	if at.distance_to(PATH086_TOP_POS) < 40.0 and flags.get("REWIND_TRAINED", false) and flags.get("SHELF_OPEN", false) and flags.get("ARCHIVE_RETURN", false):
		_call_lift(world, "path086_west", false)
		_call_lift(world, "path086_rail", false)
		world._sfx("pickup")
		world.hud.show_zone("Archive Shaft Lift Called (PATH-086) — Step onto Lift x=11616")
		return true
	if at.distance_to(PATH086_FOL_POS) < 40.0 and flags.get("REWIND_TRAINED", false) and flags.get("SHELF_OPEN", false) and flags.get("ARCHIVE_RETURN", false):
		_call_lift(world, "path086_east", true)
		_call_lift(world, "path086_rail", true)
		world._sfx("pickup")
		world.hud.show_zone("Archive Shaft Lift Called (PATH-086) — Step onto Lift x=15680")
		return true
	if not flags.get("VAULT_MAP", false) and at.distance_to(SUR_MAP_POS) < 42.0:
		if not flags.get("ARCHIVE_ALIGNED", false):
			world.hud.show_zone("Cartographic Vault sealed — align P04 Receiver -> Archive -> Anchor")
			return true
		flags["VAULT_MAP"] = true
		flags["GOT_AR09"] = true
		flags["GOT_DAWN07"] = true
		flags["GOT_AR10"] = true
		flags["GOT_DAWN08"] = true
		world._apply_world_gates()
		world._sfx("heal")
		world._burst(SUR_MAP_POS, Color("5ef2d6"), 14)
		world._save_progress()
		world.hud.show_zone("Vault Map Recorded · Records AR09/AR10 & DAWN07/DAWN08 Added")
		return true

	# Warped Verge P05, M10, PATH-061 & PATH-062
	if not flags.get("TOPOLOGY_ALIGNED", false):
		for idx in range(WAR_P05_NODES.size()):
			if at.distance_to(WAR_P05_NODES[idx]) < 36.0:
				if idx == 1:
					flags["TOPOLOGY_ALIGNED"] = true
					flags["GOT_AR11"] = true
					world._sfx("pickup")
					world._burst(WAR_P05_NODES[1], Color("56cdc4"), 12)
					world._save_progress()
					world.hud.show_zone("Stable Diamond Matched (P05) — Fold Threshold Open")
				else:
					p.position = Vector2(12240, 254)
					p.velocity = Vector2.ZERO
					world._sfx("hurt")
					world.hud.show_zone("Unstable anchor pulse — safely looped back to Junction")
				return true
	if not flags.get("LOOP_MARKED", false) and at.distance_to(M10_LOOP_POS) < 40.0:
		flags["LOOP_MARKED"] = true
		flags["GOT_MAP05"] = true
		flags["GOT_MEM04"] = true
		world._sfx("pickup")
		world._burst(M10_LOOP_POS, Color("b46dd4"), 12)
		world._save_progress()
		world.hud.show_zone("Anchor Loop Marked (M10) · MAP05 & MEM04 Recorded")
		return true
	if at.distance_to(WAR_FOLD_POS) < 44.0 and flags.get("TOPOLOGY_ALIGNED", false):
		p.position = VER_ATRIUM_FOLD_POS
		p.velocity = Vector2.ZERO
		p.set_meta("rewind_domain_id", "veraya-fold")
		p.rewind.clear_history(p)
		world._sfx("rewind")
		world.hud.show_zone("Warp Throat A (PATH-061) -> Veraya Fold")
		return true
	if at.distance_to(VER_ATRIUM_FOLD_POS) < 44.0 and flags.get("TOPOLOGY_ALIGNED", false):
		p.position = WAR_FOLD_POS
		p.velocity = Vector2.ZERO
		p.set_meta("rewind_domain_id", "eldara-veraya-continuous")
		p.rewind.clear_history(p)
		world._sfx("rewind")
		world.hud.show_zone("Returned via Warp Throat A -> Warped Verge")
		return true
	if at.distance_to(PATH062_WAR_POS) < 40.0 and flags.get("LOOP_MARKED", false) and flags.get("TOPOLOGY_ALIGNED", false):
		p.position = PATH062_VER_POS
		p.velocity = Vector2.ZERO
		p.set_meta("rewind_domain_id", "veraya-fold")
		p.rewind.clear_history(p)
		world._sfx("rewind")
		world.hud.show_zone("Warp Throat B (PATH-062) -> Veraya Research Gallery")
		return true
	if at.distance_to(PATH062_VER_POS) < 40.0 and flags.get("LOOP_MARKED", false) and flags.get("TOPOLOGY_ALIGNED", false):
		p.position = PATH062_WAR_POS
		p.velocity = Vector2.ZERO
		p.set_meta("rewind_domain_id", "eldara-veraya-continuous")
		p.rewind.clear_history(p)
		world._sfx("rewind")
		world.hud.show_zone("Returned via PATH-062 -> Unmapped Loop")
		return true

	# Veraya Fold M11 & PATH-067 Return Fold -> Silent Gallery
	if not flags.get("M11_DONE", false) and at.distance_to(M11_ANNEX_POS) < 42.0:
		flags["M11_DONE"] = true
		flags["GOT_AR13"] = true
		flags["BP04"] = true
		flags["OWN_WPN02"] = true
		world._equip_weapon("WPN02")
		world._sync_player_upgrades()
		world._sfx("pickup")
		world._burst(M11_ANNEX_POS, Color("f6d57a"), 14)
		world._save_progress()
		world.hud.show_zone("Diagnostic Annex (M11) · Acquired WPN02 Precision Rifle, BP04 & AR13")
		return true
	if at.distance_to(VER_SKY_FOLD_POS) < 44.0 and flags.get("TOPOLOGY_ALIGNED", false):
		p.position = SIL_WARP_ARRIVAL
		p.velocity = Vector2.ZERO
		p.set_meta("rewind_domain_id", "eldara-veraya-continuous")
		p.rewind.clear_history(p)
		world._sfx("rewind")
		world.hud.show_zone("Warp Throat C (PATH-067) -> Eldara Silent Gallery")
		return true
	if at.distance_to(SIL_WARP_ARRIVAL) < 42.0 and flags.get("TOPOLOGY_ALIGNED", false):
		p.position = VER_SKY_FOLD_POS
		p.velocity = Vector2.ZERO
		p.set_meta("rewind_domain_id", "veraya-fold")
		p.rewind.clear_history(p)
		world._sfx("rewind")
		world.hud.show_zone("Returned via PATH-067 -> Veraya Foreign Sky")
		return true

	# Silent Gallery M12
	if not flags.get("KEEPER_PROMISE_SOLVED", false) and at.distance_to(M12_SHRINE_POS) < 42.0:
		flags["KEEPER_PROMISE_SOLVED"] = true
		flags["GOT_AR16"] = true
		flags["GOT_MEM03"] = true
		world._sfx("heal")
		world._burst(M12_SHRINE_POS, Color("f2dce6"), 12)
		world._save_progress()
		world.hud.show_zone("Keeper Shrine Matched (M12) · Seren Warning AR16 & MEM03 Recorded")
		return true

	# Echo Reservoir P06, M13 & PATH-078
	if not flags.get("RESERVOIR_STABLE", false):
		if at.distance_to(RES_P06_VAULT_POS) < 34.0:
			flags["P06_VAULT"] = not flags.get("P06_VAULT", false)
			world._sfx("pickup")
			world.hud.show_zone("Reservoir Vault Power: %s" % ("ON" if flags.get("P06_VAULT", false) else "OFF"))
			return true
		if at.distance_to(RES_P06_RELEASE_POS) < 34.0:
			flags["P06_RELEASE"] = not flags.get("P06_RELEASE", false)
			world._sfx("pickup")
			world.hud.show_zone("Reservoir Safe Release: %s" % ("ON" if flags.get("P06_RELEASE", false) else "OFF"))
			return true
		if at.distance_to(RES_P06_STORAGE_POS) < 34.0:
			flags["P06_STORAGE_ON"] = not flags.get("P06_STORAGE_ON", false)
			world._sfx("hurt" if flags.get("P06_STORAGE_ON", false) else "pickup")
			world.hud.show_zone("Full Storage Tank: %s (alarm if ON!)" % ("ON" if flags.get("P06_STORAGE_ON", false) else "OFF"))
			return true
		if at.distance_to(RES_P06_COMMIT_POS) < 38.0:
			if flags.get("P06_VAULT", false) and flags.get("P06_RELEASE", false) and not flags.get("P06_STORAGE_ON", false):
				flags["RESERVOIR_STABLE"] = true
				flags["GOT_AR18"] = true
				world._apply_world_gates()
				world._sfx("heal")
				world._burst(RES_P06_COMMIT_POS, Color("56cdc4"), 16)
				world._save_progress()
				world.hud.show_zone("Reservoir Stabilized (P06) — Alignment Court Unsealed & AR18 Recorded")
			else:
				world._sfx("hurt")
				world.hud.show_zone("Alarm! Set Vault Power ON, Safe Release ON, Full Storage OFF")
			return true
	if not flags.get("OVERFLOW_ISOLATED", false) and at.distance_to(M13_OVERFLOW_POS) < 42.0:
		if not flags.get("RESERVOIR_STABLE", false):
			world.hud.show_zone("Overflow pressurized — stabilize P06 Release Manifold first")
			return true
		flags["OVERFLOW_ISOLATED"] = true
		flags["GOT_HP03"] = true
		flags["BP05"] = true
		world._sync_player_upgrades()
		p.hp = p.max_hp
		world._sfx("heal")
		world._burst(M13_OVERFLOW_POS, Color("56cdc4"), 12)
		world._save_progress()
		world.hud.show_zone("Overflow Isolated (M13) · PATH-078 Open, HP03 (+10 Max HP) & BP05")
		return true
	if at.distance_to(PATH078_RES_POS) < 40.0 and flags.get("RESERVOIR_STABLE", false) and flags.get("OVERFLOW_ISOLATED", false):
		_call_lift(world, "path078_rail", true)
		_call_lift(world, "path078_shaft", true)
		world._sfx("pickup")
		world.hud.show_zone("Overflow Rail Shuttle & Lift Called (PATH-078) — Walk West Into Gallery")
		return true
	if at.distance_to(PATH078_WAR_POS) < 40.0 and flags.get("RESERVOIR_STABLE", false) and flags.get("OVERFLOW_ISOLATED", false):
		_call_lift(world, "path078_shaft", false)
		_call_lift(world, "path078_rail", false)
		world._sfx("pickup")
		world.hud.show_zone("Overflow Shaft Lift Called (PATH-078) — Drop Through Shaft to Tunnel")
		return true

	# Rewind Sanctuary P07, P08 & Real Layer-5 P09 History Training
	if not flags.get("KEEPER_EXPOSED", false):
		if at.distance_to(P07_ISOLATOR_WEST) < 38.0 and not flags.get("P07_WEST", false):
			flags["P07_WEST"] = true
			world._sfx("pickup")
			world._burst(P07_ISOLATOR_WEST, Color("56cdc4"), 10)
			if flags.get("P07_EAST", false):
				flags["KEEPER_EXPOSED"] = true
				world._apply_world_gates()
				world.hud.show_zone("Keeper Shield Conductors Isolated (P07) — Court Open")
			else:
				world.hud.show_zone("West Conductor Offline (1/2) — Isolate East Balcony Conductor")
			world._save_progress()
			return true
		if at.distance_to(P07_ISOLATOR_EAST) < 38.0 and not flags.get("P07_EAST", false):
			flags["P07_EAST"] = true
			world._sfx("pickup")
			world._burst(P07_ISOLATOR_EAST, Color("56cdc4"), 10)
			if flags.get("P07_WEST", false):
				flags["KEEPER_EXPOSED"] = true
				world._apply_world_gates()
				world.hud.show_zone("Keeper Shield Conductors Isolated (P07) — Court Open")
			else:
				world.hud.show_zone("East Conductor Offline (1/2) — Isolate West Conductor")
			world._save_progress()
			return true
	if not flags.get("P08_SYNCED", false) and at.distance_to(P08_SYNC_POS) < 36.0:
		var missing: Array[String] = []
		if not flags.get("SLUICE_OPEN", false): missing.append("Sluice Flow (P01)")
		if not flags.get("VAULT_MAP", false): missing.append("Survey Archive (VAULT_MAP)")
		if not flags.get("RESERVOIR_STABLE", false): missing.append("Reservoir Release (P06)")
		if not missing.is_empty():
			world._sfx("hurt")
			world.hud.show_zone("Sync Incomplete — Missing: " + ", ".join(missing))
			return true
		flags["P08_SYNCED"] = true
		flags["GOT_AR19"] = true
		world._sfx("heal")
		world._burst(P08_SYNC_POS, Color("aef9eb"), 14)
		world._save_progress()
		world.hud.show_zone("Infrastructure Synchronized (P08) — Rewind Pedestal Unlocked!")
		return true
	if flags.get("REWIND_ACQUIRED", false) and not flags.get("REWIND_TRAINED", false):
		if at.distance_to(P09_RECHARGE_POS) < 36.0 or at.distance_to(P09_WEST_RESET_POS) < 36.0:
			world.rewind_trials.erase("P09")
			p.rewind.clear_history(p)
			p.rewind.record(p, 0.016)
			p.energy = maxf(p.energy, 30.0)
			p.rewind.cooldown = 0.0
			world._apply_world_gates()
			world._sfx("heal")
			world.hud.show_zone("Training Lane Reset & EE Refilled — Walk West to Switch then [F] Rewind!")
			return true
		if at.distance_to(P09_SWITCH_POS) < 36.0 and not bool(world.rewind_trials.get("P09", {}).get("switch_on", false)):
			world.rewind_trials["P09"] = {"switch_on": true, "attempt_id": p.rewind.completions, "pad_ok": p.rewind.has_history_in_zone(15445.0, 15600.0, 380.0, 470.0)}
			world._apply_world_gates()
			world._sfx("pickup")
			world._burst(P09_SWITCH_POS, Color("cfa858"), 12)
			world.hud.show_zone("Shutter Sealed! Press [F] Echo Rewind Now to Return to Pad!")
			return true

	# Folded Depths M16, PATH-088, P10, M14
	if at.distance_to(PATH088_FOL_POS) < 40.0 and flags.get("REWIND_TRAINED", false) and flags.get("REWIND_RETURN", false):
		p.position = PATH088_VER_POS
		p.velocity = Vector2.ZERO
		p.set_meta("rewind_domain_id", "veraya-fold")
		p.rewind.clear_history(p)
		world._sfx("rewind")
		world.hud.show_zone("Service Fold (PATH-088) -> Veraya Service Alcove")
		return true
	if at.distance_to(PATH088_VER_POS) < 40.0 and flags.get("REWIND_TRAINED", false) and flags.get("REWIND_RETURN", false):
		p.position = PATH088_FOL_POS
		p.velocity = Vector2.ZERO
		p.set_meta("rewind_domain_id", "eldara-veraya-continuous")
		p.rewind.clear_history(p)
		world._sfx("rewind")
		world.hud.show_zone("Returned via PATH-088 -> Folded Depths One-Way Gallery")
		return true
	if not flags.get("REWIND_RETURN", false):
		if at.distance_to(M16_SWITCH_POS) < 36.0 and not bool(world.rewind_trials.get("M16", {}).get("switch_on", false)):
			world.rewind_trials["M16"] = {"switch_on": true, "attempt_id": p.rewind.completions, "pad_ok": p.rewind.has_history_in_zone(15740.0, 15912.0, 540.0, 630.0)}
			world._apply_world_gates()
			world._sfx("pickup")
			world.hud.show_zone("M16 Shutter Sealed — Press [F] to Rewind West to Alcove!")
			return true
		if at.distance_to(M16_PAD_POS) < 36.0 or at.distance_to(M16_RESET_POS) < 36.0:
			world.rewind_trials.erase("M16")
			p.rewind.clear_history(p)
			p.rewind.record(p, 0.016)
			p.energy = maxf(p.energy, 30.0)
			p.rewind.cooldown = 0.0
			world._apply_world_gates()
			world._sfx("heal")
			return true
	if not flags.get("FOLDS_ALIGNED", false):
		if at.distance_to(P10_RESET_BAIT_POS) < 32.0:
			world._p10_step = 0
			world._sfx("hurt")
			world.hud.show_zone("Mismatched Anchor Pair — Align A Diamond -> B Split -> C Ring")
			return true
		for idx in range(P10_NODES.size()):
			if at.distance_to(P10_NODES[idx]) < 36.0:
				if idx == world._p10_step:
					world._p10_step += 1
					world._sfx("pickup")
					world._burst(P10_NODES[idx], Color("b46dd4"), 8)
					if world._p10_step >= 3:
						flags["FOLDS_ALIGNED"] = true
						world._apply_world_gates()
						world._save_progress()
						world.hud.show_zone("Fold Anchor Pairs Aligned (P10) — Deep Service Ridge Open")
					else:
						world.hud.show_zone("Anchor Pair %d/3 Locked" % world._p10_step)
				else:
					world._p10_step = 0
					world._sfx("hurt")
					world.hud.show_zone("Pair sequence reset — connect A -> B -> C")
				return true
	if not flags.get("NEST_LATCH", false):
		if at.distance_to(M14_PAD_POS) < 36.0:
			world.rewind_trials.erase("M14")
			p.rewind.clear_history(p)
			p.rewind.record(p, 0.016)
			p.energy = maxf(p.energy, 30.0)
			p.rewind.cooldown = 0.0
			world._apply_world_gates()
			world._sfx("heal")
			return true
		if at.distance_to(M14_SWITCH_POS) < 36.0 and not bool(world.rewind_trials.get("M14", {}).get("switch_on", false)):
			world.rewind_trials["M14"] = {"switch_on": true, "attempt_id": p.rewind.completions, "pad_ok": p.rewind.has_history_in_zone(16120.0, 16216.0, 860.0, 960.0)}
			world._apply_world_gates()
			world._sfx("pickup")
			world.hud.show_zone("M14 Nest Latch Sealed — Press [F] to Rewind West!")
			return true

	# Final Approach P11 & M15
	if not flags.get("ANCHORS_STABLE", false):
		for stab: Array in [[P11_STAB_A_POS, "STAB_A", "Western"], [P11_STAB_B_POS, "STAB_B", "Upper"], [P11_STAB_C_POS, "STAB_C", "Lower"]]:
			if not flags.get(stab[1], false) and at.distance_to(stab[0]) < 38.0:
				flags[stab[1]] = true
				world._sfx("pickup")
				world._burst(stab[0], Color("56cdc4"), 12)
				world._save_progress()
				world.hud.show_zone("%s Stabilizer Restored (%s)" % [stab[2], stab[1]])
				return true
		if at.distance_to(P11_CONTROL_POS) < 42.0:
			var need: Array[String] = []
			if not flags.get("STAB_A", false): need.append("Western (A)")
			if not flags.get("STAB_B", false): need.append("Upper (B)")
			if not flags.get("STAB_C", false): need.append("Lower (C)")
			if not need.is_empty():
				world._sfx("hurt")
				world.hud.show_zone("Anchor Control Incomplete — Remaining: " + ", ".join(need))
				return true
			flags["ANCHORS_STABLE"] = true
			world._apply_world_gates()
			world._sfx("heal")
			world._burst(P11_CONTROL_POS, Color("56cdc4"), 16)
			world._save_progress()
			world.hud.show_zone("All Stabilizers Synchronized (P11) — Last Rest Open")
			return true
	if not flags.get("M15_DONE", false) and at.distance_to(M15_NICHE_POS) < 42.0:
		flags["M15_DONE"] = true
		flags["BP06"] = true
		flags["OWN_WPN03"] = true
		world._equip_weapon("WPN03")
		world._sync_player_upgrades()
		world._sfx("pickup")
		world._burst(M15_NICHE_POS, Color("f6d57a"), 14)
		world._save_progress()
		world.hud.show_zone("Service Niche Aligned (M15) · Acquired WPN03 Vaelari Resonator & BP06")
		return true

	return false

static func _call_lift(world: Node2D, tag: String, at_b: bool) -> void:
	for lf: Dictionary in world.lifts:
		if str(lf.get("tag", "")) == tag:
			lf["t"] = float(lf["period"]) * (0.5 if at_b else 0.0)
			lf["body"].position = lf["b"] if at_b else lf["a"]

static func sync_side_stories(world: Node2D) -> void:
	var state := SideStoryStateProxy.new(world)
	var newly: Array[String] = SideStoryTracker.refresh(state)
	for story: Dictionary in SideStoryTracker.STORIES:
		var fk := str(story.flag)
		if state.flags.get(fk, false):
			world.flags[fk] = true
	if not newly.is_empty():
		var latest := str(newly[-1])
		world.hud.show_zone("Journal Updated: " + latest)

static func journal_summary(world: Node2D) -> String:
	sync_side_stories(world)
	var state := SideStoryStateProxy.new(world)
	var header := "Region: %s | Checkpoint: %s | Rewind: %s\n" % [
		world.current_region, world.checkpoint,
		"Mastered [F]" if world.flags.get("REWIND_TRAINED", false) else ("Unlocked [F]" if world.player.rewind_unlocked else "Locked")
	]
	return header + SideStoryTracker.journal_text(state)

static func draw_overlays(world: Node2D) -> void:
	var flags: Dictionary = world.flags
	# Outer Wilds Cache circuit: bronze & quartz conduit pylons linked along the aqueduct deck
	for idx in range(M02_NODES.size()):
		var mp: Vector2 = M02_NODES[idx]
		var lit: bool = bool(flags.get("M02_CACHE_OPEN", false)) or idx < int(world._m02_step)
		if idx < M02_NODES.size() - 1:
			var next_mp: Vector2 = M02_NODES[idx + 1]
			world.draw_line(mp + Vector2(0, 6), next_mp + Vector2(0, 6), Color("56cdc4") if lit else Color("5c686e"), 1.5)
		world.draw_rect(Rect2(mp + Vector2(-7, 4), Vector2(14, 14)), Color("4a545e"))
		world.draw_rect(Rect2(mp + Vector2(-4, -8), Vector2(8, 12)), Color("7d6342"))
		var core_col := Color("5ef2d6") if lit else Color("e09c5a")
		world.draw_colored_polygon(PackedVector2Array([mp + Vector2(0, -15), mp + Vector2(5, -8), mp + Vector2(0, -1), mp + Vector2(-5, -8)]), core_col)
	if not flags.get("M02_CACHE_OPEN", false):
		world.draw_rect(Rect2(M02_SPUR_POS + Vector2(-5, 6), Vector2(10, 12)), Color("483c40"))
		world.draw_rect(Rect2(M02_SPUR_POS + Vector2(-2, -4), Vector2(4, 10)), Color("6a5248"))
		world.draw_circle(M02_SPUR_POS + Vector2(0, -6), 3.5, Color("d95b5b"))
	# Hunter's Reach Trail Cairns & Covered Blind Lantern Posts
	for idx in range(M03_TAGS.size()):
		var tp: Vector2 = M03_TAGS[idx]
		var lit_m03: bool = bool(flags.get("M03_BLIND_FOUND", false)) or idx < int(world._m03_step)
		world.draw_rect(Rect2(tp + Vector2(-2, -16), Vector2(4, 34)), Color("5c432d"))
		world.draw_rect(Rect2(tp + Vector2(-6, -16), Vector2(12, 3)), Color("7b5a3c"))
		world.draw_rect(Rect2(tp + Vector2(-4, -13), Vector2(8, 9)), Color("f6d57a") if lit_m03 else Color("5c6c78"))
	if not flags.get("M03_BLIND_FOUND", false):
		world.draw_rect(Rect2(M03_DECOY_POS + Vector2(-2, -12), Vector2(4, 28)), Color("4f3b32"))
		world.draw_circle(M03_DECOY_POS + Vector2(0, -12), 3.0, Color("9e5454"))
	# P05 Anchors
	for idx in range(WAR_P05_NODES.size()):
		var ap: Vector2 = WAR_P05_NODES[idx]
		var col := Color("56cdc4") if (idx == 1 and flags.get("TOPOLOGY_ALIGNED", false)) else (Color("aef9eb") if idx == 1 else Color("9e54b4"))
		world.draw_circle(ap + Vector2(0, -14), 7.0, col)
	# M10, M11, M12, M13, M15 markers & Fold portals
	for spec: Array in [
		[M10_LOOP_POS, flags.get("LOOP_MARKED", false), Color("b46dd4")],
		[M11_ANNEX_POS, flags.get("M11_DONE", false), Color("f6d57a")],
		[M12_SHRINE_POS, flags.get("KEEPER_PROMISE_SOLVED", false), Color("f2dce6")],
		[M13_OVERFLOW_POS, flags.get("OVERFLOW_ISOLATED", false), Color("56cdc4")],
		[M15_NICHE_POS, flags.get("M15_DONE", false), Color("f6d57a")],
		[P11_STAB_A_POS, flags.get("STAB_A", false), Color("5ef2d6")],
		[P11_STAB_B_POS, flags.get("STAB_B", false), Color("5ef2d6")],
		[P11_STAB_C_POS, flags.get("STAB_C", false), Color("5ef2d6")],
		[P07_ISOLATOR_WEST, flags.get("P07_WEST", false), Color("56cdc4")],
		[P07_ISOLATOR_EAST, flags.get("P07_EAST", false), Color("56cdc4")],
		[P09_SWITCH_POS, bool(world.rewind_trials.get("P09", {}).get("switch_on", false)) or flags.get("REWIND_TRAINED", false), Color("cfa858")],
	]:
		world.draw_circle(spec[0] + Vector2(0, -10), 6.0, spec[2] if spec[1] else Color("4a5568"))

class SideStoryStateProxy extends RefCounted:
	var flags: Dictionary = {}
	var visited: Dictionary = {}
	var collected: Dictionary = {}
	var materials: Dictionary = {}
	func _init(world: Node2D) -> void:
		flags = world.flags.duplicate()
		visited = {
			"TOW03": world.discovered.has("TOW-GUILD") or world.flags.get("BRIEFED", false) or world.flags.get("GOT_DAWN01", false),
			"SIL04": world.discovered.has("SIL-SHRINE") or world.flags.get("KEEPER_PROMISE_SOLVED", false),
			"ROT03": world.discovered.has("ROT-GARDEN") or world.flags.get("GARDEN_RESTORED", false),
			"HUN04": world.discovered.has("HUN-SPLIT") or world.discovered.has("HUN-BLIND") or world.flags.get("M03_BLIND_FOUND", false),
			"CAM04": world.discovered.has("CAM-SURVEY") or world.flags.get("SIGHT_ROCK", false),
			"FOL01": world.discovered.has("FOL-LAND"),
			"FOL03": world.discovered.has("FOL-JUNC"),
			"FOL04": world.discovered.has("FOL-NEST"),
			"VER02": world.discovered.has("VER-GALLERY"),
			"VER04": world.discovered.has("VER-ANNEX"),
		}
		for k: String in world.flags:
			if k.begins_with("GOT_") and world.flags[k]:
				collected[k.substr(4)] = true
			elif k in ["BP01", "BP02", "BP03", "BP04", "BP05", "BP06"] and world.flags[k]:
				collected[k] = true
		collected["DEVOURER_DOWN"] = world.flags.get("B05_DEFEATED", false)
		flags["DEVOURER_DOWN"] = world.flags.get("B05_DEFEATED", false)
