extends Camera2D
## Player camera: 3x zoom, smoothing, trauma-based shake.

var _shake := 0.0


func _ready() -> void:
	zoom = Vector2(3.0, 3.0)
	position_smoothing_enabled = true
	position_smoothing_speed = 7.0
	make_current()


func add_shake(amount: float) -> void:
	_shake = minf(10.0, _shake + amount)


func _process(delta: float) -> void:
	if _shake > 0.01:
		_shake = maxf(0.0, _shake - 18.0 * delta)
		offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	else:
		offset = Vector2.ZERO


func set_limits(rect: Rect2) -> void:
	limit_left = int(rect.position.x)
	limit_top = int(rect.position.y)
	limit_right = int(rect.end.x)
	limit_bottom = int(rect.end.y)
