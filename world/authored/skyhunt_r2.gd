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
	var pale_stone := ImageTexture.create_from_image(house.get_image().get_region(Rect2i(32,112,16,48)))
	var timber := ImageTexture.create_from_image(house.get_image().get_region(Rect2i(64,96,32,8)))
	var roof_tex := ImageTexture.create_from_image(house.get_image().get_region(Rect2i(96,32,16,32)))
	var earth_tex: Texture2D = load("res://art/runtime/opening_forest_earth.png") if ResourceLoader.exists("res://art/runtime/opening_forest_earth.png") else masonry
	var facade := Polygon2D.new()
	facade.polygon = PackedVector2Array([Vector2(3912,-112),Vector2(4168,-112),Vector2(4168,304),Vector2(3912,304)])
	facade.uv = facade.polygon
	facade.texture = masonry
	facade.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	facade.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	facade.color = Color("b6bcc0")
	facade.z_index = -6
	add_child(facade)

	# Textured recessed stairwell shaft & framed arched lantern embrasures (behind stairs & piers)
	var shaft := Polygon2D.new()
	shaft.polygon = PackedVector2Array([Vector2(3940,-70),Vector2(4140,-70),Vector2(4140,304),Vector2(3940,304)])
	shaft.uv = shaft.polygon
	shaft.texture = masonry
	shaft.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	shaft.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shaft.color = Color("34424e")
	shaft.z_index = -5
	add_child(shaft)
	for wy: float in [-32.0, 64.0, 160.0, 256.0]:
		for wx: float in [3984.0, 4056.0]:
			_add_solid_poly(PackedVector2Array([Vector2(wx,wy-24),Vector2(wx+20,wy-24),Vector2(wx+20,wy+14),Vector2(wx,wy+14)]), Color("4a6170"), -4)
			_add_solid_poly(PackedVector2Array([Vector2(wx+3,wy-20),Vector2(wx+17,wy-20),Vector2(wx+17,wy+10),Vector2(wx+3,wy+10)]), Color("92ceb9"), -4)

	# Crowned watchtower pitched roof & timber eaves frieze above HUN-TOWER deck (y=-80)
	var watch_roof := Polygon2D.new()
	watch_roof.polygon = PackedVector2Array([Vector2(3900,-128),Vector2(4040,-198),Vector2(4180,-128)])
	watch_roof.uv = watch_roof.polygon
	watch_roof.texture = roof_tex
	watch_roof.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	watch_roof.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	watch_roof.z_index = -3
	add_child(watch_roof)
	_add_tex_poly(PackedVector2Array([Vector2(3900,-128),Vector2(4180,-128),Vector2(4180,-112),Vector2(3900,-112)]), timber, Color("c4a47a"), -2)

	for quoin_x: float in [3916.0, 4156.0]:
		var quoin := Polygon2D.new()
		quoin.polygon = PackedVector2Array([Vector2(quoin_x-8,-112),Vector2(quoin_x+8,-112),Vector2(quoin_x+8,304),Vector2(quoin_x-8,304)])
		quoin.uv = quoin.polygon
		quoin.texture = pale_stone
		quoin.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		quoin.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		quoin.color = Color("b6bebe")
		quoin.z_index = -3
		add_child(quoin)

	# Timber balcony brackets, canopy eaves & grounded Hunter Blind posts
	for beam_rect: PackedVector2Array in [
		PackedVector2Array([Vector2(3852,124),Vector2(3862,124),Vector2(3914,170),Vector2(3914,180)]),
		PackedVector2Array([Vector2(4268,220),Vector2(4278,220),Vector2(4168,284),Vector2(4168,274)]),
		PackedVector2Array([Vector2(3898,-64),Vector2(3908,-64),Vector2(3920,-18),Vector2(3912,-18)]),
		PackedVector2Array([Vector2(4204,-64),Vector2(4214,-64),Vector2(4168,-18),Vector2(4160,-18)]),
	]:
		_add_tex_poly(beam_rect, timber, Color("9a7954"), -2)
	for post_x: float in [3516.0, 3656.0, 3786.0]:
		_add_tex_poly(PackedVector2Array([Vector2(post_x,126),Vector2(post_x+14,126),Vector2(post_x+14,306),Vector2(post_x,306)]), timber, Color("725a41"), -2)
	for bx: float in [3552.0, 3616.0, 3680.0]:
		var top_y := 270.0 if bx < 3580.0 else (238.0 if bx < 3640.0 else 190.0)
		_add_tex_poly(PackedVector2Array([Vector2(bx,top_y),Vector2(bx+8,top_y),Vector2(bx+8,306),Vector2(bx,306)]), timber, Color("856749"), -2)

	for body: Node in get_children():
		if not body is StaticBody2D: continue
		var mat := "wood"
		if body.name == "TowerFoundation":
			mat = "stone"
		elif body.name in ["HunterRoad", "WarpGardenBank"]:
			mat = "grass"
		body.set_meta("surface_material", mat)
		var polygon: PackedVector2Array = body.get_node("Collision").polygon
		var visual := Polygon2D.new()
		visual.polygon = polygon
		visual.uv = visual.polygon
		if mat == "wood":
			visual.texture = timber
			visual.color = Color("dfc69f")
		elif mat == "stone":
			visual.texture = pale_stone
			visual.color = Color("c8cfcb")
		else:
			visual.texture = earth_tex
			visual.color = Color.WHITE
		visual.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		visual.z_index = 0
		body.add_child(visual)

		var is_ground := body.name in ["HunterRoad", "TowerFoundation", "WarpGardenBank"]
		var rim := Line2D.new()
		rim.points = PackedVector2Array([polygon[0], polygon[1]])
		rim.width = 3.0
		rim.default_color = Color("7da45b") if body.name in ["HunterRoad", "WarpGardenBank"] else (Color("c2ccc8") if is_ground else Color("dfbe8b"))
		rim.z_index = 1
		body.add_child(rim)
		if not is_ground:
			for t in range(1, 10):
				var at := polygon[0].lerp(polygon[1], float(t) / 10.0)
				var tick := Line2D.new()
				tick.points = PackedVector2Array([at, at + Vector2(0, 9)])
				tick.width = 2.0
				tick.default_color = Color("46392f")
				tick.z_index = 1
				body.add_child(tick)

	# Observation Deck wooden parapet guardrail (drawn cleanly at z=1 without blocking facade)
	for rail_x: float in [3890.0, 3956.0, 4022.0, 4088.0, 4154.0, 4220.0]:
		var post := Line2D.new()
		post.points = PackedVector2Array([Vector2(rail_x, -80), Vector2(rail_x, -104)])
		post.width = 3.5
		post.default_color = Color("b19b70")
		post.z_index = 1
		add_child(post)
	var handrail := Line2D.new()
	handrail.points = PackedVector2Array([Vector2(3890, -104), Vector2(4220, -104)])
	handrail.width = 3.0
	handrail.default_color = Color("cbb485")
	handrail.z_index = 1
	add_child(handrail)

func _add_solid_poly(poly: PackedVector2Array, tint: Color, z: int) -> void:
	var p := Polygon2D.new()
	p.polygon = poly
	p.color = tint
	p.z_index = z
	add_child(p)

func _add_tex_poly(poly: PackedVector2Array, tex: Texture2D, tint: Color, z: int) -> void:
	var p := Polygon2D.new()
	p.polygon = poly
	p.uv = poly
	p.texture = tex
	p.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.color = tint
	p.z_index = z
	add_child(p)
