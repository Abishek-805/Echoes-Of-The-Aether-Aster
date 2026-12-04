extends Node
const Helper = preload("res://tests/input_runner_helper.gd")
var world: Node2D
var failures := 0

func _ready() -> void:
	get_tree().create_timer(180,true).timeout.connect(func() -> void: get_tree().quit(1))
	call_deferred("run_checks")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label+" at="+str(world.player.position))

func walk(x: float, expected_y := 9999.0) -> void:
	check(await Helper.walk_to(get_tree(),world,x,24 if expected_y!=9999 else 9999,expected_y),"Could not walk to "+str(x))

func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless": return
	for tick in range(12): await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	picture.save_png("res://art/previews/"+name+".png")

func run_checks() -> void:
	world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	world.save_path = "user://test_r2_town_wilds.json"
	get_tree().root.add_child(world)
	for tick in range(30): await get_tree().physics_frame
	await walk(180,286)
	await capture("r2_town_street_input")
	await walk(685)
	Input.action_press("jump")
	await walk(640)
	Input.action_release("jump")
	await capture("r3_switchback_entry")
	for sx in [616,568,520,470,530,590,650]:
		Input.action_press("jump")
		await walk(sx)
		Input.action_release("jump")
		for tick in range(12): await get_tree().physics_frame
	await capture("r3_switchback_landing")
	await walk(800,46)
	await capture("r2_orphanage_roof_input")
	await walk(1100,158)
	Input.action_press("down")
	await Helper.press(get_tree(),"jump")
	Input.action_release("down")
	for tick in range(60): await get_tree().physics_frame
	check(world.player.position.y>360,"Drop must enter utility chamber")
	await capture("r2_town_utility_input")
	await walk(1560,286)
	await Helper.press(get_tree(),"interact")
	check(world.flags.get("BRIDGE_OPEN",false),"Actual valve must open bridge")
	await walk(2150)
	await capture("r2_wilds_bank_input")
	await walk(2220)
	Input.action_press("jump")
	await walk(2300)
	Input.action_release("jump")
	await walk(2590,158)
	await capture("r2_wilds_root_cache_input")
	# The lower stream route remains accessible with the bridge above it.
	await walk(2150)
	await walk(2050)
	Input.action_press("down")
	await Helper.press(get_tree(),"jump")
	Input.action_release("down")
	await walk(1900)
	await capture("r2_brook_return_input")
	await walk(1630)
	check(world.player.position.y<310,"Natural western bank must permit return")
	print("BENCHMARK_R2_TOWN_WILDS failures=",failures," at=",world.player.position)
	get_tree().quit(1 if failures else 0)
