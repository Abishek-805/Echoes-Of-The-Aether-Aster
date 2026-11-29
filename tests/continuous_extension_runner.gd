extends Node
var game: Node2D
var failures := 0
const PATH := "user://continuous_extension_test.json"
func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
func _ready() -> void:
	get_tree().create_timer(100).timeout.connect(func() -> void: get_tree().quit(1))
	call_deferred("run_checks")
func walk(x: float) -> void:
	var action := "right" if x > game.player.position.x else "left"
	Input.action_press(action)
	for frame in range(900):
		await get_tree().physics_frame
		if absf(game.player.position.x-x) < 4:
			break
	Input.action_release(action)
	check(absf(game.player.position.x-x)<6,"Walk failed toward %s at %s" % [x,game.player.position])
func jump(x: float) -> void:
	Input.action_press("jump")
	await walk(x)
	for frame in range(70):
		await get_tree().physics_frame
		if game.player.is_on_floor():
			break
	Input.action_release("jump")
	await get_tree().physics_frame
	check(game.player.is_on_floor(),"Must land on authored cliff terrace")
func run_checks() -> void:
	game = load("res://world/continuous_opening.tscn").instantiate()
	game.stories_enabled = false
	game.persistence_enabled = false
	game.combat_enabled = false
	add_child(game)
	game.player.position = game.POINTS["OUT-AQUA"][0]
	for frame in range(30):
		await get_tree().physics_frame
	var identity: int = game.player.get_instance_id()
	await walk(3475)
	await jump(3560)
	await walk(3825)
	await jump(3920)
	await walk(4800)
	Input.action_press("interact")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("interact")
	check(game.warp_occurred and game.checkpoint=="CAM-SHELTER","Warp and safe camp checkpoint must persist")
	check(game.discovered.has("HUN-TOWER") and game.discovered.has("CAM-SHELTER"),"Cliff landmarks must be physically discovered")
	game.persistence_enabled = true
	check(game.save_progress(PATH)==OK,"Extension progress must save")
	game.persistence_enabled = false
	game.warp_occurred = false
	check(game.load_progress(PATH) and game.warp_occurred,"Warp must survive checkpoint reload")
	await walk(4425)
	await jump(4320)
	await walk(4175)
	await jump(4080)
	await walk(3380)
	check(game.player.get_instance_id()==identity,"Region crossing must retain player")
	Input.action_press("left")
	for frame in range(120):
		await get_tree().physics_frame
	Input.action_release("left")
	check(game.player.position.x>3210,"Warp surface cut must prevent return to town")
	for suffix in ["", ".tmp", ".backup"]:
		DirAccess.remove_absolute(PATH+suffix)
	print("CONTINUOUS_EXTENSION failures=",failures)
	get_tree().quit(1 if failures else 0)
