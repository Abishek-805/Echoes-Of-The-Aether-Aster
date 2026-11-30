extends CanvasLayer

var settings = preload("res://systems/accessibility_settings.gd").new()
var previously_paused: bool
var feedback: Label
var return_focus: Control

static func open_menu(tree: SceneTree) -> void:
	if tree.root.has_node("AccessibilityMenu"):
		return
	var menu = load("res://ui/accessibility_menu.gd").new()
	menu.name = "AccessibilityMenu"
	tree.root.add_child(menu)

func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	return_focus = get_viewport().gui_get_focus_owner()
	previously_paused = get_tree().paused
	get_tree().paused = true
	PlatformInput.release_actions()
	settings.read_settings()
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(panel)
	var margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 20)
	panel.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 8)
	margin.add_child(stack)
	feedback = Label.new()
	feedback.text = "Dialogue accessibility · changes saved automatically"
	stack.add_child(feedback)
	var scale := OptionButton.new()
	for label in ["Text: standard", "Text: large", "Text: largest"]:
		scale.add_item(label)
	scale.selected = roundi((settings.text_scale - 1.0) * 4.0)
	scale.item_selected.connect(func(index: int) -> void:
		settings.text_scale = 1.0 + index * 0.25
		_save())
	stack.add_child(scale)
	var contrast := CheckButton.new()
	contrast.text = "High contrast dialogue"
	contrast.button_pressed = settings.high_contrast
	contrast.toggled.connect(func(enabled: bool) -> void:
		settings.high_contrast = enabled
		_save())
	stack.add_child(contrast)
	var speed := OptionButton.new()
	for label in ["Text reveal: instant", "Text reveal: 30 characters/sec", "Text reveal: 60 characters/sec"]:
		speed.add_item(label)
	speed.selected = [0, 30, 60].find(settings.characters_per_second)
	speed.item_selected.connect(func(index: int) -> void:
		settings.characters_per_second = [0, 30, 60][index]
		_save())
	stack.add_child(speed)
	var note := Label.new()
	note.text = "Continue reveals the current line first. Dialogue never advances automatically."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stack.add_child(note)
	var back := Button.new()
	back.text = "Back"
	back.pressed.connect(close_menu)
	stack.add_child(back)
	scale.grab_focus()

func _save() -> void:
	feedback.text = "Settings saved." if settings.write_settings() == OK else "Unable to save settings."

func close_menu() -> void:
	PlatformInput.release_actions()
	get_tree().paused = previously_paused
	if is_instance_valid(return_focus) and return_focus.is_inside_tree():
		return_focus.grab_focus()
	queue_free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close_menu()
