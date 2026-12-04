extends Control

## Phase VI Sanctuary Atlas (Explored-Terrain Metroidvania Map).
## Opens zoomed and centered around Aster's currently explored region rather than
## showing the entire world as a cramped horizontal strip. Supports Regional vs
## World Atlas toggle ([Tab] or button), pan/zoom, collision-free labels,
## clean chamber silhouettes, and zero unexplained lines into unexplored fog.

signal close_requested

const MAP_CELL := Vector2(180.0, 120.0)
const REGIONAL_SPAN := Vector2(2200.0, 1240.0)

var explored_cells: Dictionary = {}
var landmarks: Dictionary = {}
var benches: Array = []
var discovered_landmarks: Dictionary = {}
var player_pos: Vector2 = Vector2.ZERO
var checkpoint_id: String = ""
var atlas_data: Dictionary = {}
var flags: Dictionary = {}
var terrain_info: Dictionary = {}

var view_mode: String = "region" # "region" | "world"
var zoom: float = 1.0
var pan_offset: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _drag_last: Vector2 = Vector2.ZERO
var _mode_btn: Button

func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_controls()

func configure_map(
	p_cells: Dictionary,
	p_landmarks: Dictionary,
	p_benches: Array,
	p_discovered: Dictionary,
	p_player: Vector2,
	p_checkpoint: String,
	p_atlas: Dictionary,
	p_flags: Dictionary,
	p_terrain: Dictionary
) -> void:
	explored_cells = p_cells.duplicate(true)
	landmarks = p_landmarks.duplicate(true)
	benches = p_benches.duplicate()
	discovered_landmarks = p_discovered.duplicate(true)
	player_pos = p_player
	checkpoint_id = p_checkpoint
	atlas_data = p_atlas
	flags = p_flags.duplicate(true)
	terrain_info = p_terrain
	view_mode = "region"
	zoom = 1.0
	pan_offset = Vector2.ZERO
	_sync_mode_button()
	queue_redraw()

func _build_controls() -> void:
	var bar := HBoxContainer.new()
	bar.position = Vector2(314, 326)
	bar.add_theme_constant_override("separation", 5)
	add_child(bar)

	_mode_btn = Button.new()
	_mode_btn.text = "World [Tab]"
	_mode_btn.custom_minimum_size = Vector2(84, 24)
	_mode_btn.add_theme_font_size_override("font_size", 10)
	_mode_btn.pressed.connect(_toggle_view_mode)
	bar.add_child(_mode_btn)

	for spec: Array in [["+", "zin", 28], ["-", "zout", 28], ["Center", "center", 56], ["Close", "close", 52]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(int(spec[2]), 24)
		b.add_theme_font_size_override("font_size", 10)
		var act: String = spec[1]
		b.pressed.connect(func() -> void:
			if act == "zin":
				_set_zoom(zoom * 1.35)
			elif act == "zout":
				_set_zoom(zoom / 1.35)
			elif act == "center":
				pan_offset = Vector2.ZERO
				zoom = 1.0
				queue_redraw()
			else:
				close_requested.emit())
		bar.add_child(b)

func _sync_mode_button() -> void:
	if is_instance_valid(_mode_btn):
		_mode_btn.text = "World [Tab]" if view_mode == "region" else "Local [Tab]"

func _toggle_view_mode() -> void:
	view_mode = "world" if view_mode == "region" else "region"
	zoom = 1.0
	pan_offset = Vector2.ZERO
	_sync_mode_button()
	queue_redraw()

func _set_zoom(next_zoom: float) -> void:
	zoom = clampf(next_zoom, 0.55, 4.5)
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_set_zoom(zoom * 1.18)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_set_zoom(zoom / 1.18)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			_dragging = mb.pressed
			_drag_last = mb.position
			accept_event()
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		pan_offset += mm.position - _drag_last
		_drag_last = mm.position
		queue_redraw()
	elif event is InputEventKey and event.pressed:
		var k := event as InputEventKey
		if k.keycode == KEY_TAB:
			_toggle_view_mode()
			accept_event()
		elif k.keycode in [KEY_EQUAL, KEY_KP_ADD]:
			_set_zoom(zoom * 1.25)
			accept_event()
		elif k.keycode in [KEY_MINUS, KEY_KP_SUBTRACT]:
			_set_zoom(zoom / 1.25)
			accept_event()
		elif k.keycode == KEY_C:
			pan_offset = Vector2.ZERO
			zoom = 1.0
			queue_redraw()
			accept_event()
		elif k.keycode == KEY_LEFT:
			pan_offset.x += 48.0
			queue_redraw()
			accept_event()
		elif k.keycode == KEY_RIGHT:
			pan_offset.x -= 48.0
			queue_redraw()
			accept_event()
		elif k.keycode == KEY_UP:
			pan_offset.y += 48.0
			queue_redraw()
			accept_event()
		elif k.keycode == KEY_DOWN:
			pan_offset.y -= 48.0
			queue_redraw()
			accept_event()

func _cell_explored_near(pos: Vector2) -> bool:
	var cx := int(floor(pos.x / MAP_CELL.x))
	var cy := int(floor(pos.y / MAP_CELL.y))
	for ox in range(-1, 2):
		for oy in range(-1, 2):
			if explored_cells.has("%d,%d" % [cx + ox, cy + oy]):
				return true
	return false

func _route_surveyed(a: Vector2, b: Vector2) -> bool:
	var steps := maxi(1,int(ceil(a.distance_to(b)/24.0)))
	for index in range(steps+1):
		var at := a.lerp(b,float(index)/steps)
		var key := "%d,%d" % [int(floor(at.x/MAP_CELL.x)),int(floor(at.y/MAP_CELL.y))]
		if not bool(explored_cells.get(key,false)):
			return false
	return true

func _rect_explored(r: Rect2) -> bool:
	if explored_cells.is_empty():
		return false
	var x0 := int(floor(r.position.x / MAP_CELL.x))
	var x1 := int(floor(r.end.x / MAP_CELL.x))
	var y0 := int(floor(r.position.y / MAP_CELL.y))
	var y1 := int(floor(r.end.y / MAP_CELL.y))
	for cy in range(y0 - 1, y1 + 2):
		for cx in range(x0 - 1, x1 + 2):
			if explored_cells.has("%d,%d" % [cx, cy]):
				return true
	return false

func _explored_world_bounds() -> Rect2:
	var have := false
	var min_p := player_pos
	var max_p := player_pos
	for raw_key in explored_cells:
		var parts := str(raw_key).split(",")
		if parts.size() != 2:
			continue
		var r := Rect2(Vector2(float(parts[0]) * MAP_CELL.x, float(parts[1]) * MAP_CELL.y), MAP_CELL)
		if not have:
			min_p = r.position
			max_p = r.end
			have = true
		else:
			min_p = Vector2(minf(min_p.x, r.position.x), minf(min_p.y, r.position.y))
			max_p = Vector2(maxf(max_p.x, r.end.x), maxf(max_p.y, r.end.y))
	for lid: String in discovered_landmarks:
		if landmarks.has(lid):
			var lp: Vector2 = landmarks[lid]["pos"]
			min_p = Vector2(minf(min_p.x, lp.x), minf(min_p.y, lp.y))
			max_p = Vector2(maxf(max_p.x, lp.x), maxf(max_p.y, lp.y))
			have = true
	if not have:
		return Rect2(player_pos - REGIONAL_SPAN * 0.5, REGIONAL_SPAN)
	var span := (max_p - min_p).max(Vector2(1400.0, 760.0))
	return Rect2(min_p - Vector2(220.0, 180.0), span + Vector2(440.0, 360.0))

func _current_region_title() -> String:
	var best_name := "Sanctuary"
	var best_dist := INF
	for lid: String in landmarks:
		var lm: Dictionary = landmarks[lid]
		var d: float = (lm.get("pos", Vector2.ZERO) as Vector2).distance_to(player_pos)
		if d < best_dist:
			best_dist = d
			best_name = str(lm.get("region", best_name))
	return best_name

func _draw() -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.05, 0.09, 0.96))

	var view := Rect2(Vector2(16, 36), Vector2(size.x - 32.0, size.y - 80.0))
	draw_rect(view, Color("070c14"))
	draw_rect(view, Color("294757"), false, 1.5)

	var active_region := _current_region_title()
	var mode_tag := "REGIONAL MAP · " + active_region.to_upper() if view_mode == "region" else "SANCTUARY WORLD ATLAS"
	draw_string(font, Vector2(16, 22), mode_tag, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("f0dc96"))
	draw_string(font, Vector2(236, 22), "M/Esc close · Tab Local/World · Drag/Arrows pan · Wheel zoom", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("99b5c4"))

	# Compute camera frame in world coordinates
	var target_rect: Rect2
	if view_mode == "region":
		target_rect = Rect2(player_pos - REGIONAL_SPAN * 0.5, REGIONAL_SPAN)
	else:
		target_rect = _explored_world_bounds()
	var s := minf(view.size.x / maxf(1.0, target_rect.size.x), view.size.y / maxf(1.0, target_rect.size.y)) * zoom
	var center_world := target_rect.position + target_rect.size * 0.5
	var origin := view.position + view.size * 0.5 - center_world * s + pan_offset
	var view_world := Rect2((view.position - origin) / s, view.size / s)

	# 1. Explored chamber volumes
	for raw_key in explored_cells:
		var parts := str(raw_key).split(",")
		if parts.size() != 2:
			continue
		var cpos := Vector2(float(parts[0]) * MAP_CELL.x, float(parts[1]) * MAP_CELL.y)
		var crect := Rect2(cpos, MAP_CELL)
		if not view_world.intersects(crect):
			continue
		var dcell := Rect2(origin + crect.position * s, crect.size * s).intersection(view)
		if dcell.has_area():
			draw_rect(dcell, Color(0.08, 0.14, 0.21, 0.72))

	# 2. Explored solid silhouettes, ledges, lifts & gates
	for polygon: PackedVector2Array in terrain_info.get("authored_polygons",[]):
		for raw_key in explored_cells:
			if not bool(explored_cells[raw_key]): continue
			var parts := str(raw_key).split(",")
			if parts.size() != 2: continue
			var cell := Rect2(Vector2(int(parts[0]),int(parts[1]))*MAP_CELL,MAP_CELL)
			if not cell.intersects(view_world): continue
			cell = cell.intersection(view_world)
			var clip := PackedVector2Array([cell.position,Vector2(cell.end.x,cell.position.y),cell.end,Vector2(cell.position.x,cell.end.y)])
			for visible_piece: PackedVector2Array in Geometry2D.intersect_polygons(polygon,clip):
				var mapped := PackedVector2Array()
				for point: Vector2 in visible_piece: mapped.append(origin+point*s)
				if mapped.size() >= 3: draw_colored_polygon(mapped,Color("34505a"))
	for sr: Rect2 in terrain_info.get("solid_rects", []):
		if not view_world.intersects(sr) or not _rect_explored(sr):
			continue
		# Render deep bedrock blocks as crisp surface crusts so subterranean chambers stand out cleanly
		var crust := sr if sr.size.y <= 96.0 else Rect2(sr.position, Vector2(sr.size.x, 36.0))
		var drect := Rect2(origin + crust.position * s, crust.size * s).intersection(view)
		if drect.has_area():
			drect.size.x = maxf(drect.size.x, 2.0)
			drect.size.y = maxf(drect.size.y, 2.0)
			draw_rect(drect, Color("243b4a"))
			draw_rect(Rect2(drect.position, Vector2(drect.size.x, minf(2.0, drect.size.y))), Color("6fc8ba"))
	for ow: Rect2 in terrain_info.get("oneway_rects", []):
		if not view_world.intersects(ow) or not _rect_explored(ow):
			continue
		var p1 := (origin + ow.position * s).clamp(view.position, view.end)
		var p2 := (origin + Vector2(ow.end.x, ow.position.y) * s).clamp(view.position, view.end)
		if p1.distance_to(p2) >= 2.0:
			draw_line(p1, p2, Color("8ad9c5"), maxf(1.5, minf(3.0, ow.size.y * s)))
	for lt: Array in terrain_info.get("lift_tracks", []):
		if lt.size() >= 2 and (_cell_explored_near(lt[0]) or _cell_explored_near(lt[1])):
			var la: Vector2 = (origin + lt[0] * s).clamp(view.position, view.end)
			var lb: Vector2 = (origin + lt[1] * s).clamp(view.position, view.end)
			draw_line(la, lb, Color("56cdc4"), 2.0)
			draw_circle(la, 2.5, Color("aef9eb"))
			draw_circle(lb, 2.5, Color("aef9eb"))
	for gspec: Dictionary in terrain_info.get("gate_rects", []):
		var gr: Rect2 = gspec.get("rect", Rect2())
		if gr.size.y > 200.0:
			gr = Rect2(Vector2(gr.position.x, gr.end.y - 144.0), Vector2(gr.size.x, 144.0))
		if gr.has_area() and view_world.intersects(gr) and _rect_explored(gr):
			var gdr := Rect2(origin + gr.position * s, gr.size * s).intersection(view)
			if gdr.has_area():
				gdr.size.x = maxf(gdr.size.x, 3.0)
				gdr.size.y = maxf(gdr.size.y, 3.0)
				draw_rect(gdr, Color(0.35, 0.85, 0.78, 0.50) if bool(gspec.get("open", false)) else Color("e87848"))

	# 3. Discovered connections ONLY (both endpoints must be discovered — never lines into fog)
	for edge: Dictionary in atlas_data.get("edges", []):
		var a := str(edge.get("a", ""))
		var b := str(edge.get("b", ""))
		if not discovered_landmarks.has(a) or not discovered_landmarks.has(b):
			continue
		if not landmarks.has(a) or not landmarks.has(b):
			continue
		if not _route_surveyed(landmarks[a]["pos"],landmarks[b]["pos"]):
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
			draw_line(pa, pb, Color(0.55, 0.78, 0.90, 0.55) if unlocked else Color(0.85, 0.52, 0.36, 0.65), 1.2)
		if not unlocked:
			var mid := (pa + pb) * 0.5
			draw_rect(Rect2(mid - Vector2(2.5, 2.5), Vector2(5, 5)), Color("e89a48"))

	# 4. Collision-free Labels (Region headers + Sanctuary Benches + Landmarks)
	var placed_boxes: Array[Rect2] = []
	var pp := (origin + player_pos * s).clamp(view.position, view.end)
	placed_boxes.append(Rect2(pp - Vector2(12, 12), Vector2(24, 24)))
	for lid: String in discovered_landmarks:
		if landmarks.has(lid):
			var dlp: Vector2 = origin + landmarks[lid]["pos"] * s
			if view.has_point(dlp):
				placed_boxes.append(Rect2(dlp - Vector2(6, 6), Vector2(12, 12)))

	var region_centroids: Dictionary = {}
	var region_counts: Dictionary = {}
	for lid: String in discovered_landmarks:
		if not landmarks.has(lid):
			continue
		var reg: String = str(landmarks[lid].get("region", ""))
		if reg == "":
			continue
		var lpos: Vector2 = landmarks[lid]["pos"]
		region_centroids[reg] = region_centroids.get(reg, Vector2.ZERO) + lpos
		region_counts[reg] = int(region_counts.get(reg, 0)) + 1

	for reg_name: String in region_centroids:
		var rworld: Vector2 = region_centroids[reg_name] / float(region_counts[reg_name])
		var rp := origin + rworld * s + Vector2(-36, -24)
		if not view.has_point(rp):
			continue
		var clamped_rp := rp.clamp(view.position + Vector2(6, 14), view.end - Vector2(64, 6))
		var rbox := Rect2(clamped_rp - Vector2(2, 10), Vector2(maxf(56.0, reg_name.length() * 6.0), 13.0))
		if not _overlaps_any(rbox, placed_boxes):
			placed_boxes.append(rbox)
			draw_string(font, clamped_rp, reg_name, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("f0dc96") if reg_name == active_region else Color("8ec0cf"))

	var ordered_lids: Array[String] = []
	for lid: String in discovered_landmarks:
		if landmarks.has(lid) and (lid == checkpoint_id or benches.has(lid)):
			ordered_lids.append(lid)
	for lid: String in discovered_landmarks:
		if landmarks.has(lid) and not ordered_lids.has(lid):
			ordered_lids.append(lid)

	for lid: String in ordered_lids:
		var lp: Vector2 = origin + landmarks[lid]["pos"] * s
		if not view.has_point(lp):
			continue
		var is_bench := benches.has(lid)
		if is_bench:
			draw_circle(lp, 4.2, Color("aef9eb") if lid == checkpoint_id else Color("56cdc4"))
		else:
			draw_circle(lp, 2.4, Color("d4c496"))
		var show_lbl := (view_mode == "region" and (is_bench or zoom >= 0.9)) or lid == checkpoint_id
		if show_lbl:
			var lname := str(landmarks[lid].get("name", lid))
			var lw := lname.length() * 5.2
			for off: Vector2 in [Vector2(8, 3), Vector2(8, -10), Vector2(-lw - 8, 3), Vector2(8, 15)]:
				var lpt := lp + off
				var lbox := Rect2(lpt - Vector2(2, 10), Vector2(lw + 4.0, 12.0))
				if view.encloses(lbox) and not _overlaps_any(lbox, placed_boxes):
					placed_boxes.append(lbox)
					draw_string(font, lpt, lname, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("aef9eb") if lid == checkpoint_id else Color(0.84, 0.90, 0.92, 0.90))
					break

	# 5. Live Aster Beacon
	draw_circle(pp, 4.5, Color("ffdd73"))
	draw_circle(pp, 7.5, Color(1.0, 0.9, 0.45, 0.48), false, 1.5)

	# 6. Legend Footer
	var fy := size.y - 12.0
	draw_circle(Vector2(20, fy - 3), 3.5, Color("ffdd73"))
	draw_string(font, Vector2(28, fy), "Aster", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e8ecee"))
	draw_circle(Vector2(74, fy - 3), 3.5, Color("56cdc4"))
	draw_string(font, Vector2(82, fy), "Rest", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e8ecee"))
	draw_line(Vector2(120, fy - 3), Vector2(134, fy - 3), Color("56cdc4"), 2.0)
	draw_string(font, Vector2(139, fy), "Shortcut", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e8ecee"))
	draw_rect(Rect2(198, fy - 5, 5, 5), Color("e89a48"))
	draw_string(font, Vector2(208, fy), "Locked Gate", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("e8ecee"))

static func _overlaps_any(candidate: Rect2, boxes: Array[Rect2]) -> bool:
	for b: Rect2 in boxes:
		if candidate.intersects(b):
			return true
	return false
