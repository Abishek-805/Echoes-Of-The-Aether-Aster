extends Node2D

var game: Node2D
var pins: Array[int] = [2,2,0]
var sequence: Array[int] = []
var survey_gate: StaticBody2D
var sluice_bridge: StaticBody2D
var labels: Array[Label] = []
const PIN_POS := [Vector2(5150,282),Vector2(5350,282),Vector2(5550,282)]
const CONDUCTORS := [Vector2(6100,282),Vector2(6340,282),Vector2(6580,282)]

func _ready() -> void:
	game.solid(Rect2(5400,300,1400,80))
	game.solid(Rect2(6800,360,240,40))
	game.solid(Rect2(6800,330,48,30))
	game.solid(Rect2(6992,330,48,30))
	game.solid(Rect2(7040,300,560,80))
	game.solid(Rect2(7600,-180,32,600))
	survey_gate = game.solid(Rect2(5800,-150,20,450))
	sluice_bridge = game.solid(Rect2(6800,300,240,12))
	for at: Vector2 in PIN_POS + CONDUCTORS:
		var label := Label.new()
		label.position = at+Vector2(-65,-90)
		label.add_theme_font_size_override("font_size",10)
		add_child(label)
		labels.append(label)
	refresh()

func _process(_dt: float) -> void:
	refresh()
	if get_tree().paused or not is_instance_valid(game.player): return
	if Input.is_action_just_pressed("interact"):
		for index in range(3):
			if game.player.position.distance_to(PIN_POS[index])<35:
				if not game.campaign_state.flags.get("MAP_ALIGNED",false):
					pins[index] = (pins[index]+1)%3
					if pins == [0,1,2]:
						game.campaign_state.flags.MAP_ALIGNED = true
						game.save_progress()
				return
			if game.player.position.distance_to(CONDUCTORS[index])<35:
				if game.campaign_state.flags.get("SLUICE_OPEN",false): return
				if not game.campaign_state.flags.get("MAP_ALIGNED",false): return
				var expected: Array[int] = [0,1,2]
				if index != expected[sequence.size()]:
					sequence.clear()
				else:
					sequence.append(index)
					if sequence.size()==3:
						game.campaign_state.flags.SLUICE_OPEN = true
						game.save_progress()
				return

func refresh() -> void:
	var aligned: bool = game.campaign_state.flags.get("MAP_ALIGNED",false)
	var open: bool = game.campaign_state.flags.get("SLUICE_OPEN",false)
	survey_gate.visible = not aligned
	survey_gate.get_child(0).set_deferred("disabled",aligned)
	sluice_bridge.visible = open
	sluice_bridge.get_child(0).set_deferred("disabled",not open)
	for index in range(3):
		labels[index].text = ["Bell pin: EAST","Rock pin: WEST","Camp pin: ORIGIN"][index]+"\nE rotate: "+["East","West","Origin"][pins[index]]+("\nALIGNED" if aligned else "")
		labels[index+3].text = ["Root Arch · FIRST","Hanging Bell · SECOND","Split Stone · LAST"][index]+"\nE connect"+("\nFLOW RESTORED" if open else " · %d/3" % sequence.size())
