extends SceneTree

var failures: int = 0

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	var player: CharacterBody2D = load("res://actors/player/player.gd").new()
	root.add_child(player)
	player.set_physics_process(false)
	player.hp = 45.0
	check(player.begin_heal(), "Injured player should begin healing")
	player._physics_process(0.2)
	var remaining: float = player.heal_timer
	check(not player.begin_heal() and player.heal_timer == remaining, "Repeated heal must not restart charge")
	player.shot_timer = 0.0
	var energy: float = player.energy
	check(not player.try_fire() and player.energy == energy, "Fire cannot bypass healing lock")
	for tick in range(40):
		player._physics_process(1.0 / 60.0)
	check(player.hp == 75.0 and player.heal_charges == 2, "Completed heal must spend exactly one charge and restore 30 HP")
	check(player.begin_heal(), "Another charge should be usable after completion")
	player.damage(10)
	check(player.heal_timer == 0.0 and player.heal_charges == 2, "Damage interrupts healing without spending charge")
	player.hp = player.max_hp
	check(not player.begin_heal(), "Full health must not consume healing")
	player.hp = 50.0
	player.heal_charges = 0
	check(not player.begin_heal(), "Empty healing supply must not activate")
	player.heal_charges = 1
	player.dodge_timer = 0.2
	check(not player.begin_heal(), "Dodge and healing cannot start together")
	player.dodge_timer = 0.0
	player.blade_timer = 0.2
	check(not player.begin_heal(), "Blade recovery and healing cannot start together")
	player.blade_timer = 0.0
	player.rewind.playing = true
	check(not player.begin_heal(), "Rewind and healing cannot start together")
	player.shot_timer = 0.0
	energy = player.energy
	check(not player.try_fire() and player.energy == energy, "Rewind must reject direct firing without energy debit")
	player.rewind.playing = false
	player.hp = 0.0
	check(not player.try_fire(), "Dead player cannot fire")
	player.hp = 50.0
	player.immunity = 0.0
	player.died.connect(func() -> void:
		player.hp = 70.0
		player.energy = 55.0
		player.position = Vector2(120, 200))
	player.damage(1000.0)
	check(player.hp == 70.0 and player.energy == 55.0 and player.position == Vector2(120, 200), "Death fallback must respect world checkpoint restoration")
	print("HEALING_CONTRACT failures=", failures)
	quit(1 if failures else 0)
