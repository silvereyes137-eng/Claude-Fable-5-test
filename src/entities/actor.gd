extends CharacterBody2D
## Base for player / enemies / pets: HP, status controller, hit reactions,
## knockback, flash, damage numbers, blob shadow.

const Damage := preload("res://src/core/damage.gd")
const StatusCtl := preload("res://src/core/status.gd")

var hp := 100
var max_hp := 100
var sprite: AnimatedSprite2D
var shadow: Sprite2D
var status: Node
var knock_vel := Vector2.ZERO
var mass := 1.0
var dead := false
var flash_t := 0.0

const FLASH_TIME := 0.12


func _setup_actor(sprite_prefix: String, shadow_w: float = 14.0) -> void:
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = Assets.sprite_frames(sprite_prefix)
	sprite.centered = true
	shadow = Sprite2D.new()
	shadow.texture = Assets.atlas("fx/shadow_blob")
	shadow.scale = Vector2(shadow_w / 18.0, shadow_w / 18.0)
	shadow.position = Vector2(0, 1)
	shadow.z_index = -1
	add_child(shadow)
	add_child(sprite)
	status = StatusCtl.new()
	status.owner_actor = self
	add_child(status)
	sprite.material = CanvasItemMaterial.new()


func play_anim(name: String) -> void:
	if sprite.sprite_frames.has_animation(name) and sprite.animation != name:
		sprite.play(name)


func is_status_immune(_name: String) -> bool:
	return false


func heal(n: int) -> void:
	if dead:
		return
	hp = mini(max_hp, hp + n)
	if n > 2:
		spawn_number("+%d" % n, Color("76c454"), false)


func spawn_number(text: String, color: Color, big: bool) -> void:
	if not Game.dmg_numbers_enabled:
		return
	if Pools.live("dmgnum") > 40:
		return
	var dn: Node2D = Pools.acquire("dmgnum")
	var parent := get_parent()
	if parent == null:
		Pools.release("dmgnum", dn)
		return
	parent.add_child(dn)
	dn.global_position = global_position + Vector2(randf_range(-6, 6), -14)
	dn.show_value(text, color, big)


func apply_knock(dir: Vector2, force: float) -> void:
	if mass >= 4.0 or force <= 0.0:
		return
	knock_vel += dir.normalized() * force / maxf(0.4, mass)


func flash() -> void:
	flash_t = FLASH_TIME
	if sprite != null:
		sprite.self_modulate = Color(8, 8, 8, 1)


func _update_flash(delta: float) -> void:
	if flash_t > 0.0:
		flash_t -= delta
		if flash_t <= 0.0 and sprite != null:
			sprite.self_modulate = Color.WHITE


func decay_knock(delta: float) -> Vector2:
	knock_vel = knock_vel.move_toward(Vector2.ZERO, 600.0 * delta)
	return knock_vel
