extends Node
## Per-actor status effect controller. Owner must implement take_damage(packet)
## and expose `sprite` (CanvasItem) for tinting.

const Damage := preload("res://src/core/damage.gd")

var effects: Dictionary = {}   # name -> {left: float, data: {}}
var owner_actor: Node2D
var _tick_accum := 0.0

const TINTS := {
	"burn": Color(1.45, 0.85, 0.7), "chill": Color(0.7, 0.95, 1.45),
	"poison": Color(0.8, 1.35, 0.8), "stun": Color(1.25, 1.25, 0.85),
	"weaken": Color(1.2, 0.95, 1.2), "stealth": Color(1, 1, 1, 0.45),
}


func apply(name: String, duration: float, data: Dictionary = {}) -> void:
	if owner_actor != null and owner_actor.has_method("is_status_immune") \
			and owner_actor.is_status_immune(name):
		return
	if effects.has(name):
		effects[name]["left"] = maxf(float(effects[name]["left"]), duration)
		if name == "poison":  # poison stacks potency
			effects[name]["data"]["stacks"] = mini(5, int(effects[name]["data"].get("stacks", 1)) + 1)
	else:
		effects[name] = {"left": duration, "data": data.duplicate()}
		if name == "poison":
			effects[name]["data"]["stacks"] = 1
	_update_tint()


func clear(name: String) -> void:
	effects.erase(name)
	_update_tint()


func clear_all() -> void:
	effects.clear()
	_update_tint()


func has_effect(name: String) -> bool:
	return effects.has(name)


func stunned() -> bool:
	return effects.has("stun")


func speed_mul() -> float:
	var m := 1.0
	if effects.has("chill"):
		m *= 1.0 - clampf(float(effects["chill"]["data"].get("slow", 0.4)), 0.0, 0.9)
	if effects.has("haste"):
		m *= 1.0 + float(effects["haste"]["data"].get("amt", 0.15))
	if effects.has("slow_field"):
		m *= 1.0 - clampf(float(effects["slow_field"]["data"].get("slow", 0.6)), 0.0, 0.9)
	return m


func damage_taken_mul() -> float:
	var m := 1.0
	if effects.has("weaken"):
		m *= 1.2
	if effects.has("chill_amp"):
		m *= 1.0 + float(effects["chill_amp"]["data"].get("amt", 0.12))
	return m


func damage_dealt_mul() -> float:
	return 1.25 if effects.has("might") else 1.0


func bonus_armor() -> float:
	var a := 0.0
	if effects.has("shieldup"):
		a += 30.0
	return a


func _physics_process(delta: float) -> void:
	if effects.is_empty():
		return
	var expired: Array = []
	for name in effects:
		effects[name]["left"] = float(effects[name]["left"]) - delta
		if float(effects[name]["left"]) <= 0.0:
			expired.append(name)
	for name in expired:
		effects.erase(name)
	if not expired.is_empty():
		_update_tint()
	# DoT ticks at 1 Hz
	_tick_accum += delta
	if _tick_accum >= 1.0:
		_tick_accum -= 1.0
		_do_ticks()


func _do_ticks() -> void:
	if owner_actor == null or not owner_actor.has_method("take_damage"):
		return
	if effects.has("burn"):
		var d: Dictionary = effects["burn"]["data"]
		var pk = Damage.create(maxf(2.0, float(d.get("dps", 4.0))), "fire")
		pk.tags["dot"] = true
		owner_actor.take_damage(pk)
	if effects.has("poison"):
		var d2: Dictionary = effects["poison"]["data"]
		var stacks := int(d2.get("stacks", 1))
		var pk2 = Damage.create(maxf(1.0, float(d2.get("dps", 3.0)) * stacks), "poison")
		pk2.tags["dot"] = true
		owner_actor.take_damage(pk2)
	if effects.has("regen") and owner_actor.has_method("heal"):
		owner_actor.heal(int(maxf(2.0, owner_actor.stats.max_hp * 0.015)))


func _update_tint() -> void:
	if owner_actor == null or owner_actor.sprite == null:
		return
	var tint := Color.WHITE
	for name in TINTS:
		if effects.has(name):
			tint *= TINTS[name]
	owner_actor.sprite.modulate = tint
