extends RefCounted

## Paints structured terrain blocks, one-way ledges, walls, and decorative props
## onto Godot 4.7 TileMapLayers using Concept art tileset coordinates.

const TILE := 16

static func paint_solid_rect(layer: TileMapLayer, rect_px: Rect2, source_id: int = 0, stone_only: bool = false) -> void:
	var x0 := int(floor(rect_px.position.x / TILE))
	var y0 := int(floor(rect_px.position.y / TILE))
	var x1 := int(ceil((rect_px.position.x + rect_px.size.x) / TILE)) - 1
	var y1 := int(ceil((rect_px.position.y + rect_px.size.y) / TILE)) - 1
	if x1 < x0 or y1 < y0:
		return
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var atlas := _pick_solid_tile(source_id, x == x0, x == x1, y == y0, y == y1, stone_only)
			layer.set_cell(Vector2i(x, y), source_id, atlas)

static func paint_oneway_ledge(layer: TileMapLayer, start_px: Vector2, width_px: float, source_id: int = 0, stone_only: bool = false) -> void:
	var x0 := int(floor(start_px.x / TILE))
	var y0 := int(floor(start_px.y / TILE))
	var cols := maxi(2, int(round(width_px / TILE)))
	for i in range(cols):
		var atlas := _pick_ledge_tile(source_id, i == 0, i == cols - 1, stone_only)
		layer.set_cell(Vector2i(x0 + i, y0), source_id, atlas)

static func _pick_solid_tile(source_id: int, is_left: bool, is_right: bool, is_top: bool, is_bottom: bool, stone_only: bool) -> Vector2i:
	if source_id == 0:
		var col := 0 if is_left else (4 if is_right else 2)
		if stone_only:
			var srow := 5 if is_top else 6
			return Vector2i(col, srow)
		var row := 1 if is_top else (4 if is_bottom else 2)
		return Vector2i(col, row)
	var gcol := 0 if is_left else (5 if is_right else 2)
	var grow := (1 if stone_only else 0) if is_top else (5 if is_bottom else 2)
	return Vector2i(gcol, grow)

static func _pick_ledge_tile(source_id: int, is_left: bool, is_right: bool, stone_only: bool) -> Vector2i:
	if source_id == 0:
		return Vector2i(0 if is_left else (4 if is_right else 2), 5 if stone_only else 6)
	return Vector2i(0 if is_left else (5 if is_right else 2), 1 if stone_only else 0)
