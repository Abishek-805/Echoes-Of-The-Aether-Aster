extends "res://tests/campaign_physical_chapter1_runner.gd"

func run_checks() -> void:
	game = load("res://world/campaign.tscn").instantiate()
	game.persistence_enabled = false
	game.stories_enabled = false
	get_tree().root.add_child(game)
	for flag in ["BRIEFED","TUTORIAL_DONE","FIRST_RELEASE","WARP","MAP_ALIGNED","SLUICE_OPEN","WARDEN_DOWN","WORKS_POWER","ARCHIVE_ALIGNED","VAULT_MAP","TOPOLOGY_ALIGNED","MEMORIAL_SEEN"]:
		game.state.flags[flag] = true
	game.state.checkpoint = "RES01"
	game.load_room("RES01")
	PlatformInput.pointer_aim = false
	await walk(90)
	await use()
	await travel("RES02")
	for x in [155,320,490]:
		await walk(x)
		await use()
	check(game.state.flags.get("RESERVOIR_STABLE",false),"Reservoir must stabilize by physical routing")
	await travel("RES03")
	await fight_guardian("B03","COLOSSUS_DOWN")
	if failures == 0: await travel("REW01")
	if failures == 0:
		await walk(90)
		await use()
		for x in [155,320]:
			await walk(x)
			await use()
		check(game.state.flags.get("KEEPER_EXPOSED",false),"Both external conductors must be isolated")
	if failures == 0:
		await travel("REW02")
		await fight_guardian("B04","KEEPER_DOWN")
	if failures == 0:
		await travel("REW03")
		for x in [155,320,490]:
			await walk(x)
			await use()
		check(game.state.flags.get("REWIND_ACQUIRED",false) and game.player.rewind_unlocked,"Physical synchronization must grant Rewind")
	print("CAMPAIGN_PHYSICAL_REWIND failures=",failures," room=",game.current," phase=",phase)
	get_tree().quit(1 if failures else 0)

func fight_guardian(token: String, flag: String) -> void:
	phase = "live "+token
	var boss: CharacterBody2D
	for actor: CharacterBody2D in game.actors:
		if actor.token == token: boss = actor
	check(is_instance_valid(boss),"Required guardian must spawn")
	if not is_instance_valid(boss): return
	var initial_generation: int = game.generation
	for frame in range(9000):
		if not is_instance_valid(boss): break
		if game.generation != initial_generation: break
		Input.action_release("left")
		Input.action_release("right")
		Input.action_release("fire")
		Input.action_release("melee")
		Input.action_release("heal")
		Input.action_release("jump")
		var delta: float = boss.position.x-game.player.position.x
		Input.action_press("aim_right" if delta>0 else "aim_left")
		Input.action_release("aim_left" if delta>0 else "aim_right")
		if boss.state == "recover":
			if absf(delta)>44:
				Input.action_press("right" if delta>0 else "left")
			if game.player.hp<=60 and game.player.heal_charges>0 and game.player.heal_timer<=0 and frame%3==0:
				Input.action_press("heal")
			elif game.player.heal_timer<=0:
				Input.action_press("fire")
				if absf(delta)<53 and frame%3==0:
					Input.action_press("melee")
		else:
			for hazard: Dictionary in game.hazards:
				if hazard.delay>0 and hazard.delay<0.8:
					if hazard.kind=="beam":
						if game.player.is_on_floor(): Input.action_press("jump")
					elif absf(hazard.at.x-game.player.position.x)<65:
						Input.action_press("left" if game.player.position.x>160 else "right")
		await get_tree().physics_frame
	PlatformInput.release_actions()
	print("GUARDIAN_RESULT token=",token," hp=",game.player.hp," EE=",game.player.energy," boss_hp=",boss.hp if is_instance_valid(boss) else 0," generation=",game.generation)
	check(game.generation==initial_generation,"Physical guardian policy must survive without checkpoint reset")
	check(game.state.flags.get(flag,false),"Live guardian must be defeated")
