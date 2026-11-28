extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var target := CharacterBody2D.new()
	target.position = Vector2(100, 100)
	root.add_child(target)
	var enemy = load("res://actors/enemies/forager.gd").new()
	enemy.target = target
	enemy.position = Vector2(20, 100)
	root.add_child(enemy)
	enemy.set_physics_process(false)
	var wall := StaticBody2D.new()
	wall.position = Vector2(60, 100)
	var collider := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 100)
	collider.shape = shape
	wall.add_child(collider)
	root.add_child(wall)
	await physics_frame
	await physics_frame
	if enemy.sees_target(): failures += 1
	enemy._physics_process(0.016)
	if enemy.state != "patrol": failures += 1
	wall.position.y = 300
	await physics_frame
	await physics_frame
	if not enemy.sees_target(): failures += 1
	enemy._physics_process(0.016)
	if enemy.state != "approach": failures += 1
	var defeats: Array[int] = [0]
	enemy.defeated.connect(func(_token: String, _at: Vector2) -> void: defeats[0] += 1)
	enemy.hit(100)
	enemy.hit(100)
	if defeats[0] != 1: failures += 1
	print("FORAGER_SIGHT_CONTRACT failures=", failures)
	quit(1 if failures else 0)
