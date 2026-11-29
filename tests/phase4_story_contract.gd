extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.save_path = "user://test_phase4_story_only.json"
	root.add_child(world)
	await process_frame
	if not world.story_sequence.busy or world.story_sequence.active_scene_id != "CIN01_TOWN": failures += 1
	world.story_sequence.finish_scene()
	if not world.flags.get("INTRO_DONE",false): failures += 1
	if world.play_story("CIN01_TOWN"): failures += 1
	world.flags.B04_DEFEATED = true
	for pickup: Dictionary in world.pickups:
		if pickup.kind == "rewind":
			world.player.position = pickup.pos
	var old_checkpoint: String = world.checkpoint
	world._interact()
	if world.checkpoint != old_checkpoint or not world.flags.get("REWIND_ACQUIRED",false): failures += 1
	if world.story_sequence.active_scene_id != "ECHO_REWIND" or not world.story_sequence.busy: failures += 1
	world.story_sequence.finish_scene()
	if not world.flags.get("REWIND_SCENE_SEEN",false): failures += 1
	print("PHASE4_STORY_CONTRACT failures=",failures)
	quit(1 if failures else 0)
