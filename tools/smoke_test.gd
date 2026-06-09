extends Node
## Headless integration test. Run:  godot --headless -- --smoke
## Exercises: script compilation, all 4 classes + 20 skills, combat vs all 8
## species (incl. shade immunity), elites, pets (hatch/fight/evolve), loot,
## quests, dungeon generation + boss + phases, secrets, save/load, victory.

var fails := 0
var checks := 0


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
		push_error("SMOKE FAIL: " + msg)
		print("FAIL: ", msg)


func _ready() -> void:
	run()


func run() -> void:
	print("=== EMBERVEIL SMOKE TEST ===")
	await _test_scripts_compile()
	await _test_full_warrior_flow()
	await _test_all_classes_skills()
	await _test_species_and_immunities()
	await _test_pets()
	await _test_dungeon_and_boss()
	await _test_save_load()
	await _test_perf()
	print("=== SMOKE: %d checks, %d failures ===" % [checks, fails])
	if fails == 0:
		print("SMOKE OK")
	get_tree().quit(1 if fails > 0 else 0)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().physics_frame


func _wait_s(secs: float) -> void:
	await get_tree().create_timer(secs, true).timeout


func _main() -> Node:
	return get_node("/root/Main")


# ---------------------------------------------------------------- stages --
func _test_scripts_compile() -> void:
	var bad: Array = []
	for f in _walk("res://src"):
		var s: Variant = load(f)
		if s == null:
			bad.append(f)
	check(bad.is_empty(), "scripts failed to compile: %s" % str(bad))
	print("scripts compile: %d OK" % _walk("res://src").size())
	# manifest sanity
	check(Assets.manifest["sprites"].size() > 500, "manifest sprites count")
	check(Assets.tileset != null, "tileset built")
	check(Assets.font != null and Assets.font_out_big != null, "fonts loaded")
	check(Assets.sound("hit_1") != null, "sfx loads")
	check(Assets.sound("mus_town") != null, "music loads")
	await _wait(1)


func _walk(path: String) -> Array:
	var out: Array = []
	var dir := DirAccess.open(path)
	if dir == null:
		return out
	dir.list_dir_begin()
	var f := dir.get_next()
	while f != "":
		var full := path + "/" + f
		if dir.current_is_dir():
			out.append_array(_walk(full))
		elif f.ends_with(".gd"):
			out.append(full)
		f = dir.get_next()
	return out


func _start_run(cls: String) -> void:
	Game.new_game(cls, 1)
	_main()._build_game_layers()
	Game.state = Game.State.PLAYING
	Game._do_change_area()
	await _wait(5)


func _test_full_warrior_flow() -> void:
	print("-- warrior flow --")
	await _start_run("warrior")
	check(Game.current_area != null and Game.current_area.area_kind == "overworld", "overworld built")
	check(Game.player != null and is_instance_valid(Game.player), "player spawned")
	check(Game.current_area.spawn_points.has("town"), "town spawn point")
	check(Game.current_area.spawners.size() > 60, "spawners placed (%d)" % Game.current_area.spawners.size())
	# movement
	var p0: Vector2 = Game.player.global_position
	Input.action_press("move_right")
	await _wait(30)
	Input.action_release("move_right")
	check(Game.player.global_position.x > p0.x + 8.0, "player moves")
	# combat: spawn goblin pack, slash until dead
	var g: Node2D = Game.current_area.spawn_monster("goblin", 1, Game.player.global_position + Vector2(22, 0))
	check(g != null, "goblin spawned")
	var xp0 := int(Game.hero["xp"])
	var guard := 0
	while g != null and is_instance_valid(g) and not g.dead and guard < 80:
		guard += 1
		Game.player.face_target(g.global_position)
		Game.player.try_skill(0)
		await _wait(8)
	check(g == null or not is_instance_valid(g) or g.dead, "goblin killed by basic attacks")
	await _wait_s(1.0)
	await _wait(30)  # pickups magnet
	check(int(Game.hero["xp"]) > xp0 or int(Game.hero["level"]) > 1, "xp gained from kill")
	# quest flow: accept m1, kill 5 goblins
	Game.accept_quest("m1_dimming")
	check(Game.quest_state("m1_dimming") == "active", "quest accepted")
	for i in 5:
		var gg: Node2D = Game.current_area.spawn_monster("goblin", 1, Game.player.global_position + Vector2(40, 0))
		if gg != null:
			gg.die()
		await _wait(2)
	check(Game.quest_state("m1_dimming") == "ready", "kill quest ready to turn in")
	Game.turn_in("m1_dimming")
	check(Game.quest_state("m1_dimming") == "done", "quest turned in")
	check(Game.can_offer("m2_dawn"), "main chain advances")
	# dodge roll i-frames
	Game.player.try_roll()
	check(Game.player.rolling and Game.player.iframes > 0.0, "dodge roll i-frames")
	await _wait_s(0.6)
	# potion
	var hp0: int = Game.player.hp
	Game.player.hp = int(Game.player.stats.max_hp * 0.4)
	Game.player.use_potion("potion_hp")
	check(Game.player.hp > int(Game.player.stats.max_hp * 0.4), "potion heals")
	# stat + talent
	Game.hero["stat_points"] = 3
	var str0: int = Game.player.stats.str_v
	Game.alloc_stat("str")
	check(Game.player.stats.str_v == str0 + 1, "stat allocation")
	Game.hero["talent_points"] = 1
	check(Game.learn_talent("w_b1"), "talent learned")
	check(not Game.learn_talent("w_b3"), "talent tier gating")
	# equipment: equip a better sword
	var Loot := preload("res://src/core/loot.gd")
	var atk0: int = Game.player.stats.atk
	Game.add_item(Loot.make_item("sword_2", "epic", 16))
	for i in Game.inventory.size():
		if Game.inventory[i]["id"] == "sword_2":
			Game.equip(i)
			break
	check(Game.player.stats.atk > atk0, "epic weapon raises attack")
	check(Game.equipment["weapon"].get("stats", {}).size() >= 3, "epic affixes rolled")
	print("warrior flow OK")


func _test_all_classes_skills() -> void:
	print("-- all classes, all skills --")
	for cls in ["mage", "wizard", "rogue", "warrior"]:
		await _start_run(cls)
		Game.hero["level"] = 10  # unlock everything
		Game.player.refresh_stats(true)
		var target: Node2D = Game.current_area.spawn_monster("orc", 3,
			Game.player.global_position + Vector2(40, 0))
		check(target != null, cls + ": target spawned")
		for idx in 5:
			Game.player.mp = Game.player.stats.max_mp
			var ok: bool = Game.player.skills.try_use(idx)
			check(ok, "%s skill %d fires" % [cls, idx])
			await _wait(20)
			Game.player.rolling = false
			Game.player.dashing = false
			await _wait(40)
		check(Pools.live("projectile") < 40, cls + ": projectiles pooled back")
	print("classes OK")


func _test_species_and_immunities() -> void:
	print("-- species & immunities --")
	await _start_run("mage")
	var Damage := preload("res://src/core/damage.gd")
	for sid in Db.monsters:
		var m: Node2D = Game.current_area.spawn_monster(sid, 3,
			Game.player.global_position + Vector2(60, 0))
		check(m != null, sid + " spawns")
		if m == null:
			continue
		await _wait(3)
		# shade: physical immunity
		if sid == "shade":
			var hp0: int = m.hp
			m.take_damage(Damage.create(50.0, "physical"))
			check(m.hp == hp0, "shade immune to physical")
			m.take_damage(Damage.create(20.0, "arcane"))
			check(m.hp < hp0, "shade hurt by arcane")
		if sid == "slime":
			var hp1: int = m.hp
			m.take_damage(Damage.create(20.0, "poison"))
			check(m.hp == hp1, "slime immune to poison")
			m.take_damage(Damage.create(20.0, "fire"))
			check(m.hp <= hp1 - 25, "slime weak to fire (+50%)")
		m.die()
		await _wait(2)
	# slime split check
	var pre: int = Game.current_area.live_enemies.size()
	var sl: Node2D = Game.current_area.spawn_monster("slime", 2, Game.player.global_position + Vector2(50, 0))
	await _wait(2)
	sl.die()
	await _wait(3)
	var slimelings := 0
	for e in Game.current_area.live_enemies:
		if is_instance_valid(e) and e.monster_id == "slimeling":
			slimelings += 1
	check(slimelings >= 2, "slime splits into slimelings")
	# skeleton reassembles on non-crit kill
	var sk: Node2D = Game.current_area.spawn_monster("skeleton", 2, Game.player.global_position + Vector2(50, 0))
	await _wait(2)
	var pk = Damage.create(9999.0, "fire")
	sk.take_damage(pk)
	check(not sk.dead and sk.state == sk.S.REASSEMBLE, "skeleton reassembles once")
	# necromancer summons die with him
	var nec: Node2D = Game.current_area.spawn_monster("necromancer", 3, Game.player.global_position + Vector2(70, 0))
	await _wait(2)
	nec._do_summon(nec._summon_def())
	await _wait_s(0.8)
	await _wait(5)
	check(nec.minions.size() >= 1, "necromancer summons skeletons")
	var minion: Node = nec.minions[0] if nec.minions.size() > 0 else null
	nec.die()
	await _wait(3)
	check(minion == null or not is_instance_valid(minion) or minion.dead, "minions crumble with necromancer")
	# elite
	var el: Node2D = Game.current_area.spawn_monster("wolf", 3, Game.player.global_position + Vector2(60, 0), "fierce")
	check(el != null and el.max_hp > Db.monster_scaled("wolf", 3)["hp"] * 2, "elite stat boost")
	print("species OK")


func _test_pets() -> void:
	print("-- pets --")
	await _start_run("rogue")
	Game.hatch_egg("ember_imp")
	await _wait(5)
	check(Game.pet_node != null and is_instance_valid(Game.pet_node), "pet spawns and follows")
	check(Game.active_pet == 0, "pet active")
	# pet xp share + evolution
	var lvl0 := int(Game.pets_stable[0]["level"])
	Game.add_xp(4000)
	check(int(Game.pets_stable[0]["level"]) > lvl0, "pet levels independently")
	Game.pets_stable[0]["level"] = Db.PET_EVOLVE_LEVEL
	Game.evolve_pet(0)
	check(bool(Game.pets_stable[0]["evolved"]), "pet evolves")
	await _wait(3)
	# pet fights: spawn enemy near player, wait for ability
	var e: Node2D = Game.current_area.spawn_monster("goblin", 1, Game.player.global_position + Vector2(34, 0))
	var hp0: int = e.hp
	await _wait_s(3.5)
	await _wait(30)
	check(e.dead or e.hp < hp0 or Pools.live("projectile") > 0, "pet attacks enemies")
	print("pets OK")


func _test_dungeon_and_boss() -> void:
	print("-- dungeon & boss --")
	await _start_run("wizard")
	Game.hero["level"] = 6
	Game.area_id = "verdant_hollow"
	Game.spawn_tag = "entrance"
	Game._do_change_area()
	await _wait(8)
	var d := Game.current_area
	check(d != null and d.area_kind == "dungeon", "dungeon built")
	check(d.plan["rooms"].size() >= 8, "rooms generated (%d)" % d.plan["rooms"].size())
	check(int(d.plan["treasure_room"]) >= 0, "treasure room assigned")
	check(int(d.plan["miniboss_room"]) >= 0, "miniboss room assigned")
	check(d.live_enemies.size() >= 6, "dungeon populated (%d)" % d.live_enemies.size())
	check(not d.plan.get("secret_room", {}).is_empty(), "secret room carved")
	# descend to boss floor
	d.floor_idx = int(d.ddata["floors"]) - 2
	d.next_floor()
	await _wait_s(1.2)
	await _wait(10)
	d = Game.current_area
	check(int(d.plan.get("boss_room", -1)) >= 0, "boss floor has arena")
	var boss: Node = null
	for e in d.live_enemies:
		if is_instance_valid(e) and e.get("boss_id") != null and String(e.get("boss_id")) != "":
			boss = e
			break
	check(boss != null, "boss spawned")
	if boss != null:
		check(boss.sigil_drop == "sigil_dawn", "boss carries Sigil of Dawn")
		# engage + phases
		var Damage := preload("res://src/core/damage.gd")
		Game.player.global_position = boss.global_position + Vector2(30, 0)
		boss.take_damage(Damage.create(boss.max_hp * 0.4, "arcane"))
		await _wait(3)
		check(boss.phase >= 2, "boss phase 2 at 66%")
		boss.take_damage(Damage.create(boss.max_hp * 0.4, "arcane"))
		await _wait(3)
		check(boss.phase >= 3, "boss phase 3 at 33%")
		boss.take_damage(Damage.create(boss.max_hp, "arcane"))
		await _wait(5)
		check(boss.dead, "boss dies")
		check(Game.flags.get("cleared_verdant_hollow", false), "dungeon cleared flag")
		await _wait_s(1.0)
		await _wait(40)
		check(Game.count_item("sigil_dawn") > 0, "sigil looted")
	# victory path: pretend lich died
	Events.boss_died.emit("lich")
	check(Game.state == Game.State.VICTORY, "victory state on final boss")
	print("dungeon OK")


func _test_save_load() -> void:
	print("-- save/load --")
	await _start_run("mage")
	Game.add_gold(123)
	Game.add_item_id("potion_hp", 5)
	Game.hatch_egg("frost_owl")
	Game.flags["test_flag"] = true
	Game.save_to_slot()
	var gold0 := Game.gold
	var inv0 := Game.inventory.size()
	Game.add_gold(999)
	Game.flags.erase("test_flag")
	check(Game.load_slot(1), "slot loads")
	check(Game.gold == gold0, "gold restored")
	check(Game.inventory.size() == inv0, "inventory restored")
	check(bool(Game.flags.get("test_flag", false)), "flags restored")
	check(Game.pets_stable.size() >= 1, "pets restored")
	check(SaveGame.slot_summary(1).get("class_id", "") == "mage", "slot summary")
	print("save/load OK")


func _test_perf() -> void:
	print("-- perf sanity (headless) --")
	await _start_run("warrior")
	for i in 20:
		Game.current_area.spawn_monster("goblin", 2,
			Game.player.global_position + Vector2(randf_range(-200, 200), randf_range(-200, 200)))
	var t0 := Time.get_ticks_usec()
	await _wait(120)
	var ms_per_frame := (Time.get_ticks_usec() - t0) / 1000.0 / 120.0
	print("avg frame: %.2f ms with %d enemies (headless CPU)" % [ms_per_frame, Game.current_area.live_enemies.size()])
	check(ms_per_frame < 25.0, "frame budget sane (%.2f ms)" % ms_per_frame)
	check(Pools.live("dmgnum") <= 40, "damage numbers capped")
