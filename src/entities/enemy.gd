extends "res://src/entities/actor.gd"
## Data-driven monster AI: shared FSM + per-species behavior quirks.
## LOD: 0 = full rate, 1 = think at 5 Hz, 2 = asleep (far off-screen).

const MeleeArc := preload("res://src/entities/melee_arc.gd")
const Vfx := preload("res://src/entities/vfx.gd")
const Pickup := preload("res://src/entities/pickup.gd")

enum S { IDLE, WANDER, CHASE, WINDUP, ATTACK, RECOVER, FLEE, CHARGE, REASSEMBLE, PHASE }

var monster_id := "goblin"
var level := 1
var mstats: Dictionary = {}
var behavior := "skirmish"
var state: int = S.IDLE
var state_t := 0.0
var lod := 0
var home := Vector2.ZERO
var hit_radius := 8.0
var elite_id := ""
var xp_value := 10
var loot_table := "goblin"
var school := "physical"
var base_tint := Color.WHITE

var atk_cd := 0.0
var proj_cd := 0.0
var special_cd := 0.0
var summon_cd := 0.0
var _flank_sign := 1.0
var _strafe_sign := 1.0
var _lunge_dir := Vector2.ZERO
var _charge_target := Vector2.ZERO
var _think_t := 0.0
var _move_dir := Vector2.ZERO
var _path: PackedVector2Array = []
var _path_i := 0
var _repath_t := 0.0
var _reassembled := false
var minions: Array = []
var summoner: Node = null
var drop_loot_on_death := true
var sigil_drop := ""


func setup(p_id: String, p_level: int, p_elite: String = "") -> void:
	monster_id = p_id
	level = p_level
	elite_id = p_elite
	var base: Dictionary = Db.monsters[p_id]
	mstats = Db.monster_scaled(p_id, level)
	behavior = String(base["behavior"])
	school = String(base.get("school", "physical"))
	loot_table = String(base.get("loot", "goblin"))
	xp_value = int(mstats["xp"])
	mass = float(base.get("mass", 1.0))
	_flank_sign = 1.0 if randf() < 0.5 else -1.0
	_strafe_sign = 1.0 if randf() < 0.5 else -1.0
	_setup_actor(String(base["sprite"]), 16.0)
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 6.0
	cs.shape = sh
	cs.position = Vector2(0, 4)
	add_child(cs)
	var hurt := Area2D.new()
	hurt.collision_layer = 8
	hurt.collision_mask = 0
	hurt.monitoring = false
	var hcs := CollisionShape2D.new()
	var hsh := CircleShape2D.new()
	hit_radius = 8.0 + mass * 1.5
	hsh.radius = hit_radius
	hcs.shape = hsh
	hurt.add_child(hcs)
	add_child(hurt)
	hp = int(mstats["hp"])
	max_hp = hp
	if elite_id != "":
		var e: Dictionary = Db.elites[elite_id]
		max_hp = int(max_hp * float(e.get("hp_mul", 2.0)))
		hp = max_hp
		xp_value = int(xp_value * float(e.get("xp_mul", 3.0)))
		base_tint = e.get("tint", Color.WHITE)
		sprite.self_modulate = base_tint
		var sc := float(e.get("scale", 1.2))
		sprite.scale = Vector2(sc, sc)
		shadow.scale *= sc
		mass *= 1.5
	if monster_id == "shade":
		shadow.visible = false
	home = global_position
	atk_cd = randf() * 1.0
	play_anim("idle")
	set_physics_process(true)


func atk_value() -> float:
	var a := float(mstats["atk"])
	if elite_id != "":
		a *= float(Db.elites[elite_id].get("atk_mul", 1.3))
	return a


func is_status_immune(name: String) -> bool:
	var res: Dictionary = Db.monsters[monster_id].get("resists", {})
	if name == "poison" and float(res.get("poison", 1.0)) == 0.0:
		return true
	if name == "stun" and mass >= 4.0:
		return true
	return false


# ----------------------------------------------------------------- damage --
func take_damage(pk) -> void:
	if dead or state == S.REASSEMBLE:
		return
	var res: Dictionary = Db.monsters[monster_id].get("resists", {})
	if res.has(pk.school) and float(res[pk.school]) == 0.0:
		spawn_number("IMMUNE", Color("807d94"), false)
		return
	var dmg := Damage.mitigate(pk, float(mstats.get("armor", 0)), res)
	dmg = int(dmg * status.damage_taken_mul())
	dmg = maxi(1, dmg)
	hp -= dmg
	flash()
	var col: Color = Db.SCHOOL_COLOR.get(pk.school, Color.WHITE)
	if pk.is_crit:
		col = Color("ffe88a")
		Aud.play("hit_crit", -4.0)
		Game.hitstop()
	else:
		Aud.play(["hit_1", "hit_2"][randi() % 2], -8.0)
	spawn_number(str(dmg), col, pk.is_crit)
	if pk.knock.length() > 0.0:
		apply_knock(pk.knock, pk.knock.length())
	for st in pk.statuses:
		if randf() < pk.status_chance:
			status.apply(st, float(pk.statuses[st]),
				{"dps": maxf(2.0, pk.source_atk * 0.25), "slow": 0.4})
	# player on-hit lifesteal
	if pk.source != null and is_instance_valid(pk.source) and pk.source.is_in_group("player"):
		pk.source.on_dealt_damage(dmg)
		# chilled enemies take more from mage talent
		if status.has_effect("chill"):
			var amp: float = pk.source.get_mod("chill_amp", 0.0)
			if amp > 0.0:
				status.apply("chill_amp", 1.0, {"amt": amp})
	# aggro
	if state in [S.IDLE, S.WANDER]:
		_enter(S.CHASE)
	Events.damage_dealt.emit(self, pk)
	if hp <= 0:
		_pre_death(pk)


func _pre_death(pk) -> void:
	# skeleton reassembles once - unless shattered by a crit
	var base: Dictionary = Db.monsters[monster_id]
	if bool(base.get("reassemble", false)) and not _reassembled and not pk.is_crit:
		_reassembled = true
		_enter(S.REASSEMBLE)
		hp = 0
		velocity = Vector2.ZERO
		play_anim("death")
		return
	die()


func die() -> void:
	if dead:
		return
	dead = true
	hp = 0
	status.clear_all()
	velocity = Vector2.ZERO
	set_deferred("collision_layer", 0)
	play_anim("death")
	Aud.play(["mon_die_1", "mon_die_2"][randi() % 2], -6.0)
	# slime split
	var base: Dictionary = Db.monsters[monster_id]
	var split_id := String(base.get("split", ""))
	if elite_id != "":
		split_id = ""
	if split_id != "" and Game.current_area != null:
		for i in int(base.get("split_n", 2)):
			var off := Vector2(randf_range(-12, 12), randf_range(-12, 12))
			Game.current_area.spawn_monster(split_id, level, global_position + off)
	# necromancer minions crumble
	for m in minions:
		if is_instance_valid(m) and not m.dead:
			m.die()
	if summoner != null and is_instance_valid(summoner):
		summoner.minions.erase(self)
	# rewards
	if drop_loot_on_death:
		Pickup.drop_xp(xp_value, global_position)
		Pickup.drop_loot(loot_table, global_position, level)
		if elite_id != "":
			Pickup.drop_loot("chest_iron", global_position, level)
		if sigil_drop != "":
			var it: Node2D = Pools.acquire("pickup")
			Game.current_area.entity_layer.add_child(it)
			it.setup("item", global_position, {"item": {"id": sigil_drop, "rarity": "legendary", "ilvl": level, "n": 1}})
	if Game.player != null and is_instance_valid(Game.player):
		Game.player.on_kill(self)
	Events.enemy_died.emit(self, monster_id)
	# fade out corpse then free
	var tw := create_tween()
	tw.tween_interval(1.1)
	tw.tween_property(self, "modulate:a", 0.0, 0.6)
	tw.tween_callback(queue_free)
	set_physics_process(false)


func lose_aggro() -> void:
	if state == S.CHASE:
		_enter(S.WANDER)


func start_flee(dur: float) -> void:
	_enter(S.FLEE)
	state_t = -dur + 1.4  # flee lasts longer than default


# -------------------------------------------------------------------- FSM --
func _enter(s: int) -> void:
	state = s
	state_t = 0.0


func _physics_process(delta: float) -> void:
	if dead:
		return
	_update_flash(delta)
	if lod == 2:
		return
	state_t += delta
	atk_cd = maxf(0.0, atk_cd - delta)
	proj_cd = maxf(0.0, proj_cd - delta)
	special_cd = maxf(0.0, special_cd - delta)
	summon_cd = maxf(0.0, summon_cd - delta)
	_repath_t = maxf(0.0, _repath_t - delta)

	if status.stunned():
		velocity = decay_knock(delta)
		move_and_slide()
		return

	var think_interval := 0.06 if lod == 0 else 0.2
	_think_t -= delta
	if _think_t <= 0.0:
		_think_t = think_interval
		_think()

	var spd: float = float(mstats["speed"]) * status.speed_mul()
	match state:
		S.WINDUP:
			velocity = decay_knock(delta)
		S.ATTACK:
			velocity = decay_knock(delta)
		S.CHARGE:
			velocity = _lunge_dir * float(_charge_speed()) + decay_knock(delta)
			_charge_contact()
		S.REASSEMBLE:
			velocity = Vector2.ZERO
			if state_t > 2.6:
				hp = int(max_hp * 0.45)
				_enter(S.CHASE)
				play_anim("rise")
				Aud.play("summon", -8.0)
		_:
			velocity = _move_dir * spd + decay_knock(delta)
	move_and_slide()
	_animate()


func _charge_speed() -> float:
	if behavior == "circler":
		return float(Db.monsters[monster_id].get("lunge_speed", 220.0))
	return float(Db.monsters[monster_id].get("charge", {}).get("speed", 220.0))


func _player_valid() -> bool:
	return Game.player != null and is_instance_valid(Game.player) and not Game.player.dead


func _player_visible() -> bool:
	if not _player_valid():
		return false
	if Game.player.status != null and Game.player.status.has_effect("stealth"):
		return false
	return true


func _dist_to_player() -> float:
	if not _player_valid():
		return 99999.0
	return global_position.distance_to(Game.player.global_position)


func _think() -> void:
	var base: Dictionary = Db.monsters[monster_id]
	var aggro := float(base.get("aggro", 140.0))
	if Game.is_night() and Game.current_area != null and Game.current_area.area_kind == "overworld":
		aggro *= 1.3
	match state:
		S.IDLE:
			_move_dir = Vector2.ZERO
			if state_t > randf_range(1.0, 2.5):
				_enter(S.WANDER)
			if _player_visible() and _dist_to_player() < aggro:
				_enter(S.CHASE)
		S.WANDER:
			if state_t < 0.1 or _move_dir == Vector2.ZERO:
				var ang := randf() * TAU
				_move_dir = Vector2(cos(ang), sin(ang)) * 0.4
				if global_position.distance_to(home) > 70.0:
					_move_dir = (home - global_position).normalized() * 0.5
			if state_t > randf_range(1.2, 2.4):
				_enter(S.IDLE)
			if _player_visible() and _dist_to_player() < aggro:
				_enter(S.CHASE)
		S.CHASE:
			_chase_think()
		S.WINDUP:
			_move_dir = Vector2.ZERO
			if state_t >= _windup_time():
				_begin_strike()
		S.ATTACK:
			if state_t >= 0.42:
				_enter(S.RECOVER if behavior == "skirmish" else S.CHASE)
		S.RECOVER:
			if _player_valid():
				_move_dir = (global_position - Game.player.global_position).normalized() * 0.8
			if state_t > 0.8:
				_enter(S.CHASE)
		S.FLEE:
			if _player_valid():
				_move_dir = (global_position - Game.player.global_position).normalized()
			if state_t > 1.6:
				_enter(S.CHASE)
		S.CHARGE:
			if state_t > 0.9:
				_end_charge()
		S.PHASE:
			_move_dir = Vector2.ZERO
			if state_t > 0.5:
				_do_teleport()


func _windup_time() -> float:
	return 0.45 if behavior in ["circler", "bruiser"] else 0.25


func _chase_think() -> void:
	if not _player_visible():
		if state_t > 3.0:
			_enter(S.WANDER)
		_move_dir = Vector2.ZERO
		return
	var d := _dist_to_player()
	var base: Dictionary = Db.monsters[monster_id]
	var atk_range := float(base.get("atk_range", 18.0)) + hit_radius
	# leash
	if Game.current_area != null and Game.current_area.area_kind == "overworld" \
			and global_position.distance_to(home) > 360.0:
		_enter(S.FLEE)
		return
	match behavior:
		"skirmish":
			_steer_to(_flank_point(), 1.0)
			if d < atk_range and atk_cd <= 0.0:
				_enter(S.WINDUP)
		"circler":
			if special_cd <= 0.0 and d < 90.0 and d > 30.0:
				_enter(S.WINDUP)
			elif d > 56.0:
				_steer_to(Game.player.global_position, 1.0)
			else:
				var tangent := (global_position - Game.player.global_position).orthogonal().normalized() * _strafe_sign
				_move_dir = tangent
		"blob", "relentless":
			_steer_to(Game.player.global_position, 1.0)
			if d < atk_range and atk_cd <= 0.0:
				_enter(S.WINDUP)
		"spitter":
			var pd: Dictionary = base.get("proj", {})
			if d < 44.0:
				if atk_cd <= 0.0:
					_enter(S.WINDUP)
				else:
					_move_dir = (global_position - Game.player.global_position).normalized()
			elif d < float(pd.get("range", 120.0)) and proj_cd <= 0.0:
				_shoot(pd)
				proj_cd = float(pd.get("cd", 3.0))
				_move_dir = Vector2.ZERO
			else:
				_steer_to(Game.player.global_position, 0.9)
		"bruiser":
			var ch: Dictionary = base.get("charge", {})
			if special_cd <= 0.0 and d > 50.0 and d < float(ch.get("range", 110.0)):
				_start_charge()
			else:
				_steer_to(Game.player.global_position, 1.0)
				if d < atk_range and atk_cd <= 0.0:
					_enter(S.WINDUP)
		"phantom":
			if special_cd <= 0.0 and d > 60.0:
				_enter(S.PHASE)
				play_anim("phase")
				Aud.play("shade_phase", -10.0)
			else:
				_steer_to(Game.player.global_position, 1.0)
				if d < atk_range and atk_cd <= 0.0:
					_enter(S.WINDUP)
		"summoner":
			var sm: Dictionary = _summon_def()
			minions = minions.filter(func(m): return is_instance_valid(m) and not m.dead)
			if summon_cd <= 0.0 and minions.size() < int(sm.get("max", 3)):
				_do_summon(sm)
			elif d < 80.0:
				_move_dir = (global_position - Game.player.global_position).normalized()
			else:
				var pd2: Dictionary = _proj_def()
				if d < float(pd2.get("range", 170.0)) and proj_cd <= 0.0:
					_shoot(pd2)
					proj_cd = float(pd2.get("cd", 2.4))
				_move_dir = Vector2.ZERO if d < 140.0 else (Game.player.global_position - global_position).normalized() * 0.7


func _summon_def() -> Dictionary:
	return Db.monsters[monster_id].get("summon", {})


func _proj_def() -> Dictionary:
	return Db.monsters[monster_id].get("proj", {})


func _flank_point() -> Vector2:
	var to := global_position - Game.player.global_position
	return Game.player.global_position + to.orthogonal().normalized() * _flank_sign * 10.0


func _steer_to(target: Vector2, weight: float) -> void:
	var dir := (target - global_position).normalized() * weight
	# wall check: if moving into wall, try A* path
	if Game.current_area != null:
		if _path.size() > 0 and _path_i < _path.size():
			var wp := _path[_path_i]
			if global_position.distance_to(wp) < 10.0:
				_path_i += 1
			if _path_i < _path.size():
				_move_dir = (_path[_path_i] - global_position).normalized()
				return
		if not Game.current_area.dir_walkable(global_position, dir, 14.0):
			if _repath_t <= 0.0:
				_repath_t = 0.6
				_path = Game.current_area.find_path(global_position, target)
				_path_i = 0
			if _path.size() > 1:
				_path_i = mini(1, _path.size() - 1)
				_move_dir = (_path[_path_i] - global_position).normalized()
				return
	_path = []
	_move_dir = dir
	# soft separation from other enemies
	for e in get_tree().get_nodes_in_group("enemies"):
		if e == self or not is_instance_valid(e) or e.dead:
			continue
		var d: float = global_position.distance_squared_to(e.global_position)
		if d < 196.0 and d > 0.01:
			_move_dir += (global_position - e.global_position).normalized() * 0.35


# ---------------------------------------------------------------- attacks --
func _begin_strike() -> void:
	_enter(S.ATTACK)
	play_anim("attack")
	sprite.frame = 0
	atk_cd = float(Db.monsters[monster_id].get("atk_cd", 1.5))
	if behavior == "circler":
		# lunge instead of standing strike
		_lunge_dir = (Game.player.global_position - global_position).normalized()
		_enter(S.CHARGE)
		special_cd = 3.0
		return
	# delayed hit
	var timer := get_tree().create_timer(0.22)
	timer.timeout.connect(_strike_moment)


func _strike_moment() -> void:
	if dead or not _player_valid() or status.stunned():
		return
	var base: Dictionary = Db.monsters[monster_id]
	var reach := float(base.get("atk_range", 18.0)) + hit_radius + 4.0
	var dir := (Game.player.global_position - global_position).normalized()
	var opts := {"from_player": false, "knock": 70.0 * mass}
	if base.has("poison_bite"):
		opts["statuses"] = {"poison": float(base["poison_bite"])}
	var dmg := atk_value()
	var hits := MeleeArc.strike(global_position, dir, reach, 100.0, dmg, school,
		2.0, 1.5, self, opts)
	# orc slam: AoE component
	var slam: Dictionary = base.get("slam", {}) if behavior == "bruiser" else {}
	if not slam.is_empty() and special_cd <= 0.0:
		Vfx.spawn("warcry_ring", global_position, 1.0, Color(1.2, 0.7, 0.5))
		Game.shake(4.0)
		Aud.play("charge_hit", -6.0)
		MeleeArc.strike(global_position, Vector2.RIGHT, float(slam.get("radius", 34.0)),
			360.0, dmg * float(slam.get("dmg", 1.4)), "physical", 0.0, 1.5, self,
			{"from_player": false, "knock": 140.0})
	# shade drain
	if hits > 0 and behavior == "phantom":
		var drain := float(base.get("drain", 0.0))
		if drain > 0.0:
			heal(int(dmg * drain))
			Vfx.spawn("heal", global_position, 0.8, Color(0.8, 0.6, 1.4))


func _shoot(pd: Dictionary) -> void:
	if pd.is_empty() or Game.current_area == null:
		return
	play_anim("attack")
	sprite.frame = 0
	Aud.play("shadow_cast" if monster_id != "spider" else "web", -10.0)
	var p: Area2D = Pools.acquire("projectile")
	Game.current_area.fx_layer.add_child(p)
	var dir := (Game.player.global_position - global_position).normalized()
	p.packet_base = atk_value() * float(pd.get("dmg", 1.0))
	p.school = "shadow" if monster_id != "spider" else "physical"
	p.crit_pct = 0.0
	p.crit_mul = 1.5
	p.source = self
	p.pierce = 0
	p.homing = 0.0
	p.aoe = 0.0
	p.impact_fx = "shadow_burst" if monster_id != "spider" else "impact"
	p.knock = 30.0
	p.statuses = pd.get("status", {})
	p.status_chance = 1.0
	p.launch(String(pd.get("fx", "shadow_bolt")), global_position + dir * 10.0,
		dir, float(pd.get("speed", 180.0)), false)


func _start_charge() -> void:
	special_cd = float(Db.monsters[monster_id].get("charge", {}).get("cd", 6.0))
	_lunge_dir = (Game.player.global_position - global_position).normalized()
	_enter(S.CHARGE)
	play_anim("charge")
	Aud.play("warcry", -10.0)


func _charge_contact() -> void:
	if not _player_valid():
		return
	if global_position.distance_to(Game.player.global_position) < hit_radius + 8.0:
		var pk = Damage.create(atk_value() * 1.3, "physical", self)
		pk.knock = _lunge_dir * 180.0
		pk.source_atk = int(atk_value())
		Game.player.take_damage(pk)
		_end_charge()


func _end_charge() -> void:
	if behavior == "circler":
		special_cd = 2.5
	_enter(S.RECOVER)


func _do_teleport() -> void:
	special_cd = float(Db.monsters[monster_id].get("teleport_cd", 5.0))
	if _player_valid() and Game.current_area != null:
		var ang := randf() * TAU
		var dest: Vector2 = Game.player.global_position + Vector2(cos(ang), sin(ang)) * 30.0
		global_position = Game.current_area.nearest_walkable(dest)
		Vfx.spawn("shadow_burst", global_position, 0.8)
	_enter(S.CHASE)


func _do_summon(sm: Dictionary) -> void:
	summon_cd = float(sm.get("cd", 7.0))
	play_anim("attack")
	Aud.play("summon", -6.0)
	Vfx.spawn("summon_circle", global_position + Vector2(0, 8), 1.0)
	var timer := get_tree().create_timer(0.6)
	timer.timeout.connect(func() -> void:
		if dead or Game.current_area == null:
			return
		var off := Vector2(randf_range(-24, 24), randf_range(-20, 20))
		var m: Node2D = Game.current_area.spawn_monster(String(sm.get("what", "skeleton")),
			level, global_position + off)
		if m != null:
			m.summoner = self
			m.drop_loot_on_death = false
			minions.append(m)
			Vfx.spawn("summon_circle", m.global_position, 0.8))


# ------------------------------------------------------------------- anim --
func _animate() -> void:
	if dead or state == S.REASSEMBLE:
		return
	if velocity.length() > 4.0:
		sprite.flip_h = velocity.x < -0.5 if absf(velocity.x) > 0.5 else sprite.flip_h
	elif _player_valid() and state in [S.CHASE, S.WINDUP, S.ATTACK]:
		sprite.flip_h = Game.player.global_position.x < global_position.x
	match state:
		S.ATTACK, S.WINDUP:
			pass  # attack anim already playing (windup holds first frame)
		S.CHARGE:
			play_anim("charge" if sprite.sprite_frames.has_animation("charge") else "walk")
		_:
			if velocity.length() > 8.0:
				play_anim("walk")
			else:
				play_anim("idle")


func flash() -> void:
	flash_t = FLASH_TIME
	if sprite != null:
		sprite.self_modulate = Color(8, 8, 8, 1)


func _update_flash(delta: float) -> void:
	if flash_t > 0.0:
		flash_t -= delta
		if flash_t <= 0.0 and sprite != null:
			sprite.self_modulate = base_tint
