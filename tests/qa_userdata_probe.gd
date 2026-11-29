extends SceneTree
func _initialize() -> void:
	print("QA_USER_DIRECTORY=", OS.get_user_data_dir())
	quit()
