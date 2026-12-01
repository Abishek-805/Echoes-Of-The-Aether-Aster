extends Node2D
var player: CharacterBody2D
var world
var failures := 0
func _ready() -> void:
	call_deferred("run_checks")
func check(ok: bool, message: String) -> bool:
	if not ok:
		failures += 1
		push_error(message+" at="+str(player.position))
	return ok
func walk(x: float, jumping := false) -> void:
	for tick in range(500):
		if absf(player.position.x-x)<4: break
		Input.action_release("left" if player.position.x<x else "right")
		Input.action_press("right" if player.position.x<x else "left")
		if jumping and player.is_on_floor() and tick%25==0: Input.action_press("jump")
		if tick%25==15: Input.action_release("jump")
		await get_tree().physics_frame
	get_node("/root/PlatformInput").release_actions()
	for tick in range(8): await get_tree().physics_frame
	check(absf(player.position.x-x)<16,"Could not reach stair landing")

func jump_onto_left(approach_x: float, landing_x: float, max_y: float) -> bool:
	await walk(approach_x)
	Input.action_press("left")
	Input.action_press("jump")
	for _tick in range(42):
		await get_tree().physics_frame
		if player.position.x <= landing_x and player.is_on_floor() and player.position.y <= max_y: break
	Input.action_release("jump")
	Input.action_release("left")
	for _settle in range(10): await get_tree().physics_frame
	return check(player.position.x <= landing_x + 20.0 and player.position.y <= max_y + 20.0,"Left jump did not land on the upper canopy")

func jump_onto_right(approach_x: float, landing_x: float, max_y: float) -> bool:
	await walk(approach_x)
	Input.action_press("right")
	Input.action_press("jump")
	for _tick in range(42):
		await get_tree().physics_frame
		if player.position.x >= landing_x and player.is_on_floor() and player.position.y <= max_y: break
	Input.action_release("jump")
	Input.action_release("right")
	for _settle in range(10): await get_tree().physics_frame
	return check(player.position.x >= landing_x - 20.0 and player.position.y <= max_y + 20.0,"Right jump did not land on the observation deck")
func run_checks() -> void:
	world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	add_child(world)
	player = world.player
	player.position = Vector2(3920,282)
	player.spawn = player.position
	var camera := Camera2D.new()
	player.add_child(camera)
	camera.make_current()
	for tick in range(30): await get_tree().physics_frame
	for landing in [[4144,208],[3936,112],[4144,16],[3936,-80]]:
		await walk(landing[0],true)
		check(player.position.y+18 <= landing[1]+16,"Stair flight did not reach floor")
		if landing[1] == 112: await capture("skyhunt_r2_interior")
	await walk(4060)
	check(player.position.y < -85,"Observation deck must be physically reachable")
	await press("interact")
	check(world.flags.get("OWN_WPN01",false),"Physical observation-deck interaction must award WPN01")
	check(player.weapon_id == "WPN01","WPN01 pickup must equip the new weapon")
	await get_tree().create_timer(0.15).timeout
	Input.action_press("aim_right")
	Input.action_press("fire")
	var starting_heat: float = player.heat
	for _tick in range(60): await get_tree().physics_frame
	Input.action_release("fire")
	Input.action_release("aim_right")
	check(player.heat > starting_heat or not world.projectiles.is_empty(),"WPN01 must fire from stored Echo Energy")
	await capture("skyhunt_r2_observation")
	await walk(4290,true)
	check(player.position.y < 0,"Observation deck must connect to canopy exit")
	if "--capture" in OS.get_cmdline_user_args():
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://art/previews/skyhunt_r2_runtime.png")
	await walk(4060,true)
	if not await jump_onto_left(3920.0,3810.0,-68.0): failures += 1
	await walk(3100,true)
	await press("interact")
	check(world.flags.get("GOT_SHD02",false) and player.max_hp >= 120.0,"Physical canopy route must collect SHD02 (+20 Max HP)")
	if not await jump_onto_right(3810.0,3930.0,-68.0): failures += 1
	await walk(4060,true)
	for drop in range(10):
		if player.position.y > 260: break
		Input.action_press("down")
		Input.action_press("jump")
		for tick in range(2): await get_tree().physics_frame
		Input.action_release("jump")
		for tick in range(45): await get_tree().physics_frame
		Input.action_release("down")
	check(player.position.y > 260,"Tower stairs must provide an intentional lower return route")
	await walk(4240)
	check(absf(player.position.y-282)<12,"Warp courtyard must remain reachable from tower return")
	print("SKYHUNT_R2 failures=",failures)
	get_tree().quit(1 if failures else 0)

func press(action: String) -> void:
	await preload("res://tests/input_runner_helper.gd").press(get_tree(),action)

func capture(label: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args(): return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://art/previews/"+label+".png")
