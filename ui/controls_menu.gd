extends CanvasLayer

var waiting_for: String = ""
var message: Label
var buttons: Dictionary = {}
var previously_paused: bool = false
var return_focus: Control

func _ready() -> void:
    layer = 100
    process_mode = Node.PROCESS_MODE_ALWAYS
    return_focus = get_viewport().gui_get_focus_owner()
    previously_paused = get_tree().paused
    get_tree().paused = true
    PlatformInput.release_actions()
    var backdrop := ColorRect.new()
    backdrop.color = Color(0.04, 0.07, 0.11, 0.98)
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(backdrop)
    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    for side: String in ["left", "right", "top", "bottom"]:
        margin.add_theme_constant_override("margin_" + side, 14)
    backdrop.add_child(margin)
    var stack := VBoxContainer.new()
    margin.add_child(stack)
    var title := Label.new()
    title.text = "Controls · Keyboard"
    stack.add_child(title)
    message = Label.new()
    message.text = "Choose an action, then press a key. Escape cancels. Mouse and gamepad stay available."
    message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    message.add_theme_font_size_override("font_size", 12)
    stack.add_child(message)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    stack.add_child(scroll)
    var rows := VBoxContainer.new()
    rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(rows)
    for action: String in PlatformInput.REBINDABLE:
        var button := Button.new()
        button.text = action.capitalize() + " — " + PlatformInput.binding_label(action)
        button.pressed.connect(_capture.bind(action))
        rows.add_child(button)
        buttons[action] = button
    var reset := Button.new()
    reset.text = "Restore default keys"
    reset.pressed.connect(func() -> void:
        waiting_for = ""
        var error: Error = PlatformInput.reset_bindings()
        message.text = "Default keys restored." if error == OK else "Could not save default controls."
        _refresh())
    stack.add_child(reset)
    var back := Button.new()
    back.text = "Back"
    back.pressed.connect(_close)
    stack.add_child(back)
    buttons["left"].grab_focus()

func _capture(action: String) -> void:
    waiting_for = action
    message.text = "Press a key for " + action.capitalize() + ". Escape cancels."

func _input(event: InputEvent) -> void:
    # Consume captured keys before campaign/player handlers see them.
    if event is InputEventKey and event.pressed and not event.echo:
        if event.physical_keycode == KEY_ESCAPE or event.keycode == KEY_ESCAPE:
            get_viewport().set_input_as_handled()
            if waiting_for.is_empty():
                _close()
            else:
                waiting_for = ""
                message.text = "Binding cancelled."
            return
        if not waiting_for.is_empty():
            get_viewport().set_input_as_handled()
            var action := waiting_for
            var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
            var error: String = PlatformInput.rebind_key(action, code)
            if error.is_empty():
                waiting_for = ""
                message.text = action.capitalize() + " saved."
                _refresh()
            else:
                message.text = error + " Choose another key or press Escape."

func _refresh() -> void:
    for action: String in buttons:
        buttons[action].text = action.capitalize() + " — " + PlatformInput.binding_label(action)

func _close() -> void:
    PlatformInput.release_actions()
    get_tree().paused = previously_paused
    if is_instance_valid(return_focus) and return_focus.is_inside_tree():
        return_focus.grab_focus()
    queue_free()
