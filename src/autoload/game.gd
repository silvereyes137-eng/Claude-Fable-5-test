extends Node
## Central game state: hero, inventory, equipment, pets, quests, world flags,
## clock, area transitions, XP/levels, and the save-game serialization.

enum State { MENU, PLAYING, DEAD, VICTORY }

var state: int = State.MENU
var slot := 0

# --- run data (serialized) ---
var hero: Dictionary = {}            # class_id, level, xp, stat_points, talent_points, alloc{}, talents[]
var gold := 0
var inventory: Array = []            # [{id, rarity, affixes[], stats{}, n, ilvl}]
var equipment: Dictionary = {}       # slot -> item dict
var pets_stable: Array = []          # [{id, level, xp, evolved}]
var active_pet := -1
var quests: Dictionary = {}          # id -> {state: "active"/"done", stage, progress}
var flags: Dictionary = {}           # world flags: chests, secrets, bosses, braziers
var clock_hours := 9.0               # 0..24, day cycle
var playtime := 0.0
var area_id := "overworld"
var spawn_tag := "town"

# --- live refs (set by main.gd) ---
var world_root: Node2D
var hud: CanvasLayer
var menus: CanvasLayer
var overlay: CanvasLayer
var player: Node2D
var pet_node: Node2D
var current_area: Node2D
var _overworld_cache: Node2D

var shake_enabled := true
var dmg_numbers_enabled := true

const DAY_LENGTH_SEC := 480.0        # 8 real minutes per game day
const POTION_CD := 7.0
var potion_cd_left := 0.0

signal state_changed


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Events.enemy_died.connect(_on_enemy_died)
	Events.boss_died.connect(_on_boss_died)
	Events.item_picked.connect(_on_item_picked)
	Events.secret_found.connect(_on_secret_found)


func _exit_tree() -> void:
	if _overworld_cache != null and is_instance_valid(_overworld_cache):
		_overworld_cache.free()


func _process(delta: float) -> void:
	if state != State.PLAYING or get_tree().paused:
		return
	playtime += delta
	potion_cd_left = maxf(0.0, potion_cd_left - delta)
	var prev := int(clock_hours)
	clock_hours = fmod(clock_hours + delta * 24.0 / DAY_LENGTH_SEC, 24.0)
	if int(clock_hours) != prev:
		Events.hour_changed.emit(clock_hours)


func is_night() -> bool:
	return clock_hours < 5.5 or clock_hours > 19.5


# ------------------------------------------------------------- new / load --
func new_game(class_id: String, into_slot: int) -> void:
	slot = into_slot
	var base: Dictionary = Db.classes[class_id]["base"]
	hero = {
		"class_id": class_id, "level": 1, "xp": 0,
		"stat_points": 0, "talent_points": 0,
		"alloc": {"str": 0, "agi": 0, "int": 0, "vit": 0},
		"talents": [],
	}
	gold = 60
	inventory = []
	equipment = {}
	pets_stable = []
	active_pet = -1
	quests = {}
	flags = {}
	clock_hours = 9.0
	playtime = 0.0
	area_id = "overworld"
	spawn_tag = "town"
	# starter kit
	var wtype: String = Db.classes[class_id]["weapon_type"]
	var weapon_id: String = {"sword": "sword_0", "staff_fire": "staff_fire_0",
		"staff_arcane": "staff_arcane_0", "dagger": "dagger_0"}[wtype]
	var Loot := preload("res://src/core/loot.gd")
	equipment["weapon"] = Loot.make_item(weapon_id, "common", 1)
	equipment["armor"] = Loot.make_item(
		"armor_heavy_0" if Db.classes[class_id]["armor_type"] == "heavy" else "armor_light_0",
		"common", 1)
	add_item_id("potion_hp", 3)
	save_to_slot()


func to_dict() -> Dictionary:
	return {
		"hero": hero, "gold": gold, "inventory": inventory, "equipment": equipment,
		"pets": pets_stable, "active_pet": active_pet, "quests": quests,
		"flags": flags, "clock": clock_hours, "playtime": playtime,
		"area": area_id, "spawn": spawn_tag,
	}


func from_dict(d: Dictionary) -> void:
	hero = d.get("hero", {})
	gold = int(d.get("gold", 0))
	inventory = d.get("inventory", [])
	equipment = d.get("equipment", {})
	pets_stable = d.get("pets", [])
	active_pet = int(d.get("active_pet", -1))
	quests = d.get("quests", {})
	flags = d.get("flags", {})
	clock_hours = float(d.get("clock", 9.0))
	playtime = float(d.get("playtime", 0.0))
	area_id = String(d.get("area", "overworld"))
	spawn_tag = String(d.get("spawn", "town"))


func save_to_slot() -> void:
	if state == State.PLAYING or state == State.MENU:
		SaveGame.write_slot(slot, to_dict())


func load_slot(s: int) -> bool:
	var d := SaveGame.read_slot(s)
	if d.is_empty():
		return false
	slot = s
	from_dict(d)
	return true


# ---------------------------------------------------------------- economy --
func add_gold(n: int) -> void:
	gold = maxi(0, gold + n)
	Events.gold_changed.emit(gold)


func find_stack(item_id: String) -> int:
	for i in inventory.size():
		if inventory[i]["id"] == item_id and Db.items[item_id].get("stack", false):
			return i
	return -1


func add_item(item: Dictionary, count: int = 1) -> void:
	var idx := find_stack(String(item["id"]))
	if idx >= 0:
		inventory[idx]["n"] = int(inventory[idx].get("n", 1)) + count
	else:
		item = item.duplicate(true)
		item["n"] = count
		inventory.append(item)
	Events.inventory_changed.emit()
	_check_collect_quests()


func add_item_id(item_id: String, count: int = 1) -> void:
	var Loot := preload("res://src/core/loot.gd")
	add_item(Loot.make_item(item_id, "common", hero.get("level", 1)), count)


func remove_item_id(item_id: String, count: int = 1) -> bool:
	for i in inventory.size():
		if inventory[i]["id"] == item_id:
			var n := int(inventory[i].get("n", 1))
			if n > count:
				inventory[i]["n"] = n - count
				Events.inventory_changed.emit()
				return true
			elif n == count:
				inventory.remove_at(i)
				Events.inventory_changed.emit()
				return true
	return false


func count_item(item_id: String) -> int:
	var total := 0
	for it in inventory:
		if it["id"] == item_id:
			total += int(it.get("n", 1))
	return total


func use_item(index: int) -> bool:
	if index < 0 or index >= inventory.size():
		return false
	var it: Dictionary = inventory[index]
	var base: Dictionary = Db.items[it["id"]]
	if base.get("slot", "") != "use":
		return false
	if base.has("heal") or base.has("mana"):
		if potion_cd_left > 0.0 and not base.has("buff"):
			Events.hud_message.emit("Potions recovering...", Color("e85d4a"))
			return false
	if player == null or not is_instance_valid(player):
		return false
	if base.has("heal"):
		player.heal(int(player.stats.max_hp * float(base["heal"])))
		Aud.play("potion")
	if base.has("mana"):
		player.restore_mana(int(player.stats.max_mp * float(base["mana"])))
		Aud.play("potion")
	if base.has("buff"):
		for b in base["buff"]:
			player.status.apply(b, float(base["buff"][b]))
		Aud.play("eat")
	if base.has("egg"):
		hatch_egg(String(base["egg"]))
	if base.has("heal") or base.has("mana"):
		potion_cd_left = POTION_CD
	var item_id := String(it["id"])
	var n := int(it.get("n", 1))
	if n > 1:
		it["n"] = n - 1
	else:
		inventory.remove_at(index)
	Events.inventory_changed.emit()
	_check_use_quests(item_id)
	return true


func equip(index: int) -> void:
	if index < 0 or index >= inventory.size():
		return
	var it: Dictionary = inventory[index]
	var slot_name := String(Db.items[it["id"]].get("slot", ""))
	if not slot_name in ["weapon", "armor", "helm", "boots", "ring", "amulet"]:
		return
	# class restriction on weapons
	if slot_name == "weapon":
		var wtype := String(Db.items[it["id"]].get("wtype", ""))
		if wtype != Db.classes[hero["class_id"]]["weapon_type"]:
			Events.hud_message.emit("Your class can't wield that.", Color("e85d4a"))
			return
	inventory.remove_at(index)
	if equipment.has(slot_name):
		inventory.append(equipment[slot_name])
	equipment[slot_name] = it
	Aud.play("equip")
	Events.equipment_changed.emit()
	Events.inventory_changed.emit()
	if player != null and is_instance_valid(player):
		player.refresh_stats()


func unequip(slot_name: String) -> void:
	if not equipment.has(slot_name):
		return
	inventory.append(equipment[slot_name])
	equipment.erase(slot_name)
	Events.equipment_changed.emit()
	Events.inventory_changed.emit()
	if player != null and is_instance_valid(player):
		player.refresh_stats()


func sell_item(index: int) -> void:
	if index < 0 or index >= inventory.size():
		return
	var it: Dictionary = inventory[index]
	var price := item_value(it)
	var n := int(it.get("n", 1))
	if n > 1:
		it["n"] = n - 1
	else:
		inventory.remove_at(index)
	add_gold(price)
	Aud.play("coin")
	Events.inventory_changed.emit()


func item_value(it: Dictionary) -> int:
	var base: Dictionary = Db.items[it["id"]]
	if base.has("price"):
		return int(int(base["price"]) * 0.5)
	var v := 6 + int(base.get("tier", 0)) * 18 + int(it.get("ilvl", 1)) * 2
	var ri: int = Db.rarity_order.find(String(it.get("rarity", "common")))
	return int(v * (1.0 + ri * 0.6))


func buy_price(item_id: String) -> int:
	var base: Dictionary = Db.items[item_id]
	if base.has("price"):
		return int(base["price"])
	return 30 + int(base.get("tier", 0)) * 90


# ------------------------------------------------------------------ xp ----
func add_xp(n: int) -> void:
	if hero.get("level", 1) >= Db.LEVEL_CAP:
		return
	hero["xp"] = int(hero["xp"]) + n
	Events.xp_gained.emit(n)
	while int(hero["level"]) < Db.LEVEL_CAP and int(hero["xp"]) >= Db.xp_to_next(int(hero["level"])):
		hero["xp"] = int(hero["xp"]) - Db.xp_to_next(int(hero["level"]))
		hero["level"] = int(hero["level"]) + 1
		hero["stat_points"] = int(hero["stat_points"]) + 3
		hero["talent_points"] = int(hero["talent_points"]) + 1
		Events.player_level_up.emit(int(hero["level"]))
	# pet share
	if active_pet >= 0 and active_pet < pets_stable.size():
		add_pet_xp(int(n * 0.5))


func add_pet_xp(n: int) -> void:
	var p: Dictionary = pets_stable[active_pet]
	if int(p["level"]) >= Db.LEVEL_CAP:
		return
	p["xp"] = int(p["xp"]) + n
	while int(p["level"]) < Db.LEVEL_CAP and int(p["xp"]) >= Db.pet_xp_to_next(int(p["level"])):
		p["xp"] = int(p["xp"]) - Db.pet_xp_to_next(int(p["level"]))
		p["level"] = int(p["level"]) + 1
		Events.pet_level_up.emit(int(p["level"]))
		if int(p["level"]) >= Db.PET_EVOLVE_LEVEL and not bool(p["evolved"]):
			evolve_pet(active_pet)
	if pet_node != null and is_instance_valid(pet_node):
		pet_node.refresh_stats()


func alloc_stat(stat: String) -> void:
	if int(hero["stat_points"]) <= 0:
		return
	hero["alloc"][stat] = int(hero["alloc"][stat]) + 1
	hero["stat_points"] = int(hero["stat_points"]) - 1
	Events.stats_changed.emit()
	if player != null and is_instance_valid(player):
		player.refresh_stats()


func learn_talent(tid: String) -> bool:
	if int(hero["talent_points"]) <= 0 or tid in hero["talents"]:
		return false
	var nodes: Array = Db.talents[hero["class_id"]]["nodes"]
	var node: Dictionary = {}
	for n in nodes:
		if n["id"] == tid:
			node = n
			break
	if node.is_empty():
		return false
	# require previous tier in same branch
	if int(node["tier"]) > 0:
		var ok := false
		for n in nodes:
			if int(n["branch"]) == int(node["branch"]) and int(n["tier"]) == int(node["tier"]) - 1:
				ok = String(n["id"]) in hero["talents"]
		if not ok:
			return false
	hero["talents"].append(tid)
	hero["talent_points"] = int(hero["talent_points"]) - 1
	Aud.play("levelup", -6.0)
	Events.talent_changed.emit()
	if player != null and is_instance_valid(player):
		player.refresh_stats()
	return true


# ------------------------------------------------------------------ pets --
func hatch_egg(pet_id: String) -> void:
	pets_stable.append({"id": pet_id, "level": 1, "xp": 0, "evolved": false})
	Aud.play("hatch")
	Events.toast.emit("paw", "%s hatched!" % Db.pets[pet_id]["name"])
	if active_pet < 0:
		set_active_pet(pets_stable.size() - 1)
	Events.pet_changed.emit()


func set_active_pet(idx: int) -> void:
	active_pet = clampi(idx, -1, pets_stable.size() - 1)
	Events.pet_changed.emit()
	if current_area != null and is_instance_valid(current_area):
		current_area.respawn_pet()


func evolve_pet(idx: int) -> void:
	var p: Dictionary = pets_stable[idx]
	p["evolved"] = true
	var pd: Dictionary = Db.pets[p["id"]]
	Aud.play("evolve")
	Events.toast.emit("star", "%s evolved into %s!" % [pd["name"], pd["evolved_name"]])
	Events.pet_changed.emit()
	if idx == active_pet and pet_node != null and is_instance_valid(pet_node):
		pet_node.on_evolved()


func release_pet(idx: int) -> void:
	if idx < 0 or idx >= pets_stable.size():
		return
	pets_stable.remove_at(idx)
	if active_pet == idx:
		active_pet = -1 if pets_stable.is_empty() else 0
	elif active_pet > idx:
		active_pet -= 1
	Events.pet_changed.emit()
	if current_area != null and is_instance_valid(current_area):
		current_area.respawn_pet()


# ---------------------------------------------------------------- quests --
func quest_state(qid: String) -> String:
	return String(quests.get(qid, {}).get("state", ""))


func can_offer(qid: String) -> bool:
	if quests.has(qid):
		return false
	var q: Dictionary = Db.quests[qid]
	if q.get("main", false):
		# main chain: require previous completed
		for other_id in Db.quests:
			if Db.quests[other_id].get("next", "") == qid:
				return quest_state(other_id) == "done"
	return true


func accept_quest(qid: String) -> void:
	quests[qid] = {"state": "active", "stage": 0, "progress": 0}
	var q: Dictionary = Db.quests[qid]
	if q.has("give_item"):
		add_item_id(String(q["give_item"]))
	Aud.play("quest_new")
	Events.toast.emit("quest", "Quest: %s" % q["name"])
	Events.quest_updated.emit(qid)
	_check_collect_quests()


func _stage(qid: String) -> Dictionary:
	var q: Dictionary = Db.quests[qid]
	var s := int(quests[qid]["stage"])
	return q["stages"][s]


func _advance(qid: String) -> void:
	var q: Dictionary = Db.quests[qid]
	var st: Dictionary = quests[qid]
	if int(st["stage"]) + 1 < q["stages"].size():
		st["stage"] = int(st["stage"]) + 1
		st["progress"] = 0
		Events.quest_updated.emit(qid)
		_check_collect_quests()
	else:
		st["state"] = "ready"   # ready to turn in
		Aud.play("quest_done", -4.0)
		Events.toast.emit("quest_done", "%s: ready to turn in!" % q["name"])
		Events.quest_updated.emit(qid)


func stage_progress_text(qid: String) -> String:
	if quest_state(qid) == "ready":
		return "Return to %s" % Db.npcs[Db.quests[qid]["giver"]]["name"]
	var stg := _stage(qid)
	var st: Dictionary = quests[qid]
	match String(stg["kind"]):
		"kill", "secret", "light":
			return "%s (%d/%d)" % [stg["text"], int(st["progress"]), int(stg["n"])]
		"collect":
			return "%s (%d/%d)" % [stg["text"], count_item(String(stg["item"])), int(stg["n"])]
		_:
			return String(stg["text"])


func turn_in(qid: String) -> void:
	var q: Dictionary = Db.quests[qid]
	var r: Dictionary = q.get("rewards", {})
	if q.has("consume"):
		for item_id in q["consume"]:
			remove_item_id(item_id, int(q["consume"][item_id]))
	quests[qid]["state"] = "done"
	if r.has("xp"):
		add_xp(int(r["xp"]))
	if r.has("gold"):
		add_gold(int(r["gold"]))
	if r.has("item"):
		add_item_id(String(r["item"]))
	if r.has("gear_rarity"):
		var Loot := preload("res://src/core/loot.gd")
		add_item(Loot.roll_gear(int(hero["level"]), String(r["gear_rarity"])))
	Aud.play("quest_done")
	Events.quest_completed.emit(qid)
	Events.quest_updated.emit(qid)
	save_to_slot()


func _quest_event(kind: String, key: String, amount: int = 1) -> void:
	for qid in quests:
		if quests[qid]["state"] != "active":
			continue
		var stg := _stage(qid)
		if String(stg["kind"]) != kind:
			continue
		var matches := false
		match kind:
			"kill": matches = String(stg["target"]) == key
			"boss": matches = String(stg["boss"]) == key
			"visit": matches = String(stg["flag"]) == key
			"use": matches = String(stg["item"]) == key
			"secret": matches = true
			"light": matches = key.begins_with(String(stg["flag_prefix"]))
		if not matches:
			continue
		if kind in ["boss", "visit", "use"]:
			_advance(qid)
		else:
			quests[qid]["progress"] = int(quests[qid]["progress"]) + amount
			Events.quest_updated.emit(qid)
			if int(quests[qid]["progress"]) >= int(stg["n"]):
				_advance(qid)


func _check_collect_quests() -> void:
	for qid in quests.keys():
		if quests[qid]["state"] != "active":
			continue
		var stg := _stage(qid)
		if String(stg["kind"]) == "collect" and count_item(String(stg["item"])) >= int(stg["n"]):
			_advance(qid)
		else:
			Events.quest_updated.emit(qid)


func _check_use_quests(item_id: String) -> void:
	_quest_event("use", item_id)


func notify_visit_flag(flag: String) -> void:
	flags[flag] = true
	_quest_event("visit", flag)


func notify_brazier(flag: String) -> void:
	flags[flag] = true
	_quest_event("light", flag)


func _on_enemy_died(_enemy: Node, monster_id: String) -> void:
	_quest_event("kill", monster_id)


func _on_boss_died(boss_id: String) -> void:
	flags["boss_" + boss_id] = true
	_quest_event("boss", boss_id)
	if Db.bosses[boss_id].get("final", false):
		win_game()


func _on_secret_found(_sid: String) -> void:
	_quest_event("secret", "any")


func _on_item_picked(_item: Dictionary) -> void:
	pass  # collect quests are re-checked by add_item


func sigils_owned() -> int:
	var n := 0
	for s in ["sigil_dawn", "sigil_stone", "sigil_stars"]:
		if count_item(s) > 0 or flags.get("used_" + s, false):
			n += 1
	return n


# ------------------------------------------------------------ area / flow --
func change_area(new_area: String, tag: String) -> void:
	area_id = new_area
	spawn_tag = tag
	if overlay != null:
		overlay.transition(func() -> void: _do_change_area())
	else:
		_do_change_area()


func _do_change_area() -> void:
	Pools.clear_all_live()
	# the player/pet live inside the old area's tree - never cache them with it
	if player != null and is_instance_valid(player):
		player.queue_free()
	player = null
	if pet_node != null and is_instance_valid(pet_node):
		pet_node.queue_free()
	pet_node = null
	if current_area != null and is_instance_valid(current_area):
		if current_area.area_kind == "overworld":
			_overworld_cache = current_area
			world_root.remove_child(current_area)
		else:
			current_area.queue_free()
		current_area = null
	var area: Node2D
	if area_id == "overworld":
		if _overworld_cache != null and is_instance_valid(_overworld_cache):
			area = _overworld_cache
			_overworld_cache = null
		else:
			area = preload("res://src/world/overworld.gd").new()
	else:
		area = preload("res://src/world/dungeon.gd").new()
		area.dungeon_id = area_id
	world_root.add_child(area)
	current_area = area
	area.spawn_player(spawn_tag)
	Events.area_changed.emit(area_id)
	save_to_slot()


func game_over() -> void:
	state = State.DEAD
	state_changed.emit()
	Aud.music("gameover")
	Events.player_died.emit()


func win_game() -> void:
	if state == State.VICTORY:
		return
	state = State.VICTORY
	flags["game_won"] = true
	state_changed.emit()
	Aud.music("victory")
	Events.game_won.emit()


func respawn() -> void:
	state = State.PLAYING
	state_changed.emit()
	change_area("overworld", "town")


func shake(amount: float = 4.0) -> void:
	if not shake_enabled:
		return
	if player != null and is_instance_valid(player) and player.camera != null:
		player.camera.add_shake(amount)


func hitstop(_ms: int = 40) -> void:
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = 0.05
	var t := get_tree().create_timer(0.04, true, false, true)
	t.timeout.connect(func() -> void: Engine.time_scale = 1.0)
