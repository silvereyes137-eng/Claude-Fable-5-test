extends RefCounted
## Item factory + loot rolling.

static func make_item(id: String, rarity: String = "common", ilvl: int = 1) -> Dictionary:
	var base: Dictionary = Db.items[id]
	var it := {"id": id, "rarity": rarity, "ilvl": ilvl, "n": 1}
	if base.get("slot", "") in ["weapon", "armor", "helm", "boots", "ring", "amulet"]:
		var mult: float = float(Db.rarity_mult[rarity]) * (1.0 + 0.045 * (ilvl - 1))
		if base.has("atk"):
			it["atk"] = int(ceil(float(base["atk"]) * mult))
		if base.has("armor"):
			it["armor"] = int(ceil(float(base["armor"]) * mult))
		var n_affix := int(Db.rarity_affixes[rarity])
		if n_affix > 0:
			var pool: Array = Db.affixes.duplicate()
			pool.shuffle()
			var stats := {}
			var names: Array = []
			for i in mini(n_affix, pool.size()):
				var af: Dictionary = pool[i]
				for k in af["stats"]:
					stats[k] = float(stats.get(k, 0.0)) + float(af["stats"][k]) * (1.0 + 0.03 * ilvl)
				names.append(String(af["name"]))
			it["stats"] = stats
			it["suffix"] = names[0] if names.size() else ""
			it["affixes"] = names
	return it


static func display_name(it: Dictionary) -> String:
	var base: Dictionary = Db.items[it["id"]]
	var nm := String(base["name"])
	if it.get("suffix", "") != "":
		nm += " " + String(it["suffix"])
	return nm


static func roll_rarity(tier: int, luck: float = 0.0, min_rarity: String = "common") -> String:
	var weights := {
		"common": maxf(2.0, 58.0 - tier * 9.0 - luck * 10.0),
		"uncommon": 26.0 + tier * 1.5,
		"rare": 10.0 + tier * 3.5 + luck * 5.0,
		"epic": 3.0 + tier * 2.2 + luck * 3.0,
		"legendary": 0.6 + tier * 0.9 + luck * 1.5,
	}
	var min_i: int = Db.rarity_order.find(min_rarity)
	var total := 0.0
	for i in range(min_i, Db.rarity_order.size()):
		total += weights[Db.rarity_order[i]]
	var r := randf() * total
	for i in range(min_i, Db.rarity_order.size()):
		r -= weights[Db.rarity_order[i]]
		if r <= 0.0:
			return Db.rarity_order[i]
	return min_rarity


static func roll_gear(ilvl: int, min_rarity: String = "common") -> Dictionary:
	var tier := 0 if ilvl < 8 else (1 if ilvl < 16 else 2)
	# pick slot
	var total := 0.0
	for gs in Db.gear_slots:
		total += float(gs["w"])
	var r := randf() * total
	var slot := "weapon"
	for gs in Db.gear_slots:
		r -= float(gs["w"])
		if r <= 0.0:
			slot = String(gs["slot"])
			break
	var candidates: Array = []
	for id in Db.items:
		var b: Dictionary = Db.items[id]
		if String(b.get("slot", "")) != slot:
			continue
		var bt := int(b.get("tier", 0))
		if slot in ["ring", "amulet"] or bt == tier or (tier > 1 and bt == tier - 1 and randf() < 0.3):
			candidates.append(id)
	if candidates.is_empty():
		for id in Db.items:
			if String(Db.items[id].get("slot", "")) == slot:
				candidates.append(id)
	var rarity := roll_rarity(tier, 0.0, min_rarity)
	return make_item(candidates[randi() % candidates.size()], rarity, ilvl)


## Roll a loot table -> array of {kind:"gold", n} / {kind:"item", item}.
static func roll_table(table_id: String, ilvl: int, luck: float = 0.0) -> Array:
	var table: Array = Db.loot.get(table_id, [])
	if table.is_empty():
		return []
	var total := 0.0
	for e in table:
		total += float(e["w"])
	var r := randf() * total
	for e in table:
		r -= float(e["w"])
		if r > 0.0:
			continue
		match String(e["what"]):
			"gold":
				var n: Array = e.get("n", [1, 5])
				return [{"kind": "gold", "n": randi_range(int(n[0]), int(n[1]))}]
			"gear":
				return [{"kind": "item", "item": roll_gear(ilvl, String(e.get("rarity_min", "common")))}]
			"egg_random":
				var eggs := ["egg_ember", "egg_moss", "egg_frost", "egg_shadow"]
				return [{"kind": "item", "item": make_item(eggs[randi() % eggs.size()])}]
			_:
				return [{"kind": "item", "item": make_item(String(e["what"]), "common", ilvl)}]
	return []
