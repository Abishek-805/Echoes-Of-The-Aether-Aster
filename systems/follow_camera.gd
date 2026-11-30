extends Camera2D

## Metroidvania follow camera with directional look-ahead and real-time trauma shake.

@export var look_ahead_x: float = 34.0
@export var look_ahead_y: float = 24.0
@export var look_ahead_speed: float = 4.5
@export var decay: float = 2.4
@export var max_offset: Vector2 = Vector2(9.0, 6.0)

var target: Node2D
var trauma: float = 0.0
var _shake_t: float = 0.0
var _look_x: float = 0.0
var _look_y: float = 0.0
var shake_strength: float = 1.0
var arena_lock: Rect2 = Rect2()

func _ready() -> void:
	position_smoothing_enabled = true
	position_smoothing_speed = 8.0
	drag_horizontal_enabled = true
	drag_vertical_enabled = true
	drag_left_margin = 0.08
	drag_right_margin = 0.08
	drag_top_margin = 0.14
	drag_bottom_margin = 0.12

func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)

func _process(dt: float) -> void:
	var real_dt := dt / maxf(Engine.time_scale, 0.0001)
	if is_instance_valid(target):
		var facing: float = float(target.get("facing")) if target.get("facing") != null else 1.0
		_look_x = lerpf(_look_x, facing * look_ahead_x, minf(1.0, real_dt * look_ahead_speed))
		var target_vy: float = float(target.get("velocity").y) if target.get("velocity") != null else 0.0
		var desired_ly := clampf(target_vy * 0.06, -16.0, look_ahead_y) if absf(target_vy) > 90.0 else 0.0
		_look_y = lerpf(_look_y, desired_ly, minf(1.0, real_dt * 3.8))
	if trauma > 0.0:
		trauma = maxf(0.0, trauma - decay * real_dt)
		var shake := trauma * trauma * shake_strength
		_shake_t += real_dt * 34.0
		offset = Vector2(
			_look_x + max_offset.x * shake * (sin(_shake_t * 1.7) * 0.7 + cos(_shake_t * 3.1) * 0.3),
			_look_y + max_offset.y * shake * (sin(_shake_t * 2.3) * 0.7 + cos(_shake_t * 2.9) * 0.3)
		)
	else:
		offset = Vector2(_look_x, _look_y)
