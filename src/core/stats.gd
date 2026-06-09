extends RefCounted
## Derived stat block for the player (recomputed on any change).

var max_hp := 100
var max_mp := 50
var atk := 10
var crit := 5.0           # percent
var crit_dmg := 1.5       # multiplier
var armor := 0.0
var speed := 85.0
var cdr := 0.0            # cooldown reduction fraction
var lifesteal := 0.0
var lifesteal_kill := 0.0
var hp_regen := 0.0
var mp_regen := 1.0
var dmg_mul := 1.0
var atk_speed := 1.0
var mp_cost_mul := 1.0
var school_mul := {}      # school -> bonus fraction
var resists := {}         # school -> fraction reduced
var dodge_cd_add := 0.0
var knock_immune := false
var str_v := 0
var agi_v := 0
var int_v := 0
var vit_v := 0


static func compute(hero: Dictionary, equipment: Dictionary, talent_mods: Array) -> RefCounted:
	var s = new()
	var cls: Dictionary = Db.classes[hero["class_id"]]
	var base: Dictionary = cls["base"]
	var lvl := int(hero["level"])
	var alloc: Dictionary = hero["alloc"]

	var stat_str := int(base["str"]) + int(alloc["str"])
	var stat_agi := int(base["agi"]) + int(alloc["agi"])
	var stat_int := int(base["int"]) + int(alloc["int"])
	var stat_vit := int(base["vit"]) + int(alloc["vit"])

	# flat talent/equipment stat bonuses first
	var flat := {"str": 0, "agi": 0, "int": 0, "vit": 0, "hp": 0, "mp": 0, "armor": 0.0,
		"speed": 0.0, "crit": 0.0, "crit_dmg": 0.0, "cdr": 0.0, "lifesteal": 0.0,
		"hp_regen": 0.0, "mp_regen": 0.0, "atk": 0}
	var mults := {"hp_mul": 0.0, "mp_mul": 0.0, "dmg_mul": 0.0, "atk_speed": 0.0, "mp_cost_mul": 0.0}

	var all_stats: Array = []
	for slot in equipment:
		all_stats.append(equipment[slot].get("stats", {}))
	for m in talent_mods:
		all_stats.append(m)
	for st in all_stats:
		for k in st:
			if flat.has(k):
				flat[k] += st[k]
			elif mults.has(k):
				mults[k] += st[k]
			elif k.begins_with("school_"):
				var school := String(k).substr(7)
				s.school_mul[school] = float(s.school_mul.get(school, 0.0)) + float(st[k])
			elif k.begins_with("resist_"):
				var school2 := String(k).substr(7)
				s.resists[school2] = float(s.resists.get(school2, 0.0)) + float(st[k])
			elif k == "lifesteal_kill":
				s.lifesteal_kill += float(st[k])
			elif k == "dodge_cd":
				s.dodge_cd_add += float(st[k])
			elif k == "knock_immune":
				s.knock_immune = true

	stat_str += int(flat["str"]); stat_agi += int(flat["agi"])
	stat_int += int(flat["int"]); stat_vit += int(flat["vit"])
	s.str_v = stat_str; s.agi_v = stat_agi; s.int_v = stat_int; s.vit_v = stat_vit

	s.max_hp = int((int(cls["base"]["hp"]) + int(cls["per_level"]["hp"]) * (lvl - 1)
		+ stat_vit * 6 + int(flat["hp"])) * (1.0 + float(mults["hp_mul"])))
	s.max_mp = int((int(cls["base"]["mp"]) + int(cls["per_level"]["mp"]) * (lvl - 1)
		+ stat_int * 1.5 + int(flat["mp"])) * (1.0 + float(mults["mp_mul"])))

	var weapon_atk := 0
	if equipment.has("weapon"):
		weapon_atk = int(equipment["weapon"].get("atk", Db.items[equipment["weapon"]["id"]].get("atk", 0)))
	var primary := stat_int if String(cls["primary"]) == "int" else (stat_agi if String(cls["primary"]) == "agi" else stat_str)
	s.atk = int((weapon_atk + primary * 2 + lvl * 1.2 + int(flat["atk"])))

	var gear_armor := 0.0
	for slot in equipment:
		gear_armor += float(equipment[slot].get("armor", Db.items[equipment[slot]["id"]].get("armor", 0)))
	s.armor = gear_armor + stat_vit * 0.3 + float(flat["armor"])
	s.crit = 5.0 + stat_agi * 0.4 + float(flat["crit"])
	s.crit_dmg = 1.5 + float(flat["crit_dmg"])
	s.speed = float(cls["speed"]) + float(flat["speed"])
	for slot in equipment:
		s.speed += float(equipment[slot].get("speed", Db.items[equipment[slot]["id"]].get("speed", 0)))
		s.crit += float(equipment[slot].get("crit", Db.items[equipment[slot]["id"]].get("crit", 0)))
	s.cdr = clampf(float(flat["cdr"]) + _gear_sum(equipment, "cdr"), 0.0, 0.5)
	s.lifesteal = float(flat["lifesteal"]) + _gear_sum(equipment, "lifesteal")
	s.hp_regen = float(flat["hp_regen"]) + _gear_sum(equipment, "hp_regen")
	s.mp_regen = 1.0 + stat_int * 0.06 + float(flat["mp_regen"])
	s.dmg_mul = 1.0 + float(mults["dmg_mul"])
	s.atk_speed = 1.0 + float(mults["atk_speed"])
	s.mp_cost_mul = clampf(1.0 + float(mults["mp_cost_mul"]), 0.4, 1.0)
	return s


static func _gear_sum(equipment: Dictionary, key: String) -> float:
	var total := 0.0
	for slot in equipment:
		total += float(equipment[slot].get(key, Db.items[equipment[slot]["id"]].get(key, 0.0)))
		total += float(equipment[slot].get("stats", {}).get(key, 0.0))
	return total
