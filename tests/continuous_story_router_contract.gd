extends SceneTree
const Router = preload("res://systems/continuous_story_router.gd")
var failures := 0

class FakeSequence extends RefCounted:
	var busy := false

class FakeWorld extends Node:
	var stories_enabled := true
	var story_sequence = FakeSequence.new()
	var player := Node2D.new()
	var flags: Dictionary = {}
	var played := ""
	func play_story(id: String) -> bool:
		played = id
		story_sequence.busy = true
		return true

func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	var router = Router.new()
	var scenes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/story_scenes.json")).scenes
	check(scenes.size()==15 and Router.TRIGGERS.size()==scenes.size(),"Trigger coverage must match all fifteen canonical IDs")
	for id: String in scenes:
		check(Router.TRIGGERS.has(id),"Missing canonical story trigger "+id)
		var trigger: Dictionary = Router.TRIGGERS[id]
		var flags: Dictionary = {}
		if not trigger.requires.is_empty():
			check(not router.available(id,flags),"Story bypassed mechanical prerequisite "+id)
		for requirement: String in trigger.requires: flags[requirement] = true
		check(router.available(id,flags),"Satisfied story not available "+id)
		check(router.nearest(trigger.at,flags,trigger.auto)==id,"Story not found at its authored trigger "+id)
		check(router.nearest(Vector2(-9999,-9999),flags,trigger.auto).is_empty(),"Remote story trigger "+id)
		flags[scenes[id].complete_flag] = true
		check(not router.available(id,flags),"Completed story can replay "+id)
	check(not router.available("S09",{}),"Unknown story alias must not be accepted")
	check(not router.available("DISTRESS_REFUGE",{"B06_DEFEATED":true}),"Boss defeat alone must not finish ending")
	check(not router.available("ECHO_REWIND",{"B04_DEFEATED":true}),"Keeper defeat alone must not collect relic")
	var world := FakeWorld.new()
	root.add_child(world)
	world.add_child(world.player)
	world.player.position = Router.TRIGGERS.GUILD_BRIEFING.at
	world.flags.INTRO_DONE = true
	check(router.try_play(world,false) and world.played=="GUILD_BRIEFING","Router must dispatch through world story runner")
	check(not router.try_play(world,false),"Busy sequence must not be interrupted")
	world.story_sequence.busy = false
	world.stories_enabled = false
	check(not router.try_play(world,false),"Disabled story mode must retain test opt-out")
	world.queue_free()
	print("CONTINUOUS_STORY_ROUTER_CONTRACT failures=",failures)
	quit(1 if failures else 0)
