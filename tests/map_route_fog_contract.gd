extends SceneTree
func _initialize() -> void:
	var map = load("res://ui/explored_terrain_map.gd").new()
	map.explored_cells = {"0,0":true,"2,0":true}
	var failures := 0
	if map._route_surveyed(Vector2(40,40),Vector2(400,40)): failures += 1
	map.explored_cells["1,0"] = true
	if not map._route_surveyed(Vector2(40,40),Vector2(400,40)): failures += 1
	map.explored_cells["1,0"] = false
	if map._route_surveyed(Vector2(40,40),Vector2(400,40)): failures += 1
	map.free()
	print("MAP_ROUTE_FOG_CONTRACT failures=",failures)
	quit(1 if failures else 0)
