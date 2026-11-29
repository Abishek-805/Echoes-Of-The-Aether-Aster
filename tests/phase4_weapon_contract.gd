extends SceneTree
const PATH := "user://test_phase4_weapons.json"
var failures := 0
func _initialize() -> void:
	call_deferred("run_checks")
func make_world():
	var world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	world.save_path = PATH
	root.add_child(world)
	return world
func run_checks() -> void:
	var world = make_world()
	await process_frame
	await process_frame
	world.flags.OWN_WPN03 = true
	Input.action_press("fourth")
	await process_frame
	await process_frame
	Input.action_release("fourth")
	if world.player.weapon_id != "WPN03": failures += 1
	world.player.heat = 83
	world.player.overheated = true
	world.player.released.TEST_ECHO = true
	world.player.weapon_states.RIF01 = {"heat":46.0,"locked":false,"since":0.0,"cooling":25.0}
	world.persistence_enabled = true
	world._save_progress()
	world.queue_free()
	await process_frame
	world = make_world()
	world._load_progress()
	if world.player.weapon_id != "WPN03" or world.player.heat != 83 or not world.player.overheated: failures += 1
	if not world.player.released.get("TEST_ECHO",false): failures += 1
	world._open_inventory()
	var choices := 0
	for button: Node in world._modal_panel.get_child(0).get_children():
		if button.has_meta("gear_choice"):
			choices += 1
	if choices != 2: failures += 1
	world._open_inventory()
	choices = 0
	for button: Node in world._modal_panel.get_child(0).get_children():
		if button.has_meta("gear_choice"): choices += 1
	if choices != 2: failures += 1
	paused = false
	world.player.equip("RIF01")
	if world.player.heat != 46: failures += 1
	world.queue_free()
	await process_frame
	for suffix in ["", ".backup", ".tmp"]:
		DirAccess.remove_absolute(PATH+suffix)
	print("PHASE4_WEAPON_CONTRACT failures=",failures)
	quit(1 if failures else 0)
