extends Control
func _ready() -> void:
    RenderingServer.set_default_clear_color(Color("111b29"))
    var stack := VBoxContainer.new()
    var scroll := ScrollContainer.new()
    scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    scroll.offset_left = 120
    scroll.offset_right = -120
    scroll.offset_top = 12
    scroll.offset_bottom = -12
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    add_child(scroll)
    stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    stack.add_theme_constant_override("separation",12)
    scroll.add_child(stack)
    var title := Label.new()
    title.text = "ECHOES OF THE AETHER\nASTER"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size",24)
    stack.add_child(title)
    var subtitle := Label.new()
    subtitle.text = "A Continuous Interconnected Sci-Fantasy Metroidvania"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size",12)
    stack.add_child(subtitle)
    var valid_cps := ["TOW-MEM", "TOW-YARD", "OUT-TRAIL", "OUT-AQUA", "HUN-TRAIL", "CAM-SHELTER", "SLU-REST", "ROT-CANOPY", "ROT-GARDEN", "REL-WORK", "SUR-VAULT", "SIL-GALLERY", "REW-SANCTUM", "GAT-APPROACH", "SLU-ENTRY", "ROT-BRIDGE", "SUR-STEPS", "WAR-LAND", "VER-ATRIUM", "RES-DECK", "REW-VEST", "FOL-LAND", "FIN-WALK", "FIN-REST", "GAT-REFUGE"]
    var save_ok := not preload("res://systems/slice_save.gd").read_state("user://aster_continuous_v2.json", func(d: Dictionary) -> bool:
        return preload("res://systems/continuous_save_validator.gd").validate(d, valid_cps)).is_empty()
    var play := Button.new()
    play.text = "Continue expedition" if save_ok else "Begin expedition"
    play.custom_minimum_size.y = 42
    play.pressed.connect(func() -> void: get_tree().change_scene_to_file("res://world/continuous_world.tscn"))
    stack.add_child(play)
    var fresh := Button.new()
    fresh.text = "New expedition"
    fresh.pressed.connect(func() -> void:
        PlatformInput.new_run_requested = true
        get_tree().change_scene_to_file("res://world/continuous_world.tscn"))
    stack.add_child(fresh)
    var touch := CheckButton.new()
    touch.text = "Show touch controls (desktop preview)"
    touch.button_pressed = PlatformInput.touch_override
    touch.toggled.connect(func(enabled: bool) -> void: PlatformInput.touch_override = enabled)
    stack.add_child(touch)
    var controls := Button.new()
    controls.text = "Controls"
    controls.pressed.connect(PlatformInput.open_controls)
    stack.add_child(controls)
    var accessibility := Button.new()
    accessibility.text = "Dialogue settings"
    accessibility.pressed.connect(func() -> void: preload("res://ui/accessibility_menu.gd").open_menu(get_tree()))
    stack.add_child(accessibility)
    if OS.get_name() != "Web":
        var quit_btn := Button.new()
        quit_btn.text = "Quit"
        quit_btn.pressed.connect(func() -> void: get_tree().quit())
        stack.add_child(quit_btn)
    var note := Label.new()
    note.text = "Keyboard / mouse · Gamepad · Touch\nNo Rewind in the opening. No ammunition or reload."
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    note.add_theme_font_size_override("font_size",12)
    stack.add_child(note)
    play.grab_focus()
