extends SceneTree
var failures := 0
func check(ok: bool) -> void:
	if not ok: failures += 1
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var game = load("res://world/campaign.tscn").instantiate()
	game.persistence_enabled = false
	game.stories_enabled = false
	root.add_child(game)
	game.load_room("TOW04")
	game.player.position.x = 90
	game.state.owned.append("WPN01")
	check(game.equip_primary("WPN01"))
	check(not game.equip_primary("WPN02"))
	game.state.materials.alloy = 8
	check(not game.craft_upgrade("BP01"))
	game.state.collected.BP01 = true
	check(game.craft_upgrade("BP01"))
	check(game.state.materials.alloy == 4)
	var cooling: float = game.player.weapon_cooling
	game.player.shot_timer = 0.1
	game.player.heat = 65
	game.apply_upgrades(false)
	game.apply_upgrades(false)
	check(is_equal_approx(game.player.weapon_cooling,cooling))
	check(game.player.heat == 65 and is_equal_approx(game.player.shot_timer,0.1))
	check(not game.craft_upgrade("BP01") and game.state.materials.alloy == 4)
	game.state.collected.BP02 = true
	check(not game.craft_upgrade("BP02"))
	game.state.materials.biological = 3
	game.player.position.x = 300
	check(not game.craft_upgrade("BP02"))
	game.load_room("OUT01")
	game.player.position.x = 90
	check(not game.craft_upgrade("BP02"))
	game.load_room("OUT02")
	game.player.position.x = 300
	check(not game.equip_primary("RIF01") and game.player.weapon_id == "WPN01")
	print("CRAFTING_CONTRACT failures=",failures)
	quit(1 if failures else 0)
