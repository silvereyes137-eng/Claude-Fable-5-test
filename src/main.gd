extends Node
## Boot: input map, persistent layers, pools, main menu <-> game flow.
## Pass `--smoke` (after `--`) to run the headless integration test.

const HudScript := preload("res://src/ui/hud.gd")
const MenusScript := preload("res://src/ui/menus.gd")
const OverlayScript := preload("res://src/ui/overlay.gd")
const MainMenuScript := preload("res://src/ui/main_menu.gd")

var menu: Control = null
var _game_layers_built := false


func _ready() -> void:
	get_tree().auto_accept_quit = true
	_setup_input()
	_register_pools()
	# persistent layers
	Game.world_root = Node2D.new()
	Game.world_root.name = "WorldRoot"
	add_child(Game.world_root)
	Game.overlay = OverlayScript.new()
	add_child(Game.overlay)
	if "--smoke" in OS.get_cmdline_user_args():
		var smoke: Node = load("res://tools/smoke_test.gd").new()
		add_child(smoke)
		return
	if "--shots" in OS.get_cmdline_user_args():
		var shots: Node = load("res://tools/shots.gd").new()
		add_child(shots)
		return
	to_main_menu()


func to_main_menu() -> void:
	Game.state = Game.State.MENU
	get_tree().paused = false
	# tear down game layers + world
	if Game.current_area != null and is_instance_valid(Game.current_area):
		Game.current_area.queue_free()
		Game.current_area = null
	for cached in [Game._overworld_cache]:
		if cached != null and is_instance_valid(cached):
			cached.free()
	Game._overworld_cache = null
	if Game.hud != null and is_instance_valid(Game.hud):
		Game.hud.queue_free()
		Game.hud = null
	if Game.menus != null and is_instance_valid(Game.menus):
		Game.menus.queue_free()
		Game.menus = null
	_game_layers_built = false
	Game.player = null
	Game.pet_node = null
	Pools.clear_all_live()
	menu = MainMenuScript.new()
	add_child(menu)
	menu.start_game.connect(_on_start_game)


func _on_start_game(class_id: String, slot: int, is_load: bool) -> void:
	if is_load:
		if not Game.load_slot(slot):
			return
	else:
		Game.new_game(class_id, slot)
	menu.queue_free()
	menu = null
	_build_game_layers()
	Game.state = Game.State.PLAYING
	Game.change_area(Game.area_id, Game.spawn_tag)


func _build_game_layers() -> void:
	if _game_layers_built:
		return
	_game_layers_built = true
	Game.hud = HudScript.new()
	add_child(Game.hud)
	Game.menus = MenusScript.new()
	add_child(Game.menus)


func _register_pools() -> void:
	Pools.register("projectile", func() -> Node: return preload("res://src/entities/projectile.gd").new(), 8)
	Pools.register("dmgnum", func() -> Node: return preload("res://src/entities/damage_number.gd").new(), 12)
	Pools.register("vfx", func() -> Node: return preload("res://src/entities/vfx.gd").new(), 10)
	Pools.register("pickup", func() -> Node: return preload("res://src/entities/pickup.gd").new(), 10)
	Pools.register("zone", func() -> Node: return preload("res://src/entities/aoe_zone.gd").new(), 2)
	Pools.register("ghost", func() -> Node: return preload("res://src/entities/ghost.gd").new(), 6)


func _setup_input() -> void:
	var actions := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN],
		"attack": [KEY_J, KEY_Z], "dodge": [KEY_SPACE],
		"skill_1": [KEY_U, KEY_1], "skill_2": [KEY_I, KEY_2],
		"skill_3": [KEY_O, KEY_3], "skill_4": [KEY_P, KEY_4],
		"interact": [KEY_E, KEY_ENTER], "menu": [KEY_ESCAPE, KEY_TAB],
		"potion": [KEY_Q], "potion_mp": [KEY_R],
	}
	for action in actions:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for key in actions[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(action, ev)
