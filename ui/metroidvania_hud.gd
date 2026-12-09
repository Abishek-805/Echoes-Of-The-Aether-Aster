extends CanvasLayer

## Compact Diegetic Metroidvania HUD: sculptured Vital/Aether status plate,
## dynamic heat/weapon display using player-facing weapon names (never internal
## IDs like RIF01), subtle fade-out zone banner, and quiet shortcut strip.

signal map_requested
signal journal_requested
signal inventory_requested
signal pause_requested

const WEAPON_DISPLAY_NAMES := {
	"RIF01": "Pulse Carbine",
	"WPN01": "Shard Repeater",
	"WPN02": "Focus Lance",
	"WPN03": "Twinline Carbine",
}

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

	# Compact top-left diegetic vessel frame (178 x 44 — minimal screen footprint)
	var border := ColorRect.new()
	border.color = Color(0.32, 0.74, 0.72, 0.45)
	border.position = Vector2(9, 7)
	border.size = Vector2(180, 46)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_panel.add_child(border)

	var plate := ColorRect.new()
	plate.color = Color(0.06, 0.09, 0.14, 0.84)
	plate.position = Vector2(10, 8)
	plate.size = Vector2(178, 44)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_panel.add_child(plate)

	# Vitality Bar
	var hp_bg := ColorRect.new()
	hp_bg.color = Color(0.18, 0.12, 0.16)
	hp_bg.position = Vector2(15, 13)
	hp_bg.size = Vector2(114, 7)
	root_panel.add_child(hp_bg)
	_hp_fill = ColorRect.new()
	_hp_fill.color = Color("de5b6d")
	_hp_fill.position = hp_bg.position
	_hp_fill.size = hp_bg.size
	root_panel.add_child(_hp_fill)
	_hp_label = Label.new()
	_hp_label.position = Vector2(134, 9)
	_hp_label.add_theme_font_size_override("font_size", 10)
	root_panel.add_child(_hp_label)

	# Echo Energy Bar
	var ee_bg := ColorRect.new()
	ee_bg.color = Color(0.08, 0.17, 0.21)
	ee_bg.position = Vector2(15, 23)
	ee_bg.size = Vector2(114, 6)
	root_panel.add_child(ee_bg)
	_ee_fill = ColorRect.new()
	_ee_fill.color = Color("5ef2d6")
	_ee_fill.position = ee_bg.position
	_ee_fill.size = ee_bg.size
	root_panel.add_child(_ee_fill)
	_ee_label = Label.new()
	_ee_label.position = Vector2(134, 19)
	_ee_label.add_theme_font_size_override("font_size", 9)
	root_panel.add_child(_ee_label)

	# Heat / Weapon Line
	var heat_bg := ColorRect.new()
	heat_bg.color = Color(0.16, 0.14, 0.12)
	heat_bg.position = Vector2(15, 32)
	heat_bg.size = Vector2(76, 4)
	root_panel.add_child(heat_bg)
	_heat_fill = ColorRect.new()
	_heat_fill.color = Color("62d2a2")
	_heat_fill.position = heat_bg.position
	_heat_fill.size = Vector2(0, 4)
	root_panel.add_child(_heat_fill)

	_weapon_label = Label.new()
	_weapon_label.position = Vector2(96, 28)
	_weapon_label.add_theme_font_size_override("font_size", 9)
	_weapon_label.modulate = Color("d8eae5")
	root_panel.add_child(_weapon_label)

	_heal_label = Label.new()
	_heal_label.position = Vector2(15, 38)
	_heal_label.add_theme_font_size_override("font_size", 9)
	_heal_label.modulate = Color("b6f3e2")
	root_panel.add_child(_heal_label)

	_rewind_label = Label.new()
	_rewind_label.position = Vector2(82, 38)
	_rewind_label.add_theme_font_size_override("font_size", 9)
	_rewind_label.modulate = Color("89cfff")
	root_panel.add_child(_rewind_label)

	# Whisper-light top-right keystrip (fits cleanly inside 640px width)
	var key_hint := Label.new()
	key_hint.text = "M:Map  J:Journal  I:Gear  Esc:Menu"
	key_hint.position = Vector2(356, 8)
	key_hint.size = Vector2(272, 16)
	key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	key_hint.add_theme_font_size_override("font_size", 9)
	key_hint.modulate = Color(0.92, 0.96, 0.96, 0.72)
	root_panel.add_child(key_hint)

	# Upper center zone arrival banner (kept high at y=28 so it stays clear of characters/NPCs)
	_zone_banner = Label.new()
	_zone_banner.position = Vector2(180, 28)
	_zone_banner.size = Vector2(280, 24)
	_zone_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_zone_banner.add_theme_font_size_override("font_size", 14)
	_zone_banner.modulate = Color(0.94, 0.98, 0.96, 0.0)
	root_panel.add_child(_zone_banner)

	# Bottom interaction prompt with subtle scrim backing only when active
	_prompt_label = Label.new()
	_prompt_label.position = Vector2(80, 330)
	_prompt_label.size = Vector2(480, 22)
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 11)
	_prompt_label.modulate = Color("f2f7f4")
	root_panel.add_child(_prompt_label)

func show_zone(title: String) -> void:
	_zone_banner.text = "— " + title.to_upper() + " —"
	_zone_timer = 2.4

func set_prompt(text: String) -> void:
	_prompt_label.text = text

func update_hud(player: CharacterBody2D, dt: float) -> void:
	if _zone_timer > 0.0:
		_zone_timer = maxf(0.0, _zone_timer - dt)
		_zone_banner.modulate.a = minf(1.0, _zone_timer * 1.4)
	if not is_instance_valid(player):
		return
	var hp_ratio := clampf(player.hp / maxf(1.0, player.max_hp), 0.0, 1.0)
	_hp_fill.size.x = 114.0 * hp_ratio
	_hp_label.text = "%d/%d" % [int(round(player.hp)), int(round(player.max_hp))]
	var ee_ratio := clampf(player.energy / maxf(1.0, player.capacity), 0.0, 1.0)
	_ee_fill.size.x = 114.0 * ee_ratio
	_ee_label.text = "EE %d" % int(round(player.energy))
	var heat_ratio := clampf(player.heat / 100.0, 0.0, 1.0)
	_heat_fill.size.x = 76.0 * heat_ratio
	var w_name: String = WEAPON_DISPLAY_NAMES.get(player.weapon_id, player.weapon_id)
	if player.overheated:
		_heat_fill.color = Color("f04e4e")
		_weapon_label.text = w_name + " [COOLING]"
	elif player.heat >= 75.0:
		_heat_fill.color = Color("f5a623")
		_weapon_label.text = w_name + " [HOT]"
	else:
		_heat_fill.color = Color("62d2a2")
		_weapon_label.text = w_name
	_heal_label.text = "Heal[Q]: %d" % player.heal_charges
	var pi := get_node_or_null("/root/PlatformInput")
	var rw_key := str(pi.call("binding_label", "rewind")) if (pi != null and pi.has_method("binding_label")) else "F"
	var rw_short := rw_key.split(" / ")[0].replace(" (Physical)", "").replace(" - Physical", "").strip_edges()
	var rw_info: Dictionary = player.rewind.get_readiness(player) if player.rewind.has_method("get_readiness") else {}
	if not player.rewind_unlocked:
		_rewind_label.text = ""
	elif player.rewind.playing:
		_rewind_label.text = "Rewind[%s]: Active" % rw_short
		_rewind_label.modulate = Color("89f8ff")
	elif float(player.get("_rewind_feedback_timer")) > 0.0 and str(player.get("last_rewind_feedback")) != "" and str(player.get("last_rewind_feedback")) != "Rewind Activated":
		_rewind_label.text = "Rewind: " + str(player.get("last_rewind_feedback"))
		_rewind_label.modulate = Color("ff8e7a")
	elif bool(rw_info.get("ready", false)):
		_rewind_label.text = "Rewind[%s]: Ready" % rw_short
		_rewind_label.modulate = Color("76ffe6")
	elif player.rewind.cooldown > 0.0:
		_rewind_label.text = "Rewind[%s]: %.1fs" % [rw_short, player.rewind.cooldown]
		_rewind_label.modulate = Color("9cb6c9")
	elif player.energy < player.rewind_cost:
		_rewind_label.text = "Rewind[%s]: Low EE" % rw_short
		_rewind_label.modulate = Color("f6c270")
	else:
		_rewind_label.text = "Rewind[%s]: %s" % [rw_short, str(rw_info.get("reason", "Wait"))]
		_rewind_label.modulate = Color("9cb6c9")
