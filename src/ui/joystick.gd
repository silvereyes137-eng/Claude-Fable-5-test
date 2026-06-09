extends Control
## Floating virtual joystick: appears where the left half is touched.

var vector := Vector2.ZERO
var _touch_id := -1
var _origin := Vector2.ZERO
var base_spr: TextureRect
var knob_spr: TextureRect
const RADIUS := 52.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_spr = TextureRect.new()
	base_spr.texture = Assets.ui_tex("joy_base")
	base_spr.custom_minimum_size = Vector2(120, 120)
	base_spr.stretch_mode = TextureRect.STRETCH_SCALE
	base_spr.size = Vector2(120, 120)
	base_spr.visible = false
	base_spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base_spr)
	knob_spr = TextureRect.new()
	knob_spr.texture = Assets.ui_tex("joy_knob")
	knob_spr.size = Vector2(48, 48)
	knob_spr.stretch_mode = TextureRect.STRETCH_SCALE
	knob_spr.visible = false
	knob_spr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(knob_spr)


func _unhandled_input(event: InputEvent) -> void:
	if Game.state != Game.State.PLAYING or get_tree().paused:
		if _touch_id != -1:
			_release()
		return
	if event is InputEventScreenTouch:
		if event.pressed and _touch_id == -1 and event.position.x < get_viewport_rect().size.x * 0.45:
			_touch_id = event.index
			_origin = event.position
			vector = Vector2.ZERO
			base_spr.visible = true
			knob_spr.visible = true
			base_spr.position = _origin - base_spr.size / 2.0
			knob_spr.position = _origin - knob_spr.size / 2.0
		elif not event.pressed and event.index == _touch_id:
			_release()
	elif event is InputEventScreenDrag and event.index == _touch_id:
		var delta: Vector2 = event.position - _origin
		vector = (delta / RADIUS).limit_length(1.0)
		knob_spr.position = _origin + vector * RADIUS - knob_spr.size / 2.0


func _release() -> void:
	_touch_id = -1
	vector = Vector2.ZERO
	base_spr.visible = false
	knob_spr.visible = false
