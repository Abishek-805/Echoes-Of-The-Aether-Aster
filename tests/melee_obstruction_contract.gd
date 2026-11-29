extends SceneTree
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var game = load("res://world/campaign.tscn").instantiate()
	game.persistence_enabled = false
	game.stories_enabled = false
	root.add_child(game)
	game.load_room("OUT02")
	game.player.set_physics_process(false)
	var enemy = game.actors[0]
	enemy.set_physics_process(false)
	game.player.position = Vector2(100,200)
	enemy.position = Vector2(160,200)
	game.make_floor(Vector2(130,200),Vector2(10,100))
	await physics_frame
	await physics_frame
	var hp: float = enemy.hp
	game.melee(game.player.position,1)
	var failures := 0
	if enemy.hp != hp: failures += 1
	game.player.position = Vector2(145,200)
	game.melee(game.player.position,1)
	if enemy.hp != hp-18: failures += 1
	print("MELEE_OBSTRUCTION_CONTRACT failures=",failures)
	quit(1 if failures else 0)
