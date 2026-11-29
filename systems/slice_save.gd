extends RefCounted
const PATH := "user://aster_slice_v1.json"
static func write_state(data: Dictionary, path: String = PATH, validator: Callable = Callable()) -> Error:
    if validator.is_valid() and not validator.call(data):
        return ERR_INVALID_DATA
    var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
    if file == null:
        return FileAccess.get_open_error()
    file.store_string(JSON.stringify({"version": 1, "state": data}))
    file.flush()
    file.close()
    if FileAccess.file_exists(path) and _is_valid_save(path, validator):
        var backup_error: Error = DirAccess.copy_absolute(path, path + ".backup")
        if backup_error != OK:
            return backup_error
    return DirAccess.rename_absolute(path + ".tmp", path)

static func _is_valid_save(path: String, validator: Callable = Callable()) -> bool:
    var parser := JSON.new()
    if parser.parse(FileAccess.get_file_as_string(path)) != OK:
        return false
    var data: Variant = parser.data
    if not (data is Dictionary and data.get("version") == 1 and data.get("state") is Dictionary):
        return false
    var s: Dictionary = data.state
    if s.is_empty():
        return false
    if s.has("hp") and (not (s.hp is float or s.hp is int) or float(s.hp) <= 0.0):
        return false
    if s.has("energy") and (not (s.energy is float or s.energy is int) or float(s.energy) < 0.0):
        return false
    if s.has("checkpoint") and not (s.checkpoint is String or s.checkpoint is int):
        return false
    if s.has("flags") and not (s.flags is Dictionary or s.flags is Array):
        return false
    return not validator.is_valid() or bool(validator.call(s))
static func read_state(path: String = PATH, validator: Callable = Callable()) -> Dictionary:
    var candidates: Array[Dictionary] = read_candidates(path, validator)
    return candidates[0] if not candidates.is_empty() else {}

static func read_candidates(path: String = PATH, validator: Callable = Callable()) -> Array[Dictionary]:
    var states: Array[Dictionary] = []
    for candidate: String in [path, path + ".backup"]:
        if not FileAccess.file_exists(candidate):
            continue
        if not _is_valid_save(candidate, validator):
            continue
        var parser := JSON.new()
        if parser.parse(FileAccess.get_file_as_string(candidate)) != OK:
            continue
        var data: Variant = parser.data
        if data is Dictionary and data.get("version") == 1 and data.get("state") is Dictionary:
            states.append(data.state)
    return states
