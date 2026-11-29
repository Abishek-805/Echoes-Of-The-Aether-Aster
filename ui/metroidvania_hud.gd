extends CanvasLayer

## Clean Metroidvania HUD: HP bar, Echo Energy gauge, Weapon heat meter,
## Rewind status, Zone arrival banner, and quick-action buttons.

signal map_requested
signal journal_requested
signal inventory_requested
signal pause_requested

var _hp_fill: ColorRect
var _hp_label: Label
var _ee_fill: ColorRect
var _ee_label: Label
var _heat_fill: ColorRect
var _weapon_label: Label
var _rewind_label: Label
var _heal_label: Label
var _zone_banner: Label
var _zone_timer: float = 0.0
var _prompt_label: Label

func _ready() -> void:
	layer = 6
	var root_panel := Control.new()
	root_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_panel)

	# Top-left compact status cluster
	var plate := ColorRect.new()
	plate.color = Color(0.05, 0.08, 0.13, 0.82)
	plate.position = Vector2(10, 8)
	plate.size = Vector2(214, 58)
	root_panel.add_child(plate)

	# HP Bar
	var hp_bg := ColorRect.new()
	hp_bg.color = Color(0.16, 0.12, 0.16)
	hp_bg.position = Vector2(16, 14)
	hp_bg.size = Vector2(132, 10)
	root_panel.add_child(hp_bg)
	_hp_fill = ColorRect.new()
	_hp_fill.color = Color("e05b6d")
	_hp_fill.position = hp_bg.position
	_hp_fill.size = hp_bg.size
	root_panel.add_child(_hp_fill)
	_hp_label = Label.new()
	_hp_label.position = Vector2(154, 10)
	_hp_label.add_theme_font_size_override("font_size", 11)
	root_panel.add_child(_hp_label)

	# Echo Energy Bar
	var ee_bg := ColorRect.new()
	ee_bg.color = Color(0.08, 0.16, 0.20)
	ee_bg.position = Vector2(16, 28)
	ee_bg.size = Vector2(132, 8)
	root_panel.add_child(ee_bg)
	_ee_fill = ColorRect.new()
	_ee_fill.color = Color("5ef2d6")
	_ee_fill.position = ee_bg.position
	_ee_fill.size = ee_bg.size
	root_panel.add_child(_ee_fill)
	_ee_label = Label.new()
	_ee_label.position = Vector2(154, 24)
	_ee_label.add_theme_font_size_override("font_size", 10)
	root_panel.add_child(_ee_label)

	# Weapon Heat Bar
	var heat_bg := ColorRect.new()
	heat_bg.color = Color(0.16, 0.14, 0.12)
	heat_bg.position = Vector2(16, 40)
	heat_bg.size = Vector2(96, 6)
	root_panel.add_child(heat_bg)
	_heat_fill = ColorRect.new()
	_heat_fill.color = Color("62d2a2")
	_heat_fill.position = heat_bg.position
	_heat_fill.size = Vector2(0, 6)
	root_panel.add_child(_heat_fill)

	_weapon_label = Label.new()
	_weapon_label.position = Vector2(118, 36)
	_weapon_label.add_theme_font_size_override("font_size", 10)
	root_panel.add_child(_weapon_label)

	_heal_label = Label.new()
	_heal_label.position = Vector2(16, 50)
	_heal_label.add_theme_font_size_override("font_size", 10)
	_heal_label.modulate = Color("b6f3e2")
	root_panel.add_child(_heal_label)

	_rewind_label = Label.new()
	_rewind_label.position = Vector2(88, 50)
	_rewind_label.add_theme_font_size_override("font_size", 10)
	_rewind_label.modulate = Color("93d5ff")
	root_panel.add_child(_rewind_label)

	# Top-right quick buttons
	var btn_x := 424
	for spec: Array in [["Map (M)", "map"], ["Journal (J)", "journal"], ["Gear (I)", "inv"], ["II", "pause"]]:
		var btn := Button.new()
		btn.text = spec[0]
		btn.position = Vector2(btn_x, 8)
		btn.add_theme_font_size_override("font_size", 11)
		var kind: String = spec[1]
		btn.pressed.connect(func() -> void:
			if kind == "map":
				map_requested.emit()
			elif kind == "journal":
				journal_requested.emit()
			elif kind == "inv":
				inventory_requested.emit()
			else:
				pause_requested.emit())
		root_panel.add_child(btn)
		btn_x += 58 if kind != "pause" else 30

	# Center zone arrival banner
	_zone_banner = Label.new()
	_zone_banner.position = Vector2(120, 72)
	_zone_banner.size = Vector2(400, 32)
	_zone_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_banner.add_theme_font_size_override("font_size", 16)
	_zone_banner.modulate = Color(0.92, 0.98, 0.96, 0.0)
	root_panel.add_child(_zone_banner)

	# Bottom interaction prompt
	_prompt_label = Label.new()
	_prompt_label.position = Vector2(80, 328)
	_prompt_label.size = Vector2(480, 24)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 12)
	_prompt_label.modulate = Color("e8f7f2")
	root_panel.add_child(_prompt_label)

func show_zone(title: String) -> void:
	_zone_banner.text = "— " + title.to_upper() + " —"
	_zone_timer = 2.6

func set_prompt(text: String) -> void:
	_prompt_label.text = text

func update_hud(player: CharacterBody2D, dt: float) -> void:
	if _zone_timer > 0.0:
		_zone_timer = maxf(0.0, _zone_timer - dt)
		var alpha := minf(1.0, _zone_timer * 1.4)
		_zone_banner.modulate.a = alpha
	if not is_instance_valid(player):
		return
	var hp_ratio := clampf(player.hp / maxf(1.0, player.max_hp), 0.0, 1.0)
	_hp_fill.size.x = 132.0 * hp_ratio
	_hp_label.text = "%d/%d" % [int(round(player.hp)), int(round(player.max_hp))]
	var ee_ratio := clampf(player.energy / maxf(1.0, player.capacity), 0.0, 1.0)
	_ee_fill.size.x = 132.0 * ee_ratio
	_ee_label.text = "EE %d" % int(round(player.energy))
	var heat_ratio := clampf(player.heat / 100.0, 0.0, 1.0)
	_heat_fill.size.x = 96.0 * heat_ratio
	if player.overheated:
		_heat_fill.color = Color("f04e4e")
		_weapon_label.text = player.weapon_id + " LOCK"
	elif player.heat >= 75.0:
		_heat_fill.color = Color("f5a623")
		_weapon_label.text = player.weapon_id + " WARM"
	else:
		_heat_fill.color = Color("62d2a2")
		_weapon_label.text = player.weapon_id
	_heal_label.text = "Heal(Q): %d" % player.heal_charges
	if not player.rewind_unlocked:
		_rewind_label.text = "Rewind: Locked"
	elif player.rewind.playing:
		_rewind_label.text = "Rewind: Active"
	elif player.rewind.cooldown > 0.0:
		_rewind_label.text = "Rewind: %.1fs" % player.rewind.cooldown
	elif player.energy < player.rewind_cost:
		_rewind_label.text = "Rewind: Low EE"
	else:
		_rewind_label.text = "Rewind(F): Ready"
