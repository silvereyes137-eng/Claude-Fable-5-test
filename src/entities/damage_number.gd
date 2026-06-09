extends Node2D
## Pooled floating combat text.

var label: Label
var _t := 0.0
var _dur := 0.8
var _rise := 24.0


func _ready() -> void:
	if label == null:
		label = Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(label)


func show_value(text: String, color: Color, big: bool) -> void:
	if label == null:
		_ready()
	visible = true
	label.text = text
	label.add_theme_font_override("font", Assets.font_out_big if big else Assets.font_out)
	label.add_theme_font_size_override("font_size", 18 if big else 9)
	label.add_theme_color_override("font_color", color)
	label.position = Vector2(-30, -10)
	label.size = Vector2(60, 14)
	scale = Vector2(1.3, 1.3) if big else Vector2.ONE
	modulate.a = 1.0
	_t = 0.0
	_dur = 1.0 if big else 0.75
	_rise = 30.0 if big else 22.0
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	position.y -= _rise * delta * (1.0 - _t / _dur * 0.5)
	if _t > _dur * 0.5:
		modulate.a = 1.0 - (_t - _dur * 0.5) / (_dur * 0.5)
	if _t >= _dur:
		set_process(false)
		Pools.release("dmgnum", self)
