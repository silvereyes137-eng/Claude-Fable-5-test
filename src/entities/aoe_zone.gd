extends Node2D
## Pooled persistent ground zone: burning ground, time-warp field, poison cloud.
## Ticks targets inside its radius.

const Damage := preload("res://src/core/damage.gd")

var radius := 30.0
var duration := 3.0
var tick_dmg := 0.0
var school := "fire"
var slow := 0.0
var statuses := {}
var from_player := true
var source: Node = null
var _tick := 0.0
var spr: AnimatedSprite2D
var _t := 0.0


func _init() -> void:
	spr = AnimatedSprite2D.new()
	add_child(spr)


func setup(fx: String, pos: Vector2, p_radius: float, p_duration: float, opts: Dictionary) -> void:
	global_position = pos
	radius = p_radius
	duration = p_duration
	tick_dmg = float(opts.get("tick_dmg", 0.0))
	school = String(opts.get("school", "fire"))
	slow = float(opts.get("slow", 0.0))
	statuses = opts.get("statuses", {})
	from_player = bool(opts.get("from_player", true))
	source = opts.get("source", null)
	_t = 0.0
	_tick = 0.0
	visible = true
	spr.sprite_frames = Assets.sprite_frames("fx")
	var anim := fx.replace("fx/", "")
	if spr.sprite_frames.has_animation(anim):
		spr.play(anim)
	spr.scale = Vector2.ONE * maxf(0.6, p_radius / 24.0)
	spr.modulate = opts.get("tint", Color.WHITE)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t >= duration:
		set_physics_process(false)
		Pools.release("zone", self)
		return
	if _t > duration - 0.5:
		spr.modulate.a = (duration - _t) * 2.0
	_tick += delta
	if _tick < 0.5:
		return
	_tick -= 0.5
	if Game.current_area == null:
		return
	if source != null and not is_instance_valid(source):
		source = null
	var targets: Array = Game.current_area.live_enemies if from_player else [Game.player]
	for tg in targets:
		if tg == null or not is_instance_valid(tg) or tg.dead:
			continue
		if tg.global_position.distance_to(global_position) > radius:
			continue
		if slow > 0.0 and tg.status != null:
			tg.status.apply("slow_field", 0.6, {"slow": slow})
		if tick_dmg > 0.0:
			var pk = Damage.create(tick_dmg * 0.5, school, source)
			pk.tags["dot"] = true
			for st in statuses:
				pk.statuses[st] = statuses[st]
			pk.source_atk = int(tick_dmg)
			tg.take_damage(pk)
