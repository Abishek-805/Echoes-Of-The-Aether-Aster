extends Node
var failures := 0
func check(ok: bool, text: String) -> void:
	if not ok:
		failures += 1
		push_error(text)
func _ready() -> void:
	get_tree().create_timer(100,true).timeout.connect(func() -> void: get_tree().quit(1))
	call_deferred("run_checks")
func run_checks() -> void:
	var game = load("res://world/continuous_opening.tscn").instantiate()
	game.persistence_enabled = false
	game.stories_enabled = false
	add_child(game)
	game.campaign_state.flags.SLUICE_OPEN = true
	game.campaign_state.flags.MAP_ALIGNED = true
	game.player.position = Vector2(7480,282)
	PlatformInput.pointer_aim = false
	for tick in range(30): await get_tree().physics_frame
	check(not game.warden_arena.active,"Distant Warden must wait for safe arena entry")
	Input.action_press("interact")
	for tick in range(3): await get_tree().physics_frame
	Input.action_release("interact")
	check(game.checkpoint == "SLU-REST","Arena rest must set safe retry checkpoint")
	Input.action_press("right")
	for tick in range(220):
		await get_tree().physics_frame
		if game.player.position.x >= 7790: break
	Input.action_release("right")
	check(game.warden_arena.active,"Walking into court must start boss")
	var boss = game.warden_arena.boss
	var tells := 0
	var prior := ""
	var jump_release := 0
	var heal_release := 0
	for tick in range(3600):
		if not is_instance_valid(boss): break
		if boss.state == "tell" and prior != "tell": tells += 1
		if boss.state == "recover": Input.action_press("fire")
		else: Input.action_release("fire")
		if game.player.hp<=70 and game.player.heal_timer<=0 and game.player.heal_charges>0 and boss.state in ["guard","recover"] and heal_release==0:
			Input.action_press("heal")
			heal_release=2
		if heal_release>0:
			heal_release-=1
			if heal_release==0: Input.action_release("heal")
		for wave: Dictionary in game.warden_arena.waves:
			if wave.direction<0 and wave.x>game.player.position.x and wave.x-game.player.position.x<100 and game.player.is_on_floor() and jump_release==0:
				Input.action_press("jump")
				jump_release=2
		if jump_release>0:
			jump_release-=1
			if jump_release==0: Input.action_release("jump")
		prior=boss.state
		await get_tree().physics_frame
	PlatformInput.release_actions()
	check(game.campaign_state.flags.get("WARDEN_DOWN",false),"Live continuous fight must defeat Warden")
	check(tells>=3,"Fight must exercise repeated tells")
	check(game.campaign_state.materials.alloy==4,"Boss alloy reward must apply once")
	if game.campaign_state.flags.get("WARDEN_DOWN",false):
		Input.action_press("right")
		for tick in range(400):
			await get_tree().physics_frame
			if game.player.position.x>=8520: break
		Input.action_release("right")
		check(game.player.position.x>=8500,"Postboss route must physically open")
		game.persistence_enabled=true
		var path := "user://continuous_warden_test.json"
		check(game.save_progress(path)==OK,"Boss flag must save")
		game.persistence_enabled=false
		check(game.load_progress(path),"Boss progress must reload")
		check(not is_instance_valid(game.warden_arena.boss),"Defeated boss must not respawn on reload")
		check(game.campaign_state.materials.alloy==4,"Reload must not duplicate reward")
		for suffix in ["",".tmp",".backup"]: DirAccess.remove_absolute(path+suffix)
	var retry = load("res://world/continuous_opening.tscn").instantiate()
	retry.persistence_enabled = false
	retry.stories_enabled = false
	add_child(retry)
	retry.campaign_state.flags.SLUICE_OPEN = true
	retry.warp_occurred = true
	retry.checkpoint = "SLU-REST"
	retry.player.spawn = retry.POINTS["SLU-REST"][0]
	retry.player.position = Vector2(8020,282)
	retry.player.energy = 0
	retry.player.facing = 1
	for tick in range(240):
		await get_tree().physics_frame
		if retry.warden_arena.boss.state == "recover": break
	var hp_before: float = retry.warden_arena.boss.hp
	Input.action_press("melee")
	for tick in range(3): await get_tree().physics_frame
	Input.action_release("melee")
	check(retry.warden_arena.boss.hp < hp_before and retry.player.energy == 0,"Zero-energy blade must damage exposed Warden")
	retry.player.defeat()
	for tick in range(3): await get_tree().physics_frame
	check(retry.player.position.x == 7480 and retry.warden_arena.boss.hp == 320 and not retry.warden_arena.active,"Death must reset encounter at safe pre-arena checkpoint")
	print("CONTINUOUS_WARDEN failures=",failures," tells=",tells," hp=",game.player.hp," ee=",game.player.energy)
	get_tree().quit(1 if failures else 0)
