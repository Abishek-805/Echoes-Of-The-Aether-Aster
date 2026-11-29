extends SceneTree
const Save = preload("res://systems/slice_save.gd")
const Validator = preload("res://systems/continuous_save_validator.gd")
const PATH := "user://test_continuous_validation.json"
var failures := 0
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func _initialize() -> void:
	call_deferred("run_checks")
func validate(data: Dictionary) -> bool:
	return Validator.validate(data, ["TOW-MEM", "OUT-AQUA"])
func run_checks() -> void:
	var callback := Callable(self,"validate")
	var good := {"schema_version":2,"checkpoint":"TOW-MEM","hp":80.0,"max_hp":100.0,"energy":40.0,"flags":{}}
	check(Save.write_state(good,PATH,callback)==OK,"Valid snapshot must save")
	var updated := good.duplicate(true)
	updated.hp = 70.0
	check(Save.write_state(updated,PATH,callback)==OK,"Valid overwrite must preserve backup")
	var missing := good.duplicate(true)
	missing.erase("hp")
	check(not validate(missing),"Schema 2 must include its required resource fields")
	for mutation in [{"schema_version":99},{"checkpoint":"NO_SUCH_BENCH"},{"hp":-1},{"hp":101},{"energy":121},{"flags":{"bad":"yes"}},{"heal_charges":4},{"heal_charges":2.5},{"pending_echoes":{"echo":["bad",0]}},{"weapon_states":{"RIF01":{"heat":101}}}]:
		var bad := good.duplicate(true)
		bad.merge(mutation,true)
		check(not validate(bad),"Malformed snapshot accepted: "+str(mutation))
		check(Save.write_state(bad,PATH,callback)==ERR_INVALID_DATA,"Semantic invalid write must fail before rotation")
		var file := FileAccess.open(PATH,FileAccess.WRITE)
		file.store_string(JSON.stringify({"version":1,"state":bad}))
		file.close()
		var recovered := Save.read_state(PATH,callback)
		check(recovered.get("hp")==80.0,"Parseable invalid primary must yield valid backup")
	check(Save.write_state(updated,PATH,callback)==OK,"Can recover and save after invalid primary")
	check(Save.read_state(PATH,callback).get("hp")==70.0,"Recovered primary must be readable")
	var file := FileAccess.open(PATH,FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	check(Save.read_state(PATH,callback).get("hp")==80.0,"Corrupt primary must preserve valid backup")
	for suffix in ["", ".backup", ".tmp"]:
		if FileAccess.file_exists(PATH+suffix): DirAccess.remove_absolute(PATH+suffix)
	print("CONTINUOUS_SAVE_VALIDATION_CONTRACT failures=",failures)
	quit(1 if failures else 0)
