extends Node2D

var game: Node2D
var id: String
var puzzle: Dictionary
var positions := [Vector2(175,282),Vector2(320,282),Vector2(490,282)]
var values: Array[int] = [0,0,0]
var progress: int = 0
var labels: Array[Label] = []

func _ready() -> void:
	for index in range(3):
		var label := Label.new()
		label.position = positions[index]+Vector2(-62,-80)
		label.size = Vector2(124,66)
		label.add_theme_font_size_override("font_size",10)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(label)
		labels.append(label)
	refresh()

func captions() -> Array:
	match id:
		"M02","M08","M15": return ["Source diverter\n"+["Disconnected","Service relay"][values[0]],"Relay coupling\n"+["Disconnected","Receiver"][values[1]],"Receiver latch\nTEST"]
		"M03": return ["Split trail tag\nSTART","Boot-scuffed turn\nFOLLOW","Covered blind\nARRIVE"]
		"M04": return ["Map frame\n"+["Loose","Pack origin"][values[0]],"Sight pin\n"+["Rock","Bell"][values[1]],"Survey clamp\nLOCK"]
		"M05": return ["Pressure valve\n"+["Shut","Open"][values[0]],"Spillway diverter\n"+["Sealed channel","Hunter drain"][values[1]],"Return sluice\nTEST"]
		"M09": return ["Relic row register\nREAD","Custody seal\nREAD","Index imprint\nRECORD"]
		"M10": return ["Split crystal A\nTRACE","Split crystal B\nTRACE","Loop anchor\nLINK"]
		"M11": return ["Present source\n"+["Off","On"][values[0]],"Receiver coupling\n"+["Absent relay","Direct source"][values[1]],"Diagnostic\nSCAN"]
		"M13": return ["Overflow isolator\n"+["Full storage","Safe line"][values[0]],"Return valve\n"+["Shut","Open"][values[1]],"Pressure gauge\nVERIFY"]
	return ["Service socket","Coupling","Receiver"]

func use_nearby() -> bool:
	for index in range(3):
		if game.player.position.distance_to(positions[index]) <= 34:
			operate(index)
			return true
	return false

func operate(index: int) -> void:
	if game.state.flags.get(puzzle.flag,false):
		game.hint.text = str(puzzle.title)+" is recorded."
		return
	if not game.state.allowed(str(puzzle.get("requires",""))):
		game.hint.text = "No restored pressure reaches this mechanism yet."
		return
	var complete := false
	if id in ["M03","M09","M10"]:
		if index == progress:
			progress += 1
			complete = progress == 3
		else:
			progress = 0
			game.hint.text = "The local trace resets. Follow the trail marks, custody order or paired fractures."
	else:
		if index < 2:
			values[index] = 1-values[index]
		else:
			complete = values[0] == 1 and values[1] == 1
			if not complete:
				game.hint.text = "Receiver verification failed. Compare the physical connections with the field evidence; no energy was spent."
	if complete:
		game.state.flags[puzzle.flag] = true
		game.refresh_collectibles()
		game.commit()
		game.hint.text = str(puzzle.title)+" complete. The cache or return route is now available."
	refresh()

func refresh() -> void:
	var names := captions()
	for index in range(3):
		labels[index].text = str(names[index])+("\nCOMPLETE" if game.state.flags.get(puzzle.flag,false) else ("\nTRACED" if index<progress else ""))
	queue_redraw()

func _draw() -> void:
	for index in range(3):
		draw_rect(Rect2(positions[index]-Vector2(13,12),Vector2(26,30)),Color("56cdc4") if values[index] == 1 or index<progress else Color("c5a572"),false,3)
	for index in range(2):
		draw_line(positions[index]-Vector2(0,25),positions[index+1]-Vector2(0,25),Color("56cdc4") if values[index] == 1 or index<progress else Color("53606b"),3)
