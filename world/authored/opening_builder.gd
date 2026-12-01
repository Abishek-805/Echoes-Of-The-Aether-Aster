extends RefCounted

## Phase VI Opening Benchmark builder (Guild Town, Outer Wilds, Hunter's Reach).
## Constructs solid continuous foundations down to y=960, carved subterranean
## stone passages, grounded architecture and masonry viaducts, towering canopy
## supports, atmospheric lighting halos, framing foreground foliage, animated
## water/NPCs/wildlife, and cohesive custom sprites for pickups, benches & gates.

const TilePainter = preload("res://world/tile_painter.gd")
const TILE_SET_PATH := "res://art/tiles/decor_tileset.tres"
const GLOW_TEX_PATH := "res://art/runtime/light_glow.png"
const PICKUP_TEX_PATH := "res://art/runtime/opening_pickups.png"
const BENCH_TEX_PATH := "res://art/runtime/opening_bench_lantern.png"

class OpeningOverlaySync extends Node2D:
	var world: Node2D
	var pickup_nodes: Dictionary = {}
	var crate_nodes: Dictionary = {}
	var wildlife_nodes: Array[Dictionary] = []
	var _t: float = 0.0

	func _process(dt: float) -> void:
		_t += dt
		if not is_instance_valid(world):
			return
		var live_pickups: Variant = world.get("pickups")
		if live_pickups is Array:
			var seen_pk := {}
			for pk: Variant in live_pickups:
				if pk is Dictionary:
					seen_pk[str((pk as Dictionary).get("id", ""))] = true
			for pk_id: String in pickup_nodes.keys():
				var node := pickup_nodes[pk_id] as Node2D
				if is_instance_valid(node):
					node.visible = seen_pk.has(pk_id)
					if node.visible:
						node.position.y = float(node.get_meta("base_y")) + sin(_t * 2.6 + node.position.x * 0.02) * 2.5
		var live_crates: Variant = world.get("crates")
		if live_crates is Array:
			var seen_cr := {}
			for cr: Variant in live_crates:
				if cr is Dictionary:
					seen_cr[str((cr as Dictionary).get("id", ""))] = true
			for c_id: String in crate_nodes.keys():
				var cnode := crate_nodes[c_id] as Node2D
				if is_instance_valid(cnode):
					cnode.visible = seen_cr.has(c_id)
		for w: Dictionary in wildlife_nodes:
			var spr := w["node"] as Sprite2D
			if not is_instance_valid(spr):
				continue
			var base_x := float(w["base_x"])
			var span := float(w["span"])
			var spd := float(w["speed"])
			var phase := float(w["phase"])
			if str(w["kind"]) == "deer":
				var dx := sin(_t * spd + phase) * span
				spr.position.x = base_x + dx
				spr.flip_h = cos(_t * spd + phase) < 0.0
			elif str(w["kind"]) == "hare":
				var hx := sin(_t * spd + phase) * span
				spr.position.x = base_x + hx
				spr.position.y = float(w["base_y"]) - absf(sin(_t * 6.5 + phase)) * 4.0
				spr.flip_h = cos(_t * spd + phase) < 0.0
			else:
				spr.position.x = base_x + sin(_t * spd + phase) * span
				spr.position.y = float(w["base_y"]) + cos(_t * 2.8 + phase) * 5.0

static func build(world: Node2D) -> Dictionary:
	var scene := load("res://world/authored/opening_terrain.tscn") as PackedScene
	var terrain := scene.instantiate()
	terrain.name = "OpeningTerrain"
	var right_wall := terrain.get_node_or_null("RightBoundary")
	if right_wall != null:
		terrain.remove_child(right_wall)
		right_wall.free()
	world.add_child(terrain)
	for hide_name: String in [
		"MemorialStreet", "WorkshopStreet", "ServicePassage", "WildsBank",
		"WestRecoveryStep", "BrookRecovery", "WildsRise",
		"BalconyLanding", "GuildRoof", "WorkshopMaintenanceDeck",
		"GuildStair0", "GuildStair1", "GuildStair2",
	]:
		var sil := terrain.get_node_or_null(hide_name + "/Silhouette")
		if sil is CanvasItem:
			(sil as CanvasItem).visible = false

	# Subterranean dark rock & cistern backwalls behind underground Guild Tunnels and Brook Grotto
	_add_subsurface_chambers(terrain)

	var visual_tiles := TileMapLayer.new()
	visual_tiles.name = "OpeningVisualTiles"
	visual_tiles.z_index = -1
	if ResourceLoader.exists(TILE_SET_PATH):
		visual_tiles.tile_set = load(TILE_SET_PATH)
	terrain.add_child(visual_tiles)

	# 1. Guild Town continuous cut-stone paving + deep stone/earth bedrock (x = -128..1600)
	TilePainter.paint_bedrock_fill(visual_tiles, Rect2(-128, 304, 128, 656), 1)
	TilePainter.paint_town_paving(visual_tiles, Rect2(0, 304, 960, 656), true, true)
	TilePainter.paint_town_paving(visual_tiles, Rect2(960, 304, 48, 48), false, true)
	# Workshop street bridge slab with sturdy stone piers descending cleanly into Service Passage floor
	TilePainter.paint_town_paving(visual_tiles, Rect2(1120, 304, 336, 48), true, true)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(1136, 352, 32, 80), 0, true)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(1408, 352, 48, 80), 0, true)
	# Underground Service Passage (Guild Storage & Old Tunnels) floor & bedrock to y=960
	TilePainter.paint_solid_rect(visual_tiles, Rect2(960, 432, 496, 48), 0, true)
	TilePainter.paint_bedrock_fill(visual_tiles, Rect2(960, 480, 656, 480), 1)
	# Service Passage east stone staircase leading cleanly up to Wilds Bank (y=304)
	for step_i in range(6):
		var sx := 1424.0 + float(step_i) * 32.0
		var sy := 416.0 - float(step_i) * 16.0
		TilePainter.paint_solid_rect(visual_tiles, Rect2(sx, sy, 32, 960.0 - sy), 0, true)

	# 2. Guild Town Orphanage Hill / Roof balcony masonry retaining walls & stepped stone stairs
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(210, 256), 80, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(330, 208), 80, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(430, 160), 100, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(550, 112), 100, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(670, 64), 290, 0, true)
	TilePainter.paint_oneway_ledge(visual_tiles, Vector2(960, 176), 500, 0, true)

	# 3. Outer Wilds grassy valley, waterfalls, brook gorge & solid earth bedrock to y=960
	TilePainter.paint_solid_rect(visual_tiles, Rect2(1600, 304, 176, 656), 1)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(1776, 336, 32, 624), 1)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(1808, 368, 48, 592), 1)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(1760, 400, 320, 560), 1, true)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(2048, 368, 64, 592), 1)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(2112, 336, 48, 624), 1)
	TilePainter.paint_solid_rect(visual_tiles, Rect2(2144, 304, 1088, 656), 1)
	# Stone retaining wall backing Orphanage Hill terrace cleanly down to street level
	TilePainter.paint_solid_rect(visual_tiles, Rect2(448, 184, 192, 120), 0, true)

	# Outer Wilds Cache Terrace (OUT-CACHE, y=176), West Shard Perch (SHD01, y=192) & Aqueduct Climb Steps
	for ledge: Array in [[2448.0, 240.0, 112.0], [2288.0, 240.0, 96.0], [2400.0, 192.0, 80.0], [2528.0, 176.0, 144.0]]:
		TilePainter.paint_oneway_ledge(world.oneway_tiles, Vector2(ledge[0], ledge[1]), float(ledge[2]), 0, true)
		TilePainter.paint_oneway_ledge(visual_tiles, Vector2(ledge[0], ledge[1]), float(ledge[2]), 0, true)

	_add_opening_visuals(terrain)

	var brook_bridge: StaticBody2D = world._make_gate(Rect2(1760, 304, 320, 16), Color("5e4b3c"))
	var maintenance_gate: StaticBody2D = world._make_gate(Rect2(1180, 112, 16, 64), Color("706253"))
	_reskin_gate(brook_bridge, "res://art/runtime/opening_brook_bridge.png", Vector2(1920, 312))
	_reskin_gate(maintenance_gate, "res://art/runtime/opening_portcullis.png", Vector2(1188, 144))

	world.call_deferred("set", "_phase6_post", true)
	_schedule_post_build(world, terrain)

	return {
		"terrain": terrain,
		"visual_tiles": visual_tiles,
		"brook_bridge": brook_bridge,
		"maintenance_gate": maintenance_gate,
	}

static func _schedule_post_build(world: Node2D, terrain: Node2D) -> void:
	# Defer one idle frame so continuous_world._build_world_geometry(), props, pickups,
	# and Hunter's Reach terrain are all instantiated before we dress & anchor them.
	Callable(_finalize_benchmark_dressing).bind(world, terrain).call_deferred()

static func _finalize_benchmark_dressing(world: Node2D, terrain: Node2D) -> void:
	if not is_instance_valid(world) or not is_instance_valid(terrain):
		return
	# Fill Hunter's Reach bedrock all the way down to y=960 and seal the x=3200 meadow seam cleanly
	if is_instance_valid(world.solid_tiles):
		TilePainter.paint_solid_rect(world.solid_tiles, Rect2(3168, 304, 1472, 656), 1)
		for cx: int in range(195, 290):
			world.solid_tiles.set_cell(Vector2i(cx, 19), 1, Vector2i(1 + posmod(cx * 7, 4), 0))
			for cy: int in range(20, 60):
				world.solid_tiles.set_cell(Vector2i(cx, cy), 1, Vector2i(1 + posmod(cx * 7 + cy * 13, 4), 1 + posmod(cx + cy, 4)))
	var vt := terrain.get_node_or_null("OpeningVisualTiles") as TileMapLayer
	if is_instance_valid(vt):
		for cx: int in range(194, 208):
			vt.set_cell(Vector2i(cx, 19), 1, Vector2i(1 + posmod(cx * 7, 4), 0))
			for cy: int in range(20, 60):
				vt.set_cell(Vector2i(cx, cy), 1, Vector2i(1 + posmod(cx * 7 + cy * 13, 4), 1 + posmod(cx + cy, 4)))
	# Replace orphaned Phase V Angel Statue atop Skyhunt Tower & ground vertical columns cleanly to y=304
	for ch in world.get_children():
		if ch is Sprite2D:
			var sp := ch as Sprite2D
			if sp.texture != null and sp.texture.resource_path.ends_with("Angel Statue.png") and sp.position.x > 3950.0 and sp.position.x < 4200.0:
				sp.visible = false
	if is_instance_valid(vt):
		for pier_x: float in [4032.0, 4176.0]:
			TilePainter.paint_solid_rect(vt, Rect2(pier_x, 128, 32, 176), 0, true)
	for col_x: float in [4040.0, 4120.0]:
		var pier := Polygon2D.new()
		pier.polygon = PackedVector2Array([Vector2(-10, 0), Vector2(10, 0), Vector2(10, 260), Vector2(-10, 260)])
		pier.position = Vector2(col_x, 48.0)
		pier.color = Color("3c2f28")
		pier.z_index = -5
		terrain.add_child(pier)
	# Replace warp fracture gate Polygon2D with carved crystalline fracture sprite
	if is_instance_valid(world.get("_warp_fracture_wall")):
		var gate: StaticBody2D = world.get("_warp_fracture_wall")
		_reskin_gate(gate, "res://art/runtime/opening_warp_seal.png", Vector2(3200, 232))

	_add_hunters_reach_and_canopy_visuals(terrain)
	_attach_world_object_sprites(world, terrain)

static func _add_subsurface_chambers(terrain: Node2D) -> void:
	# Deep cavern backwall under Guild Market Square & Old Tunnels (x=680..1600, y=320..520)
	var tunnel_back := Polygon2D.new()
	tunnel_back.polygon = PackedVector2Array([
		Vector2(660, 318), Vector2(1600, 318), Vector2(1600, 480), Vector2(660, 480)
	])
	tunnel_back.color = Color("161c26")
	tunnel_back.z_index = -9
	terrain.add_child(tunnel_back)

	# Subterranean masonry colonnade arches under MemorialStreet -> ServicePassage -> WorkshopStreet
	for ax: float in [740.0, 900.0, 1060.0, 1210.0, 1340.0, 1490.0]:
		_sprite(terrain, "res://art/runtime/opening_arch_bridge.png", Vector2(ax, 384), -7, Color(0.76, 0.80, 0.88))

	# Outer Wilds Brook Gorge subterranean rock shelf under water level (below y=368 so zero navy slab shows above bank)
	var brook_back := Polygon2D.new()
	brook_back.polygon = PackedVector2Array([
		Vector2(1760, 368), Vector2(2090, 368), Vector2(2090, 432), Vector2(1760, 432)
	])
	brook_back.color = Color("18222d")
	brook_back.z_index = -9
	terrain.add_child(brook_back)

static func _add_opening_visuals(terrain: Node2D) -> void:
	var hf := "res://art/packs/high_forest/"
	var gh := "res://art/packs/platformer/"

	# --- GUILD TOWN HERO SKYLINE & GROUNDED BUILDINGS ---
	# Colossal Ancient Aether Tree centered behind Guild Plaza
	_sprite(terrain, "res://art/runtime/opening_aether_tree.png", Vector2(465, 178), -12)
	_glow(terrain, Vector2(465, 210), Vector2(1.4, 1.4), Color(0.32, 0.92, 0.88, 0.34), -11)

	# Distant Sanctuary garden trees & cypresses nestled behind plaza stone wall
	_sprite_region(terrain, gh + "Garden Decorations.png", Rect2(144, 24, 36, 88), Vector2(58, 260), -8)
	_sprite(terrain, gh + "Flowering Tree.png", Vector2(310, 250), -8)
	_sprite_region(terrain, gh + "Garden Decorations.png", Rect2(180, 28, 52, 84), Vector2(615, 260), -8)

	# Guild Hall (West Hub Plaza)
	_sprite(terrain, "res://art/runtime/opening_guild_hall.png", Vector2(150, 222), -4)
	_glow(terrain, Vector2(150, 262), Vector2(1.3, 1.1), Color(1.0, 0.72, 0.34, 0.34), -3)

	# Release Fountain Plaza (TOW-MEM iconic centerpiece)
	_sprite(terrain, "res://art/runtime/opening_release_fountain.png", Vector2(305, 256), -3)
	_glow(terrain, Vector2(305, 248), Vector2(1.1, 1.1), Color(0.34, 0.96, 0.90, 0.42), -2)

	# Grounded stone retaining wall arches supporting Orphanage Hill & GuildRoof stairs
	for px: float in [250.0, 370.0, 480.0]:
		_sprite(terrain, "res://art/runtime/opening_arch_bridge.png", Vector2(px, 276), -7, Color(0.84, 0.88, 0.94))
	# Orphanage Hill cozy house (Mira's Orphanage) perched solidly on upper terrace
	_sprite(terrain, "res://art/runtime/opening_orphanage.png", Vector2(540, 128), -5)
	_glow(terrain, Vector2(540, 152), Vector2(1.1, 1.0), Color(1.0, 0.74, 0.36, 0.28), -4)

	# Timber scaffold braces supporting GuildRoof & WorkshopMaintenanceDeck so nothing hovers
	for beam_pos: Vector2 in [Vector2(620, 128), Vector2(760, 128), Vector2(1152, 240), Vector2(1372, 240)]:
		var post := Polygon2D.new()
		post.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(5, 176), Vector2(-5, 176)])
		post.position = beam_pos
		post.color = Color("4a3226")
		post.z_index = -5
		terrain.add_child(post)

	# Artificer Workshop Terrace + animated hearth furnace + crates/alchemy
	_sprite(terrain, "res://art/runtime/opening_workshop.png", Vector2(822, 236), -4)
	_glow(terrain, Vector2(790, 266), Vector2(1.2, 1.0), Color(1.0, 0.66, 0.28, 0.36), -3)
	_spawn_animated_strip(terrain, gh + "Furnace and Sawmill.png", 64, 48, 0, 6, 6.0, Vector2(920, 280), -3)
	_sprite_region(terrain, gh + "Decor.png", Rect2(0, 0, 40, 24), Vector2(705, 292), -2)
	_sprite_region(terrain, gh + "Decor.png", Rect2(64, 0, 32, 24), Vector2(738, 292), -2)

	# Subterranean Guild Tunnels props & warm lamps (around DAWN01 at 1040,416)
	for lx: float in [995.0, 1140.0, 1280.0, 1410.0]:
		_spawn_animated_strip(terrain, gh + "Torch.png", 16, 32, 0, 4, 8.0, Vector2(lx, 412), -2)
		_glow(terrain, Vector2(lx, 408), Vector2(0.75, 0.75), Color(1.0, 0.68, 0.30, 0.32), -1)
	_sprite_region(terrain, gh + "Decor.png", Rect2(0, 0, 40, 24), Vector2(1010, 420), -2)
	_sprite_region(terrain, gh + "Cooking area.png", Rect2(0, 0, 48, 32), Vector2(1240, 416), -2)

	# Animated Brook Water Pool & Cascade Waterfall (x=1690..2080)
	for wx: int in range(1776, 2070, 32):
		_spawn_animated_strip(terrain, gh + "Animated Sprites/GandalfHardcore Water Tiles sheet.png", 32, 32, 0, 5, 7.0, Vector2(wx, 384), -1)
		_spawn_animated_strip(terrain, gh + "Animated Sprites/GandalfHardcore Water Tiles sheet.png", 32, 32, 1, 5, 7.0, Vector2(wx, 400), -2)
	# Waterfall cascading down from West cliff pier
	for wy: float in [318.0, 350.0, 382.0]:
		_sprite_region(terrain, hf + "Tiles.png", Rect2(48, 272, 48, 32), Vector2(1778, wy), -2)
	_glow(terrain, Vector2(1940, 378), Vector2(0.8, 0.8), Color(0.32, 0.90, 0.88, 0.28), -1)

	# Friendly Guild Town NPCs (Captain Bram & Caretaker Mira) + plaza torches
	_spawn_npc(terrain, "Male", Vector2(405, 272))
	_spawn_npc(terrain, "Female", Vector2(560, 144))
	_spawn_npc(terrain, "Female", Vector2(812, 272))
	for tx: float in [245.0, 375.0, 680.0, 1180.0, 1380.0]:
		_spawn_animated_strip(terrain, gh + "Torch.png", 16, 32, 0, 4, 8.0, Vector2(tx, 288), -2)
		_glow(terrain, Vector2(tx, 282), Vector2(0.7, 0.7), Color(1.0, 0.72, 0.36, 0.30), -1)

	# --- OUTER WILDS FOREST GROVES, OVERGROWN AQUEDUCT PIERS & BELL LANDMARK ---
	# Grounded stone aqueduct piers supporting OUT-CACHE (x=2288..2672, y=176)
	for ax: float in [2352.0, 2500.0, 2612.0]:
		_sprite(terrain, "res://art/runtime/opening_arch_bridge.png", Vector2(ax, 256), -4)
	# Relay pylon & M02 conduit trim on aqueduct deck
	_sprite_region(terrain, gh + "Decor.png", Rect2(312, 112, 28, 40), Vector2(2520, 156), -2)
	_glow(terrain, Vector2(2590, 158), Vector2(0.95, 0.95), Color(0.34, 0.92, 0.88, 0.32), -2)

	# Trees & boulders anchored solidly into Outer Wilds meadow (bottom aligned cleanly to y=304)
	_sprite(terrain, gh + "Tree1.png", Vector2(1655, 240), -6)
	_sprite(terrain, gh + "Large Pine Tree.png", Vector2(2180, 212), -6)
	_sprite(terrain, gh + "Tree2.png", Vector2(2380, 240), -6)
	_sprite(terrain, gh + "Birch1.png", Vector2(2690, 240), -6)
	_sprite(terrain, gh + "Tree3.png", Vector2(2840, 240), -6)
	_sprite(terrain, gh + "Large Pine Tree.png", Vector2(3040, 212), -6)
	_sprite_region(terrain, hf + "Props-Rocks.png", Rect2(0, 64, 64, 48), Vector2(1705, 282), -3)
	_sprite_region(terrain, gh + "Decor.png", Rect2(0, 112, 80, 36), Vector2(2235, 288), -3)
	_sprite_region(terrain, gh + "Angel Statue.png", Rect2(0, 0, 32, 64), Vector2(2760, 272), -4)

	# Lush foreground grass tufts along Outer Wilds floor (no mid-air clumps!)
	for gx: float in [1640.0, 2180.0, 2290.0, 2475.0, 2570.0, 2720.0, 2940.0, 3110.0]:
		_sprite_region(terrain, gh + "Tall Grass.png", Rect2(0, 0, 48, 32), Vector2(gx, 288), 2)

	# Soft foreground foliage vignettes anchored at tree/roof canopy tops (never open-sky floating polygons)
	for fx: float in [2480.0, 2880.0, 3120.0]:
		_sprite(terrain, "res://art/runtime/opening_foreground_leaves.png", Vector2(fx, 18), 18, Color(0.92, 0.96, 1.0, 0.88))

static func _add_hunters_reach_and_canopy_visuals(terrain: Node2D) -> void:
	var gh := "res://art/packs/platformer/"
	# Grounded Giant Forest Trunks rising all the way up to support High Canopy Loop (y=-80..304)
	for tx: float in [2480.0, 2880.0, 3120.0, 3440.0, 3860.0, 4050.0]:
		for seg_y: float in [240.0, 112.0, -16.0]:
			_sprite_region(terrain, gh + "Pine forest sheet.png", Rect2(0, 0, 48, 128), Vector2(tx, seg_y), -7)

	# Hunter's Reach Grounded Camp Outpost (x=3260..3480)
	_sprite(terrain, gh + "Large Tent.png", Vector2(3355, 260), -4)
	_spawn_animated_strip(terrain, gh + "Campfire sheet.png", 32, 32, 0, 6, 8.0, Vector2(3422, 288), -2)
	_glow(terrain, Vector2(3422, 280), Vector2(1.0, 1.0), Color(1.0, 0.68, 0.28, 0.36), -1)

	# Grounded Timber Scaffolding Towers under Hunter Blind (M03 x=3520..3840) & Skyhunt Approach
	for px: float in [3560.0, 3720.0, 3880.0]:
		_sprite(terrain, "res://art/runtime/opening_arch_bridge.png", Vector2(px, 264), -5)

	# Skyhunt Tower Landmark Spire (x=4080, grounded pier reaching 304)
	_sprite(terrain, "res://art/runtime/opening_arch_bridge.png", Vector2(4080, 268), -5)
	_sprite(terrain, "res://art/runtime/opening_arch_bridge.png", Vector2(4080, 198), -5)
	_sprite(terrain, "res://art/runtime/opening_skyhunt_tower.png", Vector2(4080, 118), -4)
	_glow(terrain, Vector2(4080, 46), Vector2(1.0, 1.0), Color(0.42, 0.94, 0.92, 0.34), -3)

	# Fractured Echo Warp Monument Ring (HUN-FRACT x=4240)
	_sprite(terrain, "res://art/runtime/opening_warp_ring.png", Vector2(4240, 244), -4)
	_glow(terrain, Vector2(4240, 240), Vector2(1.3, 1.3), Color(0.64, 0.42, 0.98, 0.40), -3)

	# Grounded Hunter's Reach pine grove & tall grass
	for px: float in [3260.0, 3500.0, 3920.0, 4390.0, 4560.0]:
		_sprite(terrain, gh + "Large Pine Tree.png", Vector2(px, 212), -6)
	for gx: float in [3280.0, 3480.0, 3680.0, 3940.0, 4340.0, 4520.0]:
		_sprite_region(terrain, gh + "Tall Grass.png", Rect2(0, 0, 48, 32), Vector2(gx, 288), 2)
	_sprite(terrain, "res://art/runtime/opening_foreground_leaves.png", Vector2(3960, 18), 18, Color(0.92, 0.96, 1.0, 0.85))

static func _attach_world_object_sprites(world: Node2D, terrain: Node2D) -> void:
	var sync := OpeningOverlaySync.new()
	sync.name = "OpeningOverlaySync"
	sync.world = world
	terrain.add_child(sync)

	var bench_tex: Texture2D = load(BENCH_TEX_PATH) if ResourceLoader.exists(BENCH_TEX_PATH) else null
	var pickup_tex: Texture2D = load(PICKUP_TEX_PATH) if ResourceLoader.exists(PICKUP_TEX_PATH) else null
	var gh_decor: Texture2D = load("res://art/packs/platformer/Decor.png") if ResourceLoader.exists("res://art/packs/platformer/Decor.png") else null

	# Cohesive Sanctuary Benches + Lantern Halos across opening x < 4640
	if bench_tex != null and world.get("BENCHES") is Dictionary:
		var benches: Dictionary = world.get("BENCHES")
		for bid: String in benches:
			var bpos: Vector2 = benches[bid]
			if bpos.x >= 4640.0:
				continue
			var s := Sprite2D.new()
			s.texture = bench_tex
			s.position = bpos + Vector2(-4, -2)
			s.z_index = 1
			terrain.add_child(s)
			_glow(terrain, bpos + Vector2(-12, -16), Vector2(0.75, 0.75), Color(1.0, 0.78, 0.42, 0.35), 0)

	# Custom crisp Relic / Tome / Shard / Rifle sprites over opening pickups (x < 4640)
	if pickup_tex != null and world.get("pickups") is Array:
		var pks: Array = world.get("pickups")
		for info_var: Variant in pks:
			if not (info_var is Dictionary):
				continue
			var info: Dictionary = info_var
			var pid: String = str(info.get("id", ""))
			var ppos: Vector2 = info.get("pos", Vector2.ZERO)
			if ppos.x >= 4640.0:
				continue
			var frame := 0
			if pid.begins_with("DAWN"):
				frame = 1
			elif pid.begins_with("MEM"):
				frame = 2
			elif pid.begins_with("SHD"):
				frame = 3
			elif pid.begins_with("BP"):
				frame = 4
			elif pid.begins_with("MAP"):
				frame = 5
			elif pid.begins_with("WPN"):
				frame = 6
			var ps := Sprite2D.new()
			ps.texture = pickup_tex
			ps.region_enabled = true
			ps.region_rect = Rect2(frame * 24, 0, 24, 24)
			ps.position = ppos
			ps.z_index = 2
			ps.set_meta("base_y", ppos.y)
			terrain.add_child(ps)
			_glow(ps, Vector2.ZERO, Vector2(0.45, 0.45), Color(0.42, 0.96, 0.92, 0.38), -1)
			sync.pickup_nodes[pid] = ps

	# Pogo Echo Blossoms (x < 4640)
	if pickup_tex != null and world.get("pogo_crystals") is Array:
		var pc_list: Array = world.get("pogo_crystals")
		for pc: Dictionary in pc_list:
			var cpos: Vector2 = pc.get("pos", Vector2.ZERO)
			if cpos.x >= 4640.0:
				continue
			var bs := Sprite2D.new()
			bs.texture = pickup_tex
			bs.region_enabled = true
			bs.region_rect = Rect2(7 * 24, 0, 24, 24)
			bs.position = cpos
			bs.z_index = 2
			terrain.add_child(bs)
			_glow(bs, Vector2.ZERO, Vector2(0.42, 0.42), Color(0.42, 0.96, 0.92, 0.35), -1)

	# Breakable Supply Crates (x < 4640)
	if gh_decor != null and world.get("crates") is Array:
		var cr_list: Array = world.get("crates")
		for cr_var: Variant in cr_list:
			if not (cr_var is Dictionary):
				continue
			var cr: Dictionary = cr_var
			var cid: String = str(cr.get("id", ""))
			var cpos: Vector2 = cr.get("pos", Vector2.ZERO)
			if cpos.x >= 4640.0:
				continue
			var cs := Sprite2D.new()
			cs.texture = gh_decor
			cs.region_enabled = true
			cs.region_rect = Rect2(0, 0, 22, 24)
			cs.position = cpos + Vector2(0, 2)
			cs.z_index = 2
			terrain.add_child(cs)
			sync.crate_nodes[cid] = cs

	# Living Opening Fauna (Meadow Deer, Bristle Hares, Copperwing Finches)
	if ResourceLoader.exists("res://art/runtime/opening_wildlife.png"):
		var wtex: Texture2D = load("res://art/runtime/opening_wildlife.png")
		for wspec: Array in [
			["finch", 2, Vector2(310, 232), 26.0, 1.1, 0.0],
			["hare",  1, Vector2(1690, 293), 18.0, 1.4, 0.8],
			["deer",  0, Vector2(2360, 292), 34.0, 0.45, 1.5],
			["hare",  1, Vector2(2960, 293), 22.0, 1.2, 2.2],
			["deer",  0, Vector2(3460, 292), 28.0, 0.4, 0.4],
			["finch", 2, Vector2(4090, 68),  30.0, 1.3, 1.1],
		]:
			var ws := Sprite2D.new()
			ws.texture = wtex
			ws.region_enabled = true
			ws.region_rect = Rect2(int(wspec[1]) * 32, 0, 32, 24)
			ws.position = wspec[2]
			ws.z_index = -1
			terrain.add_child(ws)
			sync.wildlife_nodes.append({
				"node": ws, "kind": wspec[0], "base_x": (wspec[2] as Vector2).x,
				"base_y": (wspec[2] as Vector2).y, "span": float(wspec[3]),
				"speed": float(wspec[4]), "phase": float(wspec[5]),
			})

static func _reskin_gate(gate: Node, tex_path: String, center_pos: Vector2) -> void:
	if not is_instance_valid(gate) or not ResourceLoader.exists(tex_path):
		return
	for ch in gate.get_children():
		if ch is Polygon2D:
			(ch as Polygon2D).visible = false
	var spr := Sprite2D.new()
	spr.texture = load(tex_path)
	spr.position = center_pos
	spr.z_index = 2
	gate.add_child(spr)

static func _glow(parent: Node2D, pos: Vector2, glow_scale: Vector2, color: Color, z: int) -> void:
	if not ResourceLoader.exists(GLOW_TEX_PATH):
		return
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var spr := Sprite2D.new()
	spr.texture = load(GLOW_TEX_PATH)
	spr.position = pos
	spr.scale = glow_scale
	spr.modulate = color
	spr.material = mat
	spr.z_index = z
	parent.add_child(spr)

static func _spawn_animated_strip(parent: Node2D, path: String, fw: int, fh: int, row: int, cols: int, fps: float, pos: Vector2, z: int, tint: Color = Color.WHITE) -> void:
	if not ResourceLoader.exists(path):
		return
	var tex: Texture2D = load(path)
	var anim := AnimatedSprite2D.new()
	var sf := SpriteFrames.new()
	sf.add_animation("loop")
	sf.set_animation_speed("loop", fps)
	sf.set_animation_loop("loop", true)
	for c in range(cols):
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(c * fw, row * fh, fw, fh)
		sf.add_frame("loop", at)
	anim.sprite_frames = sf
	anim.position = pos
	anim.z_index = z
	anim.modulate = tint
	anim.play("loop")
	parent.add_child(anim)

static func _sprite(parent: Node2D, path: String, pos: Vector2, z: int, tint: Color = Color.WHITE) -> void:
	if not ResourceLoader.exists(path):
		return
	var spr := Sprite2D.new()
	spr.texture = load(path)
	spr.position = pos
	spr.z_index = z
	spr.modulate = tint
	parent.add_child(spr)

static func _sprite_region(parent: Node2D, path: String, region: Rect2, pos: Vector2, z: int) -> void:
	if not ResourceLoader.exists(path):
		return
	var spr := Sprite2D.new()
	spr.texture = load(path)
	spr.region_enabled = true
	spr.region_rect = region
	spr.position = pos
	spr.z_index = z
	parent.add_child(spr)

static func _spawn_npc(parent: Node2D, gender: String, pos: Vector2) -> void:
	var base := "res://art/packs/characters/"
	var layers: Array[String] = [base + "Character skin colors/" + gender + " Skin1.png"]
	if gender == "Male":
		layers.append_array([
			base + "Male Clothing/Pants.png",
			base + "Male Clothing/Blue Shirt v2.png",
			base + "Male Clothing/Boots.png",
			base + "Male Hair/Male Hair1.png",
		])
	else:
		layers.append_array([
			base + "Female Clothing/Skirt.png",
			base + "Female Clothing/Blue Corset v2.png",
			base + "Female Clothing/Boots.png",
			base + "Female Hair/Female Hair1.png",
		])
	var holder := Node2D.new()
	holder.position = pos
	holder.z_index = -1
	for layer_path: String in layers:
		if not ResourceLoader.exists(layer_path):
			continue
		var spr := Sprite2D.new()
		spr.texture = load(layer_path)
		spr.hframes = 10
		spr.vframes = 7
		spr.frame = 0
		holder.add_child(spr)
	parent.add_child(holder)
