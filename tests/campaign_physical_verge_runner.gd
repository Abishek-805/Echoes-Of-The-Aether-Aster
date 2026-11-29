extends "res://tests/campaign_physical_chapter1_runner.gd"

func run_checks() -> void:
	game = load("res://world/campaign.tscn").instantiate()
	game.persistence_enabled = false
	game.stories_enabled = false
	get_tree().root.add_child(game)
	# This checkpoint follows the independently verified archive route.
	for flag in ["BRIEFED","TUTORIAL_DONE","FIRST_RELEASE","WARP","MAP_ALIGNED","SLUICE_OPEN","WARDEN_DOWN","WORKS_POWER","ARCHIVE_ALIGNED","VAULT_MAP"]:
		game.state.flags[flag] = true
	game.state.checkpoint = "WAR01"
	game.load_room("WAR01")
	get_node("/root/PlatformInput").pointer_aim = false
	for tick in range(30): await get_tree().physics_frame
	await travel("WAR02")
	if failures == 0:
		phase = "steady fracture anchor"
		await walk(320)
		await use()
		check(game.state.flags.get("TOPOLOGY_ALIGNED",false),"Steady anchor must align topology")
	if failures == 0:
		for destination in ["WAR03","VER01","VER02","VER03","SIL01","SIL02"]:
			await travel(destination)
			if failures: break
	if failures == 0:
		phase = "memorial evidence"
		await walk(475)
		for attempt in range(3):
			await use()
			if game.modal.visible: game.close_panel()
			if game.state.flags.get("MEMORIAL_SEEN",false): break
		check(game.state.flags.get("MEMORIAL_SEEN",false),"Memorial inspection must unlock Reservoir path")
	if failures == 0:
		for destination in ["SIL03","RES01","RES02"]:
			await travel(destination)
			if failures: break
	if failures == 0:
		phase = "reservoir release routing"
		for x in [155,320,490]:
			await walk(x)
			await use()
		check(game.state.flags.get("RESERVOIR_STABLE",false),"Physical reservoir routing must stabilize release")
	if failures == 0: await travel("RES03")
	print("CAMPAIGN_PHYSICAL_VERGE failures=",failures," room=",game.current," phase=",phase)
	get_tree().quit(1 if failures else 0)
