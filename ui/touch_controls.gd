extends CanvasLayer
@export var expanded: bool = false
var buttons: Array[TouchScreenButton] = []
var fire_button: TouchScreenButton
var fire_touch: int = -1
var fire_origin: Vector2 = Vector2.ZERO
var aim_marker: Line2D
const AIM_DEADZONE := 10.0
func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 10
    var specs: Array = [["left","<",Vector2(35,320)], ["right",">",Vector2(87,320)], ["jump","JUMP",Vector2(600,320)], ["dodge","DODGE",Vector2(545,320)], ["fire","FIRE",Vector2(600,265)], ["melee","BLADE",Vector2(545,265)], ["interact","USE",Vector2(490,320)], ["first","ROOT",Vector2(175,320)], ["second","BELL",Vector2(230,320)], ["third","STONE",Vector2(285,320)]]
    if expanded:
        specs.append_array([["heal","HEAL",Vector2(490,265)],["rewind","REWIND",Vector2(435,265)],["down","DOWN",Vector2(140,320)],["journal","LOG",Vector2(335,265)],["inventory","GEAR",Vector2(385,265)],["pause","MENU",Vector2(385,320)]])
    for spec: Array in specs:
        var button := TouchScreenButton.new()
        button.action = spec[0]
        button.position = spec[2] - Vector2(23,21)
        var shape := RectangleShape2D.new()
        shape.size = Vector2(46,42)
        button.shape = shape
        button.shape_visible = false
        var image := Image.create(46,42,false,Image.FORMAT_RGBA8)
        image.fill(Color(0.12,0.23,0.29,0.78))
        button.texture_normal = ImageTexture.create_from_image(image)
        var label := Label.new()
        label.text = spec[1]
        label.position = Vector2(1,12)
        label.size.x = 44
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.add_theme_font_size_override("font_size",10)
        label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        button.add_child(label)
        add_child(button)
        buttons.append(button)
        if spec[0] == "fire":
            fire_button = button
            # Keep fire owned by its starting finger even when that finger leaves
            # the button. Other fingers can still jump, move or use the blade.
            fire_button.set_process_input(false)
            label.text = "FIRE/AIM"
            label.add_theme_font_size_override("font_size", 8)
    aim_marker = Line2D.new()
    aim_marker.width = 2.0
    aim_marker.default_color = Color("69eddb")
    aim_marker.visible = false
    add_child(aim_marker)
    PlatformInput.actions_released.connect(cancel_fire_touch)
    update_visibility()
func _process(_dt: float) -> void:
    update_visibility()
func update_visibility() -> void:
    var show_controls: bool = PlatformInput.uses_touch() and not get_tree().paused
    for button: TouchScreenButton in buttons:
        button.visible = show_controls
    if not show_controls:
        cancel_fire_touch()

func _input(event: InputEvent) -> void:
    if not PlatformInput.uses_touch() or get_tree().paused:
        cancel_fire_touch()
        return
    if event is InputEventScreenTouch:
        if event.index == fire_touch and not event.pressed:
            cancel_fire_touch()
            get_viewport().set_input_as_handled()
        elif event.pressed and fire_touch == -1 and is_instance_valid(fire_button):
            var local: Vector2 = fire_button.get_global_transform_with_canvas().affine_inverse() * event.position
            if Rect2(Vector2.ZERO, Vector2(46, 42)).has_point(local):
                fire_touch = event.index
                fire_origin = event.position
                PlatformInput.pointer_aim = false
                PlatformInput.touch_aim = Vector2.ZERO
                Input.action_press("fire")
                get_viewport().set_input_as_handled()
    elif event is InputEventScreenDrag and event.index == fire_touch and fire_touch != -1:
        var offset: Vector2 = event.position - fire_origin
        PlatformInput.touch_aim = offset.normalized() if offset.length() >= AIM_DEADZONE else Vector2.ZERO
        aim_marker.visible = offset.length() >= AIM_DEADZONE
        aim_marker.points = PackedVector2Array([fire_origin, fire_origin + offset.limit_length(64.0)])
        get_viewport().set_input_as_handled()

func cancel_fire_touch() -> void:
    if fire_touch != -1:
        Input.action_release("fire")
        PlatformInput.touch_aim = Vector2.ZERO
    fire_touch = -1
    if is_instance_valid(aim_marker):
        aim_marker.visible = false

func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
        cancel_fire_touch()

func _exit_tree() -> void:
    cancel_fire_touch()
