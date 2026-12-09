extends Node2D
## Scenario arena builders for the expanded Gameplay Development Laboratory.
## Uses real production Player, Enemy, Boss, and CombatResolver systems.

const ArenaLib = preload("res://dev_lab/dev_lab_arena.gd")
const CampaignEnemyScript = preload("res://actors/enemies/campaign_enemy.gd")
const CampaignBossScript = preload("res://actors/enemies/campaign_boss.gd")
const WardenScript = preload("res://actors/enemies/warden.gd")

const SHAFT_GAPS: Array[int] = [48, 64, 80, 96, 112, 128, 160]
const POGO_GAPS: Array[int] = [48, 64, 80, 96, 112, 128, 160]

static func build_movement_lab(arena: Node2D, pogo_crystals: Array) -> void:
	# Ground apron spanning Dash/Jump Runway (x=0..880), Wall Shafts (920..1860),
	# Two-Building Ledge Tower (1920..2260), and Pogo Chain Canyon (2320..3080)
	ArenaLib.add_box(arena, Vector2(960, 320), Vector2(2040, 40), 1, false, Color("243440"), "LabFloor")
	ArenaLib.add_box(arena, Vector2(-12, 60), Vector2(24, 560), 1, false, Color("2e4352"), "LeftBound")
	ArenaLib.add_world_label(arena, Vector2(60, 278), "DASH & JUMP RUNWAY (ticks 20px | 85px Jump | 126px Dash)")

	# Jump height ruler bars (64 / 85 / 100 / 150 px) & corner-correction ceiling notch
	ArenaLib.add_box(arena, Vector2(276, 174), Vector2(32, 16), 1, false, Color("3c5666"), "CornerNotch")
	ArenaLib.add_world_label(arena, Vector2(246, 150), "Corner Notch")
	ArenaLib.add_box(arena, Vector2(360, 140), Vector2(20, 320), 1, false, Color("425969"), "SingleWallTest")
	ArenaLib.add_world_label(arena, Vector2(332, -32), "Single Wall")

	# Ledge hang & climb test shelf (x=470) + stacked one-way decks (x=610)
	ArenaLib.add_box(arena, Vector2(480, 240), Vector2(72, 24), 1, false, Color("39505f"), "MantleShelf")
	ArenaLib.add_world_label(arena, Vector2(448, 212), "Ledge Hang Shelf")
	ArenaLib.add_box(arena, Vector2(610, 224), Vector2(110, 10), 8, true, Color("3a5e64"), "OneWayTop")
	ArenaLib.add_box(arena, Vector2(610, 268), Vector2(110, 10), 8, true, Color("3a5e64"), "OneWayMid")
	ArenaLib.add_world_label(arena, Vector2(566, 198), "One-Way S+Space")
	for cx: float in [740.0, 800.0, 860.0]:
		pogo_crystals.append({"pos": Vector2(cx, 250.0), "flash": 0.0})

	# Tall Full-Height Wall-to-Wall Climbing Shafts (48, 64, 80, 96, 112, 128, 160) reaching y=-120 with top-out landings
	var cur_x := 940.0
	for gap: int in SHAFT_GAPS:
		ArenaLib.add_box(arena, Vector2(cur_x, 40), Vector2(18, 440), 1, false, Color("2f4656"), "ShaftL_%d" % gap)
		var right_x := cur_x + 18.0 + float(gap)
		ArenaLib.add_box(arena, Vector2(right_x, 40), Vector2(18, 440), 1, false, Color("2f4656"), "ShaftR_%d" % gap)
		ArenaLib.add_box(arena, Vector2(right_x + 24.0, -174), Vector2(64, 14), 1, false, Color("48697a"), "ShaftLanding_%d" % gap)
		ArenaLib.add_world_label(arena, Vector2(cur_x + 14.0, 274.0), "%dpx" % gap, Color("7eead6"), 10)
		cur_x = right_x + 76.0

	# Two-Building Alternating Wall & Ledge Traversal Scenario (x = 1960..2260)
	ArenaLib.add_box(arena, Vector2(2040, 220), Vector2(72, 160), 1, false, Color("364c5a"), "BldgWestLower")
	ArenaLib.add_box(arena, Vector2(2180, 140), Vector2(72, 320), 1, false, Color("364c5a"), "BldgEastMid")
	ArenaLib.add_box(arena, Vector2(2040, 20), Vector2(72, 160), 1, false, Color("455e6e"), "BldgWestUpper")
	ArenaLib.add_box(arena, Vector2(2180, -100), Vector2(80, 120), 1, false, Color("4e6c7c"), "BldgEastRoof")
	ArenaLib.add_world_label(arena, Vector2(1996, 122), "2-Building Ledge Climb")

	# Pogo Chain Course (spacings: 48, 64, 80, 96, 112, 128, 160 px over pit)
	ArenaLib.add_box(arena, Vector2(2360, 320), Vector2(180, 40), 1, false, Color("243440"), "PogoStart")
	var px := 2470.0
	for pgap: int in POGO_GAPS:
		px += float(pgap)
		pogo_crystals.append({"pos": Vector2(px, 246.0), "flash": 0.0})
		ArenaLib.add_world_label(arena, Vector2(px - 14.0, 270.0), "%dpx" % pgap, Color("8bf0de"), 8)
	ArenaLib.add_box(arena, Vector2(px + 120.0, 320), Vector2(180, 40), 1, false, Color("243440"), "PogoEnd")

static func build_combat_lab(arena: Node2D, actors: Array, pogo_crystals: Array, player: CharacterBody2D) -> void:
	ArenaLib.add_box(arena, Vector2(280, 320), Vector2(600, 40), 1, false, Color("243440"))
	ArenaLib.add_box(arena, Vector2(-10, 100), Vector2(20, 440), 1, false, Color("2e4352"))
	ArenaLib.add_box(arena, Vector2(570, 100), Vector2(20, 440), 1, false, Color("2e4352"))
	ArenaLib.add_box(arena, Vector2(220, 224), Vector2(92, 10), 8, true, Color("3a5e64"))
	ArenaLib.add_box(arena, Vector2(440, 194), Vector2(110, 10), 8, true, Color("3a5e64"))
	ArenaLib.add_box(arena, Vector2(332, 272), Vector2(20, 56), 1, false, Color("385060"), "LosPillar")
	ArenaLib.add_world_label(arena, Vector2(174, 196), "Air Target (High)")
	ArenaLib.add_world_label(arena, Vector2(304, 228), "LOS Cover")
	ArenaLib.add_world_label(arena, Vector2(382, 166), "Moving Skirmisher")
	pogo_crystals.append({"pos": Vector2(332, 214), "flash": 0.0})
	# Mix of stationary, moving, high-perch, and cover-occluded enemies for Auto/Hybrid/Manual & Models A-D
	spawn_enemy(arena, actors, "E01", Vector2(220, 200), player)
	spawn_enemy(arena, actors, "E01", Vector2(430, 282), player)
	spawn_enemy(arena, actors, "E03", Vector2(455, 170), player)

static func build_rewind_lab(arena: Node2D, actors: Array, pogo_crystals: Array, switch_nodes: Array) -> Dictionary:
	ArenaLib.add_box(arena, Vector2(320, 320), Vector2(680, 40), 1, false, Color("243440"), "RewindFloor")
	ArenaLib.add_box(arena, Vector2(-10, 100), Vector2(20, 440), 1, false, Color("2e4352"))
	ArenaLib.add_box(arena, Vector2(650, 100), Vector2(20, 440), 1, false, Color("2e4352"))
	ArenaLib.add_box(arena, Vector2(200, 232), Vector2(100, 10), 8, true, Color("3a5e64"))
	ArenaLib.add_box(arena, Vector2(460, 200), Vector2(110, 10), 8, true, Color("3a5e64"))
	var shutter := ArenaLib.add_box(arena, Vector2(360, 250), Vector2(18, 100), 16, false, Color("9a5838"), "RewindShutter")
	var blocker := ArenaLib.add_box(arena, Vector2(170, 250), Vector2(18, 100), 1, false, Color("6c4452"), "OptionalBlocker")
	blocker.visible = false
	blocker.collision_layer = 0
	switch_nodes.append({"pos": Vector2(480, 272), "triggered": false, "pogoable": false})
	pogo_crystals.append({"pos": Vector2(310, 210), "flash": 0.0})
	ArenaLib.add_world_label(arena, Vector2(48, 134), "GUIDED REWIND: 1) Run/Jump 3-6s on Left/Upper Deck -> 2) Dash past Layer 5 Shutter -> 3) Hit Switch / Press [F] to Rewind Back!")
	ArenaLib.add_world_label(arena, Vector2(140, 184), "Upper Rewind Deck")
	ArenaLib.add_world_label(arena, Vector2(320, 178), "Layer 5 Shutter (Rewind passes)")
	ArenaLib.add_world_label(arena, Vector2(440, 246), "Timed Switch -> Press [F]!")
	return {"gate": shutter, "blocker": blocker, "gate_timer": 0.0, "blocker_on": false, "lift": null, "lift_high": false, "relay_on": false, "seq": []}

static func build_enemy_lab(arena: Node2D, actors: Array, player: CharacterBody2D, enemy_id: String = "E01") -> void:
	ArenaLib.add_box(arena, Vector2(260, 320), Vector2(560, 40), 1, false, Color("243440"))
	ArenaLib.add_box(arena, Vector2(-10, 140), Vector2(20, 360), 1, false, Color("2e4352"))
	ArenaLib.add_box(arena, Vector2(530, 140), Vector2(20, 360), 1, false, Color("2e4352"))
	ArenaLib.add_box(arena, Vector2(200, 236), Vector2(110, 10), 8, true, Color("3a5e64"))
	ArenaLib.add_box(arena, Vector2(330, 270), Vector2(28, 60), 1, false, Color("385060"))
	ArenaLib.add_box(arena, Vector2(440, 210), Vector2(110, 10), 8, true, Color("3a5e64"))
	ArenaLib.add_world_label(arena, Vector2(290, 224), "LOS Cover Wall")
	spawn_enemy(arena, actors, enemy_id, Vector2(440, 280), player)

static func build_boss_lab(arena: Node2D, actors: Array, player: CharacterBody2D, boss_id: String = "B01") -> void:
	ArenaLib.add_box(arena, Vector2(260, 320), Vector2(560, 40), 1, false, Color("243440"))
	ArenaLib.add_box(arena, Vector2(-10, 120), Vector2(20, 420), 1, false, Color("2e4352"))
	ArenaLib.add_box(arena, Vector2(530, 120), Vector2(20, 420), 1, false, Color("2e4352"))
	ArenaLib.add_box(arena, Vector2(160, 226), Vector2(100, 10), 8, true, Color("3a5e64"))
	ArenaLib.add_box(arena, Vector2(420, 226), Vector2(100, 10), 8, true, Color("3a5e64"))
	spawn_boss(arena, actors, boss_id, Vector2(430, 260), player)

static func build_puzzle_lab(arena: Node2D, pogo_crystals: Array, switch_nodes: Array) -> Dictionary:
	ArenaLib.add_box(arena, Vector2(380, 320), Vector2(820, 40), 1, false, Color("243440"))
	ArenaLib.add_box(arena, Vector2(-10, 140), Vector2(20, 360), 1, false, Color("2e4352"))
	ArenaLib.add_box(arena, Vector2(770, 140), Vector2(20, 360), 1, false, Color("2e4352"))
	var gate := ArenaLib.add_box(arena, Vector2(560, 250), Vector2(18, 100), 16, false, Color("9a5838"), "RewindGate")
	var lift := ArenaLib.add_box(arena, Vector2(440, 268), Vector2(72, 12), 8, true, Color("56cdc4"), "HydraulicLift")
	ArenaLib.add_world_label(arena, Vector2(180, 268), "[E] Relay")
	ArenaLib.add_world_label(arena, Vector2(300, 268), "[1/2/3] Symbols")
	ArenaLib.add_world_label(arena, Vector2(408, 240), "[E] Valve Lift")
	ArenaLib.add_world_label(arena, Vector2(512, 184), "Timed Gate ([F] Rewind)")
	pogo_crystals.append({"pos": Vector2(640, 244), "flash": 0.0})
	switch_nodes.append({"pos": Vector2(690, 250), "triggered": false, "pogoable": false})
	ArenaLib.add_world_label(arena, Vector2(648, 218), "Blade Switch")
	return {"gate": gate, "lift": lift, "gate_timer": 0.0, "lift_high": false, "relay_on": false, "seq": []}

static func build_integration_lab(arena: Node2D, actors: Array, pogo_crystals: Array, switch_nodes: Array, player: CharacterBody2D) -> Dictionary:
	# Dedicated Player Flow course combining Run->Jump->Shoot, Retreat Fire, Dash->Wall->WallJump,
	# WallSlide->LedgeHang->JumpAway, DownBlade->Pogo->AirDash, Rewind Timed Shutter & Overheat->Melee
	ArenaLib.add_box(arena, Vector2(220, 320), Vector2(460, 40), 1, false, Color("243440"), "FlowStartFloor")
	ArenaLib.add_box(arena, Vector2(880, 320), Vector2(460, 40), 1, false, Color("243440"), "FlowEndFloor")
	ArenaLib.add_box(arena, Vector2(-10, 100), Vector2(20, 440), 1, false, Color("2e4352"))
	ArenaLib.add_box(arena, Vector2(180, 224), Vector2(110, 10), 8, true, Color("3a5e64"))
	# 80px Shaft for Dash->WallContact->WallJump leading up to Ledge Corner at x=470
	ArenaLib.add_box(arena, Vector2(360, 140), Vector2(18, 220), 1, false, Color("2f4656"), "FlowShaftL")
	ArenaLib.add_box(arena, Vector2(458, 120), Vector2(24, 240), 1, false, Color("2f4656"), "FlowShaftR")
	ArenaLib.add_box(arena, Vector2(510, 110), Vector2(90, 120), 1, false, Color("3a5364"), "FlowLedgeBlock")
	# Pogo crystal pit + high exit deck + Layer 5 Rewind shutter
	pogo_crystals.append({"pos": Vector2(610, 196), "flash": 0.0})
	pogo_crystals.append({"pos": Vector2(690, 196), "flash": 0.0})
	ArenaLib.add_box(arena, Vector2(830, 140), Vector2(240, 14), 8, true, Color("3a5e64"), "FlowUpperDeck")
	var gate := ArenaLib.add_box(arena, Vector2(910, 250), Vector2(18, 100), 16, false, Color("9a5838"), "FlowRewindGate")
	switch_nodes.append({"pos": Vector2(820, 114), "triggered": false, "pogoable": false})
	ArenaLib.add_world_label(arena, Vector2(48, 272), "Bench [E] | Run+Shoot / Retreat")
	ArenaLib.add_world_label(arena, Vector2(368, 252), "Dash->Wall->Kick")
	ArenaLib.add_world_label(arena, Vector2(474, 34), "Ledge Hang -> Away Jump -> Pogo!")
	ArenaLib.add_world_label(arena, Vector2(760, 88), "Hit Switch -> [F] Rewind Shutter")
	spawn_enemy(arena, actors, "E01", Vector2(215, 200), player)
	spawn_enemy(arena, actors, "E03", Vector2(280, 282), player)
	spawn_enemy(arena, actors, "E02", Vector2(820, 282), player)
	return {"gate": gate, "lift": null, "gate_timer": 0.0, "lift_high": false, "relay_on": false, "seq": []}

static func spawn_enemy(arena: Node2D, actors: Array, eid: String, at: Vector2, target: CharacterBody2D) -> CharacterBody2D:
	var e := CampaignEnemyScript.new()
	e.archetype = eid
	e.position = at
	e.target = target
	e.token = "lab_" + eid
	match eid:
		"E01": e.hp = 36.0
		"E02", "V01": e.hp = 60.0
		"E03": e.hp = 28.0
		"E04", "V03": e.hp = 45.0
		"E05": e.hp = 55.0
		"E06": e.hp = 75.0
		_: e.hp = 48.0
	arena.add_child(e)
	actors.append(e)
	return e

static func spawn_boss(arena: Node2D, actors: Array, bid: String, at: Vector2, target: CharacterBody2D) -> CharacterBody2D:
	var b := CampaignBossScript.new() if bid != "B01" else WardenScript.new()
	if b.get("boss_id") != null:
		b.boss_id = bid
	b.position = at
	b.target = target
	b.token = bid
	b.arena_bounds = Rect2(10, 20, 510, 300)
	arena.add_child(b)
	actors.append(b)
	return b
