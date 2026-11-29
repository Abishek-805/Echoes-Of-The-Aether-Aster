extends Control

## Real explored-terrain 2D map for the continuous world.
## Tracks actual visited (x, y) world cells, live Aster coordinates,
## discovered Sanctuary Benches, and elevation profiles.

const CELL_W := 160.0
const CELL_H := 120.0
const WORLD_RECT := Rect2(0.0, -480.0, 18400.0, 1960.0)

var explored_cells: Dictionary = {}
var landmarks: Dictionary = {}
var benches: Array = []
var discovered_landmarks: Dictionary = {}
var player_pos: Vector2 = Vector2.ZERO
var checkpoint_id: String = ""
var zoom: float = 1.0
var pan: Vector2 = Vector2.ZERO
var _dragging: bool = false

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

func configure_map(cells: Dictionary, all_landmarks: Dictionary, bench_ids: Array, found: Dictionary, at_pos: Vector2, cp: String) -> void:
	explored_cells = cells
	landmarks = all_landmarks
	benches = bench_ids
	discovered_landmarks = found
	player_pos = at_pos
	checkpoint_id = cp
	queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = clampf(zoom * 1.2, 0.8, 5.0)
			queue_redraw()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom / 1.2, 0.8, 5.0)
			queue_redraw()
	elif event is InputEventMouseMotion and _dragging:
		pan += event.relative
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0d1520"))
	draw_rect(Rect2(0, 0, size.x, 30), Color("162334"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(12, 20), "CONTINUOUS SANCTUARY · EXPLORED TERRAIN MAP", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("e3cf9c"))
	draw_string(font, Vector2(size.x - 12, 20), "M close · Wheel zoom · %d cells explored" % explored_cells.size(), HORIZONTAL_ALIGNMENT_RIGHT, -1, 10, Color("9ab0bd"))

	var view := Rect2(14, 38, size.x - 28, size.y - 54)
	draw_rect(view, Color("091018"))
	var scale_x := view.size.x / WORLD_RECT.size.x
	var scale_y := view.size.y / WORLD_RECT.size.y
	var s := minf(scale_x, scale_y) * zoom
	var origin := view.position + Vector2(8.0, view.size.y * 0.5 - (WORLD_RECT.position.y + WORLD_RECT.size.y * 0.5) * s) + pan

	# Draw explored 2D cells
	for key: String in explored_cells:
		var parts := key.split(",")
		if parts.size() != 2:
			continue
		var cx := float(int(parts[0])) * CELL_W
		var cy := float(int(parts[1])) * CELL_H
		var cell_rect := Rect2(origin + Vector2(cx, cy) * s, Vector2(CELL_W * s + 1.0, CELL_H * s + 1.0))
		var col := Color("2e6b62") if cy < 120.0 else (Color("2d526e") if cy < 480.0 else Color("4a3d66"))
		draw_rect(cell_rect, col)
		draw_rect(cell_rect, Color(0.55, 0.85, 0.80, 0.35), false, 1.0)

	# Draw discovered Sanctuary Benches
	for id: String in benches:
		if not discovered_landmarks.has(id) or not landmarks.has(id):
			continue
		var lp: Vector2 = origin + landmarks[id]["pos"] * s
		draw_circle(lp, 3.5, Color("aef9eb") if id == checkpoint_id else Color("56cdc4"))

	# Draw live Aster marker
	var pp := origin + player_pos * s
	draw_circle(pp, 4.5, Color("ffdd73"))
	draw_circle(pp, 6.5, Color(1.0, 0.9, 0.45, 0.45), false, 1.5)
