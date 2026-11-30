extends SceneTree
## Verifies Title screen controls/focus restoration, Pause/Modal/Map Esc trapping,
## J/I hotkeys, Explore Map terrain silhouette data, and opt-in Playtest Diagnostics.

var failures: int = 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)

func _initialize() -> void:
	call_deferred("_run")

func _press_action(action: String) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	ev = InputEventAction.new()
	ev.action = action
	ev.pressed = false
	Input.parse_input_event(ev)
	await process_frame

func _run() -> void:
	# 1. Title screen + Controls focus restoration + Accessibility focus restoration
	var title: Control = load("res://ui/title.tscn").instantiate()
	root.add_child(title)
	await process_frame
	var focus_before: Control = root.gui_get_focus_owner()
	check(focus_before != null, "Title screen must set initial button focus")
	root.get_node("PlatformInput").call("open_controls")
	await process_frame
	var ctrl_menu: Node = root.get_node("PlatformInput").get("controls_menu")
	check(ctrl_menu != null and paused, "Controls menu must open and pause")
	if ctrl_menu != null:
		ctrl_menu.call("_close")
	await process_frame
	check(not paused and root.gui_get_focus_owner() == focus_before, "Closing Controls must unpause and restore previous focus")

	load("res://ui/accessibility_menu.gd").open_menu(self)
	await process_frame
	var acc_menu: Node = root.get_node_or_null("AccessibilityMenu")
	check(acc_menu != null and paused, "Accessibility menu must open and pause")
	if acc_menu != null:
		acc_menu.call("close_menu")
	await process_frame
	check(not paused and root.gui_get_focus_owner() == focus_before, "Closing Accessibility menu must restore previous focus")
	title.queue_free()
	await process_frame

	# 2. Continuous world UI hotkeys (J, I, M, Esc modal/map priority) & Playtest Diagnostics
	var world: Node2D = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	root.add_child(world)
	await process_frame
	check(not world.diagnostics.enabled, "Playtest diagnostics must default OFF")

	# J hotkey opens Journal & grabs Continue focus; Esc closes modal cleanly without opening Pause
	await _press_action("journal")
	check(world._modal_panel.visible and paused, "J hotkey must open Journal modal and pause")
	await _press_action("pause")
	check(not world._modal_panel.visible and not world._pause_panel.visible and not paused, "Esc while Journal modal open must close modal without opening Pause")

	# I hotkey opens Gear modal; Esc closes cleanly
	await _press_action("inventory")
	check(world._modal_panel.visible and paused, "I hotkey must open Gear inventory modal")
	await _press_action("pause")
	check(not world._modal_panel.visible and not paused, "Esc while Gear modal open must close modal")

	# M opens Map with real terrain info; Esc closes Map without opening Pause
	await _press_action("map")
	check(world._map_view.visible and paused, "M must open Exploration Map")
	var ti: Dictionary = world._map_view.get("terrain_info")
	check(not (ti.get("solid_rects", []) as Array).is_empty() and not (ti.get("lift_tracks", []) as Array).is_empty(), "Exploration Map must receive merged solid terrain & lift tracks")
	await _press_action("pause")
	check(not world._map_view.visible and not world._pause_panel.visible and not paused, "Esc while Map open must close Map")

	# Opt-in Playtest Diagnostics F9 writes snapshot cleanly inside isolated user_data
	var f9 := InputEventKey.new()
	f9.keycode = KEY_F9
	f9.pressed = true
	Input.parse_input_event(f9)
	await process_frame
	check(world.diagnostics.enabled and FileAccess.file_exists("user://aster_playtest_log.json"), "Pressing F9 must enable diagnostics and write snapshot JSON")
	if FileAccess.file_exists("user://aster_playtest_log.json"):
		var snap: Variant = JSON.parse_string(FileAccess.get_file_as_string("user://aster_playtest_log.json"))
		check(snap is Dictionary and snap.has("region") and snap.has("static_mem_mb"), "Playtest snapshot must include telemetry fields")

	world.queue_free()
	await process_frame
	print("UI_MAP_DIAGNOSTICS_CONTRACT failures=", failures)
	quit(1 if failures else 0)
