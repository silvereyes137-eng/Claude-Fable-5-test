extends Area2D
## Pooled projectile for players, pets and enemies.

const Damage := preload("res://src/core/damage.gd")
const Vfx := preload("res://src/entities/vfx.gd")

var vel := Vector2.ZERO
var life := 2.0
var packet_base := 0.0
var school := "physical"
var crit_pct := 0.0
var crit_mul := 1.5
var from_player := true
var source: Node = null
var pierce := 0
var homing := 0.0
var aoe := 0.0
var impact_fx := "impact"
var knock := 0.0
var statuses := {}
var status_chance := 1.0
var status_data := {}
var spr: AnimatedSprite2D
var _hit_set: Dictionary = {}


func _init() -> void:
	collision_layer = 0
	monitoring = true
	monitorable = false
	var cs := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 5.0
	cs.shape = shape
	add_child(cs)
	spr = AnimatedSprite2D.new()
	add_child(spr)
	body_entered.connect(_on_body)
	area_entered.connect(_on_area)


func launch(fx: String, pos: Vector2, dir: Vector2, speed: float, p_from_player: bool) -> void:
	global_position = pos
	vel = dir.normalized() * speed
	rotation = dir.angle()
	from_player = p_from_player
	_hit_set.clear()
	visible = true
	life = 2.2
	spr.sprite_frames = Assets.sprite_frames("fx")
	var anim := fx.replace("fx/", "")
	spr.play(anim)
	# masks: walls(1) + enemies(4) for player shots; walls + player(2) for enemy shots
	collision_mask = (1 | 8) if from_player else (1 | 2)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		_die(false)
		return
	if homing > 0.0 and from_player:
		var t := _nearest_enemy()
		if t != null:
			var want := (t.global_position - global_position).normalized()
			vel = vel.slerp(want * vel.length(), clampf(homing * delta, 0.0, 1.0))
			rotation = vel.angle()
	position += vel * delta


func _nearest_enemy() -> Node2D:
	if Game.current_area == null:
		return null
	var best: Node2D = null
	var best_d := 90000.0
	for e in Game.current_area.live_enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var d: float = global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _on_body(body: Node) -> void:
	if body is TileMapLayer or body is StaticBody2D:
		_die(true)


func _on_area(area: Area2D) -> void:
	var target: Node = area.get_parent()
	if target == null or _hit_set.has(target.get_instance_id()):
		return
	if from_player and target.is_in_group("enemies"):
		_hit_set[target.get_instance_id()] = true
		_hit(target)
	elif not from_player and target.is_in_group("player"):
		_hit_set[target.get_instance_id()] = true
		_hit(target)


func _hit(target: Node) -> void:
	if source != null and not is_instance_valid(source):
		source = null
	if aoe > 0.0:
		_explode()
		return
	var pk = Damage.roll(packet_base, school, crit_pct, crit_mul, source)
	pk.knock = vel.normalized() * knock
	pk.statuses = statuses
	pk.status_chance = status_chance
	pk.tags = status_data.duplicate()
	pk.source_atk = int(packet_base)
	target.take_damage(pk)
	Vfx.spawn(impact_fx, global_position, 1.0)
	if pierce > 0:
		pierce -= 1
	else:
		_die(false)


func _explode() -> void:
	if source != null and not is_instance_valid(source):
		source = null
	Vfx.spawn(impact_fx, global_position, maxf(1.0, aoe / 18.0))
	Aud.play("explosion", -6.0)
	if Game.current_area != null:
		for e in Game.current_area.live_enemies if from_player else [Game.player]:
			if e == null or not is_instance_valid(e) or e.dead:
				continue
			if e.global_position.distance_to(global_position) <= aoe + 8.0:
				var pk = Damage.roll(packet_base, school, crit_pct, crit_mul, source)
				pk.knock = (e.global_position - global_position).normalized() * knock
				pk.statuses = statuses
				pk.status_chance = status_chance
				pk.source_atk = int(packet_base)
				e.take_damage(pk)
	_die(false)


func _die(wall: bool) -> void:
	if wall and aoe > 0.0:
		_explode()
		return
	if wall:
		Vfx.spawn("impact", global_position, 0.7)
	set_physics_process(false)
	Pools.release("projectile", self)
