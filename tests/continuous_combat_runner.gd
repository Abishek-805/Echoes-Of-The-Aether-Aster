extends Node
var failures := 0
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func _ready() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var game = load("res://world/continuous_opening.tscn").instantiate()
	game.stories_enabled = false
	game.persistence_enabled = false
	add_child(game)
	for frame in range(30): await get_tree().physics_frame
	check(game.player.hp == 100, "Distant enemy cannot damage town player")
	game.player.position = Vector2(2440,282)
	PlatformInput.pointer_aim = false
	game.player.facing = 1
	Input.action_press("fire")
	for frame in range(180):
		await get_tree().physics_frame
		if not is_instance_valid(game.enemy): break
	Input.action_release("fire")
	check(not game.pending_echo.is_empty(), "Live ray combat must leave physical Echo")
	check(game.released_echoes.is_empty(), "Defeat alone cannot release Echo")
	game.persistence_enabled = true
	var path := "user://continuous_combat_test.json"
	check(game.save_progress(path) == OK, "Pending drop must save")
	check(game.load_progress(path), "Pending drop must reload")
	check(not is_instance_valid(game.enemy), "Pending drop prevents enemy duplication")
	game.persistence_enabled = false
	game.player.position = Vector2(game.pending_echo.x-30,282)
	var before: float = game.player.energy
	Input.action_press("interact")
	for frame in range(3): await get_tree().physics_frame
	Input.action_release("interact")
	check(game.player.energy > before and game.released_echoes.has(game.ENEMY_TOKEN), "Proximity release credits energy")
	check(game.pending_echo.is_empty(), "Released drop leaves pending ledger")
	game.persistence_enabled = true
	game.save_progress(path)
	check(game.load_progress(path), "Released ledger must reload")
	check(not is_instance_valid(game.enemy) and game.pending_echo.is_empty(), "Reload cannot duplicate reward")
	game.persistence_enabled = false
	game.released_echoes.clear()
	game.spawn_enemy()
	game.player.position = Vector2(2565,282)
	game.player.energy = 0.0
	game.player.facing = 1.0
	Input.action_press("melee")
	for frame in range(3): await get_tree().physics_frame
	Input.action_release("melee")
	check(is_instance_valid(game.enemy) and game.enemy.hp == 12.0, "Zero energy blade must hit live enemy")
	game.checkpoint = "OUT-TRAIL"
	game.player.immunity = 0.0
	game.player.damage(1000)
	check(game.player.position.distance_to(game.POINTS["OUT-TRAIL"][0]) < 1, "Death restores geographic checkpoint")
	check(game.player.heal_charges == 3 and is_instance_valid(game.enemy) and game.enemy.hp == 30.0, "Death resets healing and unfinished encounter")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(path+".bak")
	print("CONTINUOUS_COMBAT failures=", failures)
	get_tree().quit(1 if failures else 0)
