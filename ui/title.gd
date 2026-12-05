extends Control

## Phase VI Art-Directed Title Screen (640x360 non-scrolling composition).
## Clean Sanctuary vista backdrop, sculpted emblem typography, Continue / New
## Expedition (with overwrite confirmation) / Settings / Controls / Credits / Quit.

const WORLD_SCENE := "res://world/continuous_world.tscn"
const WORLD_SAVE := "user://continuous_world_save.json"
const SAVE_PATH := "user://slice_save.json"

var _continue_btn: Button
var _new_btn: Button
var _confirm_modal: Control
var _settings_modal: Control
var _credits_modal: Control
var _has_save: bool = false

func _ready() -> void:
	_has_save = _detect_valid_save()
	_build_backdrop()
	_build_title_layout()
	_build_modals()
	if is_instance_valid(_continue_btn) and not _continue_btn.disabled:
		_continue_btn.grab_focus()
	elif is_instance_valid(_new_btn):
		_new_btn.grab_focus()
	var gf := get_node_or_null("/root/GameFeel")
	if gf != null:
		gf.call("update_region_audio", "Guild Town", 280.0)

func _detect_valid_save() -> bool:
	for path: String in [WORLD_SAVE, SAVE_PATH]:
		if FileAccess.file_exists(path):
			return true
	return false

func _build_backdrop() -> void:
	var nbg := "res://art/packs/backgrounds/normal_forest/GandalfHardcore Background layers_layer "
	var sky_base := ColorRect.new()
	sky_base.set_anchors_preset(Control.PRESET_FULL_RECT)
	sky_base.color = Color("9ecbd9")
	add_child(sky_base)

	_add_bg_tex(nbg + "5.png", Vector2(0, -10), Vector2(0.7, 0.9), Color(0.95, 0.99, 1.0, 0.92))
	_add_bg_tex(nbg + "4.png", Vector2(-30, 58), Vector2(0.7, 0.72), Color(0.84, 0.92, 0.96, 0.72))
	_add_bg_tex("res://art/runtime/opening_far_aqueduct.png", Vector2(210, 128), Vector2(1.4, 1.4), Color(0.90, 0.95, 0.98, 0.85))
	_add_bg_tex(nbg + "3.png", Vector2(-20, 110), Vector2(0.7, 0.72), Color(0.76, 0.86, 0.88, 0.82))
	_add_bg_tex(nbg + "2.png", Vector2(-10, 148), Vector2(0.7, 0.72), Color(0.62, 0.76, 0.76, 0.88))

	# Sanctuary right-side cliff composition: Ancient Aether Tree + Guild Hall + Aster silhouette
	_add_bg_tex("res://art/runtime/opening_aether_tree.png", Vector2(360, 74), Vector2(0.85, 0.85), Color(0.94, 0.98, 0.98))
	_add_bg_tex("res://art/runtime/opening_guild_hall.png", Vector2(400, 166), Vector2(0.82, 0.82), Color(0.96, 0.96, 0.98))
	_add_bg_tex("res://art/runtime/opening_release_fountain.png", Vector2(320, 212), Vector2(0.78, 0.78), Color.WHITE)

	# Grounded stone cliff parapet along lower viewport (y=282..360)
	var earth := ColorRect.new()
	earth.position = Vector2(0, 286)
	earth.size = Vector2(640, 74)
	earth.color = Color("18202b")
	add_child(earth)
	var stone_cap := ColorRect.new()
	stone_cap.position = Vector2(0, 282)
	stone_cap.size = Vector2(640, 6)
	stone_cap.color = Color("647687")
	add_child(stone_cap)

	# Aster standing on the overlook facing east
	if ResourceLoader.exists("res://art/runtime/aster_idle.png"):
		var aster := Sprite2D.new()
		aster.texture = load("res://art/runtime/aster_idle.png")
		aster.region_enabled = true
		aster.region_rect = Rect2(0, 0, 48, 56)
		aster.position = Vector2(292, 258)
		aster.scale = Vector2(1.1, 1.1)
		add_child(aster)

	# Foreground framing leaves anchored at top-right corner & dark left vignette
	if ResourceLoader.exists("res://art/runtime/opening_foreground_leaves.png"):
		var fg := TextureRect.new()
		fg.texture = load("res://art/runtime/opening_foreground_leaves.png")
		fg.flip_h = true
		fg.position = Vector2(480, 0)
		fg.modulate = Color(0.92, 0.96, 1.0, 0.94)
		fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(fg)
	var left_scrim := ColorRect.new()
	left_scrim.position = Vector2(0, 0)
	left_scrim.size = Vector2(268, 360)
	left_scrim.color = Color(0.05, 0.08, 0.13, 0.76)
	add_child(left_scrim)

	var edge_trim := ColorRect.new()
	edge_trim.position = Vector2(268, 0)
	edge_trim.size = Vector2(2, 360)
	edge_trim.color = Color(0.36, 0.80, 0.78, 0.42)
	add_child(edge_trim)

func _add_bg_tex(path: String, pos: Vector2, tex_scale: Vector2, mod: Color) -> void:
	if not ResourceLoader.exists(path):
		return
	var tex := TextureRect.new()
	tex.texture = load(path)
	tex.position = pos
	tex.scale = tex_scale
	tex.modulate = mod
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tex)

func _build_title_layout() -> void:
	var panel := MarginContainer.new()
	panel.position = Vector2(22, 24)
	panel.size = Vector2(224, 316)
	add_child(panel)

	var root_box := VBoxContainer.new()
	root_box.add_theme_constant_override("separation", 6)
	panel.add_child(root_box)

	var super_lbl := Label.new()
	super_lbl.text = "CHRONICLES OF ELDARA"
	super_lbl.add_theme_font_size_override("font_size", 9)
	super_lbl.modulate = Color("7de0d2")
	root_box.add_child(super_lbl)

	var title_lbl := Label.new()
	title_lbl.text = "ECHOES OF THE AETHER"
	title_lbl.add_theme_font_size_override("font_size", 17)
	title_lbl.modulate = Color("f4efe0")
	root_box.add_child(title_lbl)

	var sub_title := Label.new()
	sub_title.text = "— A S T E R —"
	sub_title.add_theme_font_size_override("font_size", 13)
	sub_title.modulate = Color("e8b95b")
	root_box.add_child(sub_title)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(180, 2)
	rule.color = Color(0.38, 0.82, 0.78, 0.55)
	root_box.add_child(rule)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 8)
	root_box.add_child(spacer)

	var btn_box := VBoxContainer.new()
	btn_box.add_theme_constant_override("separation", 6)
	root_box.add_child(btn_box)

	_continue_btn = _menu_button("Continue Expedition", btn_box)
	_continue_btn.disabled = not _has_save
	_continue_btn.visible = _has_save
	_continue_btn.pressed.connect(_on_continue)

	_new_btn = _menu_button("New Expedition", btn_box)
	_new_btn.pressed.connect(_on_new_expedition)

	var settings_btn := _menu_button("Settings", btn_box)
	settings_btn.pressed.connect(func() -> void: _open_modal(_settings_modal))

	var controls_btn := _menu_button("Controls", btn_box)
	controls_btn.pressed.connect(_on_controls)

	var credits_btn := _menu_button("Credits", btn_box)
	credits_btn.pressed.connect(func() -> void: _open_modal(_credits_modal))

	var quit_btn := _menu_button("Quit", btn_box)
	quit_btn.pressed.connect(func() -> void: get_tree().quit())

	# Wire clean vertical keyboard/gamepad focus order
	var visible_btns: Array[Button] = []
	for ch in btn_box.get_children():
		if ch is Button and ch.visible:
			visible_btns.append(ch)
	for i in range(visible_btns.size()):
		var prev_b := visible_btns[(i - 1 + visible_btns.size()) % visible_btns.size()]
		var next_b := visible_btns[(i + 1) % visible_btns.size()]
		visible_btns[i].focus_neighbor_top = prev_b.get_path()
		visible_btns[i].focus_neighbor_bottom = next_b.get_path()

	if OS.is_debug_build() and ResourceLoader.exists("res://dev_lab/dev_lab_hub.tscn"):
		var lab_btn := _menu_button("Gameplay Dev Lab [F8]", self)
		lab_btn.position = Vector2(466, 12)
		lab_btn.custom_minimum_size = Vector2(162, 24)
		lab_btn.pressed.connect(_open_dev_lab)

func _menu_button(label_text: String, parent: Control) -> Button:
	var btn := Button.new()
	btn.text = label_text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(204, 28)
	btn.add_theme_font_size_override("font_size", 11)
	var sb_norm := StyleBoxFlat.new()
	sb_norm.bg_color = Color(0.11, 0.16, 0.24, 0.85)
	sb_norm.border_color = Color(0.30, 0.56, 0.62, 0.65)
	sb_norm.set_border_width_all(1)
	sb_norm.set_content_margin_all(5)
	sb_norm.content_margin_left = 10
	var sb_focus := StyleBoxFlat.new()
	sb_focus.bg_color = Color(0.16, 0.28, 0.36, 0.96)
	sb_focus.border_color = Color("62e6d5")
	sb_focus.set_border_width_all(2)
	sb_focus.set_content_margin_all(5)
	sb_focus.content_margin_left = 10
	btn.add_theme_stylebox_override("normal", sb_norm)
	btn.add_theme_stylebox_override("hover", sb_focus)
	btn.add_theme_stylebox_override("focus", sb_focus)
	parent.add_child(btn)
	return btn

func _build_modals() -> void:
	# 1. New Expedition overwrite confirmation
	_confirm_modal = _make_modal_overlay("Overwrite Saved Expedition?", Vector2(300, 132))
	var cbox: VBoxContainer = _confirm_modal.get_meta("body")
	var warn := Label.new()
	warn.text = "Starting a new expedition clears existing progress."
	warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	warn.add_theme_font_size_override("font_size", 10)
	cbox.add_child(warn)
	var crow := HBoxContainer.new()
	crow.add_theme_constant_override("separation", 10)
	cbox.add_child(crow)
	var ok_b := _menu_button("Begin Fresh", crow)
	ok_b.custom_minimum_size = Vector2(118, 28)
	ok_b.pressed.connect(func() -> void:
		_clear_saves()
		get_tree().change_scene_to_file(WORLD_SCENE))
	var cancel_b := _menu_button("Cancel", crow)
	cancel_b.custom_minimum_size = Vector2(118, 28)
	cancel_b.pressed.connect(func() -> void: _close_modals())
	_confirm_modal.set_meta("first_focus", cancel_b)

	# 2. Settings modal (Audio sliders, Dialogue Accessibility, Touch control preview toggle)
	_settings_modal = _make_modal_overlay("Settings", Vector2(330, 224))
	var sbox: VBoxContainer = _settings_modal.get_meta("body")
	var gf := get_node_or_null("/root/GameFeel")
	for bus_spec: Array in [["Music", "Music"], ["Ambience", "Ambience"], ["Sound Effects", "SFX"]]:
		var row := HBoxContainer.new()
		sbox.add_child(row)
		var lbl := Label.new()
		lbl.text = bus_spec[0]
		lbl.custom_minimum_size = Vector2(120, 22)
		lbl.add_theme_font_size_override("font_size", 10)
		row.add_child(lbl)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		sl.custom_minimum_size = Vector2(160, 20)
		sl.value = float(gf.call("get_bus_linear", bus_spec[1])) if gf != null else 0.8
		var bus_name: String = bus_spec[1]
		sl.value_changed.connect(func(v: float) -> void:
			if gf != null:
				gf.call("set_bus_linear", bus_name, v, true))
		row.add_child(sl)

	var access_btn := _menu_button("Dialogue & Readability...", sbox)
	access_btn.pressed.connect(_on_accessibility)

	var platform_input := get_node_or_null("/root/PlatformInput")
	if platform_input != null:
		var touch_toggle := CheckBox.new()
		touch_toggle.text = "Show on-screen touch controls"
		touch_toggle.add_theme_font_size_override("font_size", 10)
		touch_toggle.button_pressed = true if platform_input.get("touch_override") else false
		touch_toggle.toggled.connect(func(on: bool) -> void:
			platform_input.set("touch_override", on))
		sbox.add_child(touch_toggle)

	var s_close := _menu_button("Back", sbox)
	s_close.pressed.connect(func() -> void: _close_modals())
	_settings_modal.set_meta("first_focus", s_close)

	# 3. Credits modal
	_credits_modal = _make_modal_overlay("Echoes of the Aether: Aster", Vector2(310, 168))
	var crbox: VBoxContainer = _credits_modal.get_meta("body")
	var clbl := Label.new()
	clbl.text = "Explore Eldara's fractured sanctuary, release peaceful Echoes safely, and uncover Veraya's rift."
	clbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	clbl.add_theme_font_size_override("font_size", 10)
	crbox.add_child(clbl)
	var cr_close := _menu_button("Close", crbox)
	cr_close.pressed.connect(func() -> void: _close_modals())
	_credits_modal.set_meta("first_focus", cr_close)

func _make_modal_overlay(header: String, box_size: Vector2) -> Control:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.08, 0.78)
	dim.visible = false
	add_child(dim)
	var frame := PanelContainer.new()
	frame.position = (Vector2(640, 360) - box_size) * 0.5
	frame.size = box_size
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.09, 0.13, 0.20, 0.96)
	sb.border_color = Color("5fd9ca")
	sb.set_border_width_all(2)
	sb.set_content_margin_all(14)
	frame.add_theme_stylebox_override("panel", sb)
	dim.add_child(frame)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	frame.add_child(vb)
	var title := Label.new()
	title.text = header
	title.add_theme_font_size_override("font_size", 13)
	title.modulate = Color("f0e6cc")
	vb.add_child(title)
	dim.set_meta("body", vb)
	return dim

func _open_modal(m: Control) -> void:
	_close_modals()
	m.visible = true
	var ff: Variant = m.get_meta("first_focus", null)
	if ff is Control:
		(ff as Control).grab_focus()

func _close_modals() -> void:
	for m: Control in [_confirm_modal, _settings_modal, _credits_modal]:
		if is_instance_valid(m):
			m.visible = false
	if is_instance_valid(_continue_btn) and _continue_btn.visible:
		_continue_btn.grab_focus()
	elif is_instance_valid(_new_btn):
		_new_btn.grab_focus()

func _clear_saves() -> void:
	var dir := DirAccess.open("user://")
	if dir != null:
		for f: String in ["continuous_world_save.json", "continuous_world_save.json.backup", "slice_save.json"]:
			if dir.file_exists(f):
				dir.remove(f)

func _on_continue() -> void:
	get_tree().change_scene_to_file(WORLD_SCENE)

func _on_new_expedition() -> void:
	if _has_save:
		_open_modal(_confirm_modal)
	else:
		_clear_saves()
		get_tree().change_scene_to_file(WORLD_SCENE)

func _on_controls() -> void:
	var platform_input := get_node_or_null("/root/PlatformInput")
	if platform_input != null and platform_input.has_method("open_controls"):
		platform_input.call("open_controls")

func _on_accessibility() -> void:
	var menu_script := load("res://ui/accessibility_menu.gd")
	if menu_script != null:
		menu_script.call("open_menu", self)

func _open_dev_lab() -> void:
	if OS.is_debug_build() and ResourceLoader.exists("res://dev_lab/dev_lab_hub.tscn"):
		get_tree().change_scene_to_file("res://dev_lab/dev_lab_hub.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		if OS.is_debug_build() and ResourceLoader.exists("res://dev_lab/dev_lab_hub.tscn"):
			_open_dev_lab()
			get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed("pause"):
		for m: Control in [_confirm_modal, _settings_modal, _credits_modal]:
			if is_instance_valid(m) and m.visible:
				_close_modals()
				get_viewport().set_input_as_handled()
				return
