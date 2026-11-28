extends SceneTree
var failures: int = 0
const PATH := "user://test_accessibility.cfg"
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var settings = load("res://systems/accessibility_settings.gd").new()
	settings.text_scale = 1.5
	settings.high_contrast = true
	settings.characters_per_second = 30
	check(settings.write_settings(PATH) == OK, "Settings must save")
	var loaded = load("res://systems/accessibility_settings.gd").new()
	loaded.read_settings(PATH)
	check(loaded.text_scale == 1.5 and loaded.high_contrast and loaded.characters_per_second == 30, "Settings must survive reload")
	var story = load("res://systems/story_sequence.gd").new()
	story.settings_path = PATH
	root.add_child(story)
	story.set_process(false)
	story.scenes = {"TEST": {"lines": [{"text": "A clue with enough letters."}, {"text": "Second."}]}}
	story.play("TEST")
	check(story.body_label.get_theme_font_size("normal_font_size") == 23, "Saved scale must change actual dialogue text")
	check(story.backdrop.color == Color.BLACK, "High contrast setting must change actual backdrop")
	story._process(0.2)
	check(story.body_label.visible_characters == 6, "Reveal speed must control actual displayed characters")
	story.advance()
	check(story.line_index == 0 and story.body_label.visible_characters == -1, "First Continue reveals without skipping text")
	story.advance()
	check(story.line_index == 1, "Second Continue advances")
	story.open_history()
	var before: int = story.body_label.visible_characters
	story._process(5.0)
	check(story.body_label.visible_characters == before, "Log must freeze text reveal")
	story.finish_scene()
	check(not paused, "Dialogue completion must restore pause state")
	var menu_script = load("res://ui/accessibility_menu.gd")
	menu_script.open_menu(self)
	check(paused and root.has_node("AccessibilityMenu"), "Settings menu must pause and appear")
	root.get_node("AccessibilityMenu").close_menu()
	check(not paused, "Settings menu close restores pause")
	DirAccess.remove_absolute(PATH)
	print("ACCESSIBILITY_CONTRACT failures=", failures)
	quit(1 if failures else 0)
