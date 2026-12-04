extends CanvasLayer
## Lightweight, data-driven cinematic/dialogue presenter. Campaign code owns the
## event triggers and saves the supplied campaign flags after `sequence_finished`.
signal sequence_finished(scene_id: String, set_flags: Dictionary)

const DATA_PATH := "res://data/story_scenes.json"
const DATA := preload("res://data/story_scenes.json")

var scenes: Dictionary = {}
var active_scene_id: String = ""
var active_lines: Array = []
var line_index: int = 0
var busy: bool = false
var prior_paused: bool = false
var backdrop: ColorRect
var title_label: Label
var speaker_label: Label
var body_label: RichTextLabel
var continue_button: Button
var skip_button: Button
var history_button: Button
var history_panel: PanelContainer
var history_text: RichTextLabel
var history_open: bool = false
var transcript: Array[Dictionary] = []
var settings = preload("res://systems/accessibility_settings.gd").new()
var settings_path: String = preload("res://systems/accessibility_settings.gd").PATH
var reveal_count: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if parsed is Dictionary:
		scenes = parsed.get("scenes", {})
	else:
		push_error("Could not load story scene data from %s" % DATA_PATH)
	_build_ui()
	hide()

func _build_ui() -> void:
	backdrop = ColorRect.new()
	backdrop.color = Color(0.015, 0.025, 0.04, 0.92)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.06
	panel.anchor_right = 0.94
	panel.anchor_top = 0.18
	panel.anchor_bottom = 0.96
	add_child(panel)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(stack)
	title_label = Label.new()
	title_label.add_theme_font_size_override("font_size", 18)
	stack.add_child(title_label)
	speaker_label = Label.new()
	speaker_label.add_theme_color_override("font_color", Color("7de0df"))
	speaker_label.add_theme_font_size_override("font_size", 15)
	stack.add_child(speaker_label)
	body_label = RichTextLabel.new()
	body_label.bbcode_enabled = false
	body_label.fit_content = true
	body_label.scroll_active = false
	body_label.add_theme_font_size_override("normal_font_size", 15)
	stack.add_child(body_label)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	stack.add_child(buttons)
	history_button = Button.new()
	history_button.text = "Dialogue log"
	history_button.pressed.connect(open_history)
	buttons.add_child(history_button)
	skip_button = Button.new()
	skip_button.text = "Skip scene"
	skip_button.pressed.connect(finish_scene)
	buttons.add_child(skip_button)
	continue_button = Button.new()
	continue_button.text = "Continue"
	continue_button.pressed.connect(advance)
	buttons.add_child(continue_button)
	history_panel = PanelContainer.new()
	history_panel.anchor_left = 0.06
	history_panel.anchor_right = 0.94
	history_panel.anchor_top = 0.06
	history_panel.anchor_bottom = 0.94
	add_child(history_panel)
	var history_stack := VBoxContainer.new()
	history_panel.add_child(history_stack)
	var heading := Label.new()
	heading.text = "Dialogue log · spoken lines"
	history_stack.add_child(heading)
	history_text = RichTextLabel.new()
	history_text.bbcode_enabled = false
	history_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	history_text.custom_minimum_size = Vector2(480, 180)
	history_text.add_theme_font_size_override("normal_font_size", 15)
	history_stack.add_child(history_text)
	var back := Button.new()
	back.text = "Return to dialogue"
	back.pressed.connect(close_history)
	history_stack.add_child(back)
	history_panel.hide()

func play(scene_id: String) -> bool:
	if busy or not scenes.has(scene_id):
		return false
	settings.read_settings(settings_path)
	apply_accessibility()
	active_scene_id = scene_id
	var scene_data: Dictionary = scenes[scene_id]
	active_lines = scene_data.get("lines", [])
	if active_lines.is_empty():
		sequence_finished.emit(scene_id, scene_data.get("set_flags", {}))
		return true
	var pi := get_node_or_null("/root/PlatformInput")
	if is_instance_valid(pi) and pi.has_method("release_actions"):
		pi.call("release_actions")
	line_index = 0
	prior_paused = get_tree().paused
	get_tree().paused = true
	busy = true
	show()
	_show_line()
	continue_button.grab_focus()
	return true

func _show_line() -> void:
	var scene_data: Dictionary = scenes[active_scene_id]
	var line: Dictionary = active_lines[line_index]
	title_label.text = scene_data.get("title", "")
	speaker_label.text = line.get("speaker", "")
	body_label.text = line.get("text", "")
	reveal_count = 0.0
	body_label.visible_characters = -1 if settings.characters_per_second == 0 else 0
	transcript.append({"scene": active_scene_id, "line": line_index,
		"speaker": str(line.get("speaker", "")), "text": str(line.get("text", ""))})
	# Keep a bounded session log; skipped/unseen lines are never fabricated.
	if transcript.size() > 200:
		transcript.pop_front()
	continue_button.text = "Continue" if line_index < active_lines.size() - 1 else "Finish"

func advance() -> void:
	if not busy or history_open:
		return
	if body_label.visible_characters >= 0 and body_label.visible_characters < body_label.get_total_character_count():
		body_label.visible_characters = -1
		return
	line_index += 1
	if line_index >= active_lines.size():
		finish_scene()
	else:
		_show_line()

func finish_scene() -> void:
	if not busy:
		return
	var scene_id := active_scene_id
	var scene_data: Dictionary = scenes[scene_id]
	var flags: Dictionary = scene_data.get("set_flags", {}).duplicate()
	var complete_flag: String = scene_data.get("complete_flag", "")
	if not complete_flag.is_empty():
		flags[complete_flag] = true
	busy = false
	history_open = false
	continue_button.disabled = false
	skip_button.disabled = false
	history_panel.hide()
	active_scene_id = ""
	hide()
	var pi := get_node_or_null("/root/PlatformInput")
	if is_instance_valid(pi) and pi.has_method("release_actions"):
		pi.call("release_actions")
	get_tree().paused = prior_paused
	sequence_finished.emit(scene_id, flags)

func open_history() -> void:
	if not busy:
		return
	history_open = true
	continue_button.disabled = true
	skip_button.disabled = true
	var entries: PackedStringArray = []
	for entry: Dictionary in transcript:
		entries.append(str(entry.speaker) + ": " + str(entry.text))
	history_text.text = "\n\n".join(entries)
	history_panel.show()
	history_panel.get_child(0).get_child(2).grab_focus()

func close_history() -> void:
	history_open = false
	continue_button.disabled = false
	skip_button.disabled = false
	history_panel.hide()
	continue_button.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	if not busy:
		return
	if history_open:
		if event.is_action_pressed("ui_cancel"):
			close_history()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept") or event is InputEventMouseButton and event.pressed:
		advance()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		finish_scene()
		get_viewport().set_input_as_handled()

func apply_accessibility() -> void:
	var font_size := roundi(15 * settings.text_scale)
	body_label.add_theme_font_size_override("normal_font_size", font_size)
	history_text.add_theme_font_size_override("normal_font_size", font_size)
	speaker_label.add_theme_font_size_override("font_size", font_size)
	backdrop.color = Color.BLACK if settings.high_contrast else Color(0.015, 0.025, 0.04, 0.92)
	for label in [body_label, history_text]:
		label.add_theme_color_override("default_color", Color.WHITE)

func _process(delta: float) -> void:
	if busy and not history_open and body_label.visible_characters >= 0 and settings.characters_per_second > 0:
		reveal_count += delta * settings.characters_per_second
		body_label.visible_characters = mini(int(reveal_count), body_label.get_total_character_count())
