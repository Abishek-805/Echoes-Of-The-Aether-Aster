extends RefCounted
## Keeps editable collision silhouettes separate from world progression ownership.
const TERRAIN := preload("res://world/authored/opening_terrain.tscn")

static func build(world: Node2D) -> Dictionary:
	var terrain := TERRAIN.instantiate()
	# Preview boundaries are not barriers between production regions.
	var boundary := terrain.get_node("RightBoundary")
	terrain.remove_child(boundary)
	boundary.free()
	world.add_child(terrain)
	return {
		"terrain": terrain,
		"maintenance_gate": world._make_gate(Rect2(1180,112,16,64),Color("70d8c8")),
		"brook_bridge": world._make_gate(Rect2(1760,304,320,16),Color("8b6b4a"))
	}
