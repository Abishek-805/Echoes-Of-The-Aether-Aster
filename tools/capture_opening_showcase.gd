extends Node

const Helper = preload("res://tests/input_runner_helper.gd")

var world: Node2D
var captured: Array[String] = []

func _ready() -> void:
	get_tree().create_timer(120, true).timeout.connect(func() -> void:
		push_error("Opening showcase capture timeout")
		get_tree().quit(1))
	call_deferred("_run")

func _snap(label: String, frames: int = 3) -> void:
	for _i in range(frames):
		await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	var path := "res://art/previews/opening_showcase_" + label + ".png"
	img.save_png(path)
	captured.append(ProjectSettings.globalize_path(path))

func _run() -> void:
	# 1. Capture Title Screen first
	var title: Control = load("res://ui/title.tscn").instantiate()
	get_tree().root.add_child(title)
	await _snap("01_title_screen", 6)
	title.queue_free()
	await get_tree().process_frame

	# 2. Load live world (isolated persistence=false, stories=false)
	world = load("res://world/continuous_world.tscn").instantiate()
	world.persistence_enabled = false
	world.stories_enabled = false
	world.save_path = "user://test_opening_showcase.json"
	get_tree().root.add_child(world)
	for _i in range(20):
		await get_tree().physics_frame

	# Camp & Blind (Hunter's Reach M03)
	world.player.position = Vector2(3400, 282)
	world._update_discovery()
	await _snap("02_hunters_camp", 8)

	world.player.position = Vector2(3760, 146)
	world._update_discovery()
	await _snap("03_hunters_blind_m03", 8)

	# Skyhunt Tower & Observation Summit
	world.player.position = Vector2(4040, 190)
	world._update_discovery()
	await _snap("04_skyhunt_tower_mid", 8)

	world.player.position = Vector2(4050, -98)
	world._update_discovery()
	await _snap("05_skyhunt_summit", 8)

	# Echo Warp Monument (HUN-FRACT)
	world.player.position = Vector2(4210, 282)
	world._update_discovery()
	await _snap("06_echo_warp_monument", 8)

	# Opened Sanctuary Map (M) showing discovered Regions 01-03
	world.discovered["TOW-MEM"] = true
	world.discovered["TOW-YARD"] = true
	world.discovered["OUT-TRAIL"] = true
	world.discovered["OUT-AQUA"] = true
	world.discovered["HUN-TRAIL"] = true
	world.discovered["HUN-TOWER"] = true
	world.discovered["HUN-FRACT"] = true
	world._toggle_map()
	await _snap("07_sanctuary_map", 6)
	world._toggle_map()

	# Compose 2x4 or 3x3 showcase sheet
	if captured.size() >= 6:
		var cols := 3
		var rows := int(ceil(float(captured.size()) / float(cols)))
		var w := 640
		var h := 360
		var sheet := Image.create(w * cols, h * rows, false, Image.FORMAT_RGBA8)
		sheet.fill(Color("0f1722"))
		for idx in range(captured.size()):
			var img := Image.load_from_file(captured[idx])
			if img == null:
				continue
			if img.get_width() != w or img.get_height() != h:
				img.resize(w, h, Image.INTERPOLATE_NEAREST)
			var gx := (idx % cols) * w
			var gy := int(idx / cols) * h
			sheet.blit_rect(img, Rect2i(0, 0, w, h), Vector2i(gx, gy))
		sheet.save_png("res://art/previews/opening_showcase_sheet.png")
	print("OPENING_SHOWCASE_CAPTURED count=", captured.size())
	get_tree().quit(0)
