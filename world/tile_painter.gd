extends RefCounted

## Paints structured terrain blocks, deep solid bedrock foundations, one-way ledges,
## masonry arches, and decorative props onto Godot 4.7 TileMapLayers with seeded tile variety.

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
			var atlas := _pick_solid_tile(source_id, x, y, x == x0, x == x1, y == y0, y == y1, stone_only)
			layer.set_cell(Vector2i(x, y), source_id, atlas)

static func paint_bedrock_fill(layer: TileMapLayer, rect_px: Rect2, source_id: int = 1) -> void:
	var x0 := int(floor(rect_px.position.x / TILE))
	var y0 := int(floor(rect_px.position.y / TILE))
	var x1 := int(ceil((rect_px.position.x + rect_px.size.x) / TILE)) - 1
	var y1 := int(ceil((rect_px.position.y + rect_px.size.y) / TILE)) - 1
	if x1 < x0 or y1 < y0:
		return
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var h := posmod(x * 7 + y * 13, 4)
			var ry := 1 + posmod(x * 3 + y * 5, 4)
			var atlas := Vector2i(1 + h, ry) if source_id == 1 else Vector2i(1 + (h % 3), 2 + (ry % 2))
			layer.set_cell(Vector2i(x, y), source_id, atlas)

static func paint_town_paving(layer: TileMapLayer, rect_px: Rect2, bordered_left: bool = false, bordered_right: bool = false) -> void:
	## Paints Guild Town cut-stone paved walkway with deep stone retaining blocks below.
	var x0 := int(floor(rect_px.position.x / TILE))
	var y0 := int(floor(rect_px.position.y / TILE))
	var x1 := int(ceil((rect_px.position.x + rect_px.size.x) / TILE)) - 1
	var y1 := int(ceil((rect_px.position.y + rect_px.size.y) / TILE)) - 1
	if x1 < x0 or y1 < y0:
		return
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var h := posmod(x * 5 + y * 11, 3)
			if y == y0:
				var c := 0 if (bordered_left and x == x0) else (4 if (bordered_right and x == x1) else (1 + h))
				layer.set_cell(Vector2i(x, y), 0, Vector2i(c, 6))
			elif y <= y0 + 2:
				var c2 := 0 if (bordered_left and x == x0) else (4 if (bordered_right and x == x1) else (1 + h))
				layer.set_cell(Vector2i(x, y), 0, Vector2i(c2, 7 if y == y0 + 1 else 8))
			else:
				var bcol := 0 if (bordered_left and x == x0) else (5 if (bordered_right and x == x1) else (1 + posmod(x * 7 + y * 13, 4)))
				var brow := 1 + posmod(x * 3 + y * 5, 4)
				layer.set_cell(Vector2i(x, y), 1, Vector2i(bcol, brow))

static func paint_oneway_ledge(layer: TileMapLayer, start_px: Vector2, width_px: float, source_id: int = 0, stone_only: bool = false) -> void:
	var x0 := int(floor(start_px.x / TILE))
	var y0 := int(floor(start_px.y / TILE))
	var cols := maxi(2, int(round(width_px / TILE)))
	for i in range(cols):
		var atlas := _pick_ledge_tile(source_id, i, cols, stone_only)
		layer.set_cell(Vector2i(x0 + i, y0), source_id, atlas)

static func _pick_solid_tile(source_id: int, x: int, y: int, is_left: bool, is_right: bool, is_top: bool, is_bottom: bool, stone_only: bool) -> Vector2i:
	var h := posmod(x * 7 + y * 13, 4)
	var v := posmod(x * 3 + y * 5, 4)
	if source_id == 0:
		var col := 0 if is_left else (4 if is_right else (1 + (h % 3)))
		if stone_only:
			var srow := 6 if is_top else (7 if v % 2 == 0 else 8)
			return Vector2i(col, srow)
		var row := 1 if is_top else (4 if is_bottom else (2 if v % 2 == 0 else 3))
		return Vector2i(col, row)
	if stone_only and is_top and not is_left and not is_right:
		return Vector2i(1 + (h % 3), 1)
	var gcol := 0 if is_left else (5 if is_right else (1 + h))
	var grow := (1 if stone_only else 0) if is_top else (5 if is_bottom else (1 + v))
	return Vector2i(gcol, grow)

static func _pick_ledge_tile(source_id: int, i: int, cols: int, stone_only: bool) -> Vector2i:
	var is_left := (i == 0)
	var is_right := (i == cols - 1)
	if source_id == 0:
		return Vector2i(0 if is_left else (4 if is_right else (1 + (i % 3))), 6 if stone_only else 1)
	if source_id == 3:
		return Vector2i(clampi(i % 4, 1, 4), 14 if stone_only else 0)
	return Vector2i(0 if is_left else (5 if is_right else (1 + (i % 4))), 1 if stone_only else 0)
