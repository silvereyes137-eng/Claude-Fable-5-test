extends RefCounted
## Executes the player's 5 skills (basic + 4) from data, applying talent mods.

const MeleeArc := preload("res://src/entities/melee_arc.gd")
const Vfx := preload("res://src/entities/vfx.gd")
const Damage := preload("res://src/core/damage.gd")

var player: Node2D
var cooldowns: Dictionary = {}     # skill_id -> seconds left
var skill_mods: Dictionary = {}    # skill_id -> [mod dicts]
var _orbs: Array = []
var _orb_t := 0.0
var _orb_left := 0.0
var _orb_skill: Dictionary = {}
var _orb_hit_cd: Dictionary = {}
var _spin_left := 0.0
var _spin_tick := 0.0
var _spin_skill: Dictionary = {}
var _next_crit := false


func refresh_mods(mods: Array) -> void:
	skill_mods.clear()
	for m in mods:
		if m.has("skill"):
			var sid := String(m["skill"])
			if not skill_mods.has(sid):
				skill_mods[sid] = []
			skill_mods[sid].append(m)


func skill_ids() -> Array:
	return Db.classes[Game.hero["class_id"]]["skills"]


func skill_def(idx: int) -> Dictionary:
	var ids := skill_ids()
	if idx < 0 or idx >= ids.size():
		return {}
	var base: Dictionary = Db.skills[ids[idx]].duplicate(true)
	base["id"] = ids[idx]
	# apply talent mods
	for m in skill_mods.get(String(ids[idx]), []):
		if m.has("radius_mul"):
			base["radius"] = float(base.get("radius", 30.0)) * float(m["radius_mul"])
		if m.has("aoe_mul"):
			base["aoe"] = float(base.get("aoe", 30.0)) * float(m["aoe_mul"])
		if m.has("dmg_mul"):
			base["dmg"] = float(base.get("dmg", 1.0)) * float(m["dmg_mul"])
		if m.has("cd_add"):
			base["cd"] = maxf(0.5, float(base.get("cd", 1.0)) + float(m["cd_add"]))
		if m.has("duration_add"):
			base["duration"] = float(base.get("duration", 1.0)) + float(m["duration_add"])
		if m.has("stun_add"):
			base["stun"] = float(base.get("stun", 0.0)) + float(m["stun_add"])
		if m.has("count_add"):
			base["count"] = int(base.get("count", 1)) + int(m["count_add"])
		if m.has("ground_fire"):
			base["ground_fire"] = float(m["ground_fire"])
		if m.has("ground_add"):
			base["ground_fire"] = float(base.get("ground_fire", 0.0)) + float(m["ground_add"])
		if m.has("slow_set"):
			base["slow"] = float(m["slow_set"])
		if m.has("execute_set"):
			base["execute"] = float(m["execute_set"])
		if m.has("poison_bonus_add"):
			base["poison_bonus"] = float(base.get("poison_bonus", 1.0)) + float(m["poison_bonus_add"])
		if m.has("homing_mul"):
			base["homing"] = float(base.get("homing", 0.0)) * float(m["homing_mul"])
		if m.has("weaken"):
			base["weaken"] = float(m["weaken"])
		if m.has("twin"):
			base["twin"] = true
		if m.has("haste"):
			base["haste"] = float(m["haste"])
		if m.has("self_haste"):
			base["self_haste"] = float(m["self_haste"])
	return base


func is_unlocked(idx: int) -> bool:
	var s := skill_def(idx)
	return not s.is_empty() and int(Game.hero["level"]) >= int(s.get("unlock", 1))


func cooldown_left(idx: int) -> float:
	return float(cooldowns.get(String(skill_ids()[idx]), 0.0))


func cooldown_frac(idx: int) -> float:
	var s := skill_def(idx)
	var cd := _final_cd(s)
	if cd <= 0.0:
		return 0.0
	return clampf(cooldown_left(idx) / cd, 0.0, 1.0)


func _final_cd(s: Dictionary) -> float:
	var cd: float = float(s.get("cd", 0.0)) * (1.0 - player.stats.cdr)
	if String(s.get("kind", "")) == "melee":
		cd /= player.stats.atk_speed
	return cd


func update(delta: float) -> void:
	for k in cooldowns:
		cooldowns[k] = maxf(0.0, float(cooldowns[k]) - delta)
	_update_orbs(delta)
	_update_spin(delta)


func try_use(idx: int) -> bool:
	var s := skill_def(idx)
	if s.is_empty() or not is_unlocked(idx):
		return false
	var sid := String(s["id"])
	if float(cooldowns.get(sid, 0.0)) > 0.0:
		return false
	var cost := int(float(s.get("mp", 0)) * player.stats.mp_cost_mul)
	if player.mp < cost:
		Events.hud_message.emit("Not enough mana!", Color("5a9ae0"))
		Aud.play("error", -8.0)
		return false
	player.mp -= cost
	cooldowns[sid] = _final_cd(s)
	Events.stats_changed.emit()
	# auto-aim before executing
	var tgt: Node2D = player.nearest_enemy(170.0)
	if tgt != null and String(s["kind"]) in ["melee", "proj", "cone", "beam", "ground"]:
		player.face_target(tgt.global_position)
	_execute(s, tgt)
	return true


func _dmg_base(s: Dictionary) -> float:
	var school := String(s.get("school", "physical"))
	var base: float = float(s.get("dmg", 1.0)) * player.stats.atk * player.stats.dmg_mul
	base *= 1.0 + float(player.stats.school_mul.get(school, 0.0))
	base *= player.status.damage_dealt_mul()
	return base


func _status_data(s: Dictionary) -> Dictionary:
	var out := {}
	for st in s.get("status", {}):
		out[st] = float(s["status"][st])
	return out


func _consume_crit() -> bool:
	if _next_crit:
		_next_crit = false
		player.status.clear("stealth")
		return true
	if player.status.has_effect("stealth"):
		player.status.clear("stealth")
		return true
	return false


func _execute(s: Dictionary, tgt: Node2D) -> void:
	var kind := String(s["kind"])
	player.attack_anim_t = 0.32
	player.play_anim("attack_" + player.facing)
	player.sprite.frame = 0
	match kind:
		"melee": _do_melee(s)
		"spin": _do_spin(s)
		"buff": _do_buff(s)
		"dash": _do_dash(s)
		"proj": _do_proj(s)
		"nova": _do_nova(s)
		"cone": _do_cone(s)
		"ground": _do_ground(s, tgt)
		"teleport": _do_teleport(s, tgt)
		"orbs": _do_orbs(s)
		"field": _do_field(s, tgt)
		"beam": _do_beam(s)
		"stealth": _do_stealth(s)
		"radial_proj": _do_radial(s)


func _do_melee(s: Dictionary) -> void:
	Aud.play(["swing_1", "swing_2", "swing_3"][randi() % 3], -4.0)
	var dir: Vector2 = player.aim_dir
	var fxp: Vector2 = player.global_position + dir * (float(s.get("range", 22.0)) * 0.7)
	Vfx.spawn(String(s.get("arc", "slash_m")), fxp, 1.0,
		Db.SCHOOL_COLOR[String(s.get("school", "physical"))], dir.angle())
	var opts := {
		"knock": float(s.get("knock", 0.0)),
		"statuses": _status_data(s),
		"status_chance": float(s.get("status_chance", 1.0)),
		"force_crit": _consume_crit(),
	}
	if s.has("stun"):
		opts["stun"] = float(s["stun"])
	if s.has("execute"):
		opts["execute"] = float(s["execute"])
	if s.has("poison_bonus"):
		opts["poison_bonus"] = float(s["poison_bonus"])
	# rogue talent: stabs poison sometimes
	if String(s["id"]) == "stab":
		var ch: float = player.get_mod("stab_poison", 0.0)
		if ch > 0.0 and randf() < ch:
			opts["statuses"] = {"poison": 4.0}
	var hits := MeleeArc.strike(player.global_position, dir, float(s.get("range", 22.0)) + 6.0,
		120.0, _dmg_base(s), String(s.get("school", "physical")),
		player.stats.crit, player.stats.crit_dmg, player, opts)
	if hits > 0:
		Game.shake(1.5)
		Game.hitstop()


func _do_spin(s: Dictionary) -> void:
	_spin_skill = s
	_spin_left = float(s.get("duration", 1.2))
	_spin_tick = 0.0
	Aud.play("swing_2", -4.0)


func _update_spin(delta: float) -> void:
	if _spin_left <= 0.0:
		return
	_spin_left -= delta
	_spin_tick -= delta
	player.attack_anim_t = 0.2
	player.play_anim("attack_" + player.facing)
	if _spin_tick <= 0.0:
		var s := _spin_skill
		_spin_tick = float(s.get("duration", 1.2)) / float(s.get("ticks", 4))
		Vfx.spawn("slash_l", player.global_position, float(s.get("radius", 36.0)) / 20.0,
			Color(1, 1, 1, 0.8), randf() * TAU)
		Aud.play("swing_3", -10.0)
		MeleeArc.strike(player.global_position, Vector2.RIGHT, float(s.get("radius", 36.0)),
			360.0, _dmg_base(s), "physical", player.stats.crit, player.stats.crit_dmg,
			player, {"knock": float(s.get("knock", 40.0))})


func _do_buff(s: Dictionary) -> void:
	Aud.play("warcry")
	Vfx.spawn("warcry_ring", player.global_position, 1.2)
	var dur := float(s.get("duration", 6.0))
	for b in s.get("buffs", {}):
		player.status.apply(b, dur)
	if s.has("haste"):
		player.status.apply("haste", dur, {"amt": float(s["haste"])})
	# fear shades
	if s.has("fear_radius") and Game.current_area != null:
		for e in Game.current_area.live_enemies:
			if is_instance_valid(e) and not e.dead and e.monster_id == "shade" \
					and e.global_position.distance_to(player.global_position) < float(s["fear_radius"]):
				e.start_flee(2.5)
	Events.stats_changed.emit()


func _do_dash(s: Dictionary) -> void:
	Aud.play("dodge", -2.0)
	player.start_dash(player.aim_dir, float(s.get("dist", 120.0)), s)


func dash_strike(hit_set: Dictionary, s: Dictionary) -> void:
	if s.is_empty() or Game.current_area == null:
		return
	for e in Game.current_area.live_enemies:
		if not is_instance_valid(e) or e.dead or hit_set.has(e.get_instance_id()):
			continue
		if e.global_position.distance_to(player.global_position) < 18.0:
			hit_set[e.get_instance_id()] = true
			var pk = Damage.roll(_dmg_base(s), "physical", player.stats.crit,
				player.stats.crit_dmg, player)
			pk.knock = player.aim_dir * float(s.get("knock", 100.0))
			pk.statuses = {"stun": float(s.get("stun", 0.8))}
			pk.source_atk = int(_dmg_base(s))
			e.take_damage(pk)
			Vfx.spawn("impact", e.global_position, 1.2)
			Aud.play("charge_hit", -4.0)


func _do_proj(s: Dictionary) -> void:
	Aud.play(String({"fire": "fire_cast", "ice": "frost_cast", "arcane": "arcane_cast",
		"physical": "knife", "shadow": "shadow_cast", "poison": "poison_cast"}.get(
		String(s.get("school", "physical")), "arcane_cast")), -6.0)
	var p: Area2D = Pools.acquire("projectile")
	Game.current_area.fx_layer.add_child(p)
	p.packet_base = _dmg_base(s)
	p.school = String(s.get("school", "fire"))
	p.crit_pct = player.stats.crit + (100.0 if _consume_crit() else 0.0)
	p.crit_mul = player.stats.crit_dmg
	p.source = player
	p.pierce = int(s.get("pierce", 0))
	p.homing = float(s.get("homing", 0.0))
	p.aoe = float(s.get("aoe", 0.0))
	p.impact_fx = String(s.get("impact", "impact"))
	p.knock = float(s.get("knock", 40.0))
	p.statuses = _status_data(s)
	p.status_chance = float(s.get("status_chance", 1.0))
	p.status_data = {}
	p.launch(String(s.get("fx", "fire_bolt")), player.global_position + player.aim_dir * 10.0,
		player.aim_dir, float(s.get("speed", 220.0)), true)
	# scorched earth talent: fireball burning ground at impact is handled via aoe?
	if s.has("ground_fire") and String(s["id"]) == "fireball":
		p.status_data = {"ground_fire": float(s["ground_fire"]), "ground_dmg": _dmg_base(s) * 0.3}


func _do_nova(s: Dictionary) -> void:
	Aud.play("frost_cast")
	Aud.play("freeze", -8.0)
	Vfx.spawn(String(s.get("fx", "frost_nova")), player.global_position,
		float(s.get("radius", 50.0)) / 22.0)
	var opts := {"knock": 60.0, "statuses": _status_data(s),
		"status_chance": float(s.get("status_chance", 1.0))}
	if s.has("stun"):
		opts["stun"] = float(s["stun"])
	MeleeArc.strike(player.global_position, Vector2.RIGHT, float(s.get("radius", 50.0)),
		360.0, _dmg_base(s), String(s.get("school", "ice")), player.stats.crit,
		player.stats.crit_dmg, player, opts)
	Game.shake(3.0)


func _do_cone(s: Dictionary) -> void:
	Aud.play("fire_cast")
	var dir: Vector2 = player.aim_dir
	for i in 3:
		var d := 18.0 + i * 20.0
		var v := Vfx.spawn("fire_explosion", player.global_position + dir * d,
			0.7 + i * 0.25)
	MeleeArc.strike(player.global_position, dir, float(s.get("range", 64.0)),
		float(s.get("arc_deg", 70.0)), _dmg_base(s), String(s.get("school", "fire")),
		player.stats.crit, player.stats.crit_dmg, player,
		{"statuses": _status_data(s), "status_chance": float(s.get("status_chance", 1.0)),
		 "knock": 50.0})
	Game.shake(2.5)


func _do_ground(s: Dictionary, tgt: Node2D) -> void:
	var pos: Vector2 = tgt.global_position if tgt != null \
		else player.global_position + player.aim_dir * float(s.get("cast_range", 120.0)) * 0.6
	Aud.play("meteor_fall")
	var marker := Vfx.spawn("target_circle", pos, float(s.get("aoe", 50.0)) / 16.0)
	var meteor := Vfx.spawn("meteor", pos + Vector2(30, -90), 1.4)
	if meteor != null:
		var tw: Tween = meteor.create_tween()
		tw.tween_property(meteor, "global_position", pos, float(s.get("delay", 0.9)))
	var delay := float(s.get("delay", 0.9))
	var timer := player.get_tree().create_timer(delay)
	timer.timeout.connect(func() -> void:
		if not is_instance_valid(player) or Game.current_area == null:
			return
		Vfx.spawn("big_explosion", pos, 1.4)
		Aud.play("explosion_big")
		Game.shake(7.0)
		MeleeArc.strike(pos, Vector2.RIGHT, float(s.get("aoe", 50.0)), 360.0,
			_dmg_base(s), String(s.get("school", "fire")), player.stats.crit,
			player.stats.crit_dmg, player,
			{"knock": float(s.get("knock", 140.0)), "statuses": _status_data(s),
			 "status_chance": 1.0})
		if s.has("ground_fire"):
			var z: Node2D = Pools.acquire("zone")
			Game.current_area.fx_layer.add_child(z)
			z.setup("poison_cloud", pos, float(s.get("aoe", 50.0)) * 0.8,
				float(s["ground_fire"]),
				{"tick_dmg": _dmg_base(s) * 0.25, "school": "fire", "from_player": true,
				 "source": player, "tint": Color(1.6, 0.7, 0.3)}))


func _do_teleport(s: Dictionary, tgt: Node2D) -> void:
	Aud.play("blink")
	var origin: Vector2 = player.global_position
	Vfx.spawn("blink", origin, 1.0)
	var dest: Vector2
	if s.get("behind_target", false) and tgt != null:
		dest = tgt.global_position + (tgt.global_position - origin).normalized() * 14.0
		_next_crit = bool(s.get("force_crit", false))
	else:
		var dir: Vector2 = player.aim_dir
		dest = origin + dir * float(s.get("dist", 90.0))
	if Game.current_area != null:
		dest = Game.current_area.nearest_walkable(dest)
	player.global_position = dest
	player.camera.reset_smoothing()
	Vfx.spawn("blink", dest, 1.0)
	if s.get("rift", false):
		var z: Node2D = Pools.acquire("zone")
		Game.current_area.fx_layer.add_child(z)
		z.setup("time_field", origin, 26.0, 1.6,
			{"tick_dmg": _dmg_base(s), "school": "arcane", "from_player": true,
			 "source": player, "tint": Color(1.4, 0.9, 1.8)})
	if s.get("behind_target", false) and tgt != null:
		player.face_target(tgt.global_position)
		_do_melee({"id": "shadowstep_hit", "dmg": s["dmg"], "school": "physical",
			"range": 22.0, "arc": "slash_m", "knock": 60.0})


func _do_orbs(s: Dictionary) -> void:
	Aud.play("arcane_cast")
	_clear_orbs()
	_orb_skill = s
	_orb_left = float(s.get("duration", 8.0))
	_orb_hit_cd.clear()
	for i in int(s.get("count", 3)):
		var o := Vfx.spawn("arcane_orb", player.global_position, 1.2)
		if o != null:
			o.follow = null
			_orbs.append(o)


func _update_orbs(delta: float) -> void:
	if _orbs.is_empty():
		return
	_orb_left -= delta
	_orb_t += delta * 3.2
	if _orb_left <= 0.0 or player.dead:
		_clear_orbs()
		return
	var r := float(_orb_skill.get("orbit_r", 30.0))
	for k in _orb_hit_cd.keys():
		_orb_hit_cd[k] = float(_orb_hit_cd[k]) - delta
	for i in _orbs.size():
		var o = _orbs[i]
		if not is_instance_valid(o):
			continue
		var ang := _orb_t + TAU * i / _orbs.size()
		o.global_position = player.global_position + Vector2(cos(ang), sin(ang) * 0.8) * r
		# contact damage
		if Game.current_area == null:
			continue
		for e in Game.current_area.live_enemies:
			if not is_instance_valid(e) or e.dead:
				continue
			if float(_orb_hit_cd.get(e.get_instance_id(), 0.0)) > 0.0:
				continue
			if e.global_position.distance_to(o.global_position) < 12.0:
				_orb_hit_cd[e.get_instance_id()] = 0.5
				var pk = Damage.roll(_dmg_base(_orb_skill), "arcane", player.stats.crit,
					player.stats.crit_dmg, player)
				if _orb_skill.has("weaken"):
					pk.statuses = {"weaken": float(_orb_skill["weaken"])}
				pk.source_atk = int(_dmg_base(_orb_skill))
				e.take_damage(pk)
				Vfx.spawn("impact", e.global_position, 0.8, Color("bd8af0"))
				Aud.play("arcane_hit", -8.0)


func _clear_orbs() -> void:
	for o in _orbs:
		if is_instance_valid(o):
			o.call("_done")
	_orbs.clear()


func _do_field(s: Dictionary, tgt: Node2D) -> void:
	Aud.play("frost_cast", -4.0)
	var pos: Vector2 = tgt.global_position if tgt != null \
		else player.global_position + player.aim_dir * 60.0
	var z: Node2D = Pools.acquire("zone")
	Game.current_area.fx_layer.add_child(z)
	z.setup("time_field", pos, float(s.get("radius", 56.0)), float(s.get("duration", 4.0)),
		{"slow": float(s.get("slow", 0.6)), "from_player": true, "source": player})
	if s.has("self_haste"):
		player.status.apply("haste", float(s.get("duration", 4.0)), {"amt": float(s["self_haste"])})


func _do_beam(s: Dictionary) -> void:
	Aud.play("beam")
	var dir: Vector2 = player.aim_dir
	var range_ := float(s.get("range", 170.0))
	var origin: Vector2 = player.global_position + dir * 8.0
	var segs := int(range_ / 14.0)
	for i in segs:
		Vfx.spawn("beam_seg", origin + dir * (i * 14.0 + 7.0), 1.0, Color.WHITE, dir.angle())
	Vfx.spawn("arcane_ring", origin + dir * range_, 1.0)
	_beam_hit(s, origin, dir, range_)
	if s.get("twin", false):
		var timer := player.get_tree().create_timer(0.28)
		timer.timeout.connect(func() -> void:
			if is_instance_valid(player) and Game.current_area != null:
				for i in segs:
					Vfx.spawn("beam_seg", origin + dir * (i * 14.0 + 7.0), 0.8,
						Color(1.3, 1.1, 1.6), dir.angle())
				_beam_hit(s, origin, dir, range_))


func _beam_hit(s: Dictionary, origin: Vector2, dir: Vector2, range_: float) -> void:
	if Game.current_area == null:
		return
	var width := float(s.get("width", 14.0))
	for e in Game.current_area.live_enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var to: Vector2 = e.global_position - origin
		var along := to.dot(dir)
		if along < 0.0 or along > range_:
			continue
		var lateral: float = absf(to.cross(dir))
		if lateral > width:
			continue
		var pk = Damage.roll(_dmg_base(s), "arcane", player.stats.crit,
			player.stats.crit_dmg, player)
		pk.knock = dir * 60.0
		pk.source_atk = int(_dmg_base(s))
		e.take_damage(pk)
	Game.shake(3.0)


func _do_stealth(s: Dictionary) -> void:
	Aud.play("shade_phase", -4.0)
	Vfx.spawn("stealth", player.global_position, 1.3)
	player.status.apply("stealth", float(s.get("duration", 3.5)))
	_next_crit = true
	if Game.current_area != null:
		for e in Game.current_area.live_enemies:
			if is_instance_valid(e) and not e.dead:
				e.lose_aggro()


func _do_radial(s: Dictionary) -> void:
	Aud.play("knife", -2.0)
	var n := int(s.get("count", 8))
	for i in n:
		var ang := TAU * i / n
		var dir := Vector2(cos(ang), sin(ang))
		var p: Area2D = Pools.acquire("projectile")
		Game.current_area.fx_layer.add_child(p)
		p.packet_base = _dmg_base(s)
		p.school = String(s.get("school", "physical"))
		p.crit_pct = player.stats.crit
		p.crit_mul = player.stats.crit_dmg
		p.source = player
		p.pierce = 0
		p.homing = 0.0
		p.aoe = 0.0
		p.impact_fx = "impact"
		p.knock = 30.0
		p.statuses = _status_data(s)
		p.status_chance = float(s.get("status_chance", 1.0))
		p.launch(String(s.get("fx", "poison_bolt")),
			player.global_position + dir * 8.0, dir, float(s.get("speed", 240.0)), true)


func on_kill(_enemy: Node) -> void:
	# rogue talent: kills reduce shadowstep cd
	var red: float = player.get_mod("shadow_reset", 0.0)
	if red > 0.0 and cooldowns.has("shadowstep"):
		cooldowns["shadowstep"] = maxf(0.0, float(cooldowns["shadowstep"]) - red)
