extends AnimatedSprite2D
## Pooled one-shot effect sprite. VFX.spawn(...) helper lives here as statics.

var follow: Node2D = null
var follow_offset := Vector2.ZERO


func _ready() -> void:
	if not animation_finished.is_connected(_done):
		animation_finished.connect(_done)


func setup(fx: String, pos: Vector2, p_scale: float = 1.0, tint: Color = Color.WHITE,
		rot: float = 0.0, flip: bool = false) -> void:
	sprite_frames = Assets.sprite_frames("fx")
	visible = true
	global_position = pos
	scale = Vector2(p_scale, p_scale)
	modulate = tint
	rotation = rot
	flip_h = flip
	follow = null
	var anim := fx.replace("fx/", "")
	if sprite_frames.has_animation(anim):
		play(anim)
		if sprite_frames.get_animation_loop(anim):
			# looping effects auto-release after 3s
			var t := get_tree().create_timer(3.0)
			t.timeout.connect(_done, CONNECT_ONE_SHOT)
	else:
		_done()


func _process(_delta: float) -> void:
	if follow != null and is_instance_valid(follow):
		global_position = follow.global_position + follow_offset


func _done() -> void:
	if visible:
		stop()
		Pools.release("vfx", self)


static func spawn(fx: String, pos: Vector2, p_scale: float = 1.0,
		tint: Color = Color.WHITE, rot: float = 0.0, flip: bool = false) -> Node:
	if Game.current_area == null:
		return null
	var v: AnimatedSprite2D = Pools.acquire("vfx")
	Game.current_area.fx_layer.add_child(v)
	v.setup(fx, pos, p_scale, tint, rot, flip)
	return v
