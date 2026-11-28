extends SceneTree

var failures: int = 0
const PATH := "user://input_rebinding_contract.cfg"

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run_checks")

func run_checks() -> void:
    var controls: Node = root.get_node("PlatformInput")
    var original: Dictionary = controls.keyboard_bindings.duplicate()
    controls.keyboard_bindings.clear()
    controls._restore_default_keys()
    var pad_count: int = 0
    for binding: InputEvent in InputMap.action_get_events("jump"):
        if binding is InputEventJoypadButton:
            pad_count += 1
    check(controls.rebind_key("jump", KEY_R, PATH).is_empty(), "A free key should bind")
    var key := InputEventKey.new()
    key.physical_keycode = KEY_R
    check(InputMap.action_has_event("jump", key), "Runtime key binding should update")
    check(not controls.rebind_key("heal", KEY_R, PATH).is_empty(), "Conflicting keys should be rejected")
    check(not controls.rebind_key("jump", KEY_ESCAPE, PATH).is_empty(), "Escape must stay reserved")
    check(not controls.rebind_key("invalid_action", KEY_Y, PATH).is_empty(), "Unknown action should be rejected")
    var remaining_pad_count: int = 0
    for binding: InputEvent in InputMap.action_get_events("jump"):
        if binding is InputEventJoypadButton:
            remaining_pad_count += 1
    check(remaining_pad_count == pad_count and pad_count > 0, "Rebinding keyboard must preserve gamepad")
    controls.keyboard_bindings.clear()
    controls._restore_default_keys()
    controls.load_bindings(PATH)
    check(InputMap.action_has_event("jump", key), "Binding should survive a settings reload")
    var bad := ConfigFile.new()
    bad.set_value("controls", "version", 1)
    bad.set_value("keyboard", "jump", KEY_ESCAPE)
    bad.save(PATH)
    controls.load_bindings(PATH)
    check(InputMap.action_has_event("jump", key), "Malformed settings must leave live controls intact")
    check(controls.reset_bindings(PATH) == OK, "Reset should persist")
    key.physical_keycode = KEY_SPACE
    check(InputMap.action_has_event("jump", key), "Reset should restore Space")
    controls.open_controls()
    await process_frame
    check(paused, "Controls menu should pause the game")
    var menu: Node = root.get_child(root.get_child_count() - 1)
    check(menu.buttons.size() == controls.REBINDABLE.size(), "Menu should expose every keyboard action")
    menu._capture("jump")
    var escape := InputEventKey.new()
    escape.keycode = KEY_ESCAPE
    escape.pressed = true
    menu._input(escape)
    check(menu.waiting_for.is_empty() and paused, "Escape during capture should cancel without closing menu")
    menu._close()
    await process_frame
    check(not paused, "Closing controls should restore the previous pause state")
    controls.keyboard_bindings = original
    controls._restore_default_keys()
    for action: String in original:
        controls._apply_key(action, original[action])
    DirAccess.remove_absolute(PATH)
    print("INPUT_REBINDING_CONTRACT failures=", failures)
    quit(1 if failures else 0)
