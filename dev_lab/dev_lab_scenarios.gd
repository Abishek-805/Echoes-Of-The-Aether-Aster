extends Node2D
## Scenario arena builders for the 8 modules in the Gameplay Development Laboratory.
## Uses real production player/enemy/boss scripts with isolated developer layouts.

const ArenaLib = preload("res://dev_lab/dev_lab_arena.gd")
const ForagerScript = preload("res://actors/enemies/forager.gd")
const CampaignEnemyScript = preload("res://actors/enemies/campaign_enemy.gd")
const CampaignBossScript = preload("res://actors/enemies/campaign_boss.gd")
const WardenScript = preload("res://actors/enemies/warden.gd")

const SHAFT_GAPS: Array[int] = [48, 64, 80, 96, 112, 128, 160]

static func build_movement_lab(arena: Node2D, pogo_crystals: Array) -> void:
	# 1. Wide calibrated runway (x = 0..1650, floor top at y=300) + ruler ticks every 20 px from x=80
	ArenaLib.add_box(arena, Vector2(860, 320), Vector2(1800, 40), 1, false, Color("243440"), "LabFloor")
	ArenaLib.add_box(arena, Vector2(-12, 120), Vector2(24, 440), 1, false, Color("2e4352"), "LeftBound")
	ArenaLib.add_world_label(arena, Vector2(40, 276), "DASH RUNWAY (ticks 20px | 68px base | 112px trial)")
	# Single-wall climb prevention test tower (x=360) + ceiling corner-correction test notch (x=280)
	ArenaLib.add_box(arena, Vector2(276, 198), Vector2(32, 16), 1, false, Color("3c5666"), "CornerNotch")
	ArenaLib.add_world_label(arena, Vector2(246, 174), "Corner Notch")
	ArenaLib.add_box(arena, Vector2(360, 170), Vector2(20, 260), 1, false, Color("425969"), "SingleWallTest")
	ArenaLib.add_world_label(arena, Vector2(336, 26), "Single Wall")
	# Ledge mantle prototype shelf (x=470, top y=240) & stacked one-way decks
	ArenaLib.add_box(arena, Vector2(480, 250), Vector2(72, 20), 1, false, Color("39505f"), "MantleShelf")
	ArenaLib.add_world_label(arena, Vector2(452, 224), "Mantle Ledge")
	ArenaLib.add_box(arena, Vector2(610, 232), Vector2(110, 10), 8, true, Color("3a5e64"), "OneWayTop")
	ArenaLib.add_box(arena, Vector2(610, 272), Vector2(110, 10), 8, true, Color("3a5e64"), "OneWayMid")
	ArenaLib.add_world_label(arena, Vector2(566, 206), "One-Way S+Space")
	# Pogo crystal chain across upper shelf (x=720..880)
	for cx: float in [740.0, 800.0, 860.0]:
		pogo_crystals.append({"pos": Vector2(cx, 256.0), "flash": 0.0})
	ArenaLib.add_world_label(arena, Vector2(742, 214), "Down+Melee Pogo")

	# 2. All 7 canonical Wall-to-Wall Climbing Shafts (48, 64, 80, 96, 112, 128, 160 px clear gaps!)
	var cur_x := 940.0
	for gap: int in SHAFT_GAPS:
		ArenaLib.add_box(arena, Vector2(cur_x, 120), Vector2(18, 280), 1, false, Color("2f4656"), "ShaftL_%d" % gap)
		var right_x := cur_x + 18.0 + float(gap)
		ArenaLib.add_box(arena, Vector2(right_x, 120), Vector2(18, 280), 1, false, Color("2f4656"), "ShaftR_%d" % gap)
		ArenaLib.add_box(arena, Vector2(right_x, -26), Vector2(48, 12), 8, true, Color("3a5e64"), "ShaftTop_%d" % gap)
		ArenaLib.add_world_label(arena, Vector2(cur_x + 12.0, 268.0), "%dpx" % gap, Color("7eead6"), 10)
		cur_x = right_x + 48.0
	ArenaLib.add_box(arena, Vector2(cur_x + 240.0, 320), Vector2(620, 40), 1, false, Color("243440"), "ShaftRunwayExt")

static func build_combat_lab(arena: Node2D, actors: Array, pogo_crystals: Array, player: CharacterBody2D) -> void:
	ArenaLib.add_box(arena, Vector2(260, 320), Vector2(560, 40), 1, false, Color("243440"))
	ArenaLib.add_box(arena, Vector2(-10, 140), Vector2(20, 360), 1, false, Color("2e4352"))
	ArenaLib.add_box(arena, Vector2(530, 140), Vector2(20, 360), 1, false, Color("2e4352"))
	ArenaLib.add_box(arena, Vector2(240, 232), Vector2(96, 10), 8, true, Color("3a5e64"))
	ArenaLib.add_box(arena, Vector2(430, 210), Vector2(120, 10), 8, true, Color("3a5e64"))
	ArenaLib.add_world_label(arena, Vector2(196, 206), "High Target")
	pogo_crystals.append({"pos": Vector2(340, 240), "flash": 0.0})
	ArenaLib.add_world_label(arena, Vector2(316, 198), "Pogo Crystal")
	# Overhead dummy on upper platform + grounded sparring targets
	spawn_enemy(arena, actors, "E01", Vector2(240, 210), player)
	spawn_enemy(arena, actors, "E02", Vector2(450, 282), player)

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
	# 1. Conduit & Symbol Sequence ([1][2][3]) 2. Hydraulic Lift Deck 3. Timed Rewind Gate 4. Pogo Hit Switch
	var gate := ArenaLib.add_box(arena, Vector2(560, 250), Vector2(18, 100), 16, false, Color("9a5838"), "RewindGate")
	var lift := ArenaLib.add_box(arena, Vector2(440, 268), Vector2(72, 12), 8, true, Color("56cdc4"), "HydraulicLift")
	ArenaLib.add_world_label(arena, Vector2(180, 268), "[E] Relay")
	ArenaLib.add_world_label(arena, Vector2(300, 268), "[1/2/3] Symbols")
	ArenaLib.add_world_label(arena, Vector2(408, 240), "[E] Valve Lift")
	ArenaLib.add_world_label(arena, Vector2(512, 184), "Timed Gate ([F] Rewind)")
	pogo_crystals.append({"pos": Vector2(640, 244), "flash": 0.0})
	switch_nodes.append({"pos": Vector2(690, 250), "triggered": false})
	ArenaLib.add_world_label(arena, Vector2(648, 218), "Blade Switch")
	return {"gate": gate, "lift": lift, "gate_timer": 0.0, "lift_high": false, "relay_on": false, "seq": []}

static func build_integration_lab(arena: Node2D, actors: Array, pogo_crystals: Array, switch_nodes: Array, player: CharacterBody2D) -> Dictionary:
	ArenaLib.add_box(arena, Vector2(210, 320), Vector2(440, 40), 1, false, Color("243440"))
	ArenaLib.add_box(arena, Vector2(710, 320), Vector2(360, 40), 1, false, Color("243440"))
	ArenaLib.add_box(arena, Vector2(-10, 140), Vector2(20, 360), 1, false, Color("2e4352"))
	# 80px zigzag wall shaft up to upper combat bridge
	ArenaLib.add_box(arena, Vector2(220, 160), Vector2(18, 220), 1, false, Color("2f4656"))
	ArenaLib.add_box(arena, Vector2(318, 150), Vector2(18, 240), 1, false, Color("2f4656"))
	ArenaLib.add_box(arena, Vector2(430, 120), Vector2(200, 12), 8, true, Color("3a5e64"))
	ArenaLib.add_box(arena, Vector2(690, 150), Vector2(240, 14), 8, true, Color("3a5e64"))
	ArenaLib.add_world_label(arena, Vector2(56, 268), "Rest Bench [E]")
	ArenaLib.add_world_label(arena, Vector2(236, 254), "80px Shaft")
	pogo_crystals.append({"pos": Vector2(480, 256), "flash": 0.0})
	var gate := ArenaLib.add_box(arena, Vector2(740, 100), Vector2(18, 90), 16, false, Color("9a5838"), "GoalGate")
	switch_nodes.append({"pos": Vector2(620, 118), "triggered": false})
	spawn_enemy(arena, actors, "E01", Vector2(460, 96), player)
	spawn_enemy(arena, actors, "E02", Vector2(720, 282), player)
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
