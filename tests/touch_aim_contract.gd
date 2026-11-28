extends SceneTree

var failures: int = 0

func check(ok: bool, message: String) -> void:
    if not ok:
        failures += 1
        push_error(message)

func _initialize() -> void:
    call_deferred("run_checks")

func touch(index: int, pressed: bool, at: Vector2) -> void:
    var event := InputEventScreenTouch.new()
    event.index = index
    event.pressed = pressed
    event.position = at
    root.push_input(event, true)
    Input.flush_buffered_events()

func drag(index: int, at: Vector2) -> void:
    var event := InputEventScreenDrag.new()
    event.index = index
    event.position = at
    root.push_input(event, true)
    Input.flush_buffered_events()

func run_checks() -> void:
    var controls: Node = root.get_node("PlatformInput")
    var previous_touch: bool = controls.touch_override
    controls.touch_override = true
    var overlay := CanvasLayer.new()
    overlay.set_script(load("res://ui/touch_controls.gd"))
    root.add_child(overlay)
    await process_frame
    touch(3, true, Vector2(600, 265))
    check(overlay.fire_touch == 3 and Input.is_action_pressed("fire"), "Fire touch should claim its finger and fire")
    check(controls.aim(Vector2.ZERO, Vector2.ZERO, -1.0) == Vector2.LEFT, "A fire tap should retain facing fallback")
    drag(3, Vector2(600, 260))
    check(controls.touch_aim == Vector2.ZERO, "Small finger movement should stay inside the aim deadzone")
    drag(3, Vector2(600, 180))
    check(controls.aim(Vector2.ZERO, Vector2.ZERO, 1.0).is_equal_approx(Vector2.UP), "Dragging fire upward should aim upward")
    check(Input.is_action_pressed("fire"), "Fire must remain held when aim finger moves beyond the button")
    touch(7, true, Vector2(600, 320))
    check(Input.is_action_pressed("jump"), "A second finger should be able to jump while firing")
    drag(7, Vector2(400, 350))
    touch(7, false, Vector2(400, 350))
    check(overlay.fire_touch == 3 and controls.touch_aim.is_equal_approx(Vector2.UP), "Other fingers must not hijack or release aim")
    touch(3, false, Vector2(600, 180))
    check(not Input.is_action_pressed("fire") and controls.touch_aim == Vector2.ZERO, "Release outside the button must clear fire and aim")
    touch(3, true, Vector2(600, 265))
    drag(3, Vector2(550, 215))
    paused = true
    await process_frame
    check(overlay.fire_touch == -1 and not Input.is_action_pressed("fire") and controls.touch_aim == Vector2.ZERO, "Pause must cancel touch ownership, fire and aim")
    paused = false
    drag(3, Vector2(560, 220))
    check(not Input.is_action_pressed("fire") and controls.touch_aim == Vector2.ZERO, "Stale drag after resume must not reactivate firing")
    touch(3, false, Vector2(560, 220))
    touch(9, true, Vector2(600, 265))
    controls.release_actions()
    check(overlay.fire_touch == -1 and controls.touch_aim == Vector2.ZERO, "Global action release should clear touch owner immediately")
    touch(9, false, Vector2(600, 265))
    touch(5, true, Vector2(600, 265))
    overlay._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
    check(overlay.fire_touch == -1 and not Input.is_action_pressed("fire"), "Focus loss should release firing")
    touch(5, false, Vector2(600, 265))
    touch(6, true, Vector2(600, 265))
    overlay.queue_free()
    await process_frame
    check(not Input.is_action_pressed("fire") and controls.touch_aim == Vector2.ZERO, "Removing overlay should release firing")
    controls.release_actions()
    controls.touch_override = previous_touch
    print("TOUCH_AIM_CONTRACT failures=", failures)
    quit(1 if failures else 0)

