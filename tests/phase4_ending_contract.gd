extends SceneTree
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	world.save_path = "user://test_phase4_ending.json"
	root.add_child(world)
	world.player.set_physics_process(false)
	world.player.position = Vector2(18240,282)
	world._interact()
	check(not world.flags.get("BEACON_ACTIVATED",false),"Beacon must reject missing prior systems")
	# Targeted post-fight fixture, separate from the full input-driven playthrough.
	world.flags.B06_DEFEATED = true
	world.flags.GUARDIAN_SCENE_SEEN = true
	world.stories_enabled = true
	world.player.position = Vector2(18040,282)
	world._interact()
	check(world.story_sequence.active_scene_id == "BROKEN_GATE","Gate inspection must trigger diagnosis")
	world.story_sequence.finish_scene()
	check(world.flags.get("GATE_DIAGNOSED",false),"Diagnosis must be earned through inspection story")
	var energy: float = world.player.energy
	for device: Dictionary in world.END_DEVICES:
		world.player.position = device.at
		world._interact()
		check(world.flags.get(device.flag,false),"Device not completed: "+device.flag)
	check(not world.flags.get("SIGNAL_SENT",false) and not world.flags.get("END_COMPLETE",false),"Activation must not skip transmission/refuge")
	check(world.player.energy == energy,"Beacon must use reserve energy")
	world._process(5.0)
	check(world.flags.get("SIGNAL_SENT",false),"Transmission must complete before refuge")
	world._process(0.016)
	check(world.story_sequence.active_scene_id == "DISTRESS_REFUGE","Completed transmission must trigger refuge")
	world.story_sequence.finish_scene()
	check(world.flags.get("END_COMPLETE",false),"Only refuge completion should complete ending")
	print("PHASE4_ENDING_CONTRACT failures=",failures)
	quit(1 if failures else 0)
