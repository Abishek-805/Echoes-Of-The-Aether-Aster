extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var player = load("res://actors/player/player.gd").new()
	root.add_child(player)
	player.set_physics_process(false)
	player.max_hp = 180
	player.hp = 180
	player.damage_multiplier = 0.5
	player.immunity = 5
	player.spawn = Vector2(60, 200)
	player.position = Vector2(60, 700)
	player.set_meta("fall_limit_y", 900.0)
	player._physics_process(0.016)
	if player.position.y < 700:
		failures += 1
	player.position.y = 950
	player.heal_timer = 0.4
	player._physics_process(0.016)
	if player.position != player.spawn or player.hp != 180 or player.heal_timer != 0:
		failures += 1
	print("FALL_RECOVERY_CONTRACT failures=", failures)
	quit(1 if failures else 0)
