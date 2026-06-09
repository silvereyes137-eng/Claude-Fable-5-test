extends "res://src/world/area.gd"
## A multi-floor procedural dungeon instance with miniboss, treasure room,
## secret room, sealed boss arena and scaling difficulty.

const Gen := preload("res://src/world/dungeon_gen.gd")

var dungeon_id := ""
var floor_idx := 0
var ddata: Dictionary = {}
var plan: Dictionary = {}
var monster_level := 1
var _boss_gate: Node2D = null
var _treasure_gate: Node2D = null
var _miniboss: Node2D = null
var _boss: Node2D = null
var _boss_gate_cells: Array = []
var _player_torch: PointLight2D


func _init() -> void:
	area_kind = "dungeon"


func _ready() -> void:
	ddata = Db.dungeons[dungeon_id]
	_build_floor()


func _build_floor() -> void:
	grid_w = Gen.GRID
	grid_h = Gen.GRID
	rng.seed = hash(dungeon_id) + floor_idx * 31 + Game.flags.get("runs_" + dungeon_id, 0) * 977
	_build_layers()
	var is_last: bool = floor_idx == int(ddata["floors"]) - 1
	plan = Gen.generate(int(rng.seed), floor_idx, is_last)
	monster_level = clampi(int(ddata["level"]) + floor_idx,
		int(Game.hero["level"]) - 2, int(Game.hero["level"]) + 2)
	monster_level = maxi(monster_level, int(ddata["level"]))
	var theme := String(ddata["theme"])
	var cells: PackedByteArray = plan["cells"]
	var g: int = plan["grid"]
	for y in g:
		for x in g:
			if cells[y * g + x] == 1:
				set_ground_auto(x, y, theme + "_floor")
				minimap_img.set_pixel(x, y, minimap_color(theme + "_floor"))
			else:
				# wall if next to floor, else void
				var near_floor := false
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var nx := x + dx
						var ny := y + dy
						if nx >= 0 and ny >= 0 and nx < g and ny < g and cells[ny * g + nx] == 1:
							near_floor = true
				set_tile(walls, x, y, theme + ("_wall" if near_floor else "_void"))
				mark_solid(x, y)
				minimap_img.set_pixel(x, y, minimap_color(theme + "_wall"))
	_decorate()
	_populate()
	_finish_build()
	# dark atmosphere + torch on player spawn
	modulate_node.color = Color(0.62, 0.58, 0.72)
	Aud.music("dungeon" if not _is_boss_floor() else "dungeon")
	Aud.ambient("cave")


func spawn_player(tag: String) -> void:
	super.spawn_player(tag)
	if Game.player != null and is_instance_valid(Game.player):
		_player_torch = PointLight2D.new()
		_player_torch.texture = Assets.light_tex()
		_player_torch.texture_scale = 3.4
		_player_torch.color = Color(1.0, 0.86, 0.62)
		_player_torch.energy = 0.85
		Game.player.add_child(_player_torch)


func _is_boss_floor() -> bool:
	return int(plan.get("boss_room", -1)) >= 0


func _room_center(i: int) -> Vector2:
	var r: Rect2i = plan["rooms"][i]
	var c: Vector2i = r.get_center()
	return Vector2(c.x * T + T / 2.0, c.y * T + T / 2.0)


func _decorate() -> void:
	var rooms: Array = plan["rooms"]
	var theme := String(ddata["theme"])
	# braziers at room corners (lit, with lights)
	for i in rooms.size():
		var r: Rect2i = rooms[i]
		if rng.randf() < 0.7:
			var pos := Vector2(r.position.x * T + 12, r.position.y * T + 14)
			var b := place_prop("brazier", pos, Vector2(8, 5))
			var light := PointLight2D.new()
			light.texture = Assets.light_tex()
			light.texture_scale = 2.8
			light.color = Color("f5862e")
			light.energy = 0.8
			light.position = Vector2(0, -10)
			b.add_child(light)
		# pots and bones
		for j in rng.randi_range(0, 3):
			var px := rng.randi_range(r.position.x + 1, r.end.x - 2)
			var py := rng.randi_range(r.position.y + 1, r.end.y - 2)
			if rng.randf() < 0.5:
				spawn_interactable("pot", "", Vector2(px * T + 8, py * T + 8), {"ilvl": monster_level})
			else:
				set_tile(decor, px, py, "bones_decal")


func _populate() -> void:
	var rooms: Array = plan["rooms"]
	var pool: Array = ddata["monsters"]
	var entrance := int(plan["entrance"])
	var boss_room := int(plan.get("boss_room", -1))
	var stairs_room := int(plan.get("stairs_room", -1))
	var treasure_room := int(plan.get("treasure_room", -1))
	var miniboss_room := int(plan.get("miniboss_room", -1))

	spawn_points["entrance"] = _room_center(entrance)
	spawn_points["default"] = spawn_points["entrance"]
	# exit portal back to overworld at entrance
	spawn_interactable("portal", "", _room_center(entrance) + Vector2(0, -T),
		{"dest": "overworld", "spawn": "portal_" + dungeon_id, "label": "Leave dungeon"})

	for i in rooms.size():
		if i == entrance:
			continue
		var r: Rect2i = rooms[i]
		var center := _room_center(i)
		if i == boss_room:
			_spawn_boss_room(r, center)
			continue
		if i == stairs_room:
			set_tile(ground2, r.get_center().x, r.get_center().y, "stairs_down")
			spawn_interactable("stairs", "", center, {"label": "Descend"})
			_spawn_pack(r, rng.randi_range(2, 3))
			continue
		if i == treasure_room:
			_spawn_treasure_room(r, center)
			continue
		if i == miniboss_room:
			var keys: Array = Db.elites.keys()
			_miniboss = spawn_monster(String(pool[rng.randi() % pool.size()]),
				monster_level + 1, center, String(keys[rng.randi() % keys.size()]))
			if _miniboss != null:
				_miniboss.tree_exited.connect(_on_miniboss_gone)
				if not Events.enemy_died.is_connected(_check_miniboss):
					Events.enemy_died.connect(_check_miniboss)
			_spawn_pack(r, 2)
			continue
		_spawn_pack(r, rng.randi_range(2, 4))
	# secret room
	var sec: Dictionary = plan.get("secret_room", {})
	if not sec.is_empty():
		var door: Vector2i = sec["door"]
		var theme := String(ddata["theme"])
		set_tile(walls, door.x, door.y, theme + "_wall_crack")
		spawn_interactable("cracked_wall", "", Vector2(door.x * T + 8, door.y * T + 16),
			{"door": [door.x, door.y], "rect": [sec["rect"].position.x, sec["rect"].position.y,
			 sec["rect"].size.x, sec["rect"].size.y]})
		var sc: Vector2i = sec["rect"].get_center()
		spawn_interactable("chest", "", Vector2(sc.x * T + 8, sc.y * T + 8),
			{"tier": "epic", "table": "chest_epic", "ilvl": monster_level, "rolls": 1})
		place_prop("gold_l", Vector2(sc.x * T - 8, sc.y * T + 14))
		place_prop("crystal", Vector2(sc.x * T + 20, sc.y * T), Vector2(8, 5))


func _spawn_pack(r: Rect2i, n: int) -> void:
	var pool: Array = ddata["monsters"]
	for i in n:
		var px := rng.randi_range(r.position.x + 1, r.end.x - 2)
		var py := rng.randi_range(r.position.y + 1, r.end.y - 2)
		var elite := ""
		if rng.randf() < 0.05 + 0.02 * floor_idx:
			var keys: Array = Db.elites.keys()
			elite = String(keys[rng.randi() % keys.size()])
		spawn_monster(String(pool[rng.randi() % pool.size()]), monster_level,
			Vector2(px * T + 8, py * T + 8), elite)


func _spawn_treasure_room(r: Rect2i, center: Vector2) -> void:
	spawn_interactable("chest", "", center, {"tier": "iron", "table": "chest_iron",
		"ilvl": monster_level, "rolls": 2})
	place_prop("gold_s", center + Vector2(-14, 6))
	place_prop("gold_l", center + Vector2(14, 10))
	place_prop("gold_s", center + Vector2(6, -10))
	# gate sealed until miniboss dies (if a miniboss exists this floor)
	if int(plan.get("miniboss_room", -1)) >= 0:
		var door_cell := Vector2i(r.get_center().x, r.position.y)
		# find a floor cell on room edge nearest entrance to gate it: use room top edge center
		_treasure_gate = place_prop("gate_closed", Vector2(door_cell.x * T + 8, r.position.y * T + 4),
			Vector2(22, 6))
		_treasure_gate.set_meta("cell", door_cell)


func _check_miniboss(enemy: Node, _mid: String) -> void:
	if enemy == _miniboss:
		_open_treasure_gate()


func _on_miniboss_gone() -> void:
	if _miniboss != null and (not is_instance_valid(_miniboss) or _miniboss.dead):
		_open_treasure_gate()


func _open_treasure_gate() -> void:
	if _treasure_gate != null and is_instance_valid(_treasure_gate):
		Events.toast.emit("key", "The treasure gate rumbles open!")
		Aud.play("chest", -4.0)
		var cell: Vector2i = _treasure_gate.get_meta("cell")
		astar.set_point_solid(cell, false)
		solid[cell.y * grid_w + cell.x] = 0
		_treasure_gate.queue_free()
		_treasure_gate = null


func _spawn_boss_room(r: Rect2i, center: Vector2) -> void:
	_boss = spawn_boss(String(ddata["boss"]), monster_level + 1, center)
	if _boss != null and String(ddata.get("sigil", "")) != "":
		_boss.sigil_drop = String(ddata["sigil"])
	if not Events.boss_died.is_connected(_on_boss_died):
		Events.boss_died.connect(_on_boss_died)
	# sealing gate at room entry: top edge center
	var door_cell := Vector2i(r.get_center().x, r.position.y)
	# trigger zone: seal when player crosses into room
	var trigger := Area2D.new()
	trigger.collision_layer = 0
	trigger.collision_mask = 2
	var tcs := CollisionShape2D.new()
	var tsh := RectangleShape2D.new()
	tsh.size = Vector2(r.size.x * T - 16, r.size.y * T - 16)
	tcs.shape = tsh
	trigger.add_child(tcs)
	trigger.position = center
	add_child(trigger)
	trigger.area_entered.connect(func(_a: Area2D) -> void:
		_seal_boss_gate.call_deferred(door_cell, r)
		trigger.queue_free())
	# scatter banners/gold for arena flavor
	place_prop("banner", Vector2(r.position.x * T + 12, r.position.y * T + 10))
	place_prop("banner", Vector2(r.end.x * T - 12, r.position.y * T + 10))
	place_prop("altar", center + Vector2(0, -3 * T), Vector2(20, 8))


func _seal_boss_gate(door_cell: Vector2i, r: Rect2i) -> void:
	if _boss_gate != null or _boss == null or not is_instance_valid(_boss) or _boss.dead:
		return
	_boss_gate = place_prop("gate_closed", Vector2(door_cell.x * T + 8, r.position.y * T + 4),
		Vector2(22, 8))
	for dx in range(-1, 2):
		var c := Vector2i(door_cell.x + dx, door_cell.y)
		if c.x >= 0 and c.x < grid_w:
			astar.set_point_solid(c, true)
			solid[c.y * grid_w + c.x] = 1
			_boss_gate_cells.append(c)
	Aud.play("hit_metal", -4.0)
	Game.shake(3.0)


func _on_boss_died(boss_id: String) -> void:
	if boss_id != String(ddata["boss"]):
		return
	Game.flags["cleared_" + dungeon_id] = true
	Game.flags["runs_" + dungeon_id] = int(Game.flags.get("runs_" + dungeon_id, 0)) + 1
	Events.dungeon_cleared.emit(dungeon_id)
	if _boss_gate != null and is_instance_valid(_boss_gate):
		for c in _boss_gate_cells:
			astar.set_point_solid(c, false)
			solid[c.y * grid_w + c.x] = 0
		_boss_gate.queue_free()
		_boss_gate = null
	# reward chest + exit portal
	if _boss != null and is_instance_valid(_boss):
		var pos: Vector2 = _boss.global_position
		spawn_interactable("chest", "", pos + Vector2(0, -20),
			{"tier": "epic", "table": "chest_epic", "ilvl": monster_level + 2, "rolls": 2})
		spawn_interactable("portal", "", pos + Vector2(40, 0),
			{"dest": "overworld", "spawn": "portal_" + dungeon_id, "label": "Return to Emberveld"})
	Events.toast.emit("star", "%s cleared!" % String(ddata["name"]))
	Game.save_to_slot()


func open_secret_wall(payload: Dictionary) -> void:
	var d: Array = payload.get("door", [0, 0])
	var cell := Vector2i(int(d[0]), int(d[1]))
	var theme := String(ddata["theme"])
	walls.set_cell(cell, -1)
	set_ground_auto(cell.x, cell.y, theme + "_floor")
	astar.set_point_solid(cell, false)
	solid[cell.y * grid_w + cell.x] = 0
	Events.secret_found.emit("dungeon_wall")
	Events.toast.emit("star", "A hidden chamber!")


func next_floor() -> void:
	if floor_idx >= int(ddata["floors"]) - 1:
		return
	floor_idx += 1
	Aud.play("portal", -6.0)
	Game.overlay.transition(func() -> void:
		Pools.clear_all_live()
		live_enemies.clear()
		spawners.clear()
		_miniboss = null
		_boss = null
		_boss_gate = null
		_treasure_gate = null
		_boss_gate_cells.clear()
		if Game.pet_node != null and is_instance_valid(Game.pet_node):
			Game.pet_node = null
		Game.player = null
		for c in get_children():
			c.queue_free()
		# rebuild after children are gone
		_build_floor.call_deferred()
		_respawn_after_build.call_deferred())


func _respawn_after_build() -> void:
	spawn_player("entrance")
	Events.area_changed.emit(dungeon_id)
	Events.toast.emit("map", "%s - Floor %d" % [String(ddata["name"]), floor_idx + 1])
