extends RefCounted

const PATH := "user://aster_accessibility.cfg"
var text_scale: float = 1.0
var high_contrast: bool = false
var characters_per_second: int = 0

func read_settings(path: String = PATH) -> void:
	var config := ConfigFile.new()
	if config.load(path) != OK:
		return
	var scale: Variant = config.get_value("dialogue", "text_scale", 1.0)
	var contrast: Variant = config.get_value("dialogue", "high_contrast", false)
	var speed: Variant = config.get_value("dialogue", "characters_per_second", 0)
	if (scale is float or scale is int) and is_finite(float(scale)):
		text_scale = clampf(float(scale), 1.0, 1.5)
	if contrast is bool:
		high_contrast = contrast
	if speed is int and speed in [0, 30, 60]:
		characters_per_second = speed

func write_settings(path: String = PATH) -> Error:
	var config := ConfigFile.new()
	config.set_value("dialogue", "text_scale", text_scale)
	config.set_value("dialogue", "high_contrast", high_contrast)
	config.set_value("dialogue", "characters_per_second", characters_per_second)
	return config.save(path)
