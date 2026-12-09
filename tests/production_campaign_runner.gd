extends Node
## Unified uninterrupted production playthrough from fresh expedition (TOW-MEM, stories_enabled=true)
## through all mandatory regions, story scenes (15/15), required puzzles (P01..P12),
## mandatory bosses (B01, B03, B04, B06), genuine Layer-5 P09 Rewind mastery, checkpoint
## save/destroy/reload continuity at SUR-VAULT, and canonical broken-gate refuge ending.
## Deliberately skips optional bosses B02/B05 and optional weapons WPN01/02/03 to prove
## mandatory completion requires no optional content.

const Helper = preload("res://tests/input_runner_helper.gd")

var world: Node2D
var failures: int = 0
var phase: String = "init"
var milestones: Array[String] = []
const SAVE_PATH := "user://test_production_full_campaign.json"
const ALL_STORY_FLAGS := [
	"INTRO_DONE", "BRIEFED", "TUTORIAL_DONE", "WARP_SCENE_SEEN", "CAMP_RECORD_SEEN",
	"VAULT_SCENE_SEEN", "VERAYAN_RECORD_SEEN", "MEMORIAL_SEEN", "RESERVOIR_RECORD_SEEN",
	"REWIND_SCENE_SEEN", "NALORA_FRAGMENT_SEEN", "FINAL_WARNING_SEEN", "GUARDIAN_SCENE_SEEN",
	"GATE_DIAGNOSED", "ENDING_SEEN",
]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().create_timer(480, true).timeout.connect(func() -> void:
		push_error("Full campaign runner timeout phase=" + phase)
		get_tree().quit(1))
	call_deferred("run_checks")

func check(ok: bool, msg: String) -> bool:
	if not ok:
		failures += 1
		push_error(msg + " phase=" + phase + " at=" + str(world.player.position))
	return ok

func press(action: String) -> void:
	await Helper.press(get_tree(), action)
	await dialogue()

func dialogue() -> void:
	await Helper.dialogue(get_tree(), world)

func walk_to(x: float, y_tol: float = 9999.0, target_y: float = 0.0) -> bool:
	return check(await Helper.walk_to(get_tree(), world, x, y_tol, target_y), "Walk failed toward x=" + str(x) + " y=" + str(target_y))

func climb(target_floor_y: float, step_xs: Array) -> void:
	await Helper.climb_steps_to_y(get_tree(), world, target_floor_y, step_xs)

func _mount_world(fresh: bool) -> void:
	var dir := DirAccess.open("user://")
	if fresh and dir != null:
		for sfx in ["", ".backup", ".tmp"]:
			if dir.file_exists("test_production_full_campaign.json" + sfx):
				dir.remove("test_production_full_campaign.json" + sfx)
	world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = true
	world.stories_enabled = true
	world.save_path = SAVE_PATH
	get_tree().root.add_child(world)
	await get_tree().process_frame
	await dialogue()

func _reload_and_verify(label: String, expected_cp: String, required_flags: Array) -> bool:
	world._save_progress()
	world.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	await _mount_world(false)
	var ok: bool = check(world.checkpoint == expected_cp, label + " reload checkpoint mismatch got=" + world.checkpoint + " want=" + expected_cp)
	for rf in required_flags:
		ok = check(world.flags.get(str(rf), false), label + " reload missing flag " + str(rf)) and ok
	if ok:
		milestones.append("RELOAD_" + label)
	return ok

func _shoot_first_enemy() -> void:
	for _tick in range(180):
		if world.pending_echoes.size() > 0 or not world.player.released.is_empty():
			break
		Input.action_press("aim_right")
		Input.action_press("fire")
		await get_tree().physics_frame
	Input.action_release("fire")
	Input.action_release("aim_right")

func run_checks() -> void:
	phase = "Opening Spine"
	await _mount_world(true)
	print("CAMPAIGN_PHASE:", phase)
	if not check(world.flags.get("INTRO_DONE", false), "Fresh run must complete CIN01_TOWN"): return finish()
	if not await walk_to(440): return finish()
	await press("interact") # GUILD_BRIEFING
	if not await walk_to(780): return finish()
	await press("interact") # ARTIFICER_TUTORIAL
	if not await walk_to(1560): return finish()
	await press("interact") # BRIDGE_OPEN
	if not await walk_to(2450): return finish()
	await _shoot_first_enemy()
	if not world.pending_echoes.is_empty():
		var tok: String = world.pending_echoes.keys()[0]
		await walk_to(world.pending_echoes[tok].x)
		await press("interact")
	if not check(not world.player.released.is_empty(), "Must release at least one Echo before Sluice"): return finish()
	if not await walk_to(4260): return finish() # Triggers ECHO_WARP
	if not await walk_to(4820): return finish()
	if not await Helper.drop_through_to_y(get_tree(), world, 260.0):
		check(false, "Must descend from PATH-035 viaduct to Survey Camp")
		return finish()
	await press("interact") # SURVEY_CAMP story -> CAMP_RECORD_SEEN
	await press("interact") # Rest at CAM-SHELTER bench -> Checkpoint 1 Reload (After Warp)
	if not await _reload_and_verify("AFTER_WARP", "CAM-SHELTER", ["INTRO_DONE", "BRIEFED", "TUTORIAL_DONE", "WARP", "WARP_SCENE_SEEN", "CAMP_RECORD_SEEN"]): return finish()
	if not await walk_to(5040): return finish()
	await press("interact") # P02 Bell sightline
	if not await walk_to(5380): return finish()
	await press("interact") # P02 Rock sightline
	if not await walk_to(5540): return finish()
	await press("interact") # MAP_ALIGNED
	if not check(world.flags.get("MAP_ALIGNED", false), "Survey map must align before Sluice"): return finish()
	milestones.append("OPENING_DONE")

	# Batch 2 Mandatory Route (Skip optional M05/M06/M07/M08/B02 where optional; pass P01, B01, Rootspan, P03)
	phase = "Hydraulic Mandatory Spine"
	print("CAMPAIGN_PHASE:", phase)
	if not await walk_to(5760): return finish()
	if not await walk_to(5980, 30.0, 414.0): return finish()
	await press("interact")
	if not await walk_to(6480, 30.0, 414.0): return finish()
	await press("interact")
	if not await walk_to(6590): return finish()
	if not await walk_to(6220, 30.0, 542.0): return finish()
	await press("interact")
	if not check(world.flags.get("SLUICE_OPEN", false), "P01 must open Sluice"): return finish()
	if not await walk_to(7700): return finish()
	if not check(await Helper.fight_boss(get_tree(), world, "B01", 3200), "Mandatory B01 Warden must fall with RIF01/Blade"): return finish()
	if not await walk_to(7340, 30.0, 542.0): return finish()
	await press("interact") # Rest at SLU-REST -> Checkpoint 2 Reload (After Echo Sluice / B01)
	if not await _reload_and_verify("AFTER_SLUICE", "SLU-REST", ["SLUICE_OPEN", "WARDEN_DOWN", "B01_DEFEATED", "MAP_ALIGNED"]): return finish()
	await climb(304.0, [8350.0, 8400.0, 8456.0, 8520.0, 8568.0, 8600.0])
	await walk_to(8880)
	await climb(208.0, [8900.0, 9096.0])
	if not await walk_to(10640): return finish()
	await climb(192.0, [10640.0, 10668.0, 10690.0])
	for wx: float in [10690.0, 10745.0, 10800.0]:
		if not await walk_to(wx): return finish()
		await press("interact")
	if not check(world.flags.get("WORKS_POWER", false), "P03 must power Reliquary Works"): return finish()
	milestones.append("HYDRAULIC_DONE")

	# Survey Vault + Save/Destroy/Reload Persistence Check at SUR-VAULT!
	phase = "Survey Vault & Mid-Campaign Reload"
	print("CAMPAIGN_PHASE:", phase)
	if not await walk_to(11270, 24.0, 286.0): return finish()
	for px: float in [11270.0, 11310.0, 11350.0]:
		if not await walk_to(px, 24.0, 286.0): return finish()
		await press("interact")
	if not await walk_to(11400, 24.0, 286.0): return finish()
	await press("interact") # Rest at SUR-VAULT bench (or plays SURVEY_VAULT story if pending!)
	await press("interact") # Rest at SUR-VAULT bench -> Checkpoint 3 Reload (After Survey Vault)
	if not await _reload_and_verify("SUR_VAULT", "SUR-VAULT", ["ARCHIVE_ALIGNED", "VAULT_SCENE_SEEN", "WORKS_POWER"]): return finish()

	if not await walk_to(11820, 30.0, 414.0): return finish()
	await press("interact") # VAULT_MAP

	# Warped Verge P05 -> PATH-061 -> Veraya Gallery Story -> PATH-067 -> Silent Gallery -> Reservoir P06 -> B03
	phase = "Ancient Civilization Mandatory Spine"
	print("CAMPAIGN_PHASE:", phase)
	await climb(272.0, [11910.0, 11940.0, 11960.0, 12010.0])
	if not await walk_to(12380, 24.0, 254.0): return finish()
	await press("interact") # P05 Continuous Diamond -> TOPOLOGY_ALIGNED
	if not await walk_to(12640, 24.0, 254.0): return finish()
	await press("interact") # PATH-061 -> VER-ATRIUM
	if not await walk_to(13000, 24.0, 254.0): return finish()
	await press("interact") # VERAYAN_RECORD
	await climb(176.0, [13140.0, 13200.0])
	if not await walk_to(13340, 24.0, 158.0): return finish()
	await press("interact") # PATH-067 -> Silent Gallery
	if not await walk_to(13800, 24.0, 286.0): return finish()
	await press("interact") # SILENT_GALLERY story -> MEMORIAL_SEEN
	await press("interact") # Rest at SIL-GALLERY bench -> full HP & spawn
	if not await walk_to(14460): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 530.0), "Failed drop into Reservoir Release Manifold"): return finish()
	if not await walk_to(14600, 30.0, 542.0): return finish()
	await press("interact") # RESERVOIR_RECORD story (or P06 Safe Release toggle — press twice if story played first)
	if not await walk_to(14520, 30.0, 542.0): return finish()
	await press("interact") # P06 Vault ON
	if not await walk_to(14460): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 530.0), "Failed drop into Reservoir Release Manifold"): return finish()
	if not await walk_to(14600, 30.0, 542.0): return finish()
	if not world.flags.get("P06_RELEASE", false):
		await press("interact") # P06 Safe Release ON
	if not await walk_to(14730, 30.0, 542.0): return finish()
	await press("interact") # Stabilize Reservoir
	if not check(world.flags.get("RESERVOIR_STABLE", false), "Mandatory P06 must stabilize Echo Reservoir"): return finish()
	if not await walk_to(14800, 30.0, 542.0): return finish()
	if not check(await Helper.fight_boss(get_tree(), world, "B03", 3600), "Mandatory B03 Colossus defeat failed"): return finish()
	milestones.append("ANCIENT_DONE")

	# Rewind Sanctuary + Folded Depths + Final Approach + Warp-Broken Gate (Skip optional B05 & WPN03)
	phase = "Rewind Sanctuary & Final Descent"
	print("CAMPAIGN_PHASE:", phase)
	await climb(304.0, [14980.0, 15000.0, 14980.0, 15000.0, 15020.0])
	if not await walk_to(15065, 24.0, 286.0): return finish()
	await press("interact") # P07 West
	if not await walk_to(15080, 24.0, 286.0): return finish()
	await press("interact") # Rest at canonical REW-VEST checkpoint before Keeper court
	await climb(208.0, [15120.0, 15135.0, 15120.0, 15135.0])
	if not await walk_to(15135, 24.0, 190.0): return finish()
	await press("interact") # P07 East
	if not await walk_to(15230, 30.0, 286.0): return finish()
	if not check(await Helper.fight_boss(get_tree(), world, "B04", 3600), "Mandatory B04 Keeper defeat failed"): return finish()
	if not await walk_to(15495, 24.0, 286.0): return finish()
	await press("interact") # P08 Sync
	if not await walk_to(15440, 24.0, 286.0): return finish()
	await press("interact") # Acquire Rewind + ECHO_REWIND story
	if not await walk_to(15400, 24.0, 286.0): return finish()
	await press("interact") # Rest at REW-SANCTUM bench -> Checkpoint 4 Reload (After Rewind acquired)
	if not await _reload_and_verify("AFTER_REWIND", "REW-SANCTUM", ["B04_DEFEATED", "P08_SYNCED", "REWIND_ACQUIRED", "REWIND_SCENE_SEEN"]): return finish()
	if not check(world.player.rewind_unlocked, "Reload after Rewind pickup must keep player.rewind_unlocked"): return finish()
	if not await walk_to(15600): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 430.0), "Failed drop to Return-Path Terrace"): return finish()
	if not await walk_to(15540, 24.0, 446.0): return finish()
	await press("interact")
	if not await walk_to(15500, 24.0, 446.0): return finish()
	if not await walk_to(15280, 24.0, 446.0): return finish()
	await press("interact")
	await press("rewind")
	for _rw in range(70):
		await get_tree().physics_frame
		if not world.player.rewind.playing:
			break
	await get_tree().process_frame
	if not check(world.flags.get("REWIND_TRAINED", false), "Mandatory P09 real Rewind must complete"): return finish()
	# Checkpoint 5 Reload (After P09 Rewind training)
	if not await _reload_and_verify("AFTER_P09", "REW-SANCTUM", ["REWIND_ACQUIRED", "REWIND_TRAINED"]): return finish()
	milestones.append("REWIND_MASTERED")
	if not await walk_to(15600): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 430.0), "Failed drop past Rewind Sanctuary after P09 reload"): return finish()

	# Folded Depths P10 -> Ridge -> Final Approach P11 -> B06 -> Broken Gate -> Distress Refuge
	if not await walk_to(15830): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 580.0), "Failed drop to One-Way Gallery"): return finish()
	if not await walk_to(16130): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 900.0), "Failed drop to Fold Junction"): return finish()
	if not await walk_to(16000, 24.0, 926.0): return finish()
	await press("interact") # NALORA_FRAGMENT
	for px: float in [15880.0, 15950.0, 16040.0]:
		if not await walk_to(px, 24.0, 926.0): return finish()
		await press("interact")
	await climb(752.0, [16060.0, 16100.0, 16150.0, 16230.0])
	if not await walk_to(16592, 24.0, 734.0): return finish()
	for _w in range(520):
		await get_tree().physics_frame
		if world.player.position.y <= 298.0:
			break
	if not await walk_to(17000, 24.0, 286.0): return finish()
	await press("interact") # FINAL_WARNING
	await climb(224.0, [16780.0, 16840.0])
	if not await walk_to(16860, 24.0, 206.0): return finish()
	await press("interact") # STAB_A
	await climb(112.0, [16904.0, 16952.0, 17014.0])
	if not await walk_to(17060, 24.0, 94.0): return finish()
	await press("interact") # STAB_B
	if not check(await Helper.drop_through_to_y(get_tree(), world, 420.0), "Failed drop to Lower FIN-C deck"): return finish()
	if not await walk_to(17060, 24.0, 446.0): return finish()
	await press("interact") # STAB_C
	await climb(304.0, [17100.0, 17145.0, 17185.0, 17220.0])
	if not await walk_to(17260, 24.0, 286.0): return finish()
	await press("interact") # ANCHORS_STABLE
	if not await walk_to(17400, 24.0, 286.0): return finish()
	await press("interact") # Rest at GAT-APPROACH bench -> Checkpoint 6 Reload (After Final Approach P11)
	if not await _reload_and_verify("FINAL_APPROACH", "GAT-APPROACH", ["FOLDS_ALIGNED", "ANCHORS_STABLE", "FINAL_WARNING_SEEN", "NALORA_FRAGMENT_SEEN"]): return finish()
	if not await walk_to(17820): return finish()
	if not check(await Helper.fight_boss(get_tree(), world, "B06", 3800), "Mandatory B06 Guardian must fall without optional weapons"): return finish()
	if not await walk_to(18040, 24.0, 286.0): return finish()
	await press("interact") # BROKEN_GATE -> GATE_DIAGNOSED
	for dx: float in [18096.0, 18144.0, 18192.0, 18240.0]:
		if not await walk_to(dx, 24.0, 286.0): return finish()
		await press("interact")
	for _sec in range(380):
		await get_tree().physics_frame
		if world.story_sequence.busy:
			await dialogue()
		if world.flags.get("END_COMPLETE", false):
			break
	if not check(world.flags.get("END_COMPLETE", false), "Full uninterrupted campaign must reach END_COMPLETE"): return finish()
	# Checkpoint 7 Reload (After END_COMPLETE + all 15 stories & optional exclusion)
	if not await _reload_and_verify("AFTER_ENDING", "GAT-APPROACH", ["END_COMPLETE"]): return finish()
	for sf: String in ALL_STORY_FLAGS:
		check(world.flags.get(sf, false), "Full campaign must complete all 15 stories, missing: " + sf)
	for opt_flag: String in [
		"TITAN_DOWN", "B02_DEFEATED", "DEVOURER_DOWN", "B05_DEFEATED",
		"OWN_WPN01", "OWN_WPN02", "OWN_WPN03",
		"BP01", "BP02", "BP03", "BP04", "BP05", "BP06",
		"GOT_HP01", "GOT_HP02", "GOT_HP03", "GOT_HP04",
		"GOT_SHD01", "GOT_SHD02",
		"GOT_MAP01", "GOT_MAP02", "GOT_MAP03", "GOT_MAP04", "GOT_MAP05", "GOT_MAP06",
		"M02_CACHE_OPEN", "M03_BLIND_FOUND", "M04_PACK_FOUND", "SPILL_OPEN", "GARDEN_RESTORED",
		"TITAN_MARKED", "LOFT_RELAY", "SHELF_OPEN", "LOOP_MARKED", "M11_DONE",
		"KEEPER_PROMISE_SOLVED", "OVERFLOW_ISOLATED", "NEST_LATCH", "REWIND_RETURN", "M15_DONE",
	]:
		check(not world.flags.get(opt_flag, false), "Minimal mandatory campaign must remain free of optional flag: " + opt_flag)
	milestones.append("END_COMPLETE")
	finish()

func finish() -> void:
	Helper.release_all()
	print("PRODUCTION_CAMPAIGN failures=", failures, " phase=", phase, " milestones=", milestones)
	get_tree().quit(1 if failures else 0)
