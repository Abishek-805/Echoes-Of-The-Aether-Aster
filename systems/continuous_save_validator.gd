extends RefCounted
## Domain validation is opt-in so legacy campaign and slice schemas retain their loaders.
const WEAPONS := ["RIF01", "WPN01", "WPN02", "WPN03"]

static func number(value: Variant, low: float, high: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and float(value) >= low and float(value) <= high

static func bool_map(value: Variant) -> bool:
	if not value is Dictionary: return false
	for key: Variant in value:
		if not (key is String or key is StringName) or str(key).is_empty() or not value[key] is bool: return false
	return true

static func _derived_max_hp(flags: Dictionary) -> float:
	var bonus: float = 0.0
	for k: Variant in flags:
		if not bool(flags[k]):
			continue
		var sk := str(k)
		if sk.begins_with("GOT_SHD"):
			bonus += 20.0
		elif sk in ["HP01", "HP02", "HP03", "HP04", "GOT_HP01", "GOT_HP02", "GOT_HP03", "GOT_HP04"]:
			bonus += 10.0
	return minf(200.0, 100.0 + bonus)

static func _derived_capacity(flags: Dictionary) -> float:
	var bonus: float = 0.0
	for k: Variant in flags:
		if not bool(flags[k]):
			continue
		var sk := str(k)
		if sk == "BP05":
			bonus += 20.0
		elif sk.begins_with("BP") or sk.begins_with("GOT_CAP"):
			bonus += 10.0
	return minf(160.0, 100.0 + bonus)

static func validate(data: Dictionary, checkpoint_ids: Array) -> bool:
	if data.get("schema_version", 2) != 2: return false
	if data.has("schema_version"):
		for required in ["checkpoint", "flags", "hp", "max_hp", "energy"]:
			if not data.has(required): return false
	if not data.get("checkpoint") is String or not checkpoint_ids.has(data.checkpoint): return false
	for key in ["flags", "discovered", "explored_cells", "released_echoes"]:
		if not bool_map(data.get(key, {})): return false
	var flags: Dictionary = data.get("flags", {})
	var allowed_max_hp: float = _derived_max_hp(flags)
	var allowed_capacity: float = _derived_capacity(flags)
	var max_hp: Variant = data.get("max_hp", 100.0)
	var capacity: Variant = data.get("capacity", 100.0)
	if not number(max_hp, 100, allowed_max_hp) or not number(capacity, 100, allowed_capacity): return false
	if not number(data.get("hp", max_hp), 1, float(max_hp)) or not number(data.get("energy", 60.0), 0, float(capacity)): return false
	if not number(data.get("heal_charges", 3), 0, 3) or not number(data.get("rewind_cooldown", 0.0), 0, 60): return false
	if float(data.get("heal_charges",3)) != floorf(float(data.get("heal_charges",3))): return false
	if not number(data.get("day_seconds", 420.0), 0, 1000000000): return false
	if not number(data.get("beacon_transmit_seconds",5.0),0,5): return false
	if not WEAPONS.has(data.get("weapon", "RIF01")): return false
	var thermal: Variant = data.get("weapon_states", {})
	if not thermal is Dictionary: return false
	for weapon: Variant in thermal:
		if not WEAPONS.has(weapon) or not thermal[weapon] is Dictionary: return false
		var state: Dictionary = thermal[weapon]
		if not number(state.get("heat", 0.0), 0, 100) or not number(state.get("since", 10.0), 0, 100000): return false
		if not number(state.get("cooling", 25.0), 0, 1000) or not state.get("locked", false) is bool: return false
	var pending: Variant = data.get("pending_echoes", {})
	if not pending is Dictionary: return false
	for token: Variant in pending:
		if not token is String or token.is_empty(): return false
		var at: Variant = pending[token]
		if not at is Array or at.size() != 2 or not number(at[0], -1024, 1000000) or not number(at[1], -100000, 100000): return false
	var conductors: Variant = data.get("sluice_conductors", [false,false,false])
	if not conductors is Array or conductors.size() != 3: return false
	for active: Variant in conductors:
		if not active is bool: return false
	return true
