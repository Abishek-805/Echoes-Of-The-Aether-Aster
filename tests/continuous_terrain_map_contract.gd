extends SceneTree
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var map = load("res://ui/continuous_terrain_map.gd").new()
	map.size = Vector2(600, 290)
	root.add_child(map)
	var points := {"a":[Vector2(100,282),"Town"],"b":[Vector2(1250,282),"Shelter"],"c":[Vector2(2920,282),"Aqueduct"]}
	map.configure({"a":true,"b":false}, points, Vector2(110,282), true)
	check(map.known.size() == 1 and not map.known.has("b"), "False/unknown discoveries must remain concealed")
	check(map.terrain_segments.size() == 1 and map.terrain_segments[0].end.x == 190, "Valve flag cannot expose distant paths")
	check(map.project_point(Vector2(110,282)).x > map.project_point(Vector2(100,282)).x, "Map uses geographic position")
	map.select_near(map.project_point(Vector2(100,282)))
	check(map.selected == "a", "Known landmark can be inspected")
	map.set_zoom(100)
	check(map.zoom == 6, "Zoom upper bound")
	map.set_zoom(0)
	check(map.zoom == 1, "Zoom lower bound")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_WHEEL_UP
	mouse.pressed = true
	map._gui_input(mouse)
	check(map.zoom > 1, "Wheel zoom works")
	map.configure({"a":true,"c":true}, points, Vector2(2920,282), false)
	check(map.terrain_segments.size() == 2, "Distant discovered points reveal only isolated surveyed ground")
	for rect: Rect2 in map.terrain_segments:
		check(not rect.has_point(Vector2(1500,300)), "Unknown terrain between discoveries must remain hidden")
	points["d"] = [Vector2(5100, -120), "Hunter tower"]
	map.configure({"a":true,"d":true}, points, Vector2(5100,-120), false)
	check(map.world_bounds.end.x > 5100, "Extended world bounds must fit distant landmarks")
	check(map.terrain_segments[1].position.y == -102, "Elevated survey ground must follow landmark elevation")
	var projected: Vector2 = map.project_point(Vector2(5100,-120))
	check(projected.x < map.size.x and projected.x > 0 and projected.y > 60, "Extended elevated landmark must fit viewport")
	check(map.project_point(Vector2(5100,-120)).y < map.project_point(Vector2(100,282)).y, "Projection must preserve elevation")
	await process_frame
	print("CONTINUOUS_TERRAIN_MAP_CONTRACT failures=", failures)
	quit(1 if failures else 0)
