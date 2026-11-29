extends SceneTree

var failures: int = 0

func check(ok: bool, msg: String) -> void:
	if not ok:
		failures += 1
		push_error(msg)

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	if root.get_node_or_null("PlatformInput") == null:
		var pi: Node = load("res://systems/platform_input.gd").new()
		pi.name = "PlatformInput"
		root.add_child(pi)
	if root.get_node_or_null("GameFeel") == null:
		var gf: Node = load("res://systems/game_feel.gd").new()
		gf.name = "GameFeel"
		root.add_child(gf)

	var packed := load("res://world/continuous_world.tscn") as PackedScene
	var world: Node2D = packed.instantiate()
	world.persistence_enabled = false
	root.add_child(world)
	await physics_frame
	await physics_frame

	check(world.solid_tiles.get_used_cells().size() > 500, "Solid TileMapLayer must be populated")
	check(world.oneway_tiles.get_used_cells().size() > 30, "One-way TileMapLayer must be populated")
	check(world.actors.size() >= 6, "Continuous world must spawn enemies and bosses")

	var p: CharacterBody2D = world.player
	for _i in range(40):
		await physics_frame
	check(p.is_on_floor(), "Aster must land on Guild Town solid tiles")

	# Verify directional pogo bounce off the first Brook Crossing Pogo Crystal
	var crystal_pos: Vector2 = world.pogo_crystals[0]["pos"]
	p.position = crystal_pos + Vector2(0.0, -24.0)
	p.velocity = Vector2(0.0, 40.0)
	await physics_frame
	Input.action_press("down")
	Input.action_press("melee")
	var bounced := false
	for _f in range(3):
		await physics_frame
		if p.velocity.y < -250.0:
			bounced = true
			break
	Input.action_release("melee")
	Input.action_release("down")
	check(bounced, "Down-slash on Pogo Crystal must bounce Aster upward; vy=%s" % p.velocity.y)

	# Verify Sanctuary Bench rest & bridge valve interaction
	p.hp = 50.0
	p.heal_charges = 1
	p.position = world.LANDMARKS["TOW-MEM"]["pos"]
	await physics_frame
	world._interact()
	check(p.hp == p.max_hp and p.heal_charges == 3, "Sanctuary Bench must restore HP and heal charges")

	p.position = Vector2(1560.0, 282.0)
	await physics_frame
	world._interact()
	check(world.flags.get("BRIDGE_OPEN", false), "Brook Bridge valve must open bridge and maintenance gate")

	print("CONTINUOUS_WORLD_CONTRACT failures=", failures)
	quit(1 if failures else 0)
