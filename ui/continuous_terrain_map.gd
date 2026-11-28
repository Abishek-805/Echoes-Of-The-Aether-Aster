extends Control
## Geographic pilot survey. Unknown terrain is never connected by guessed lines.
signal close_requested
var known: Dictionary = {}
var points: Dictionary = {}
var player_at := Vector2.ZERO
var flow_restored := false
var zoom := 1.0
var pan := Vector2.ZERO
var dragging := false
var touches: Dictionary = {}
var pinch_distance := 0.0
var font: Font
var terrain_segments: Array[Rect2] = []
var selected := ""
var world_bounds := Rect2(0, 182, 3200, 200)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	font = ThemeDB.fallback_font
	resized.connect(queue_redraw)
	var back := Button.new()
	back.text = "Return"
	back.position = Vector2(8, 8)
	back.pressed.connect(func() -> void: close_requested.emit())
	add_child(back)
	for index in range(3):
		var button := Button.new()
		button.text = ["−", "+", "Center"][index]
		button.position = Vector2(8 + index * 75, 42)
		var action := index
		button.pressed.connect(func() -> void:
			if action == 0:
				set_zoom(zoom / 1.2)
			elif action == 1:
				set_zoom(zoom * 1.2)
			else:
				zoom = 1
				pan = Vector2.ZERO
				queue_redraw())
		add_child(button)

func configure(discovered: Dictionary, world_points: Dictionary, player_pos: Vector2, flow: bool) -> void:
	points = world_points.duplicate(true)
	# Fit the authored coordinates, including elevated/deep extensions. Bounds
	# size the canvas only; undiscovered geometry is never drawn.
	world_bounds = Rect2(player_pos, Vector2.ONE)
	for id: String in points:
		var location: Vector2 = points[id][0]
		world_bounds = world_bounds.expand(location)
	world_bounds = world_bounds.grow(100)
	known.clear()
	for id: String in discovered:
		if bool(discovered[id]) and points.has(id):
			known[id] = points[id]
	player_at = player_pos
	flow_restored = flow
	selected = ""
	zoom = 1.0
	pan = Vector2.ZERO
	# Only surveyed ground near reached landmarks is shown. Neither the bridge
	# nor the maintenance loop is exposed merely because the valve flag is set.
	terrain_segments.clear()
	for id: String in known:
		var location: Vector2 = known[id][0]
		terrain_segments.append(Rect2(location.x-90, location.y+18, 180, 12))
	queue_redraw()

func project_point(at: Vector2) -> Vector2:
	var available := Vector2(maxf(1,size.x-40), maxf(1,size.y-130))
	var scale_factor := minf(available.x / world_bounds.size.x, available.y / world_bounds.size.y) * zoom
	return Vector2(size.x/2, 80+available.y/2) + (at-world_bounds.get_center()) * scale_factor + pan

func set_zoom(value: float) -> void:
	zoom = clampf(value, 1, 6)
	queue_redraw()

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if direction != Vector2.ZERO:
		pan -= direction * 160 * dt
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			set_zoom(zoom * 1.2)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			set_zoom(zoom / 1.2)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			dragging = event.pressed
			if event.pressed:
				select_near(event.position)
	elif event is InputEventMouseMotion and dragging:
		pan += event.relative
		queue_redraw()
	elif event is InputEventScreenTouch:
		if event.pressed:
			touches[event.index] = event.position
			select_near(event.position)
		else:
			touches.erase(event.index)
		pinch_distance = touch_distance()
	elif event is InputEventScreenDrag and touches.has(event.index):
		touches[event.index] = event.position
		var distance := touch_distance()
		if touches.size() == 2 and pinch_distance > 0:
			set_zoom(zoom * distance / pinch_distance)
		elif touches.size() == 1:
			pan += event.relative
		pinch_distance = distance
		queue_redraw()
	accept_event()

func touch_distance() -> float:
	if touches.size() != 2:
		return 0
	var values := touches.values()
	return values[0].distance_to(values[1])

func select_near(at: Vector2) -> void:
	selected = ""
	for id: String in known:
		if project_point(known[id][0]).distance_to(at) < 16:
			selected = id
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("101d2b"))
	if font == null:
		return
	draw_string(font, Vector2(90, 26), "Survey · reached landmarks and nearby ground", HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
	for rect: Rect2 in terrain_segments:
		var first := project_point(rect.position)
		var last := project_point(rect.end)
		draw_rect(Rect2(first, last-first), Color("718c88"))
	for id: String in known:
		var at := project_point(known[id][0])
		draw_circle(at, 4, Color("56cdc4"))
		if id == selected:
			draw_string(font, at + Vector2(-40, -14), str(known[id][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12)
	var hero := project_point(player_at)
	draw_colored_polygon(PackedVector2Array([hero+Vector2(0,-8),hero+Vector2(6,5),hero+Vector2(-6,5)]), Color("ffe6a8"))
	draw_string(font, Vector2(12, size.y-28), "Drag / arrows: pan · wheel / pinch: zoom · tap landmark: name", HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
	draw_string(font, Vector2(12, size.y-10), "Cyan: surveyed · triangle: Aster · blank: unsurveyed", HORIZONTAL_ALIGNMENT_LEFT, -1, 11)
