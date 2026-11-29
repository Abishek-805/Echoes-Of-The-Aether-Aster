extends Node2D

var game: Node2D
var boss: CharacterBody2D
var entrance: StaticBody2D
var exit_gate: StaticBody2D
var active := false
var waves: Array[Dictionary] = []
var status: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	game.solid(Rect2(7600,300,1200,100))
	game.solid(Rect2(8800,-180,32,600))
	entrance = game.solid(Rect2(7620,-180,20,480))
	exit_gate = game.solid(Rect2(8340,-180,20,480))
	status = Label.new()
	status.position = Vector2(7700,160)
	status.add_theme_font_size_override("font_size",13)
	add_child(status)
	reset_encounter()

func completed() -> bool:
	return game.campaign_state.flags.get("WARDEN_DOWN",false)

func gate(body: StaticBody2D, closed: bool) -> void:
	body.visible = closed
	body.get_child(0).set_deferred("disabled",not closed)

func reset_encounter() -> void:
	active = false
	waves.clear()
	if is_instance_valid(boss):
		remove_child(boss)
		boss.queue_free()
	gate(entrance,false)
	gate(exit_gate,game.combat_enabled and not completed())
	if game.combat_enabled and not completed():
		boss = load("res://actors/enemies/warden.gd").new()
		boss.position = Vector2(8070,260)
		boss.target = game.player
		boss.shockwave.connect(_wave)
		boss.defeated.connect(_defeated)
		add_child(boss)
		boss.set_physics_process(false)
	status.text = "Warden defeated · Rootspan route open" if completed() else "Warden Court · jump floor waves; strike the exposed core"
	queue_redraw()

func _physics_process(dt: float) -> void:
	if not active and not completed() and is_instance_valid(boss) and game.player.position.x > 7670 and game.player.position.x < 8340:
		if game.campaign_state.flags.get("SLUICE_OPEN",false):
			active = true
			gate(entrance,true)
			boss.set_physics_process(true)
	if active and is_instance_valid(boss):
		status.text = "Sluice Warden · HP %d · %s" % [boss.hp,boss.state.to_upper()]
	for wave: Dictionary in waves:
		wave.x += wave.direction*180*dt
		wave.life -= dt
		if not wave.hit and absf(game.player.position.x-wave.x)<24 and absf(game.player.position.y-280)<24:
			wave.hit = true
			game.player.damage(12)
	waves = waves.filter(func(w: Dictionary) -> bool: return w.life>0 and w.x>7640 and w.x<8340)
	queue_redraw()

func _wave(at: Vector2, direction: float) -> void:
	waves.append({"x":at.x,"direction":direction,"life":4.0,"hit":false})

func _defeated(_token: String, _at: Vector2) -> void:
	if completed(): return
	game.campaign_state.flags.WARDEN_DOWN = true
	game.campaign_state.materials.alloy += 4
	active = false
	waves.clear()
	gate(entrance,false)
	gate(exit_gate,false)
	status.text = "Warden defeated · Rootspan route open · Alloy +4"
	game.save_progress()

func blade_hit(origin: Vector2, direction: float) -> void:
	if not active or not is_instance_valid(boss): return
	var delta := boss.global_position-origin
	if delta.length()>65 or delta.x*direction < -5: return
	var query := PhysicsRayQueryParameters2D.create(origin,boss.global_position,1)
	query.exclude = [game.player.get_rid()]
	if get_world_2d().direct_space_state.intersect_ray(query).is_empty(): boss.hit(18)

func _draw() -> void:
	for wave: Dictionary in waves:
		draw_rect(Rect2(wave.x-10,270,20,30),Color("e7b06e"))
