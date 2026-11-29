extends SceneTree
var failures := 0
func check(ok: bool) -> void:
	if not ok:
		failures += 1
		print_stack()
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var game = load("res://world/continuous_opening.tscn").instantiate()
	game.persistence_enabled = false
	game.combat_enabled = false
	root.add_child(game)
	check(paused and game.story_sequence.active_scene_id == "CIN01_TOWN")
	game.story_sequence.finish_scene()
	check(not paused and game.campaign_state.flags.get("INTRO_DONE",false))
	check(not game.play_story("CIN01_TOWN"))
	game.player.position = game.POINTS["TOW-GUILD"][0]
	Input.action_press("interact")
	await process_frame
	await process_frame
	Input.action_release("interact")
	await process_frame
	check(game.story_sequence.active_scene_id == "GUILD_BRIEFING" and paused)
	Input.action_press("map")
	await process_frame
	await process_frame
	Input.action_release("map")
	await process_frame
	check(not game.map_panel.visible and paused)
	game.story_sequence.finish_scene()
	check(game.campaign_state.flags.get("BRIEFED",false))
	game.player.position = game.POINTS["TOW-YARD"][0]
	Input.action_press("interact")
	await process_frame
	await process_frame
	Input.action_release("interact")
	await process_frame
	game.story_sequence.finish_scene()
	check(game.campaign_state.flags.get("TUTORIAL_DONE",false))
	game.player.position = Vector2(4240,250)
	game._process(0.016)
	check(game.warp_occurred and game.story_sequence.active_scene_id == "ECHO_WARP")
	game.story_sequence.finish_scene()
	check(game.campaign_state.flags.get("WARP_SCENE_SEEN",false) and game.campaign_state.flags.get("WARP",false))
	check(not game.player.rewind_unlocked)
	game.persistence_enabled = true
	var path := "user://continuous_story_contract.json"
	check(game.save_progress(path) == OK)
	game.campaign_state.flags.clear()
	check(game.load_progress(path))
	check(game.campaign_state.flags.get("BRIEFED",false) and game.campaign_state.flags.get("TUTORIAL_DONE",false) and game.campaign_state.flags.get("WARP_SCENE_SEEN",false))
	check(not game.play_story("ECHO_WARP"))
	game.persistence_enabled = false
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path+".bak")
	print("CONTINUOUS_STORY_CONTRACT failures=",failures)
	quit(1 if failures else 0)
