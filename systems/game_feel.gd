extends Node

## Shared game-feel utilities: hit-stop, camera trauma shake, squash-and-stretch,
## particle bursts, and lightweight procedural SFX so every action has tactile punch.

var _hit_stop_id: int = 0
var _sfx_cache: Dictionary = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
const SAMPLE_RATE := 22050

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in range(8):
		var p := AudioStreamPlayer.new()
		p.bus = "Master"
		p.volume_db = -10.0
		add_child(p)
		_sfx_players.append(p)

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
	node.scale = target_scale
	var tw := node.create_tween()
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
		"jump":     [0.11, 240.0, 480.0, "sine",   0.25],
		"land":     [0.08, 120.0,  60.0, "noise",  0.22],
		"slash":    [0.09, 520.0, 180.0, "noise",  0.24],
		"pogo":     [0.12, 380.0, 760.0, "square", 0.22],
		"shoot":    [0.10, 680.0, 220.0, "square", 0.20],
		"hit":      [0.09, 260.0,  90.0, "square", 0.28],
		"hurt":     [0.18, 190.0,  70.0, "saw",    0.32],
		"heal":     [0.24, 340.0, 620.0, "sine",   0.24],
		"pickup":   [0.18, 520.0, 880.0, "sine",   0.22],
		"overheat": [0.22, 420.0, 140.0, "noise",  0.26],
		"rewind":   [0.28, 720.0, 260.0, "sine",   0.25],
		"dodge":    [0.10, 320.0, 160.0, "noise",  0.20],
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
