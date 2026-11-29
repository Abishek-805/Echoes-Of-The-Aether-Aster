extends Node2D
func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("172c3b"))
	add_child(load("res://world/authored/opening_terrain.tscn").instantiate())
	var player = load("res://actors/player/player.gd").new()
	player.position = Vector2(120,280)
	player.spawn = player.position
	player.set_meta("fall_limit_y",700)
	add_child(player)
	var camera := Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.limit_left = 0
	camera.limit_right = 3200
	camera.limit_top = -160
	camera.limit_bottom = 560
	player.add_child(camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	var label := Label.new()
	label.text = "Authored terrain study · street / supported balcony / service passage / brook\nA/D move · Space jump · Placeholder geometry; separate from campaign"
	label.add_theme_font_size_override("font_size",11)
	layer.add_child(label)
