extends Node
signal actions_released
var pointer_aim: bool = true
var touch_aim: Vector2 = Vector2.ZERO
var touch_override: bool = false
var new_run_requested: bool = false
const BINDINGS_PATH := "user://aster_controls.cfg"
const REBINDABLE: Array[String] = ["left", "right", "up", "down", "jump", "dodge", "interact", "fire", "melee", "heal", "rewind", "map", "journal", "inventory", "first", "second", "third", "fourth"]
var default_keys: Dictionary = {}
var keyboard_bindings: Dictionary = {}
var controls_menu: CanvasLayer
func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    InputMap.add_action("fourth",0.22)
    var fourth_key := InputEventKey.new()
    fourth_key.physical_keycode = KEY_4
    InputMap.action_add_event("fourth",fourth_key)
    var fourth_pad := InputEventJoypadButton.new()
    fourth_pad.button_index = JOY_BUTTON_DPAD_DOWN
    InputMap.action_add_event("fourth",fourth_pad)
    var keys: Dictionary = {"left": KEY_A, "right": KEY_D, "up": KEY_W, "down": KEY_S, "jump": KEY_SPACE, "dodge": KEY_SHIFT, "interact": KEY_E, "first": KEY_1, "second": KEY_2, "third": KEY_3, "pause": KEY_ESCAPE, "map": KEY_M, "journal": KEY_J, "inventory": KEY_I, "heal": KEY_Q, "rewind": KEY_F}
    for action: String in keys:
        InputMap.add_action(action, 0.22)
        var event := InputEventKey.new()
        event.physical_keycode = keys[action]
        InputMap.action_add_event(action, event)
    for action: String in ["fire", "melee", "aim_left", "aim_right", "aim_up", "aim_down"]:
        InputMap.add_action(action, 0.22)
    for pair: Array in [["fire", MOUSE_BUTTON_LEFT], ["melee", MOUSE_BUTTON_RIGHT]]:
        var event := InputEventMouseButton.new()
        event.button_index = pair[1]
        InputMap.action_add_event(pair[0], event)
    for pair: Array in [["jump", JOY_BUTTON_A], ["dodge", JOY_BUTTON_B], ["interact", JOY_BUTTON_X], ["melee", JOY_BUTTON_RIGHT_SHOULDER], ["pause", JOY_BUTTON_START], ["map", JOY_BUTTON_BACK], ["heal", JOY_BUTTON_LEFT_SHOULDER], ["rewind", JOY_BUTTON_LEFT_STICK], ["first", JOY_BUTTON_DPAD_LEFT], ["second", JOY_BUTTON_DPAD_UP], ["third", JOY_BUTTON_DPAD_RIGHT]]:
        var event := InputEventJoypadButton.new()
        event.button_index = pair[1]
        InputMap.action_add_event(pair[0], event)
    for pair: Array in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["up", JOY_AXIS_LEFT_Y, -1.0], ["down", JOY_AXIS_LEFT_Y, 1.0], ["fire", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["aim_left", JOY_AXIS_RIGHT_X, -1.0], ["aim_right", JOY_AXIS_RIGHT_X, 1.0], ["aim_up", JOY_AXIS_RIGHT_Y, -1.0], ["aim_down", JOY_AXIS_RIGHT_Y, 1.0]]:
        var event := InputEventJoypadMotion.new()
        event.axis = pair[1]
        event.axis_value = pair[2]
        InputMap.action_add_event(pair[0], event)
    Input.emulate_mouse_from_touch = false
    for action: String in REBINDABLE:
        default_keys[action] = []
        for binding: InputEvent in InputMap.action_get_events(action):
            if binding is InputEventKey:
                default_keys[action].append(binding.duplicate())
    load_bindings()

func binding_label(action: String) -> String:
    var labels: PackedStringArray = []
    for binding: InputEvent in InputMap.action_get_events(action):
        if binding is InputEventKey or binding is InputEventMouseButton:
            labels.append(binding.as_text())
    return " / ".join(labels) if not labels.is_empty() else "Unassigned"

func rebind_key(action: String, code: int, path: String = BINDINGS_PATH) -> String:
    if action not in REBINDABLE or code <= 0:
        return "Invalid action or key."
    # Escape always remains available to cancel menus and pause gameplay.
    if code == KEY_ESCAPE:
        return "Escape is reserved for pause and cancel."
    for other: String in REBINDABLE:
        if other == action:
            continue
        for binding: InputEvent in InputMap.action_get_events(other):
            if binding is InputEventKey and binding.physical_keycode == code:
                return "That key is already assigned to " + other.capitalize() + "."
    var previous: Dictionary = keyboard_bindings.duplicate()
    keyboard_bindings[action] = code
    var error := save_bindings(path)
    if error != OK:
        keyboard_bindings = previous
        return "Could not save controls (error %d)." % error
    _apply_key(action, code)
    release_actions()
    return ""

func _apply_key(action: String, code: int) -> void:
    for binding: InputEvent in InputMap.action_get_events(action):
        if binding is InputEventKey:
            InputMap.action_erase_event(action, binding)
    var binding := InputEventKey.new()
    binding.physical_keycode = code
    InputMap.action_add_event(action, binding)

func save_bindings(path: String = BINDINGS_PATH) -> Error:
    var config := ConfigFile.new()
    config.set_value("controls", "version", 1)
    for action: String in keyboard_bindings:
        config.set_value("keyboard", action, keyboard_bindings[action])
    return config.save(path)

func load_bindings(path: String = BINDINGS_PATH) -> void:
    var config := ConfigFile.new()
    if config.load(path) != OK or config.get_value("controls", "version", 0) != 1:
        return
    var candidate: Dictionary = {}
    for action: String in REBINDABLE:
        if not config.has_section_key("keyboard", action):
            continue
        var value: Variant = config.get_value("keyboard", action)
        if not value is int or value <= 0 or value == KEY_ESCAPE:
            return
        candidate[action] = value
    # Validate the whole saved map before changing any runtime bindings.
    var used: Dictionary = {}
    for action: String in REBINDABLE:
        var codes: Array = [candidate[action]] if candidate.has(action) else []
        if not candidate.has(action):
            for binding: InputEventKey in default_keys[action]:
                codes.append(binding.physical_keycode)
        for code: int in codes:
            if used.has(code):
                return
            used[code] = action
    keyboard_bindings = candidate
    _restore_default_keys()
    for action: String in candidate:
        _apply_key(action, candidate[action])

func _restore_default_keys() -> void:
    for action: String in REBINDABLE:
        for binding: InputEvent in InputMap.action_get_events(action):
            if binding is InputEventKey:
                InputMap.action_erase_event(action, binding)
        for binding: InputEventKey in default_keys[action]:
            InputMap.action_add_event(action, binding.duplicate())

func reset_bindings(path: String = BINDINGS_PATH) -> Error:
    var previous: Dictionary = keyboard_bindings.duplicate()
    keyboard_bindings.clear()
    var error := save_bindings(path)
    if error != OK:
        keyboard_bindings = previous
        return error
    _restore_default_keys()
    release_actions()
    return OK

func open_controls() -> void:
    if is_instance_valid(controls_menu):
        return
    controls_menu = CanvasLayer.new()
    controls_menu.set_script(load("res://ui/controls_menu.gd"))
    get_tree().root.add_child(controls_menu)
func _input(event: InputEvent) -> void:
    if event is InputEventJoypadButton or event is InputEventJoypadMotion or event is InputEventScreenTouch:
        pointer_aim = false
    elif event is InputEventMouseMotion and event.relative.length() > 1.0:
        pointer_aim = true
func uses_touch() -> bool:
    return touch_override or DisplayServer.is_touchscreen_available() or OS.has_feature("web_android") or OS.has_feature("web_ios")
func aim(origin: Vector2, cursor: Vector2, facing: float) -> Vector2:
    if touch_aim.length_squared() > 0.01:
        return touch_aim.normalized()
    var stick := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down", 0.22)
    if stick.length() > 0.1:
        return stick.normalized()
    if pointer_aim and not uses_touch() and cursor.distance_to(origin) > 2.0:
        return (cursor-origin).normalized()
    return Vector2(facing, 0)
func release_actions() -> void:
    touch_aim = Vector2.ZERO
    for action: StringName in InputMap.get_actions():
        Input.action_release(action)
    actions_released.emit()
