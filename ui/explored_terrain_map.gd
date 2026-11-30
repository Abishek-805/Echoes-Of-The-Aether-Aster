extends Control

## Production Metroidvania geographical exploration map (`M`).
## Renders real explored terrain/wall silhouettes, one-way decks, lift shafts,
## discovered landmarks, open shortcuts, Spatial Fold arcs, and remembered gates
## strictly inside discovered cells without spoiling unexplored chambers.

signal close_requested

const CELL_W := 160.0
const CELL_H := 120.0
const WORLD_RECT := Rect2(0.0, -480.0, 18400.0, 1960.0)
const REGION_SPANS := [
	{"id": "TOW", "name": "Guild Town",        "x0": 0.0,     "x1": 1456.0,  "y0": 40.0,   "y1": 480.0, "col": Color("3b4d5e")},
	{"id": "OUT", "name": "Outer Wilds",       "x0": 1456.0,  "x1": 3184.0,  "y0": 120.0,  "y1": 460.0, "col": Color("2f5d50")},
	{"id": "HUN", "name": "Hunter's Reach",    "x0": 3184.0,  "x1": 4640.0,  "y0": -120.0, "y1": 360.0, "col": Color("375c48")},
	{"id": "CAM", "name": "Survey Camp",       "x0": 4640.0,  "x1": 5664.0,  "y0": 180.0,  "y1": 380.0, "col": Color("54503e")},
	{"id": "SLU", "name": "Echo Sluice",       "x0": 5664.0,  "x1": 8160.0,  "y0": -80.0,  "y1": 760.0, "col": Color("264c60")},
	{"id": "ROT", "name": "Rootspan",          "x0": 8160.0,  "x1": 10560.0, "y0": -120.0, "y1": 760.0, "col": Color("2d5a4a")},
	{"id": "REL", "name": "Reliquary Works",   "x0": 10560.0, "x1": 11200.0, "y0": 40.0,   "y1": 560.0, "col": Color("584538")},
	{"id": "SUR", "name": "Survey Vault",      "x0": 11200.0, "x1": 12000.0, "y0": -80.0,  "y1": 480.0, "col": Color("5a513c")},
	{"id": "WAR", "name": "Warped Verge",      "x0": 12000.0, "x1": 12700.0, "y0": -80.0,  "y1": 740.0, "col": Color("47365e")},
	{"id": "VER", "name": "Veraya Fold",       "x0": 12700.0, "x1": 13440.0, "y0": -80.0,  "y1": 620.0, "col": Color("253754")},
	{"id": "SIL", "name": "Silent Gallery",    "x0": 13440.0, "x1": 14240.0, "y0": -80.0,  "y1": 380.0, "col": Color("4b5c64")},
	{"id": "RES", "name": "Echo Reservoir",    "x0": 14240.0, "x1": 15040.0, "y0": -80.0,  "y1": 760.0, "col": Color("234d5b")},
	{"id": "REW", "name": "Rewind Sanctuary",  "x0": 15040.0, "x1": 15680.0, "y0": 140.0,  "y1": 520.0, "col": Color("2a5256")},
	{"id": "FOL", "name": "Folded Depths",     "x0": 15680.0, "x1": 16640.0, "y0": -80.0,  "y1": 980.0, "col": Color("392a54")},
	{"id": "FIN", "name": "Final Approach",    "x0": 16640.0, "x1": 17560.0, "y0": 60.0,   "y1": 500.0, "col": Color("31485c")},
	{"id": "GAT", "name": "Warp-Broken Gate",  "x0": 17560.0, "x1": 18400.0, "y0": 100.0,  "y1": 380.0, "col": Color("412b52")},
]

var explored_cells: Dictionary = {}
var landmarks: Dictionary = {}
var benches: Array = []
var discovered_landmarks: Dictionary = {}
var atlas_data: Dictionary = {}
var flags: Dictionary = {}
var terrain_info: Dictionary = {}
var player_pos: Vector2 = Vector2.ZERO
var checkpoint_id: String = ""
var zoom: float = 1.6
var pan: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _touches: Dictionary = {}
var _pinch_dist: float = 0.0
var _revealed_world_bounds: Rect2 = Rect2()

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL

	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bar.position = Vector2(444, 333)
	bar.add_theme_constant_override("separation", 3)
	for spec: Array in [["+", "zin"], ["-", "zout"], ["Center", "center"], ["Close", "close"]]:
		var b := Button.new()
		b.text = spec[0]
		b.add_theme_font_size_override("font_size", 10)
		b.focus_mode = Control.FOCUS_NONE
		var act: String = spec[1]
		b.pressed.connect(func() -> void:
			if act == "zin":
				zoom = clampf(zoom * 1.25, 0.75, 6.0)
				queue_redraw()
			elif act == "zout":
				zoom = clampf(zoom / 1.25, 0.75, 6.0)
				queue_redraw()
			elif act == "center":
				_recenter_on_player()
				queue_redraw()
			else:
				close_requested.emit())
		bar.add_child(b)
	add_child(bar)

func configure_map(cells: Dictionary, all_landmarks: Dictionary, bench_ids: Array, found: Dictionary, at_pos: Vector2, cp: String, v4: Dictionary = {}, game_flags: Dictionary = {}, terrain: Dictionary = {}) -> void:
	explored_cells = cells
	landmarks = all_landmarks
	benches = bench_ids
	discovered_landmarks = found
	player_pos = at_pos
	checkpoint_id = cp
	atlas_data = v4
	flags = game_flags
	terrain_info = terrain
	_recenter_on_player()
	queue_redraw()

func _recenter_on_player() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		pan = Vector2.ZERO
		return
	var view := Rect2(14, 38, size.x - 28, size.y - 68)
	var s := minf(view.size.x / WORLD_RECT.size.x, view.size.y / WORLD_RECT.size.y) * zoom
	pan = view.size * 0.5 - (Vector2(8.0, view.size.y * 0.5 - (WORLD_RECT.position.y + WORLD_RECT.size.y * 0.5) * s) - view.position) - player_pos * s

func _process(dt: float) -> void:
	if not visible:
		return
	var move_v := Vector2.ZERO
	if Input.is_action_pressed("left") or Input.is_action_pressed("ui_left"): move_v.x += 1.0
	if Input.is_action_pressed("right") or Input.is_action_pressed("ui_right"): move_v.x -= 1.0
	if Input.is_action_pressed("up") or Input.is_action_pressed("ui_up"): move_v.y += 1.0
	if Input.is_action_pressed("down") or Input.is_action_pressed("ui_down"): move_v.y -= 1.0
	if move_v != Vector2.ZERO:
		pan += move_v.normalized() * 260.0 * dt
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clampf(zoom * 1.25, 0.75, 6.0)
			queue_redraw()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom / 1.25, 0.75, 6.0)
			queue_redraw()
	elif event is InputEventMouseMotion and _dragging:
		pan += event.relative
		queue_redraw()
	elif event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		_pinch_dist = _touches[0].distance_to(_touches[1]) if _touches.has(0) and _touches.has(1) else 0.0
	elif event is InputEventScreenDrag:
		_touches[event.index] = event.position
		if _touches.has(0) and _touches.has(1) and _pinch_dist > 0.0:
			var dist: float = _touches[0].distance_to(_touches[1])
			zoom = clampf(zoom * (dist / _pinch_dist), 0.75, 6.0)
			_pinch_dist = dist
			queue_redraw()
		elif not _touches.has(1):
			pan += event.relative
			queue_redraw()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_EQUAL, KEY_KP_ADD]:
			zoom = clampf(zoom * 1.25, 0.75, 6.0)
			queue_redraw()
		elif event.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
			zoom = clampf(zoom / 1.25, 0.75, 6.0)
			queue_redraw()
		elif event.keycode in [KEY_C, KEY_HOME]:
			_recenter_on_player()
			queue_redraw()
		elif event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			close_requested.emit()

func _cell_explored_near(pt: Vector2, margin_cells: int = 1) -> bool:
	var gx := int(floor(pt.x / CELL_W))
	var gy := int(floor(pt.y / CELL_H))
	for dx in range(-margin_cells, margin_cells + 1):
		for dy in range(-margin_cells, margin_cells + 1):
			if explored_cells.has("%d,%d" % [gx + dx, gy + dy]):
				return true
	return false

func _rect_explored(r: Rect2) -> bool:
	if explored_cells.is_empty():
		return false
	var gx0 := int(floor(r.position.x / CELL_W))
	var gx1 := int(floor(r.end.x / CELL_W))
	var gy0 := int(floor(r.position.y / CELL_H))
	var gy1 := int(floor(r.end.y / CELL_H))
	for gx in range(gx0, gx1 + 1):
		for gy in range(gy0, gy1 + 1):
			if explored_cells.has("%d,%d" % [gx, gy]):
				return true
	return false

func _region_revealed(span: Dictionary) -> bool:
	var x0: float = float(span["x0"])
	var x1: float = float(span["x1"])
	for lid: String in discovered_landmarks:
		if landmarks.has(lid):
			var lx: float = float(landmarks[lid]["pos"].x)
			if lx >= x0 and lx <= x1:
				return true
	for key: String in explored_cells:
		var parts := key.split(",")
		if parts.size() == 2:
			var cx := float(int(parts[0])) * CELL_W + CELL_W * 0.5
			if cx >= x0 and cx <= x1:
				return true
	return player_pos.x >= x0 and player_pos.x <= x1

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("09101a"))
	draw_rect(Rect2(0, 0, size.x, 30), Color("132030"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(12, 20), "SANCTUARY GEOGRAPHICAL ATLAS", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("e3cf9c"))
	draw_string(font, Vector2(12, 20), "M/Esc close · Drag/Arrows pan · Wheel/+/- zoom · C center · %d cells" % explored_cells.size(), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 24.0, 9, Color("9ab0bd"))

	var view := Rect2(14, 38, size.x - 28, size.y - 68)
	draw_rect(view, Color("070c14"))
	draw_rect(view, Color("1f3246"), false, 1.0)
	var scale_x := view.size.x / WORLD_RECT.size.x
	var scale_y := view.size.y / WORLD_RECT.size.y
	var s := minf(scale_x, scale_y) * zoom
	var origin := view.position + Vector2(8.0, view.size.y * 0.5 - (WORLD_RECT.position.y + WORLD_RECT.size.y * 0.5) * s) + pan

	# 1. Revealed region silhouettes & atmosphere labels (unvisited regions stay fogged)
	var rev_idx := 0
	for span: Dictionary in REGION_SPANS:
		if not _region_revealed(span):
			continue
		var rrect := Rect2(
			origin + Vector2(span["x0"], span["y0"]) * s,
			Vector2(span["x1"] - span["x0"], span["y1"] - span["y0"]) * s
		).intersection(view)
		if not rrect.has_area():
			continue
		var bg_col: Color = span["col"]
		draw_rect(rrect, Color(bg_col.r, bg_col.g, bg_col.b, 0.20))
		draw_rect(rrect, Color(bg_col.r, bg_col.g, bg_col.b, 0.55), false, 1.0)
		var lbl_y := rrect.position.y - 4.0 if (rev_idx % 2 == 0) else rrect.end.y + 11.0
		if lbl_y < view.position.y + 12.0:
			lbl_y = rrect.position.y + 12.0
		elif lbl_y > view.end.y - 4.0:
			lbl_y = rrect.end.y - 4.0
		draw_string(font, Vector2(rrect.position.x + 2.0, lbl_y), str(span["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.84, 0.90, 0.94, 0.88))
		rev_idx += 1

	# 2. Explored multi-elevation chamber geometry (cells + clipped real terrain silhouettes)
	for key: String in explored_cells:
		var parts := key.split(",")
		if parts.size() != 2:
			continue
		var cx := float(int(parts[0])) * CELL_W
		var cy := float(int(parts[1])) * CELL_H
		var cell_rect := Rect2(origin + Vector2(cx, cy) * s, Vector2(CELL_W * s + 1.0, CELL_H * s + 1.0))
		if not view.intersects(cell_rect):
			continue
		var cr := cell_rect.intersection(view)
		var col := Color("234f4a") if cy < 120.0 else (Color("1a394e") if cy < 480.0 else Color("33264d"))
		draw_rect(cr, Color(col.r, col.g, col.b, 0.62))
		draw_rect(cr, Color(0.42, 0.72, 0.78, 0.26), false, 1.0)

	# 2b. Real authored solid terrain, one-way decks, lift shafts, and gates inside explored cells
	var view_world := Rect2((view.position - origin) / s, view.size / s)
	for sr: Rect2 in terrain_info.get("solid_rects", []):
		if not view_world.intersects(sr) or not _rect_explored(sr):
			continue
		var clipped_w := sr.intersection(view_world)
		var drect := Rect2(origin + clipped_w.position * s, clipped_w.size * s).intersection(view)
		if drect.has_area():
			drect.size.x = maxf(drect.size.x, 1.5)
			drect.size.y = maxf(drect.size.y, 1.5)
			draw_rect(drect, Color("4d6b7a"))
	for ow: Rect2 in terrain_info.get("oneway_rects", []):
		if not view_world.intersects(ow) or not _rect_explored(ow):
			continue
		var p1 := (origin + ow.position * s).clamp(view.position, view.end)
		var p2 := (origin + Vector2(ow.end.x, ow.position.y) * s).clamp(view.position, view.end)
		if p1.distance_to(p2) >= 1.0:
			draw_line(p1, p2, Color("7ccfb8"), maxf(1.5, minf(3.0, ow.size.y * s)))
	for lt: Array in terrain_info.get("lift_tracks", []):
		if lt.size() >= 2 and (_cell_explored_near(lt[0]) or _cell_explored_near(lt[1])):
			var la: Vector2 = (origin + lt[0] * s).clamp(view.position, view.end)
			var lb: Vector2 = (origin + lt[1] * s).clamp(view.position, view.end)
			draw_line(la, lb, Color("56cdc4"), 1.6)
			draw_circle(la, 2.0, Color("aef9eb"))
			draw_circle(lb, 2.0, Color("aef9eb"))
	for gspec: Dictionary in terrain_info.get("gate_rects", []):
		var gr: Rect2 = gspec.get("rect", Rect2())
		if gr.has_area() and view_world.intersects(gr) and _rect_explored(gr):
			var gdr := Rect2(origin + gr.position * s, gr.size * s).intersection(view)
			if gdr.has_area():
				gdr.size.x = maxf(gdr.size.x, 2.5)
				gdr.size.y = maxf(gdr.size.y, 2.5)
				draw_rect(gdr, Color(0.35, 0.85, 0.78, 0.45) if bool(gspec.get("open", false)) else Color("e87848"))

	# 3. Discovered connections, unlocked shortcuts, Spatial Folds & remembered sealed gates
	for edge: Dictionary in atlas_data.get("edges", []):
		var a := str(edge.get("a", ""))
		var b := str(edge.get("b", ""))
		if not landmarks.has(a) or not landmarks.has(b):
			continue
		if not discovered_landmarks.has(a) and not discovered_landmarks.has(b):
			continue
		var pa: Vector2 = origin + landmarks[a]["pos"] * s
		var pb: Vector2 = origin + landmarks[b]["pos"] * s
		if not view.has_point(pa) and not view.has_point(pb):
			continue
		pa = pa.clamp(view.position, view.end)
		pb = pb.clamp(view.position, view.end)
		var unlocked := true
		for rq in edge.get("requires", []):
			if not bool(flags.get(str(rq), false)):
				unlocked = false
				break
		var mode := str(edge.get("mode", "walk"))
		if mode == "fold":
			draw_line(pa, pb, Color("c47aff") if unlocked else Color("683e54"), 1.6)
		elif str(edge.get("kind", "")) == "shortcut" or mode == "lift":
			draw_line(pa, pb, Color("56cdc4") if unlocked else Color("d97854"), 1.8)
		else:
			draw_line(pa, pb, Color(0.55, 0.76, 0.88, 0.55) if unlocked else Color(0.85, 0.52, 0.36, 0.65), 1.0)
		if not unlocked:
			var mid := (pa + pb) * 0.5
			draw_rect(Rect2(mid - Vector2(2.5, 2.5), Vector2(5, 5)), Color("e89a48"))

	# 4. Discovered Landmarks, Sanctuary Benches & Mechanism pins
	for lid: String in discovered_landmarks:
		if not landmarks.has(lid):
			continue
		var lp: Vector2 = origin + landmarks[lid]["pos"] * s
		if not view.has_point(lp):
			continue
		var is_bench := benches.has(lid)
		if is_bench:
			draw_circle(lp, 4.0, Color("aef9eb") if lid == checkpoint_id else Color("56cdc4"))
		else:
			draw_circle(lp, 2.2, Color("d4c496"))
		if zoom >= 2.6 or lid == checkpoint_id:
			draw_string(font, lp + Vector2(5, 3), str(landmarks[lid].get("name", lid)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("aef9eb") if lid == checkpoint_id else Color(0.82, 0.88, 0.90, 0.85))

	# 5. Live Aster Beacon
	var pp := (origin + player_pos * s).clamp(view.position, view.end)
	draw_circle(pp, 4.5, Color("ffdd73"))
	draw_circle(pp, 7.5, Color(1.0, 0.9, 0.45, 0.48), false, 1.5)

	# 6. Legend footer (no unvisited spoilers)
	var fy := size.y - 11.0
	draw_circle(Vector2(20, fy - 3), 3.5, Color("ffdd73"))
	draw_string(font, Vector2(28, fy), "Aster", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e8ecee"))
	draw_circle(Vector2(76, fy - 3), 3.5, Color("56cdc4"))
	draw_string(font, Vector2(84, fy), "Rest", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e8ecee"))
	draw_line(Vector2(124, fy - 3), Vector2(138, fy - 3), Color("56cdc4"), 2.0)
	draw_string(font, Vector2(143, fy), "Shortcut/Lift", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e8ecee"))
	draw_line(Vector2(228, fy - 3), Vector2(242, fy - 3), Color("c47aff"), 2.0)
	draw_string(font, Vector2(247, fy), "Spatial Fold", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e8ecee"))
	draw_rect(Rect2(326, fy - 5, 5, 5), Color("e89a48"))
	draw_string(font, Vector2(336, fy), "Sealed Gate", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e8ecee"))
