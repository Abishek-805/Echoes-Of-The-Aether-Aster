extends "res://tests/campaign_physical_chapter1_runner.gd"

func run_checks() -> void:
	game = load("res://world/campaign.tscn").instantiate()
	game.persistence_enabled = false
	game.stories_enabled = false
	get_tree().root.add_child(game)
	# Only completed Chapter 1 progress is supplied at this checkpoint.
	for flag in ["BRIEFED","TUTORIAL_DONE","FIRST_RELEASE","WARP","MAP_ALIGNED","SLUICE_OPEN","WARDEN_DOWN"]:
		game.state.flags[flag] = true
	game.state.checkpoint = "ROT01"
	game.load_room("ROT01")
	PlatformInput.pointer_aim = false
	for tick in range(30): await get_tree().physics_frame
	for destination in ["ROT02","ROT03","REL01","REL02"]:
		await travel(destination)
		if failures: break
	if failures == 0:
		phase = "Works power diverters"
		for entry: Array in [[155,2],[320,1],[490,1]]:
			await walk(entry[0])
			for press in range(entry[1]): await use()
		check(game.state.flags.get("WORKS_POWER",false),"Physical power circuit must energize Works")
	if failures == 0:
		for destination in ["REL03","SUR01","SUR02"]:
			await travel(destination)
			if failures: break
	if failures == 0:
		phase = "Archive plates"
		for x in [155,320,490]:
			await walk(x)
			await use()
		check(game.state.flags.get("ARCHIVE_ALIGNED",false),"Physical archive plates must align records")
	if failures == 0:
		await travel("SUR03")
		await walk(440)
		await use()
		if game.modal.visible: game.close_panel()
		# A landmark can be read before the archive record itself.
		if not game.state.flags.get("VAULT_MAP",false): await use()
		if game.modal.visible: game.close_panel()
		check(game.state.flags.get("VAULT_MAP",false),"Archive inspection must grant map")
	if failures == 0: await travel("WAR01")
	print("CAMPAIGN_PHYSICAL_ARCHIVE failures=",failures," room=",game.current," phase=",phase)
	get_tree().quit(1 if failures else 0)
