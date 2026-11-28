extends Node2D

var game: Node2D
var puzzle: Dictionary
var values: Array[int] = [2,2,0]
var plates: Array[int] = []
var labels: Array[Label] = []
const LOCATIONS := [Vector2(155,282),Vector2(320,282),Vector2(490,282)]

func _ready() -> void:
	var ids := {"CAM03":"P02","REL02":"P03","SUR02":"P04","WAR02":"P05","RES02":"P06","REW01":"P07","REW03":"P08","FOL03":"P10","FIN02":"P11","GAT03":"P12","FIN01":"S11"}
	if game.current == "FIN01":
		puzzle = {"id":"S11","flag":"STABILIZERS_PLACED","result":"All three physical stabilizers are locked. Proceed to the approach receiver."}
	for item: Dictionary in game.db.puzzles:
		if item.id == ids[game.current]:
			puzzle = item
	if puzzle.id == "P06":
		values = [0,0,1]
	elif puzzle.id == "P07":
		values = [1,1,0]
	elif puzzle.id in ["P08","P10","P11","S11"]:
		values = [0,0,0]
	elif puzzle.id == "P12":
		values = [1,0,0]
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
		elif puzzle.id == "P08":
			text = ["Sluice input","Survey input","Reservoir input"][index]+"\n"+[["STOP","FLOW"],["ANCHOR","ARCHIVE"],["STORAGE","RELEASE"]][index][values[index]]
		elif puzzle.id == "P10":
			text = ["Diamond A","Split B","Ring C"][index]+" -> "+["Diamond A","Split B","Ring C"][values[index]]
		elif puzzle.id == "S11":
			text = "Stabilizer %d\n%s" % [index+1,"LOCKED" if game.state.flags.get("STABILIZER_%d" % index,false) else "OFFLINE"]
		elif puzzle.id == "P11":
			text = ["Release valve\n"+("OPEN" if values[0] else "CLOSED"),"Approach diverter\n"+("RECEIVER" if values[1] else "TRANSIT ISOLATED"),"Receiver\nVERIFY STABILIZERS"][index]
		elif puzzle.id == "P12":
			text = ["Broken transit load\n"+("CONNECTED" if values[0] else "ISOLATED"),"Reserve source\n"+("BEACON" if values[1] else "DISCONNECTED"),"Distress terminal\nCONFIRM PACKET"][index]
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
	var required := ""
	if puzzle.id == "P08":
		required = "SLUICE_OPEN & ARCHIVE_ALIGNED & RESERVOIR_STABLE & KEEPER_DOWN"
	elif puzzle.id == "P11":
		required = "STABILIZER_0 & STABILIZER_1 & STABILIZER_2"
	elif puzzle.id == "P12":
		required = "GUARDIAN_DOWN & GATE_DIAGNOSED"
	if not game.state.allowed(required):
		game.hint.text = "Missing verified systems: "+required+". Local controls remain safe; no energy was spent."
		return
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
	elif puzzle.id == "P08":
		values[index] = 1-values[index]
		complete = values == [1,1,1]
		game.hint.text = "Relic inputs synchronize only with Sluice FLOW, Survey ARCHIVE, Reservoir RELEASE."
	elif puzzle.id == "P10":
		values[index] = (values[index]+1)%3
		complete = values == [0,1,2]
		game.hint.text = "Anchor rotated. Match each carved half to its identical partner; mismatch leaves the corridor sealed."
	elif puzzle.id == "S11":
		game.state.flags["STABILIZER_%d" % index] = true
		complete = game.state.allowed("STABILIZER_0 & STABILIZER_1 & STABILIZER_2")
		game.hint.text = "Stabilizer %d locked. The release line and receiver are in Anchor Control." % (index+1)
		game.commit()
	elif puzzle.id == "P11":
		if index < 2:
			values[index] = 1-values[index]
		else:
			complete = values[0] == 1 and values[1] == 1
		game.hint.text = "Receiver requires all stabilizers and an OPEN safe release line. Broken transit remains isolated."
	elif puzzle.id == "P12":
		if index < 2:
			values[index] = 1-values[index]
		else:
			complete = values[0] == 0 and values[1] == 1
		game.hint.text = "Beacon requires isolated broken transit and connected reserve power. The fractured gate cannot be repaired."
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
		if puzzle.id == "P08":
			game.player.rewind_unlocked = true
			game.play_story("ECHO_REWIND")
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
	if puzzle.get("id","") in ["P08","P10"]:
		for index in range(3):
			var connected: bool = values[index] == (index if puzzle.id == "P10" else 1)
			draw_line(LOCATIONS[index]-Vector2(0,30),Vector2(320,150),Color("56cdc4") if connected or solved() else Color("53606b"),3)
	if puzzle.get("id","") == "P12":
		# Separate reserve/beacon circuit, with broken transit shown as a dead spur.
		draw_line(Vector2(155,240),Vector2(155,190),Color("d56c6c"),3)
		draw_line(Vector2(140,175),Vector2(170,190),Color("d56c6c"),3)
		draw_line(Vector2(170,175),Vector2(140,190),Color("d56c6c"),3)
		draw_line(Vector2(320,240),Vector2(490,240),Color("56cdc4") if values[1] or solved() else Color("53606b"),3)
