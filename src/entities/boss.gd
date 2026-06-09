extends "res://src/entities/enemy.gd"
## Boss: a monster with boss data overrides, 3 phases, intro banner, big bar.

const VfxB := preload("res://src/entities/vfx.gd")

var boss_id := ""
var phase := 1
var engaged := false


func setup_boss(p_boss_id: String, p_level: int) -> void:
	boss_id = p_boss_id
	var bd: Dictionary = Db.bosses[p_boss_id]
	setup(String(bd["base"]), p_level)
	# boss overrides
	monster_id = String(bd["base"])
	mass = float(bd.get("mass", 5.0))
	mstats["speed"] = bd.get("speed", mstats["speed"])
	max_hp = int(int(mstats["hp"]) * float(bd.get("hp_mul", 12.0)))
	hp = max_hp
	xp_value = int(int(mstats["xp"]) * float(bd.get("xp_mul", 10.0)))
	loot_table = "boss"
	hit_radius = 16.0
	# swap sprite to the boss sheet
	sprite.sprite_frames = Assets.sprite_frames(String(bd["sprite"]))
	shadow.scale = Vector2(2.2, 2.2)
	if String(bd["base"]) == "shade":
		shadow.visible = false
	play_anim("idle")


func atk_value() -> float:
	var bd: Dictionary = Db.bosses[boss_id]
	return float(mstats["atk"]) * float(bd.get("atk_mul", 1.8)) * (1.0 + 0.15 * (phase - 1))


func _summon_def() -> Dictionary:
	return Db.bosses[boss_id].get("summon", Db.monsters[monster_id].get("summon", {}))


func _proj_def() -> Dictionary:
	return Db.bosses[boss_id].get("proj", Db.monsters[monster_id].get("proj", {}))


func take_damage(pk) -> void:
	if not engaged and not dead:
		engaged = true
		Events.boss_engaged.emit(self)
		Aud.play("boss_roar")
		Aud.music("boss" if not Db.bosses[boss_id].get("final", false) else "final")
	var hp_before := hp
	super.take_damage(pk)
	# phase transitions at 66% / 33%
	var frac := float(hp) / maxf(1.0, float(max_hp))
	if phase == 1 and frac <= 0.66:
		_enter_phase(2)
	elif phase == 2 and frac <= 0.33:
		_enter_phase(3)


func _think() -> void:
	if _player_valid() and not engaged and _dist_to_player() < 110.0:
		engaged = true
		Events.boss_engaged.emit(self)
		Aud.play("boss_roar")
		Aud.music("boss" if not Db.bosses[boss_id].get("final", false) else "final")
		_enter(S.CHASE)
	super._think()


func _enter_phase(p: int) -> void:
	phase = p
	Aud.play("boss_roar", -2.0)
	Game.shake(6.0)
	VfxB.spawn("shadow_burst", global_position, 2.0)
	mstats["speed"] = int(float(mstats["speed"]) * 1.15)
	status.clear_all()
	# burst behavior on phase up
	var sm := _summon_def()
	if not sm.is_empty():
		summon_cd = 0.0
	special_cd = 0.0
	if p == 3:
		# desperation nova
		var timer := get_tree().create_timer(0.5)
		timer.timeout.connect(func() -> void:
			if dead or Game.current_area == null:
				return
			VfxB.spawn("shadow_burst", global_position, 2.4)
			Aud.play("explosion", -4.0)
			Game.shake(7.0)
			preload("res://src/entities/melee_arc.gd").strike(global_position,
				Vector2.RIGHT, 60.0, 360.0, atk_value() * 1.2, school, 0.0, 1.5, self,
				{"from_player": false, "knock": 200.0}))


func die() -> void:
	if dead:
		return
	Events.boss_died.emit(boss_id)
	Aud.play("boss_die")
	Game.shake(8.0)
	VfxB.spawn("big_explosion", global_position, 1.6)
	# extra loot shower
	for i in 2:
		preload("res://src/entities/pickup.gd").drop_loot("boss", global_position +
			Vector2(randf_range(-14, 14), randf_range(-10, 10)), level)
	super.die()
