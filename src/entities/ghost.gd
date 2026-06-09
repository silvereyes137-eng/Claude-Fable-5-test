extends Sprite2D
## Pooled afterimage for dodges/dashes.

var _t := 0.0


func show_ghost(src: AnimatedSprite2D) -> void:
	visible = true
	var frames := src.sprite_frames
	texture = frames.get_frame_texture(src.animation, src.frame)
	flip_h = src.flip_h
	modulate = Color(0.7, 0.8, 1.4, 0.55)
	_t = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	modulate.a = 0.55 * (1.0 - _t / 0.3)
	if _t >= 0.3:
		set_process(false)
		Pools.release("ghost", self)
