extends Node2D
## Revision 2: the tower's stairs and balconies are the traversal geometry.


static func build(world: Node2D) -> Dictionary:
	var tower = load("res://world/authored/skyhunt_r2.tscn").instantiate()
	world.add_child(tower)
	return {"terrain":tower,"landmarks":{"HUN-TOWER":Vector2(4060,-98)},"observation":Vector2(4060,-98)}

func _ready() -> void:
	# Native crops from the already registered GandalfHardcore house sheet.
	# Collision remains in the editable scene; visuals read those same polygons.
	var house: Texture2D = load("res://art/packs/platformer/House Tiles.png")
	var masonry := ImageTexture.create_from_image(house.get_image().get_region(Rect2i(96,112,32,16)))
	var timber := ImageTexture.create_from_image(house.get_image().get_region(Rect2i(64,96,32,8)))
	var facade := Polygon2D.new()
	facade.polygon = PackedVector2Array([Vector2(3912,-112),Vector2(4168,-112),Vector2(4168,304),Vector2(3912,304)])
	facade.uv = facade.polygon
	facade.texture = masonry
	facade.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	facade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	facade.z_index = -1
	add_child(facade)
	for body: Node in get_children():
		if not body is StaticBody2D: continue
		var mat := "wood"
		if body.name == "TowerFoundation":
			mat = "stone"
		elif body.name in ["HunterRoad", "WarpGardenBank"]:
			mat = "grass"
		body.set_meta("surface_material", mat)
		var visual := Polygon2D.new()
		visual.polygon = body.get_node("Collision").polygon
		visual.uv = visual.polygon
		visual.texture = timber if "Stair" in str(body.name) or "Balcony" in str(body.name) or "Deck" in str(body.name) else masonry
		visual.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		body.add_child(visual)
	queue_redraw()

func _draw() -> void:
	# Masonry exterior piers leave the ground doorway and central stairwell open.
	draw_rect(Rect2(3940,-64,196,360),Color("202c36"))
	for y in [-32,64,160,256]:
		draw_rect(Rect2(3984,y-24,20,38),Color("b4c4bc"))
		draw_rect(Rect2(4056,y-24,20,38),Color("9bbaa9"))
	for body: Node in get_children():
		if not body is StaticBody2D: continue
		var id: String = body.name
		var polygon: PackedVector2Array = body.get_node("Collision").polygon
		var ground := id in ["HunterRoad","TowerFoundation","WarpGardenBank"]
		draw_colored_polygon(polygon,Color("384740") if ground else Color("866445"))
		var line := PackedVector2Array([polygon[0],polygon[1]])
		draw_polyline(line,Color("9b9d87") if ground else Color("c7a16d"),3)
		if not ground:
			for t in range(1,10):
				var at := polygon[0].lerp(polygon[1],float(t)/10)
				draw_line(at,at+Vector2(0,9),Color("46392f"),2)
	# Load-bearing timber trusses under both projecting balconies.
	for beam in [[Vector2(3824,124),Vector2(3936,208)],[Vector2(4304,220),Vector2(4168,296)],[Vector2(3890,-64),Vector2(3920,0)],[Vector2(4220,-64),Vector2(4168,0)]]:
		draw_line(beam[0],beam[1],Color("72543b"),9)
	# The Blind's ascending wooden stair is braced into the Hunter Road retaining wall.
	for brace in [[Vector2(3520,304),Vector2(3520,256)],[Vector2(3584,304),Vector2(3584,224)],[Vector2(3648,304),Vector2(3648,176)],[Vector2(3712,304),Vector2(3712,160)]]:
		draw_line(brace[0],brace[1],Color("72543b"),7)
	for x in [3520,3584,3648,3712,3890,4220]:
		if x >= 3890:
			draw_line(Vector2(x,-80),Vector2(x,-106),Color("b19b70"),4)
	draw_line(Vector2(3890,-106),Vector2(4220,-106),Color("b19b70"),3)
	# The blind's walkway is carried by living trunks, not rock columns.
	for x in [3520,3660,3790]:
		draw_line(Vector2(x,136),Vector2(x+18,310),Color("4d4334"),20)
		draw_line(Vector2(x,148),Vector2(x-32,206),Color("66533c"),10)
