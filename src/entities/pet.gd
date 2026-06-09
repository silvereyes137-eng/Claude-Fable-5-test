extends "res://src/entities/actor.gd"
## Companion pet: follows the player, fights with species abilities,
## levels independently (XP share handled by Game), evolves at level 10.

const Vfx := preload("res://src/entities/vfx.gd")
const MeleeArc := preload("res://src/entities/melee_arc.gd")

var pet_id := ""
var pet_data: Dictionary = {}
var pstats: Dictionary = {}
var ability_cd := 0.0
var _retreat_t := 0.0
var _pounce_t := 0.0
var _pounce_dir := Vector2.ZERO


func setup_pet() -> void:
	var rec: Dictionary = Game.pets_stable[Game.active_pet]
	pet_id = String(rec["id"])
	pet_data = Db.pets[pet_id]
	var evolved := bool(rec["evolved"])
	_setup_actor(String(pet_data["evolved_sprite"] if evolved else pet_data["sprite"]), 10.0)
	add_to_group("pets")
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 4.0
	cs.shape = sh
	add_child(cs)
	refresh_stats()
	hp = max_hp
	play_anim("idle")
	Game.pet_node = self


func refresh_stats() -> void:
	var rec: Dictionary = Game.pets_stable[Game.active_pet]
	pstats = Db.pet_stats(pet_id, int(rec["level"]), bool(rec["evolved"]))
	max_hp = int(pstats["hp"])
	hp = mini(hp if hp > 0 else max_hp, max_hp)


func on_evolved() -> void:
	var rec: Dictionary = Game.pets_stable[Game.active_pet]
	Vfx.spawn("evolve", global_position, 1.4)
	sprite.sprite_frames = Assets.sprite_frames(String(pet_data["evolved_sprite"]))
	refresh_stats()
	hp = max_hp
	play_anim("idle")


func is_evolved() -> bool:
	return bool(Game.pets_stable[Game.active_pet]["evolved"])


func take_damage(pk) -> void:
	if dead or _retreat_t > 0.0:
		return
	var dmg := Damage.mitigate(pk, 2.0, {})
	hp -= dmg
	flash()
	if hp <= 0:
		# pets never die - they retreat and recover
		_retreat_t = 8.0
		hp = 0
		visible = false
		Events.hud_message.emit("%s retreats to recover!" % display_name(), Color("e8cf96"))


func display_name() -> String:
	return String(pet_data["evolved_name"] if is_evolved() else pet_data["name"])


func _physics_process(delta: float) -> void:
	if Game.active_pet < 0 or Game.active_pet >= Game.pets_stable.size():
		queue_free()
		return
	if Game.player == null or not is_instance_valid(Game.player):
		return
	_update_flash(delta)
	ability_cd = maxf(0.0, ability_cd - delta)
	if _retreat_t > 0.0:
		_retreat_t -= delta
		global_position = Game.player.global_position + Vector2(-12, 8)
		if _retreat_t <= 0.0:
			visible = true
			hp = max_hp
			Vfx.spawn("heal", global_position, 0.8)
		return
	if _pounce_t > 0.0:
		_pounce_t -= delta
		velocity = _pounce_dir * 260.0
		move_and_slide()
		return
	var anchor: Vector2 = Game.player.global_position + Vector2(-14, -6)
	var d := global_position.distance_to(anchor)
	if d > 200.0:
		global_position = anchor  # teleport when too far behind
		velocity = Vector2.ZERO
	elif d > 18.0:
		velocity = (anchor - global_position).normalized() * (float(pstats["speed"]) * minf(1.6, d / 40.0))
		move_and_slide()
		play_anim("walk")
		sprite.flip_h = velocity.x < 0
	else:
		velocity = Vector2.ZERO
		play_anim("idle")
	if ability_cd <= 0.0:
		_try_ability()


func _try_ability() -> void:
	var evolved := is_evolved()
	var ability := String(pet_data["evolved_ability"] if evolved else pet_data["ability"])
	var cd := float(pet_data.get("evolved_cd" if evolved else "ability_cd", 3.0))
	var atk := float(pstats["atk"])
	match ability:
		"firebolt", "frostbolt":
			var tgt := _nearest_enemy(float(pet_data.get("range", 110.0)))
			if tgt == null:
				return
			ability_cd = cd
			play_anim("attack")
			_launch_bolt(tgt, "fire_bolt" if ability == "firebolt" else "frost_bolt",
				"fire" if ability == "firebolt" else "ice", atk, 0.0,
				{} if ability == "firebolt" else {"chill": 2.0})
		"fireball":
			var tgt2 := _nearest_enemy(float(pet_data.get("range", 110.0)))
			if tgt2 == null:
				return
			ability_cd = cd
			play_anim("attack")
			_launch_bolt(tgt2, "fire_bolt", "fire", atk * 1.3, 26.0, {"burn": 2.0})
		"heal", "heal_aura":
			var p := Game.player
			if p.hp >= p.stats.max_hp and not (ability == "heal_aura"
					and p.status.has_effect("poison")):
				return
			ability_cd = cd
			play_anim("attack")
			var pct := float(pet_data.get("evolved_heal_pct" if evolved else "heal_pct", 0.03))
			p.heal(int(p.stats.max_hp * pct))
			Vfx.spawn("heal", p.global_position, 1.0)
			Aud.play("heal", -10.0)
			if ability == "heal_aura":
				p.status.clear("poison")
				p.status.apply("regen", 4.0)
		"frostnova":
			var tgt3 := _nearest_enemy(70.0)
			if tgt3 == null:
				return
			ability_cd = cd
			play_anim("attack")
			Vfx.spawn("frost_nova", global_position, 1.4)
			Aud.play("freeze", -10.0)
			MeleeArc.strike(global_position, Vector2.RIGHT, 46.0, 360.0, atk, "ice",
				10.0, 1.5, self, {"statuses": {"chill": 2.5}})
		"pounce", "pounce_execute":
			var tgt4 := _nearest_enemy(float(pet_data.get("range", 90.0)))
			if tgt4 == null:
				return
			ability_cd = cd
			play_anim("attack")
			_pounce_dir = (tgt4.global_position - global_position).normalized()
			_pounce_t = global_position.distance_to(tgt4.global_position) / 260.0
			var opts := {"force_crit": randf() * 100.0 < float(pet_data.get("crit", 25))}
			if ability == "pounce_execute":
				opts["execute"] = float(pet_data.get("execute", 0.15))
			var timer := get_tree().create_timer(_pounce_t)
			timer.timeout.connect(func() -> void:
				if is_instance_valid(self) and is_instance_valid(tgt4) and not tgt4.dead:
					MeleeArc.strike(global_position, _pounce_dir, 20.0, 120.0, atk * 1.4,
						"physical", 30.0, 1.8, self, opts)
					Aud.play("pet_zap", -8.0))


func _launch_bolt(tgt: Node2D, fx: String, school: String, dmg: float, aoe: float,
		statuses: Dictionary) -> void:
	Aud.play("pet_zap", -10.0)
	var p: Area2D = Pools.acquire("projectile")
	Game.current_area.fx_layer.add_child(p)
	p.packet_base = dmg
	p.school = school
	p.crit_pct = 10.0
	p.crit_mul = 1.5
	p.source = self
	p.pierce = 0
	p.homing = 2.0
	p.aoe = aoe
	p.impact_fx = "fire_explosion" if school == "fire" else "impact"
	p.knock = 20.0
	p.statuses = statuses
	p.status_chance = 0.6
	var dir := (tgt.global_position - global_position).normalized()
	p.launch(fx, global_position + dir * 6.0, dir, 200.0, true)


func _nearest_enemy(max_d: float) -> Node2D:
	# fight what's near the player, not what's near the pet
	var best: Node2D = null
	var best_d := max_d * max_d
	if Game.current_area == null:
		return null
	for e in Game.current_area.live_enemies:
		if not is_instance_valid(e) or e.dead:
			continue
		var d: float = Game.player.global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best
