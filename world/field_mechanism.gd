extends Node2D

var game: Node2D
var puzzle: Dictionary
var values: Array[int] = [2,2,0]
var plates: Array[int] = []
var labels: Array[Label] = []
const LOCATIONS := [Vector2(155,282),Vector2(320,282),Vector2(490,282)]

func _ready() -> void:
	var ids := {"CAM03":"P02","REL02":"P03","SUR02":"P04","WAR02":"P05","RES02":"P06","REW01":"P07"}
	for item: Dictionary in game.db.puzzles:
		if item.id == ids[game.current]:
			puzzle = item
	if puzzle.id == "P06":
		values = [0,0,1]
	elif puzzle.id == "P07":
		values = [1,1,0]
	for index in range(3):
		var label := Label.new()
		label.position = LOCATIONS[index]+Vector2(-65,-65)
		label.size = Vector2(130,50)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",10)
		add_child(label)
		labels.append(label)
	refresh()

func solved() -> bool:
	return game.state.flags.get(puzzle.flag,false)

func refresh() -> void:
	for index in range(3):
		var text: String
		if puzzle.id == "P02":
			text = ["Bell pin","Rock pin","Camp arch pin"][index]+"\n"+["East","West","Camp origin"][values[index]]
		elif puzzle.id == "P03":
			text = (["Source diverter\n"+["Archive (blocked)","Service relay","Disconnected"][values[0]],"Relay diverter\n"+["Receiver","Archive (blocked)","Disconnected"][values[1]],"Receiver\nVERIFY CIRCUIT"])[index]
		elif puzzle.id == "P05":
			text = ["Left fracture\nIRREGULAR ANCHOR","Paired diamond\nSTEADY ANCHOR","Right fracture\nBROKEN ANCHOR"][index]
		elif puzzle.id == "P06":
			text = ["Vault power","Safe release","Full storage feed"][index]+("\nON" if values[index] else "\nOFF")
		elif puzzle.id == "P07":
			text = (["Left isolator","Right isolator"][index]+("\nCONNECTED" if values[index] else "\nISOLATED")) if index < 2 else "Keeper shield\nMaintenance diagram"
		else:
			text = ["Receiver plate","Archive plate","Anchor plate"][index]+("\nLATCHED" if index in plates else "\nPRESS")
		labels[index].text = text+("\nCOMPLETE" if solved() else "")
	queue_redraw()

func use_nearby() -> bool:
	for index in range(3):
		if game.player.position.distance_to(LOCATIONS[index]) <= 35:
			operate(index)
			return true
	return false

func operate(index: int) -> void:
	if solved():
		game.hint.text = puzzle.result
		return
	var complete := false
	if puzzle.id == "P02":
		values[index] = (values[index]+1)%3
		complete = values == [0,1,2]
		game.hint.text = "Survey pin moved. Bell east, rock west, camp arch at the origin: compare the map's fixed horizon."
	elif puzzle.id == "P03":
		if index < 2:
			values[index] = (values[index]+1)%3
			game.hint.text = "Diverter rotated. Trace the illuminated source and relay cables before testing the receiver."
		else:
			complete = values[0] == 1 and values[1] == 0
			game.hint.text = "Receiver disconnected or archive branch overloaded. Rotate the diverters and retry; no energy was spent."
	elif puzzle.id == "P05":
		complete = index == 1
		if not complete:
			game.player.position = Vector2(80,282)
			game.player.velocity = Vector2.ZERO
			game.player.rewind.clear_history(game.player)
			game.hint.text = "The unstable passage loops to this court. Its landmark is mismatched; the paired diamond remains steady."
	elif puzzle.id == "P06":
		values[index] = 1-values[index]
		complete = values == [1,1,0]
		game.hint.text = "Release line "+("OPEN" if values[1] else "CLOSED")+". Storage is FULL; its feed must remain isolated."
		if values[2]:
			game.hint.text += " Storage overflow alarm: shut the full-storage feed."
	elif puzzle.id == "P07":
		if index < 2:
			values[index] = 0
			complete = values[0] == 0 and values[1] == 0
			game.hint.text = "Maintenance isolator locked offline. Trace the remaining shield conductor."
		else:
			game.hint.text = "Both external conductors feed the Keeper shield. Isolate them before entering the arena."
	else:
		if index != plates.size():
			plates.clear()
			game.hint.text = "Plates reset locally. Power before record before route."
		else:
			plates.append(index)
			complete = plates.size() == 3
			game.hint.text = "Archive plate latched · %d/3" % plates.size()
	if complete:
		game.state.flags[puzzle.flag] = true
		game.hint.text = puzzle.result
		game.commit()
	refresh()

func _draw() -> void:
	for index in range(3):
		draw_rect(Rect2(LOCATIONS[index]-Vector2(12,14),Vector2(24,30)),Color("56cdc4") if solved() else Color("c5a572"),false,3)
		if puzzle.get("id","") == "P02":
			# A pin's arm visibly points east, west or down to the camp origin.
			var direction: Vector2 = [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN][values[index]]
			var center: Vector2 = LOCATIONS[index]-Vector2(0,8)
			draw_line(center,center+direction*23,Color("56cdc4"),3)
			draw_circle(center+direction*23,4,Color("56cdc4"))
	if puzzle.get("id","") == "P03":
		var lit := values[0] == 1
		draw_line(LOCATIONS[0]-Vector2(0,22),LOCATIONS[1]-Vector2(0,22),Color("56cdc4") if lit else Color("53606b"),3)
		draw_line(LOCATIONS[1]-Vector2(0,22),LOCATIONS[2]-Vector2(0,22),Color("56cdc4") if lit and values[1] == 0 else Color("53606b"),3)
	if puzzle.get("id","") in ["P06","P07"]:
		for index in range(2):
			var active := values[index] == 1 and not solved()
			draw_line(LOCATIONS[index]-Vector2(0,30),Vector2(490,190),Color("56cdc4") if active else Color("53606b"),3)
	if puzzle.get("id","") == "P05":
		for index in range(3):
			var center: Vector2 = LOCATIONS[index]-Vector2(0,20)
			draw_arc(center,25,0,TAU if index == 1 else PI,24,Color("56cdc4") if index == 1 else Color("ae78d8"),3)
