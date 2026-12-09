extends Node

## Shared game-feel utilities: hit-stop, camera trauma shake, squash-and-stretch,
## particle bursts, and lightweight procedural SFX so every action has tactile punch.

var _hit_stop_id: int = 0
var _sfx_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _ambience_player: AudioStreamPlayer
var _music_player: AudioStreamPlayer
var _active_biome_audio: String = ""
const SAMPLE_RATE := 22050
const SETTINGS_PATH := "user://aster_settings.json"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_bus("SFX", -2.0)
	_ensure_bus("Ambience", -10.0)
	_ensure_bus("Music", -12.0)
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		p.volume_db = -8.0
		add_child(p)
		_sfx_players.append(p)
	_ambience_player = AudioStreamPlayer.new()
	_ambience_player.bus = "Ambience"
	_ambience_player.volume_db = -14.0
	add_child(_ambience_player)
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	_music_player.volume_db = -15.0
	add_child(_music_player)
	_load_audio_settings()

func _load_audio_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var fa := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if fa == null:
		return
	var parsed: Variant = JSON.parse_string(fa.get_as_text())
	fa.close()
	if parsed is Dictionary:
		for bus_name: String in ["SFX", "Ambience", "Music"]:
			if parsed.has(bus_name):
				set_bus_linear(bus_name, float(parsed[bus_name]), false)

func save_audio_settings() -> void:
	var payload := {
		"SFX": get_bus_linear("SFX"),
		"Ambience": get_bus_linear("Ambience"),
		"Music": get_bus_linear("Music"),
	}
	var fa := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if fa != null:
		fa.store_string(JSON.stringify(payload))
		fa.close()

func _ensure_bus(bus_name: String, default_db: float) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	var idx := AudioServer.bus_count
	AudioServer.add_bus(idx)
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_volume_db(idx, default_db)

func set_bus_linear(bus_name: String, linear: float, persist: bool = true) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.01)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.01, clamped)))
	if persist:
		save_audio_settings()

func get_bus_linear(bus_name: String) -> float:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1 or AudioServer.is_bus_mute(idx):
		return 0.0 if AudioServer.is_bus_mute(idx) else 0.8
	return clampf(db_to_linear(AudioServer.get_bus_volume_db(idx)), 0.0, 1.0)

func update_region_audio(region_name: String, world_y: float) -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	var key := "wilds"
	if world_y > 420.0 and region_name in ["Echo Sluice", "Rootspan", "Echo Reservoir", "Folded Depths"]:
		key = "depths" if region_name == "Folded Depths" else "sluice"
	elif region_name in ["Guild Town", "Survey Camp"]:
		key = "town"
	elif region_name in ["Outer Wilds", "Hunter's Reach"]:
		key = "wilds"
	elif region_name == "Rootspan":
		key = "rootspan"
	elif region_name == "Reliquary Works":
		key = "works"
	elif region_name in ["Survey Vault", "Echo Reservoir"]:
		key = "vault"
	elif region_name == "Veraya Fold":
		key = "veraya"
	elif region_name == "Silent Gallery":
		key = "gallery"
	elif region_name in ["Rewind Sanctuary", "Final Approach", "Warp-Broken Gate"]:
		key = "gate"
	if key == _active_biome_audio:
		return
	_active_biome_audio = key
	if is_instance_valid(_ambience_player):
		_ambience_player.volume_db = -26.0
		_ambience_player.stream = _build_loop_pad(key + "_amb", true)
		_ambience_player.play()
		var tw_amb := create_tween()
		tw_amb.tween_property(_ambience_player, "volume_db", -14.0, 0.65)
	if is_instance_valid(_music_player):
		_music_player.volume_db = -28.0
		_music_player.stream = _build_loop_pad(key + "_mus", false)
		_music_player.play()
		var tw_mus := create_tween()
		tw_mus.tween_property(_music_player, "volume_db", -15.0, 0.75)

func _build_loop_pad(token: String, is_ambience: bool) -> AudioStreamWAV:
	if _sfx_cache.has(token):
		return _sfx_cache[token]
	var dur := 6.0 if not is_ambience else 4.0
	var count := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var base_freqs := {
		"town": 196.0, "wilds": 220.0, "sluice": 146.83, "rootspan": 164.81,
		"works": 130.81, "vault": 174.61, "veraya": 246.94, "gallery": 261.63,
		"depths": 110.0, "gate": 138.59,
	}
	var root_hz: float = float(base_freqs.get(token.split("_")[0], 196.0))
	var arp_ratios: Array[float] = [1.0, 1.25, 1.5, 1.875, 1.5, 1.125]
	var lp := 0.0
	for i in range(count):
		var t := float(i) / float(SAMPLE_RATE)
		var sample := 0.0
		if is_ambience:
			var white := randf() * 2.0 - 1.0
			lp = lerpf(lp, white, 0.06)
			var swell := 0.55 + 0.45 * sin(TAU * t / dur)
			sample = 0.055 * sin(TAU * (root_hz * 0.5) * t) + lp * 0.06 * swell
		else:
			var step_dur := dur / float(arp_ratios.size())
			var step_idx := clampi(int(t / step_dur), 0, arp_ratios.size() - 1)
			var step_t := fmod(t, step_dur) / step_dur
			var bell_env := exp(-step_t * 3.8)
			var arp_hz: float = root_hz * arp_ratios[step_idx]
			var pad := 0.45 * sin(TAU * (root_hz * 0.5) * t) + 0.25 * sin(TAU * (root_hz * 0.75) * t)
			var chime := 0.42 * bell_env * (sin(TAU * arp_hz * t) + 0.3 * sin(TAU * arp_hz * 2.0 * t))
			sample = 0.08 * (pad * (0.75 + 0.25 * sin(TAU * t / dur)) + chime)
		var pcm := clampi(int(sample * 32767.0), -32768, 32767)
		data[i * 2] = pcm & 0xFF
		data[i * 2 + 1] = (pcm >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	wav.data = data
	_sfx_cache[token] = wav
	return wav

func hit_stop(duration: float = 0.045, slow: float = 0.05) -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	_hit_stop_id += 1
	var my_id := _hit_stop_id
	Engine.time_scale = slow
	await get_tree().create_timer(duration, true, false, true).timeout
	if my_id == _hit_stop_id:
		Engine.time_scale = 1.0

func squash(node: Node2D, target_scale: Vector2, duration: float = 0.14) -> void:
	if not is_instance_valid(node):
		return
	if node.has_meta("_squash_tw"):
		var old_tw: Variant = node.get_meta("_squash_tw")
		if old_tw is Tween and old_tw.is_valid():
			old_tw.kill()
	node.scale = target_scale
	var tw := node.create_tween()
	node.set_meta("_squash_tw", tw)
	tw.tween_property(node, "scale", Vector2.ONE, duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func spawn_burst(parent: Node, at: Vector2, color: Color, count: int = 8, speed: float = 110.0, size: float = 3.0) -> void:
	if not is_instance_valid(parent):
		return
	for i in range(count):
		var angle := (TAU * float(i) / float(maxi(1, count))) + randf_range(-0.25, 0.25)
		var spd := speed * randf_range(0.55, 1.2)
		var spark := ColorRect.new()
		spark.color = color
		spark.size = Vector2(size, size)
		spark.position = at - Vector2(size * 0.5, size * 0.5)
		spark.z_index = 20
		parent.add_child(spark)
		var tw := spark.create_tween()
		tw.set_parallel(true)
		tw.tween_property(spark, "position", spark.position + Vector2.from_angle(angle) * spd * 0.24, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(spark, "modulate:a", 0.0, 0.22)
		tw.chain().tween_callback(spark.queue_free)

func play_sfx(kind: String, pitch_jitter: float = 0.06) -> void:
	if OS.has_feature("headless") or DisplayServer.get_name() == "headless":
		return
	if _sfx_players.is_empty():
		return
	var stream := _get_or_build_sfx(kind)
	if stream == null:
		return
	var player := _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	player.stream = stream
	player.pitch_scale = 1.0 + randf_range(-pitch_jitter, pitch_jitter)
	player.play()

func _get_or_build_sfx(kind: String) -> AudioStreamWAV:
	if _sfx_cache.has(kind):
		return _sfx_cache[kind]
	var specs: Dictionary = {
		"jump":       [0.11, 240.0, 480.0, "sine",   0.25],
		"wall_jump":  [0.12, 310.0, 620.0, "sine",   0.26],
		"ledge_grab": [0.07, 190.0, 130.0, "noise",  0.18],
		"ledge_mantle":[0.11, 220.0, 390.0, "sine",  0.20],
		"dash_strike":[0.13, 620.0, 240.0, "square", 0.24],
		"land":       [0.08, 120.0,  60.0, "noise",  0.22],
		"slash":      [0.09, 520.0, 180.0, "noise",  0.24],
		"pogo":       [0.12, 380.0, 760.0, "square", 0.22],
		"pogo_miss":     [0.08, 280.0, 140.0, "noise",  0.14],
		"target_lock":   [0.06, 760.0, 980.0, "sine",   0.13],
		"shoot":         [0.09, 640.0, 210.0, "sine",   0.18],
		"shoot_enhanced":[0.15, 920.0, 340.0, "sine",   0.23],
		"shoot_wpn01":   [0.12, 420.0, 110.0, "noise",  0.22],
		"shoot_wpn02":   [0.16, 1080.0, 310.0, "saw",   0.20],
		"shoot_wpn03":   [0.13, 560.0, 880.0, "sine",   0.19],
		"hit":           [0.09, 250.0,  95.0, "sine",   0.24],
		"immune_clang":  [0.11, 980.0, 640.0, "square", 0.20],
		"portal_fold":   [0.24, 280.0, 820.0, "sine",   0.22],
		"boss_roar":     [0.32, 160.0,  65.0, "saw",    0.30],
		"vent_steam":    [0.10, 820.0, 440.0, "noise",  0.14],
		"hurt":          [0.18, 190.0,  70.0, "saw",    0.30],
		"heal":          [0.24, 340.0, 620.0, "sine",   0.22],
		"pickup":        [0.18, 520.0, 880.0, "sine",   0.20],
		"overheat":      [0.22, 420.0, 140.0, "noise",  0.24],
		"rewind":        [0.28, 720.0, 260.0, "sine",   0.24],
		"rewind_fail":   [0.10, 150.0,  95.0, "sine",   0.16],
		"dodge":    [0.10, 320.0, 160.0, "noise",  0.20],
		"step_stone": [0.05, 160.0, 95.0, "noise", 0.14],
		"step_grass": [0.05, 290.0, 170.0, "noise", 0.12],
		"step_wood":  [0.055, 210.0, 125.0, "noise", 0.14],
		"step_metal": [0.06, 460.0, 220.0, "square", 0.13],
		"step_water": [0.08, 340.0, 520.0, "noise", 0.16],
	}
	var spec: Array = specs.get(kind, [0.08, 320.0, 220.0, "sine", 0.20])
	var dur: float = spec[0]
	var f0: float = spec[1]
	var f1: float = spec[2]
	var wave_type: String = spec[3]
	var amp: float = spec[4]
	var count := int(SAMPLE_RATE * dur)
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(1, count))
		var freq := lerpf(f0, f1, t)
		var env := (1.0 - t) * (1.0 - t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var sample := 0.0
		match wave_type:
			"sine":
				sample = sin(phase)
			"square":
				sample = 1.0 if sin(phase) >= 0.0 else -1.0
			"saw":
				sample = fmod(phase / TAU, 1.0) * 2.0 - 1.0
			"noise":
				sample = (randf() * 2.0 - 1.0) * 0.65 + sin(phase) * 0.35
		var pcm := clampi(int(sample * env * amp * 32767.0), -32768, 32767)
		data[i * 2] = pcm & 0xFF
		data[i * 2 + 1] = (pcm >> 8) & 0xFF
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = SAMPLE_RATE
	wav.data = data
	_sfx_cache[kind] = wav
	return wav
