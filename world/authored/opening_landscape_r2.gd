extends RefCounted
## Surfaces follow authored collision silhouettes; architecture carries the upper route.

static func _patch(path: String, region: Rect2i) -> Texture2D:
	var source: Texture2D = load(path)
	return ImageTexture.create_from_image(source.get_image().get_region(region))

static func _face(parent: Node2D, points: PackedVector2Array, texture: Texture2D, color: Color, depth: int) -> void:
	var face := Polygon2D.new()
	face.polygon = points
	face.uv = points
	face.texture = texture
	face.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	face.color = color
	face.z_index = depth
	parent.add_child(face)

static func _beam(parent: Node2D, a: Vector2, b: Vector2, width: float, texture: Texture2D, color: Color, depth := -3) -> void:
	var normal := (b-a).normalized().orthogonal()*width*0.5
	_face(parent,PackedVector2Array([a+normal,b+normal,b-normal,a-normal]),texture,color,depth)

static func build(terrain: Node2D) -> void:
	var stone := _patch("res://art/packs/platformer/House Tiles.png",Rect2i(96,112,48,16))
	var pale_stone := _patch("res://art/packs/platformer/House Tiles.png",Rect2i(32,112,16,48))
	var timber := _patch("res://art/packs/platformer/House Tiles.png",Rect2i(48,96,64,16))
	var rock := _patch("res://art/packs/high_forest/Tiles.png",Rect2i(16,96,32,32))
	var soil := _patch("res://art/packs/platformer/House Tiles.png",Rect2i(96,112,48,16))
	var deep_soil := _patch("res://art/packs/high_forest/Tiles.png",Rect2i(0,176,48,32))
	var roof := _patch("res://art/packs/platformer/House Tiles.png",Rect2i(96,32,16,32))
	var grass := _patch("res://art/packs/high_forest/Tiles.png",Rect2i(0,0,64,16))
	for name: String in ["MemorialStreet","WorkshopStreet","ServicePassage","WildsBank","WestRecoveryStep","BrookRecovery","WildsRise"]:
		var body_node := terrain.get_node(name)
		var town := name in ["MemorialStreet","WorkshopStreet","ServicePassage"]
		body_node.set_meta("surface_material", "stone" if town or name == "WestRecoveryStep" or name == "BrookRecovery" else "grass")
		var shape := terrain.get_node(name+"/Collision") as CollisionPolygon2D
		_face(terrain,shape.polygon,soil if town else deep_soil,Color("777b80") if town else Color("828579"),-1)
		var path: PackedVector2Array = shape.polygon
		var top_count := path.size()-2
		for index in range(top_count-1):
			var a := path[index]
			var b := path[index+1]
			if a.distance_to(b)>400 and not town: continue
			_beam(terrain,a+Vector2(0,5),b+Vector2(0,5),12,pale_stone if town else grass,Color.WHITE,0)
	_build_guild_stairs(terrain,timber)
	# Give the memorial fountain breathing room. The terrace ascent starts beyond
	# the fountain and reads as part of the hall's east retaining structure.
	var fountain_back := Sprite2D.new()
	fountain_back.texture = load("res://art/packs/platformer/Angel Statue.png")
	fountain_back.position = Vector2(305,225)
	fountain_back.z_index = -7
	terrain.add_child(fountain_back)
	_face(terrain,PackedVector2Array([Vector2(0,304),Vector2(960,304),Vector2(960,352),Vector2(0,352)]),pale_stone,Color("bac0bb"),-1)
	_face(terrain,PackedVector2Array([Vector2(960,304),Vector2(1120,304),Vector2(1120,320),Vector2(960,320)]),pale_stone,Color("bac0bb"),-1)
	_face(terrain,PackedVector2Array([Vector2(1120,304),Vector2(1450,304),Vector2(1450,352),Vector2(1120,352)]),pale_stone,Color("bac0bb"),-1)
	_face(terrain,PackedVector2Array([Vector2(1450,304),Vector2(1640,304),Vector2(1640,320),Vector2(1450,320)]),pale_stone,Color("b3b7aa"),-1)
	# The source is a modular house sheet; close its assembly gaps with matching
	# wall/roof material so missing modules never expose sky through solid rooms.
	for building: Array in [[150.0,304.0],[800.0,64.0]]:
		var x: float = building[0]
		var y: float = building[1]
		_face(terrain,PackedVector2Array([Vector2(x-80,y-128),Vector2(x+80,y-128),Vector2(x+80,y),Vector2(x-80,y)]),stone,Color.WHITE,-6)
		_face(terrain,PackedVector2Array([Vector2(x-112,y-128),Vector2(x,y-224),Vector2(x+112,y-128)]),roof,Color.WHITE,-6)
	# A masonry service chamber under the street, with a traversable lit corridor.
	_face(terrain,PackedVector2Array([Vector2(960,352),Vector2(1450,352),Vector2(1540,390),Vector2(1450,432),Vector2(960,432)]),stone,Color("9aafa9"),-8)
	for x in [992,1104,1232,1360,1440]:
		_beam(terrain,Vector2(x,352),Vector2(x,432),12,pale_stone,Color("adb9aa"),-6)
	# An exposed root is the actual canopy traversal surface, not floating stone.
	var bough := terrain.get_node("WildsCanopyBough/Collision") as CollisionPolygon2D
	_face(terrain,bough.polygon,timber,Color("9d9b75"),-1)
	for pair: Array in [[Vector2(2270,254),Vector2(2310,304)],[Vector2(2420,198),Vector2(2470,304)],[Vector2(2640,184),Vector2(2688,304)]]:
		_beam(terrain,pair[0],pair[1],20,timber,Color("797c55"),-5)

static func _build_guild_stairs(terrain: Node2D, timber: Texture2D) -> void:
	# Short one-way treads keep the roof route playable while making the climb read as stairs.
	var support := _patch("res://art/packs/platformer/House Tiles.png",Rect2i(32,112,16,48))
	for flight: Array in [[664.0,288.0,-1.0,7.0],[530.0,144.0,1.0,6.0]]:
		for index in range(int(flight[3])):
			var tread := StaticBody2D.new()
			tread.name = "GuildTread_%03d" % int(flight[0] + float(flight[2]) * index * 24.0)
			tread.position = Vector2(float(flight[0]) + float(flight[2]) * index * 24.0, float(flight[1]) - float(index) * 16.0 + 8.0)
			tread.collision_layer = 8
			tread.set_meta("surface_material", "wood")
			var shape := CollisionPolygon2D.new()
			shape.one_way_collision = true
			shape.polygon = PackedVector2Array([Vector2(-20,-8),Vector2(20,-8),Vector2(20,8),Vector2(-20,8)])
			tread.add_child(shape)
			var face := Polygon2D.new()
			face.polygon = shape.polygon
			face.uv = shape.polygon
			face.texture = timber
			face.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
			face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			face.color = Color("d8c19a")
			tread.add_child(face)
			terrain.add_child(tread)
	# Load-bearing posts connect the balcony landings to the town's retaining wall.
	for x: float in [520.0, 590.0, 660.0, 710.0]:
		var roof_y := 160.0
		if x == 520.0: roof_y = 160.0
		elif x == 710.0: roof_y = 64.0
		var height := 304.0 - roof_y
		var post := Polygon2D.new()
		post.polygon = PackedVector2Array([Vector2(-5,0),Vector2(5,0),Vector2(5,height),Vector2(-5,height)])
		post.position = Vector2(x,roof_y)
		post.color = Color("71573f")
		post.z_index = -5
		terrain.add_child(post)
		_beam(terrain,Vector2(x-16,304),Vector2(x+16,304),12,support,Color.WHITE,-5)
