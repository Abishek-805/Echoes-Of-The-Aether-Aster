extends Node2D
var player: CharacterBody2D
var failures := 0
func _ready() -> void:
	call_deferred("run_checks")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message+" at="+str(player.position))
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
func run_checks() -> void:
	if "--production" in OS.get_cmdline_user_args():
		var world = load("res://world/continuous_world.tscn").instantiate()
		world.persistence_enabled = false
		world.stories_enabled = false
		add_child(world)
		player = world.player
	else:
		preload("res://world/authored/skyhunt_r2.gd").build(self)
		player = load("res://actors/player/player.gd").new()
		add_child(player)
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
	await capture("skyhunt_r2_observation")
	await walk(4290,true)
	check(player.position.y < 0,"Observation deck must connect to canopy exit")
	if "--capture" in OS.get_cmdline_user_args():
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://art/previews/skyhunt_r2_runtime.png")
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

func capture(label: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args(): return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://art/previews/"+label+".png")
