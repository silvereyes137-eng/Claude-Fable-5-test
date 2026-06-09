extends "res://src/entities/actor.gd"
## The hero: movement, dodge roll with i-frames, auto-aim, skills, stats.

const Stats := preload("res://src/core/stats.gd")
const Skills := preload("res://src/entities/player_skills.gd")
const Vfx := preload("res://src/entities/vfx.gd")
const CameraScript := preload("res://src/entities/camera.gd")

var stats: RefCounted
var mp := 50
var facing := "down"
var aim_dir := Vector2.DOWN
var skills: RefCounted
var camera: Camera2D
var hit_radius := 7.0

var rolling := false
var roll_t := 0.0
var roll_dir := Vector2.DOWN
var roll_cd := 0.0
var iframes := 0.0
const ROLL_TIME := 0.38
const ROLL_SPEED := 230.0

var dashing := false
var dash_vel := Vector2.ZERO
var dash_t := 0.0
var _dash_hit: Dictionary = {}
var _dash_skill: Dictionary = {}

var _step_t := 0.0
var _regen_t := 0.0
var _ghost_t := 0.0
var interactables: Array = []
var attack_anim_t := 0.0


func _ready() -> void:
	add_to_group("player")
	_setup_actor(Game.hero["class_id"], 14.0)
	collision_layer = 2
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 5.0
	cs.shape = sh
	cs.position = Vector2(0, 7)
	add_child(cs)
	var hurt := Area2D.new()
	hurt.collision_layer = 2
	hurt.collision_mask = 0
	hurt.monitoring = false
	var hcs := CollisionShape2D.new()
	var hsh := CircleShape2D.new()
	hsh.radius = 7.0
	hcs.shape = hsh
	hurt.add_child(hcs)
	add_child(hurt)
	var inter := Area2D.new()
	inter.collision_layer = 0
	inter.collision_mask = 16
	var ics := CollisionShape2D.new()
	var ish := CircleShape2D.new()
	ish.radius = 22.0
	ics.shape = ish
	inter.add_child(ics)
	add_child(inter)
	inter.area_entered.connect(_on_inter_enter)
	inter.area_exited.connect(_on_inter_exit)
	camera = CameraScript.new()
	add_child(camera)
	skills = Skills.new()
	skills.player = self
	refresh_stats(true)
	play_anim("idle_down")
	Game.player = self


func refresh_stats(full: bool = false) -> void:
	var mods := talent_mods()
	stats = Stats.compute(Game.hero, Game.equipment, mods)
	max_hp = stats.max_hp
	if full:
		hp = max_hp
		mp = stats.max_mp
	hp = mini(hp, max_hp)
	mp = mini(mp, stats.max_mp)
	mass = 1.2
	skills.refresh_mods(mods)
	Events.stats_changed.emit()


func talent_mods() -> Array:
	var out: Array = []
	var nodes: Array = Db.talents[Game.hero["class_id"]]["nodes"]
	for n in nodes:
		if String(n["id"]) in Game.hero["talents"]:
			out.append(n["mod"])
	return out


func get_mod(key: String, def: float = 0.0) -> float:
	var total := def
	for m in talent_mods():
		if m.has(key) and not m.has("skill"):
			total += float(m[key])
	return total


func _physics_process(delta: float) -> void:
	if dead:
		return
	_update_flash(delta)
	iframes = maxf(0.0, iframes - delta)
	roll_cd = maxf(0.0, roll_cd - delta)
	attack_anim_t = maxf(0.0, attack_anim_t - delta)
	skills.update(delta)
	_regen(delta)

	if status.stunned():
		velocity = decay_knock(delta)
		move_and_slide()
		return

	if dashing:
		_do_dash(delta)
		return
	if rolling:
		_do_roll(delta)
		return

	var input_vec := _input_vector()
	var spd: float = stats.speed * status.speed_mul()
	velocity = input_vec * spd + decay_knock(delta)
	move_and_slide()

	if input_vec.length() > 0.1:
		aim_dir = input_vec.normalized()
		_set_facing(input_vec)
		if attack_anim_t <= 0.0:
			play_anim("walk_" + facing)
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = 0.34
			Aud.play("step_grass" if Game.current_area.area_kind == "overworld" else "step_stone", -16.0)
	else:
		if attack_anim_t <= 0.0:
			play_anim("idle_" + facing)

	# keyboard fallbacks (touch goes through HUD buttons)
	if Input.is_action_just_pressed("attack"):
		try_skill(0)
	for i in 4:
		if Input.is_action_just_pressed("skill_%d" % (i + 1)):
			try_skill(i + 1)
	if Input.is_action_just_pressed("dodge"):
		try_roll()
	if Input.is_action_just_pressed("potion"):
		use_potion("potion_hp")
	if Input.is_action_just_pressed("potion_mp"):
		use_potion("potion_mp")
	if Input.is_action_just_pressed("interact"):
		interact()


func _input_vector() -> Vector2:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if Game.hud != null:
		var jv: Vector2 = Game.hud.joystick_vector()
		if jv.length() > v.length():
			v = jv
	return v.limit_length(1.0)


func _set_facing(v: Vector2) -> void:
	if absf(v.x) > absf(v.y):
		facing = "side"
		sprite.flip_h = v.x < 0
	else:
		facing = "down" if v.y > 0 else "up"
		sprite.flip_h = false


func face_target(pos: Vector2) -> void:
	var v := pos - global_position
	if v.length() > 2.0:
		aim_dir = v.normalized()
		_set_facing(v)


func nearest_enemy(max_dist: float = 150.0) -> Node2D:
	var best: Node2D = null
	var best_d := max_dist * max_dist
	if Game.current_area == null:
		return null
	for e in Game.current_area.live_enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var d: float = global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


# ------------------------------------------------------------------ combat --
func try_skill(idx: int) -> void:
	if dead or rolling or dashing or status.stunned():
		return
	skills.try_use(idx)


func try_roll() -> void:
	if dead or rolling or dashing or roll_cd > 0.0 or status.stunned():
		return
	var v := _input_vector()
	roll_dir = v.normalized() if v.length() > 0.1 else aim_dir
	rolling = true
	roll_t = 0.0
	roll_cd = 1.1 + stats.dodge_cd_add
	iframes = ROLL_TIME * 0.8
	status.clear("burn")
	play_anim("roll_" + facing)
	Aud.play("dodge", -6.0)


func _do_roll(delta: float) -> void:
	roll_t += delta
	velocity = roll_dir * ROLL_SPEED * (1.0 - roll_t / ROLL_TIME * 0.35)
	move_and_slide()
	_ghost_t -= delta
	if _ghost_t <= 0.0:
		_ghost_t = 0.07
		_spawn_ghost()
	if roll_t >= ROLL_TIME:
		rolling = false
		play_anim("idle_" + facing)


func start_dash(dir: Vector2, dist: float, skill: Dictionary) -> void:
	dashing = true
	dash_vel = dir.normalized() * 320.0
	dash_t = dist / 320.0
	_dash_hit.clear()
	_dash_skill = skill
	iframes = maxf(iframes, dash_t * 0.6)
	play_anim("roll_" + facing)


func _do_dash(delta: float) -> void:
	dash_t -= delta
	velocity = dash_vel
	move_and_slide()
	_ghost_t -= delta
	if _ghost_t <= 0.0:
		_ghost_t = 0.05
		_spawn_ghost()
	skills.dash_strike(_dash_hit, _dash_skill)
	if dash_t <= 0.0:
		dashing = false
		Game.shake(3.0)
		play_anim("idle_" + facing)


func _spawn_ghost() -> void:
	var g: Sprite2D = Pools.acquire("ghost")
	Game.current_area.fx_layer.add_child(g)
	g.show_ghost(sprite)
	g.global_position = global_position


func take_damage(pk) -> void:
	if dead or iframes > 0.0:
		return
	if status.has_effect("stealth") and not pk.tags.has("dot"):
		return
	var armor: float = stats.armor + status.bonus_armor()
	if int(hp) < int(max_hp * 0.3):
		armor += get_mod("last_stand", 0.0)
	var dmg := preload("res://src/core/damage.gd").mitigate_player(pk, armor, stats.resists)
	dmg = int(dmg * status.damage_taken_mul())
	hp -= dmg
	flash()
	spawn_number(str(dmg), Color("e85d4a"), pk.is_crit)
	if pk.knock.length() > 0.0 and not stats.knock_immune:
		apply_knock(pk.knock, pk.knock.length())
	for st in pk.statuses:
		if randf() < pk.status_chance:
			status.apply(st, float(pk.statuses[st]), {"dps": maxf(2.0, pk.source_atk * 0.3)})
	Game.shake(clampf(dmg * 0.18, 1.0, 5.0))
	Aud.play("hurt", -6.0)
	iframes = maxf(iframes, 0.35)
	Events.damage_dealt.emit(self, pk)
	Events.stats_changed.emit()
	if hp <= 0:
		_die()


func _die() -> void:
	dead = true
	hp = 0
	velocity = Vector2.ZERO
	play_anim("death_" + facing)
	Aud.play("die")
	Game.game_over()


func heal(n: int) -> void:
	super.heal(n)
	Events.stats_changed.emit()


func restore_mana(n: int) -> void:
	mp = mini(stats.max_mp, mp + n)
	Events.stats_changed.emit()


func _regen(delta: float) -> void:
	_regen_t += delta
	if _regen_t < 1.0:
		return
	_regen_t -= 1.0
	if hp < max_hp and stats.hp_regen > 0.0:
		heal(int(stats.hp_regen))
	if mp < stats.max_mp:
		mp = mini(stats.max_mp, mp + int(stats.mp_regen))
		Events.stats_changed.emit()


func use_potion(potion_id: String) -> void:
	for i in Game.inventory.size():
		if Game.inventory[i]["id"] == potion_id:
			Game.use_item(i)
			return
	Events.hud_message.emit("No %s left!" % Db.items[potion_id]["name"], Color("e85d4a"))


func on_kill(enemy: Node) -> void:
	if stats.lifesteal_kill > 0.0:
		heal(int(max_hp * stats.lifesteal_kill))
	skills.on_kill(enemy)


func on_dealt_damage(amount: int) -> void:
	if stats.lifesteal > 0.0 and amount > 0:
		heal(maxi(1, int(amount * stats.lifesteal)))


# ------------------------------------------------------------ interaction --
func _on_inter_enter(area: Area2D) -> void:
	var n := area.get_parent()
	if not interactables.has(n):
		interactables.append(n)
	Events.stats_changed.emit()


func _on_inter_exit(area: Area2D) -> void:
	interactables.erase(area.get_parent())
	Events.stats_changed.emit()


func current_interactable() -> Node:
	var best: Node = null
	var best_d := 99999.0
	for n in interactables:
		if not is_instance_valid(n):
			continue
		var d: float = global_position.distance_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


func interact() -> void:
	var n := current_interactable()
	if n != null and n.has_method("interact"):
		n.interact()
