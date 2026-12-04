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
	var deep_soil := load("res://art/runtime/opening_forest_earth.png") if ResourceLoader.exists("res://art/runtime/opening_forest_earth.png") else _patch("res://art/packs/high_forest/Tiles.png",Rect2i(16,96,32,32))
	var interior_wall := load("res://art/runtime/opening_interior_wall.png") if ResourceLoader.exists("res://art/runtime/opening_interior_wall.png") else stone
	var roof := _patch("res://art/packs/platformer/House Tiles.png",Rect2i(96,32,16,32))
	var grass := _patch("res://art/packs/high_forest/Tiles.png",Rect2i(0,0,64,16))
	for name: String in ["MemorialStreet","WorkshopStreet","ServicePassage","WildsBank","WestRecoveryStep","BrookRecovery","WildsRise"]:
		var body_node := terrain.get_node(name)
		var town := name in ["MemorialStreet","WorkshopStreet","ServicePassage"]
		body_node.set_meta("surface_material", "stone" if town or name == "WestRecoveryStep" or name == "BrookRecovery" else "grass")
		var shape := terrain.get_node(name+"/Collision") as CollisionPolygon2D
		_face(terrain,shape.polygon,deep_soil,Color("262a30") if town else Color.WHITE,-2)
		if town:
			var upper_strip := PackedVector2Array()
			for pt: Vector2 in shape.polygon:
				upper_strip.append(Vector2(pt.x, minf(pt.y, 444.0)))
			_face(terrain,upper_strip,soil,Color("656b73"),-1)
		var path: PackedVector2Array = shape.polygon
		var top_count := path.size()-2
		for index in range(top_count-1):
			var a := path[index]
			var b := path[index+1]
			if a.distance_to(b)>400 and not town: continue
			_beam(terrain,a+Vector2(0,5),b+Vector2(0,5),12,pale_stone if town else grass,Color.WHITE,0)
	_build_guild_stairs(terrain,timber,pale_stone)
	# Give the memorial fountain breathing room. The terrace ascent starts beyond
	# the fountain and reads as part of the hall's east retaining structure.
	var fountain_back := Sprite2D.new()
	fountain_back.texture = load("res://art/packs/platformer/Angel Statue.png")
	fountain_back.position = Vector2(246,272)
	fountain_back.z_index = -6
	terrain.add_child(fountain_back)
	# Plaza retaining ashlar wall band (y=304..352) + stepped stringcourse trim
	_face(terrain,PackedVector2Array([Vector2(0,304),Vector2(960,304),Vector2(960,352),Vector2(0,352)]),pale_stone,Color("bac0bb"),-1)
	_face(terrain,PackedVector2Array([Vector2(960,304),Vector2(1120,304),Vector2(1120,320),Vector2(960,320)]),pale_stone,Color("bac0bb"),-1)
	_face(terrain,PackedVector2Array([Vector2(1120,304),Vector2(1450,304),Vector2(1450,352),Vector2(1120,352)]),pale_stone,Color("bac0bb"),-1)
	_face(terrain,PackedVector2Array([Vector2(1450,304),Vector2(1640,304),Vector2(1640,320),Vector2(1450,320)]),pale_stone,Color("b3b7aa"),-1)
	# Varied subterranean rock & masonry courses below y=444 so bedrock reads organically instead of repeating bricks
	for rx: int in range(0, 1600, 128):
		_face(terrain,PackedVector2Array([Vector2(rx,444),Vector2(rx+128,444),Vector2(rx+128,456),Vector2(rx,456)]),pale_stone,Color("585d64"),-1)
		_face(terrain,PackedVector2Array([Vector2(rx,456),Vector2(rx+128,456),Vector2(rx+128,600),Vector2(rx,600)]),rock,Color("40444a"),-1)
	# Upper Guild Terrace Arched Buttress Framing supporting GuildRoof (670..960, y=64) & BalconyLanding (430..530, y=160)
	for px: float in [686.0, 944.0]:
		_beam(terrain,Vector2(px,84),Vector2(px,304),20,pale_stone,Color("9aa0a6"),-7)
		_face(terrain,PackedVector2Array([Vector2(px-14,290),Vector2(px+14,290),Vector2(px+16,304),Vector2(px-16,304)]),pale_stone,Color("b4bab8"),-6)
	_beam(terrain,Vector2(686,120),Vector2(732,84),10,timber,Color("7b5d42"),-6)
	_beam(terrain,Vector2(944,120),Vector2(898,84),10,timber,Color("7b5d42"),-6)
	_beam(terrain,Vector2(670,92),Vector2(960,92),14,timber,Color("8d6d4e"),-6)
	_face(terrain,PackedVector2Array([Vector2(670,64),Vector2(960,64),Vector2(960,84),Vector2(670,84)]),pale_stone,Color("cbd0ca"),-2)
	_beam(terrain,Vector2(670,67),Vector2(960,67),7,timber,Color("c8a982"),-1)
	# Open carved balustrade railings on BalconyLanding, GuildRoof & Maintenance Gantry
	for span: Array in [[434.0, 502.0, 160.0], [674.0, 718.0, 64.0], [898.0, 956.0, 64.0], [964.0, 1456.0, 176.0]]:
		var rx0: float = float(span[0])
		var rx1: float = float(span[1])
		var ry: float = float(span[2])
		_beam(terrain,Vector2(rx0,ry-15),Vector2(rx1,ry-15),4,timber,Color("b59069"),-3)
		for bx_post: float in range(int(rx0), int(rx1) + 1, 18):
			_beam(terrain,Vector2(bx_post,ry-16),Vector2(bx_post,ry),4,timber,Color("876647"),-3)
	# Grounded timber piers & knee braces for BalconyLanding (430..530, y=160..176)
	_face(terrain,PackedVector2Array([Vector2(430,160),Vector2(530,160),Vector2(530,176),Vector2(430,176)]),pale_stone,Color("c6ccc7"),-2)
	_beam(terrain,Vector2(430,163),Vector2(530,163),6,timber,Color("d8c19a"),-1)
	for bx: float in [444.0, 516.0]:
		_beam(terrain,Vector2(bx,176),Vector2(bx,304),12,timber,Color("7b5d42"),-6)
		_face(terrain,PackedVector2Array([Vector2(bx-10,294),Vector2(bx+10,294),Vector2(bx+12,304),Vector2(bx-12,304)]),pale_stone,Color("a8aeaa"),-5)
	_beam(terrain,Vector2(444,208),Vector2(476,176),8,timber,Color("6e523a"),-6)
	_beam(terrain,Vector2(516,208),Vector2(484,176),8,timber,Color("6e523a"),-6)
	# Workshop Maintenance Gantry (960..1460, y=176..192) grounded onto street level y=304 ONLY (never protruding into cellar)
	_face(terrain,PackedVector2Array([Vector2(960,176),Vector2(1460,176),Vector2(1460,192),Vector2(960,192)]),pale_stone,Color("b9c0bc"),-2)
	_beam(terrain,Vector2(960,179),Vector2(1460,179),6,timber,Color("caa980"),-1)
	for gx: float in [976.0, 1148.0, 1300.0, 1444.0]:
		_beam(terrain,Vector2(gx,192),Vector2(gx,304),12,timber,Color("73573d"),-6)
		_face(terrain,PackedVector2Array([Vector2(gx-10,294),Vector2(gx+10,294),Vector2(gx+12,304),Vector2(gx-12,304)]),pale_stone,Color("a8aeaa"),-5)
		if gx < 1400.0:
			_beam(terrain,Vector2(gx,222),Vector2(gx+28,192),8,timber,Color("644b35"),-6)
	# Close House Tiles assembly openings smoothly with warm wainscot interior siding & plank floorboards
	for building: Array in [[150.0,304.0],[800.0,64.0]]:
		var x: float = building[0]
		var y: float = building[1]
		_face(terrain,PackedVector2Array([Vector2(x-86,y-134),Vector2(x+86,y-134),Vector2(x+86,y),Vector2(x-86,y)]),interior_wall,Color("b8a898"),-6)
		_beam(terrain,Vector2(x-82,y-4),Vector2(x+82,y-4),8,timber,Color("a6835c"),-5)
		_face(terrain,PackedVector2Array([Vector2(x-112,y-128),Vector2(x,y-224),Vector2(x+112,y-128)]),roof,Color("9a5f4f"),-6)
	# Clean ashlar jambs framing the Service Passage trapdoor opening (x=960..1120)
	_beam(terrain,Vector2(954,304),Vector2(954,352),12,pale_stone,Color("aeb5b2"),0)
	_beam(terrain,Vector2(1126,304),Vector2(1126,352),12,pale_stone,Color("aeb5b2"),0)
	# Framed ashlar culvert sill & mossy masonry retaining walls around the Brook Basin (x=1760..2080)
	_beam(terrain,Vector2(1762,368),Vector2(1762,404),12,pale_stone,Color("8d9898"),-1)
	_beam(terrain,Vector2(2078,368),Vector2(2078,404),12,pale_stone,Color("8d9898"),-1)
	_beam(terrain,Vector2(1760,398),Vector2(2080,398),8,stone,Color("5c6870"),-2)
	# A masonry service chamber under the street, with framed timber ceiling joists & pilasters (zero black void band)
	_face(terrain,PackedVector2Array([Vector2(960,352),Vector2(1450,352),Vector2(1540,390),Vector2(1450,432),Vector2(960,432)]),stone,Color("7c888c"),-8)
	_beam(terrain,Vector2(960,356),Vector2(1452,356),14,timber,Color("6c523c"),-3)
	_beam(terrain,Vector2(960,365),Vector2(1452,365),6,pale_stone,Color("8e979c"),-3)
	for x in [976,1136,1278,1436]:
		_beam(terrain,Vector2(x,362),Vector2(x,432),12,pale_stone,Color("9aa5aa"),-6)
	# An exposed root is the actual canopy traversal surface, not floating stone.
	var bough := terrain.get_node("WildsCanopyBough/Collision") as CollisionPolygon2D
	_face(terrain,bough.polygon,timber,Color("9d9b75"),-1)
	for pair: Array in [[Vector2(2270,254),Vector2(2310,304)],[Vector2(2420,198),Vector2(2470,304)],[Vector2(2640,184),Vector2(2688,304)]]:
		_beam(terrain,pair[0],pair[1],20,timber,Color("797c55"),-5)
		var foot: Vector2 = pair[1]
		_face(terrain,PackedVector2Array([Vector2(foot.x-12,foot.y-10),Vector2(foot.x+12,foot.y-10),Vector2(foot.x+14,foot.y),Vector2(foot.x-14,foot.y)]),pale_stone,Color("9ea49b"),-4)

static func _build_guild_stairs(terrain: Node2D, timber: Texture2D, pale_stone: Texture2D) -> void:
	# Angled timber stair stringers connect flights cohesively to landings without flat post strips.
	_beam(terrain,Vector2(674,296),Vector2(512,188),8,timber,Color("6a4f38"),-3)
	_beam(terrain,Vector2(522,152),Vector2(666,68),8,timber,Color("6a4f38"),-3)
	_beam(terrain,Vector2(592,244),Vector2(592,304),8,timber,Color("6d523a"),-5)
	_face(terrain,PackedVector2Array([Vector2(584,294),Vector2(600,294),Vector2(602,304),Vector2(582,304)]),pale_stone,Color("a8aeaa"),-4)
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
