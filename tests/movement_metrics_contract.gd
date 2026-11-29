extends SceneTree

var failures := 0

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	var ground := StaticBody2D.new()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10000, 80)
	collision.shape = shape
	ground.position = Vector2(0, 340)
	ground.add_child(collision)
	root.add_child(ground)
	var player = load("res://actors/player/player.gd").new()
	root.add_child(player)
	for mode in ["full", "short", "double"]:
		player.position = Vector2(100, 270)
		player.velocity = Vector2.ZERO
		for tick in range(45): await physics_frame
		var start: Vector2 = player.position
		var apex := 0.0
		var airborne := false
		var ticks := 0
		Input.action_press("right")
		Input.action_press("jump")
		for tick in range(180):
			await physics_frame
			ticks += 1
			apex = maxf(apex, start.y-player.position.y)
			if not player.is_on_floor(): airborne = true
			if mode == "short" and tick == 2: Input.action_release("jump")
			if mode == "double" and tick == 18: Input.action_release("jump")
			if mode == "double" and tick == 20: Input.action_press("jump")
			if airborne and player.is_on_floor(): break
		root.get_node("PlatformInput").release_actions()
		var reach: float = player.position.x-start.x
		if not airborne or not player.is_on_floor() or reach <= 0: failures += 1
		print("MOVEMENT_METRIC mode=",mode," apex_px=",snappedf(apex,0.1)," reach_px=",snappedf(reach,0.1)," airtime_s=",snappedf(float(ticks)/Engine.physics_ticks_per_second,0.001))
	print("MOVEMENT_METRICS_CONTRACT failures=", failures)
	quit(1 if failures else 0)
