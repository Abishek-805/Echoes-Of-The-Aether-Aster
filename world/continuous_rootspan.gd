extends Node2D

var game: Node2D
var values: Array[int] = [0,2]
var bridge: StaticBody2D
var labels: Array[Label] = []
const DEVICES := [Vector2(10600,250),Vector2(10800,250),Vector2(11000,250)]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	# The canopy follows stepped living roots above a recoverable water basin.
	for rect in [Rect2(8800,300,200,100),Rect2(9000,268,200,132),Rect2(9200,236,400,164),Rect2(9600,268,200,132),Rect2(9800,300,600,100),Rect2(10400,268,800,132),Rect2(11200,360,240,40),Rect2(11440,268,560,132)]:
		game.solid(rect)
	# A fallen player can climb back to the Works bank without using the circuit.
	for step in range(3):
		game.solid(Rect2(11200+step*32,300+step*20,32,60))
		game.solid(Rect2(11408-step*32,300+step*20,32,60))
	bridge = game.solid(Rect2(11200,268,240,12))
	game.solid(Rect2(12000,-180,32,600))
	# Visible secondary roots provide a non-mandatory canopy return shelf.
	for step in range(4):
		game.solid(Rect2(9740+step*100,236-step*16,100,10),true)
	for index in range(3):
		var label := Label.new()
		label.position = DEVICES[index]+Vector2(-65,-75)
		label.add_theme_font_size_override("font_size",10)
		add_child(label)
		labels.append(label)
	refresh()

func _process(_dt: float) -> void:
	refresh()
	if not Input.is_action_just_pressed("interact"): return
	for index in range(3):
		if game.player.position.distance_to(DEVICES[index]) > 34: continue
		if game.campaign_state.flags.get("WORKS_POWER",false): return
		if index < 2:
			values[index] = (values[index]+1)%3
		elif values == [1,0]:
			game.campaign_state.flags.WORKS_POWER = true
			game.save_progress()
		else:
			labels[2].text = "Receiver disconnected\nTrace the service cables"
		return

func refresh() -> void:
	var powered: bool = game.campaign_state.flags.get("WORKS_POWER",false)
	bridge.visible = powered
	bridge.get_child(0).set_deferred("disabled",not powered)
	labels[0].text = "Source diverter · E rotate\n"+["Archive (isolated)","Service relay","Disconnected"][values[0]]
	labels[1].text = "Relay diverter · E rotate\n"+["Footbridge receiver","Archive (isolated)","Disconnected"][values[1]]
	labels[2].text = "Receiver · E verify\n"+("WORKS POWERED" if powered else "Bridge motor offline")
	queue_redraw()

func _draw() -> void:
	for index in range(2):
		var lit: bool = values[0]==1 and (index==0 or values[1]==0)
		draw_line(DEVICES[index]-Vector2(0,30),DEVICES[index+1]-Vector2(0,30),Color("56cdc4") if lit else Color("53606b"),4)
	for point: Vector2 in DEVICES:
		draw_rect(Rect2(point-Vector2(12,15),Vector2(24,30)),Color("c5a572"),false,3)
