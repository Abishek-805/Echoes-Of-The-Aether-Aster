extends SceneTree
var failures := 0
const PATH := "user://continuous_resources_contract.json"
func check(ok: bool, text: String) -> void:
	if not ok:
		failures += 1
		push_error(text)
func _initialize() -> void:
	call_deferred("run_checks")
func run_checks() -> void:
	var game = load("res://world/continuous_opening.tscn").instantiate()
	game.stories_enabled = false
	game.persistence_enabled = false
	game.combat_enabled = false
	root.add_child(game)
	await process_frame
	game.player.set_physics_process(false)
	game.player.hp = 67
	game.player.energy = 17
	game.player.heal_charges = 1
	game.player.heat = 100
	game.player.overheated = true
	game.player.since_shot = 0.1
	game.campaign_state.owned.append("WPN01")
	game.campaign_state.materials.alloy = 7
	game.campaign_state.flags.BRIEFED = true
	game.persistence_enabled = true
	check(game.save_progress(PATH) == OK,"Resource snapshot saves")
	game.player.hp = 100
	game.player.energy = 100
	game.player.heat = 0
	check(game.load_progress(PATH),"Resource snapshot reloads")
	check(game.player.hp == 67 and game.player.energy == 17 and game.player.heal_charges == 1,"Reload must not replenish combat resources")
	check(game.player.heat == 100 and game.player.overheated,"Reload must preserve thermal lock")
	check(game.campaign_state.owned.has("WPN01") and game.campaign_state.materials.alloy == 7 and game.campaign_state.flags.BRIEFED,"Inventory and story state survive")
	var store = load("res://systems/slice_save.gd")
	var data: Dictionary = store.read_state(PATH)
	data.campaign.energy = -1
	store.write_state(data,PATH)
	check(game.load_progress(PATH) and game.player.energy == 17,"Invalid resource snapshot falls back to valid backup")
	DirAccess.remove_absolute(PATH+".backup")
	game.player.energy = 9
	check(not game.load_progress(PATH) and game.player.energy == 9,"Invalid snapshot must not partially restore")
	var legacy := {"checkpoint":"TOW-MEM","discovered":{},"flow_restored":false,"day_seconds":480,"pending_echo":{},"released_echoes":{}}
	store.write_state(legacy,PATH)
	check(game.load_progress(PATH) and game.player.energy == 60,"Legacy pilot migrates to canonical initial resources")
	DirAccess.remove_absolute(PATH)
	DirAccess.remove_absolute(PATH+".backup")
	print("CONTINUOUS_RESOURCES_CONTRACT failures=",failures)
	quit(1 if failures else 0)

