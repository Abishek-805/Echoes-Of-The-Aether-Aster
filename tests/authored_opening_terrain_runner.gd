extends Node
var player: CharacterBody2D
var failures := 0
func _ready() -> void:
	get_tree().create_timer(90,true).timeout.connect(func(): get_tree().quit(1))
	call_deferred("run_checks")
func walk_to(x: float, jumping := false) -> void:
	var jump_ticks := 0
	for tick in range(900):
		if absf(player.position.x-x)<6: break
		Input.action_release("left" if player.position.x<x else "right")
		Input.action_press("right" if player.position.x<x else "left")
		if jumping and player.is_on_floor() and jump_ticks==0:
			Input.action_press("jump")
			jump_ticks = 12
		await get_tree().physics_frame
		if jump_ticks>0:
			jump_ticks-=1
			if jump_ticks==0: Input.action_release("jump")
	get_node("/root/PlatformInput").release_actions()
	if absf(player.position.x-x)>=8:
		failures += 1
		push_error("Unreachable terrain point "+str(x)+" at "+str(player.position))
func run_checks() -> void:
	add_child(load("res://world/authored/opening_terrain.tscn").instantiate())
	player = load("res://actors/player/player.gd").new()
	player.position = Vector2(100,280)
	player.spawn = player.position
	player.set_meta("fall_limit_y",700)
	add_child(player)
	for tick in range(30): await get_tree().physics_frame
	await walk_to(180)
	# Inputs climb the supported balcony stairs; no body relocation is used.
	await walk_to(250,true)
	for tick in range(30): await get_tree().physics_frame
	if player.position.y>245: failures += 1
	await walk_to(360,true)
	for tick in range(30): await get_tree().physics_frame
	if player.position.y>200: failures += 1
	await walk_to(1000)
	await walk_to(1080)
	for tick in range(45): await get_tree().physics_frame
	if player.position.y<390: failures += 1
	await walk_to(1620)
	for tick in range(30): await get_tree().physics_frame
	if player.position.y>300: failures += 1
	await walk_to(2150,true)
	await walk_to(2900,true)
	print("AUTHORED_OPENING_TERRAIN failures=",failures," at=",player.position)
	get_tree().quit(1 if failures else 0)
