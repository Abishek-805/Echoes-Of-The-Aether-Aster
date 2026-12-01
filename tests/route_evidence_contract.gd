extends SceneTree

const Routes = preload("res://tests/routes_runner_base.gd")
var failures := 0

class ProbeWorld extends Node2D:
	var player: CharacterBody2D
	var flags: Dictionary = {"OPEN":true}

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	var world := ProbeWorld.new()
	root.add_child(world)
	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(0,340)
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(10000,80)
	shape.shape = rect
	floor_body.add_child(shape)
	world.add_child(floor_body)
	world.player = load("res://actors/player/player.gd").new()
	world.add_child(world.player)
	world.player.position = Vector2(100,260)
	var probe := Routes.new()
	probe.world = world
	root.add_child(probe)
	probe.set_physics_process(false)
	for tick in range(45): await physics_frame
	var start := world.player.position
	probe._physics_process(1.0/60.0)
	Input.action_press("right")
	for tick in range(70):
		await physics_frame
		probe._physics_process(1.0/60.0)
	Input.action_release("right")
	var end := world.player.position
	var samples: Array[Dictionary] = probe._route_samples.duplicate(true)
	check(Routes.assess_route(samples,start,end,["OPEN"]).ok,"Real continuous walking must provide route evidence")
	check(Routes.assess_route(samples,start,end,["OPEN"],"traverse",[samples[int(samples.size()/2)].at]).ok,"Observed intermediate waypoint should pass")
	check(not Routes.assess_route(samples,start,end,["MISSING"]).ok,"End-state flags cannot replace a missing prerequisite")
	var late_flag: Array[Dictionary] = samples.duplicate(true)
	for sample: Dictionary in late_flag: sample.flags.OPEN = false
	late_flag[-1].flags.OPEN = true
	check(not Routes.assess_route(late_flag,start,end,["OPEN"]).ok,"Prerequisites granted at destination cannot validate the preceding route")
	check(not Routes.assess_route(samples,start,end,[],"traverse",[],200).ok,"Broad historical tolerance must be rejected")
	check(not Routes.assess_route(samples,start,end,["OPEN"],"jump").ok,"Walking cannot prove a jump route")
	check(not Routes.assess_route(samples,start,end,["OPEN"],"traverse",[Vector2(900,0)]).ok,"Missing intermediate waypoint must fail")
	var stale: Array[Dictionary] = samples.duplicate(true)
	stale.append({"at":Vector2(900,0),"frame":int(samples[-1].frame)+1,"epoch":0,"flags":{"OPEN":true}})
	check(not Routes.assess_route(stale,start,end,["OPEN"]).ok,"An earlier endpoint visit must not prove the current interval")
	var reset: Array[Dictionary] = samples.duplicate(true)
	for index in range(reset.size()/2,reset.size()): reset[index].epoch = 1
	check(not Routes.assess_route(reset,start,end,["OPEN"]).ok,"Respawn inside a route interval must fail")
	world.player.position += Vector2(400,0)
	probe._physics_process(1.0/60.0)
	check(probe._motion_epoch == 1,"Observer must detect a nonphysics teleport")
	# A separate route may only use its own samples, not a completed earlier path.
	check(not Routes.assess_route(samples.slice(samples.size()-3),start,end,["OPEN"]).ok,"Unrelated old movement must not satisfy a later interval")
	probe.queue_free()
	world.queue_free()
	print("ROUTE_EVIDENCE_CONTRACT failures=",failures)
	quit(1 if failures else 0)
