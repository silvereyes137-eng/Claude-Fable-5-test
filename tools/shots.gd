extends Node
## Captures real gameplay screenshots (run under Xvfb):
##   xvfb-run -s "-screen 0 1280x800x24" godot --rendering-driver opengl3 -- --shots

var dir := "docs/screenshots"


func _ready() -> void:
	run()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://%s/shot_%s.png" % [dir, name])
	print("shot: ", name)


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _main() -> Node:
	return get_node("/root/Main")


func run() -> void:
	await _wait(5)
	# 1) title
	_main().to_main_menu()
	await _wait(30)
	await _shot("01_title")
	# 2) class select
	_main().menu._show_class_select(1)
	await _wait(10)
	await _shot("02_class_select")
	# 3) town (day)
	_main().menu.queue_free()
	_main().menu = null
	Game.new_game("warrior", 1)
	_main()._build_game_layers()
	Game.state = Game.State.PLAYING
	Game._do_change_area()
	await _wait(40)
	Game.clock_hours = 12.0
	Game.current_area._apply_clock()
	await _wait(20)
	await _shot("03_brighthaven")
	# 4) combat in the forest
	Game.player.global_position += Vector2(420, 240)
	Game.player.camera.reset_smoothing()
	await _wait(20)
	for i in 4:
		Game.current_area.spawn_monster("goblin", 2,
			Game.player.global_position + Vector2(randf_range(-60, 60), randf_range(-50, 50)))
	Game.current_area.spawn_monster("wolf", 2, Game.player.global_position + Vector2(70, -30))
	await _wait(45)
	Game.player.try_skill(0)
	await _wait(6)
	await _shot("04_forest_combat")
	# whirlwind
	Game.player.mp = 99
	Game.player.try_skill(2)
	await _wait(14)
	await _shot("05_warrior_whirlwind")
	# 5) night in town
	Game.clock_hours = 23.0
	Game.current_area._apply_clock()
	Game.player.global_position = Game.current_area.spawn_points["town"]
	Game.player.camera.reset_smoothing()
	await _wait(25)
	await _shot("06_town_night")
	# 6) mage combat with fireball explosion
	Game.new_game("mage", 2)
	Game.state = Game.State.PLAYING
	Game._do_change_area()
	await _wait(30)
	Game.hero["level"] = 10
	Game.player.refresh_stats(true)
	Game.player.global_position = Game.current_area._wpos(Vector2i(244, 200))  # swamp
	Game.player.camera.reset_smoothing()
	await _wait(20)
	for i in 3:
		Game.current_area.spawn_monster("slime", 4,
			Game.player.global_position + Vector2(50 + i * 22, randf_range(-30, 30)))
	await _wait(30)
	Game.player.try_skill(1)  # fireball
	await _wait(22)
	await _shot("07_mage_fireball_swamp")
	# meteor
	Game.player.mp = 99
	Game.player.try_skill(4)
	await _wait(58)
	await _shot("08_meteor")
	# 7) dungeon + boss
	Game.area_id = "verdant_hollow"
	Game.spawn_tag = "entrance"
	Game._do_change_area()
	await _wait(40)
	await _shot("09_dungeon")
	var d := Game.current_area
	d.floor_idx = int(d.ddata["floors"]) - 2
	d.next_floor()
	await get_tree().create_timer(1.4).timeout
	await _wait(30)
	d = Game.current_area
	for e in d.live_enemies:
		if is_instance_valid(e) and e.get("boss_id") != null and String(str(e.get("boss_id"))) != "":
			Game.player.global_position = e.global_position + Vector2(-60, 30)
			Game.player.camera.reset_smoothing()
			var pk = preload("res://src/core/damage.gd").create(10.0, "arcane")
			e.take_damage(pk)
			break
	await _wait(50)
	await _shot("10_boss_arena")
	# 8) UI screens
	Game.menus.open_pause("inventory")
	await _wait(12)
	await _shot("11_inventory")
	Game.menus.open_tab("talents")
	await _wait(10)
	await _shot("12_talents")
	Game.menus.open_tab("character")
	await _wait(10)
	await _shot("13_character")
	Game.menus.close_pause()
	# 9) wizard beam + rogue with pet in snow
	Game.new_game("wizard", 3)
	Game.state = Game.State.PLAYING
	Game._do_change_area()
	await _wait(30)
	Game.hero["level"] = 12
	Game.player.refresh_stats(true)
	Game.hatch_egg("frost_owl")
	Game.player.global_position = Game.current_area._wpos(Vector2i(168, 44))  # snow
	Game.player.camera.reset_smoothing()
	await _wait(30)
	for i in 3:
		Game.current_area.spawn_monster("skeleton", 8,
			Game.player.global_position + Vector2(60 + i * 18, (i - 1) * 28))
	await _wait(30)
	Game.player.try_skill(4)  # beam
	await _wait(8)
	await _shot("14_wizard_beam_snow")
	print("SHOTS DONE")
	get_tree().quit(0)
