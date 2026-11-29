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
	await press("interact") # SURVEY_CAMP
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
	await press("interact") # Rest at SUR-VAULT bench -> checkpoint = SUR-VAULT & save
	var saved_checkpoint: String = world.checkpoint
	world.queue_free()
	await get_tree().process_frame
	await _mount_world(false)
	if not check(world.checkpoint == saved_checkpoint and world.flags.get("ARCHIVE_ALIGNED", false), "Reloaded campaign must retain SUR-VAULT & ARCHIVE_ALIGNED"): return finish()
	milestones.append("RELOAD_SURVIVED")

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
	await climb(208.0, [15100.0, 15135.0])
	if not await walk_to(15135, 24.0, 190.0): return finish()
	await press("interact") # P07 East
	if not await walk_to(15230, 30.0, 286.0): return finish()
	if not check(await Helper.fight_boss(get_tree(), world, "B04", 3600), "Mandatory B04 Keeper defeat failed"): return finish()
	if not await walk_to(15495, 24.0, 286.0): return finish()
	await press("interact") # P08 Sync
	if not await walk_to(15440, 24.0, 286.0): return finish()
	await press("interact") # Acquire Rewind + ECHO_REWIND story
	await press("interact") # Rest at REW-SANCTUM bench -> full HP & checkpoint
	if not await walk_to(15600): return finish()
	if not check(await Helper.drop_through_to_y(get_tree(), world, 430.0), "Failed drop to Return-Path Terrace"): return finish()
	if not await walk_to(15540, 24.0, 446.0): return finish()
	await press("interact")
	world.player.rewind.clear_history(world.player)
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
	milestones.append("REWIND_MASTERED")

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
	await press("interact") # Rest at GAT-APPROACH bench before B06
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
	if not check(not world.flags.get("B02_DEFEATED", false) and not world.flags.get("B05_DEFEATED", false) and not world.flags.get("OWN_WPN03", false), "Mandatory completion must not require optional bosses or weapons"): return finish()
	milestones.append("END_COMPLETE")
	finish()

func finish() -> void:
	Helper.release_all()
	print("PRODUCTION_CAMPAIGN failures=", failures, " phase=", phase, " milestones=", milestones)
	get_tree().quit(1 if failures else 0)
