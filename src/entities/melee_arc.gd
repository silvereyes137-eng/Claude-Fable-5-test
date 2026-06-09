extends Node2D
## Melee hit: instant arc check around an origin toward a direction.
## Static helper — no nodes needed; uses distance + angle tests (cheap).

const Damage := preload("res://src/core/damage.gd")
const Vfx := preload("res://src/entities/vfx.gd")


static func strike(origin: Vector2, dir: Vector2, reach: float, arc_deg: float,
		base_dmg: float, school: String, crit_pct: float, crit_mul: float,
		source: Node, opts: Dictionary = {}) -> int:
	## Returns number of targets hit. opts: knock, stun, statuses{}, status_chance,
	## execute, poison_bonus, force_crit, from_player(true), fx_scale
	var from_player := bool(opts.get("from_player", true))
	var hits := 0
	if Game.current_area == null:
		return 0
	var targets: Array = Game.current_area.live_enemies if from_player else [Game.player]
	var half_arc := deg_to_rad(arc_deg * 0.5)
	for t in targets:
		if t == null or not is_instance_valid(t) or t.dead:
			continue
		var to: Vector2 = t.global_position - origin
		var dist: float = to.length() - float(t.get("hit_radius") if t.get("hit_radius") != null else 8.0)
		if dist > reach:
			continue
		if to.length() > 4.0 and absf(dir.angle_to(to)) > half_arc:
			continue
		var dmg := base_dmg
		# execute: bonus vs low HP
		if opts.has("execute") and float(t.hp) / maxf(1.0, float(t.max_hp)) <= float(opts["execute"]):
			dmg *= 2.6
		if opts.has("poison_bonus") and t.status != null and t.status.has_effect("poison"):
			dmg *= float(opts["poison_bonus"])
		var pk = Damage.roll(dmg, school, crit_pct, crit_mul, source, bool(opts.get("force_crit", false)))
		pk.knock = to.normalized() * float(opts.get("knock", 0.0))
		pk.statuses = opts.get("statuses", {})
		pk.status_chance = float(opts.get("status_chance", 1.0))
		if opts.has("stun"):
			pk.statuses = pk.statuses.duplicate()
			pk.statuses["stun"] = float(opts["stun"])
		pk.source_atk = int(base_dmg)
		t.take_damage(pk)
		hits += 1
	return hits
