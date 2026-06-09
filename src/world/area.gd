extends Node2D
## Base for Overworld and Dungeon: tile layers, collision/AStar grid,
## spawning, enemy LOD, minimap data, lighting hooks.

const EnemyScript := preload("res://src/entities/enemy.gd")
const BossScript := preload("res://src/entities/boss.gd")
const PlayerScript := preload("res://src/entities/player.gd")
const PetScript := preload("res://src/entities/pet.gd")
const NpcScript := preload("res://src/entities/npc.gd")
const InteractableScript := preload("res://src/entities/interactable.gd")

const T := 16

var area_kind := "overworld"
var grid_w := 64
var grid_h := 64
var ground: TileMapLayer
var ground2: TileMapLayer
var decor: TileMapLayer
var walls: TileMapLayer
var entity_layer: Node2D
var fx_layer: Node2D
var modulate_node: CanvasModulate
var astar: AStarGrid2D
var solid: PackedByteArray
var live_enemies: Array = []
var spawn_points: Dictionary = {}    # tag -> Vector2
var spawners: Array = []             # {pos, pool, level, max, alive[], t}
var minimap_img: Image
var explored: PackedByteArray        # fog cells (grid/4)
var _lod_t := 0.0
var _spawner_t := 0.0
var rng := RandomNumberGenerator.new()


func _build_layers() -> void:
	ground = TileMapLayer.new()
	ground.tile_set = Assets.tileset
	add_child(ground)
	ground2 = TileMapLayer.new()
	ground2.tile_set = Assets.tileset
	add_child(ground2)
	decor = TileMapLayer.new()
	decor.tile_set = Assets.tileset
	add_child(decor)
	walls = TileMapLayer.new()
	walls.tile_set = Assets.tileset
	add_child(walls)
	entity_layer = Node2D.new()
	entity_layer.y_sort_enabled = true
	add_child(entity_layer)
	fx_layer = Node2D.new()
	fx_layer.z_index = 5
	add_child(fx_layer)
	modulate_node = CanvasModulate.new()
	add_child(modulate_node)
	solid = PackedByteArray()
	solid.resize(grid_w * grid_h)
	explored = PackedByteArray()
	explored.resize((grid_w / 4 + 1) * (grid_h / 4 + 1))
	minimap_img = Image.create(grid_w, grid_h, false, Image.FORMAT_RGBA8)


func _finish_build() -> void:
	astar = AStarGrid2D.new()
	astar.region = Rect2i(0, 0, grid_w, grid_h)
	astar.cell_size = Vector2(T, T)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for y in grid_h:
		for x in grid_w:
			if solid[y * grid_w + x] == 1:
				astar.set_point_solid(Vector2i(x, y), true)


func set_tile(layer: TileMapLayer, x: int, y: int, tile_name: String, variant: int = -1) -> void:
	var info: Dictionary = Assets.tile_id(tile_name, variant)
	layer.set_cell(Vector2i(x, y), int(info["src"]), info["coords"])


func set_ground_auto(x: int, y: int, tile_name: String) -> void:
	var v := rng.randi() % Assets.variants_of(tile_name)
	set_tile(ground, x, y, tile_name, v)


func mark_solid(x: int, y: int) -> void:
	if x >= 0 and y >= 0 and x < grid_w and y < grid_h:
		solid[y * grid_w + x] = 1


func is_solid_cell(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= grid_w or y >= grid_h:
		return true
	return solid[y * grid_w + x] == 1


func is_walkable(pos: Vector2) -> bool:
	return not is_solid_cell(int(pos.x / T), int(pos.y / T))


func nearest_walkable(pos: Vector2) -> Vector2:
	if is_walkable(pos):
		return pos
	var cx := int(pos.x / T)
	var cy := int(pos.y / T)
	for r in range(1, 8):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if absi(dx) != r and absi(dy) != r:
					continue
				if not is_solid_cell(cx + dx, cy + dy):
					return Vector2((cx + dx) * T + T / 2.0, (cy + dy) * T + T / 2.0)
	return pos


func dir_walkable(pos: Vector2, dir: Vector2, dist: float) -> bool:
	return is_walkable(pos + dir.normalized() * dist)


func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var a := Vector2i(clampi(int(from.x / T), 0, grid_w - 1), clampi(int(from.y / T), 0, grid_h - 1))
	var b := Vector2i(clampi(int(to.x / T), 0, grid_w - 1), clampi(int(to.y / T), 0, grid_h - 1))
	if astar.is_point_solid(a) or astar.is_point_solid(b):
		return PackedVector2Array()
	return astar.get_point_path(a, b)


func world_rect() -> Rect2:
	return Rect2(0, 0, grid_w * T, grid_h * T)


# -------------------------------------------------------------- entities --
func spawn_player(tag: String) -> void:
	if Game.player != null and is_instance_valid(Game.player):
		Game.player.queue_free()
		Game.player = null
	var pos: Vector2 = spawn_points.get(tag, spawn_points.get("default", Vector2(grid_w * T / 2.0, grid_h * T / 2.0)))
	var p: CharacterBody2D = PlayerScript.new()
	entity_layer.add_child(p)
	p.global_position = pos
	p.camera.set_limits(world_rect())
	p.camera.reset_smoothing()
	respawn_pet()
	_reveal_around(pos)


func respawn_pet() -> void:
	if Game.pet_node != null and is_instance_valid(Game.pet_node):
		Game.pet_node.queue_free()
		Game.pet_node = null
	if Game.active_pet >= 0 and Game.active_pet < Game.pets_stable.size() \
			and Game.player != null and is_instance_valid(Game.player):
		var pet: CharacterBody2D = PetScript.new()
		entity_layer.add_child(pet)
		pet.global_position = Game.player.global_position + Vector2(-14, 6)
		pet.setup_pet()


func spawn_monster(id: String, level: int, pos: Vector2, elite: String = "") -> Node2D:
	if live_enemies.size() >= 26:
		return null
	var e: CharacterBody2D = EnemyScript.new()
	entity_layer.add_child(e)
	e.global_position = nearest_walkable(pos)
	e.setup(id, level, elite)
	live_enemies.append(e)
	e.tree_exited.connect(func() -> void: live_enemies.erase(e))
	return e


func spawn_boss(boss_id: String, level: int, pos: Vector2) -> Node2D:
	var b: CharacterBody2D = BossScript.new()
	entity_layer.add_child(b)
	b.global_position = pos
	b.setup_boss(boss_id, level)
	live_enemies.append(b)
	b.tree_exited.connect(func() -> void: live_enemies.erase(b))
	return b


func spawn_npc(id: String, pos: Vector2) -> Node2D:
	var n: StaticBody2D = NpcScript.new()
	entity_layer.add_child(n)
	n.global_position = pos
	n.setup(id)
	return n


func spawn_interactable(kind: String, uid: String, pos: Vector2, payload: Dictionary = {}) -> Node2D:
	var i: StaticBody2D = InteractableScript.new()
	entity_layer.add_child(i)
	i.global_position = pos
	i.setup(kind, uid, payload)
	return i


func place_prop(sprite_name: String, pos: Vector2, solid_size: Vector2 = Vector2.ZERO,
		ysort: bool = true) -> Node2D:
	var holder := StaticBody2D.new() if solid_size != Vector2.ZERO else Node2D.new()
	var spr: Node2D
	if Assets.manifest["sprites"].get("prop/" + sprite_name, {}).get("kind", "img") == "anim":
		var aspr := AnimatedSprite2D.new()
		aspr.sprite_frames = Assets.sprite_frames("prop")
		aspr.play(sprite_name)
		spr = aspr
	else:
		var sspr := Sprite2D.new()
		sspr.texture = Assets.atlas("prop/" + sprite_name)
		spr = sspr
	var h: float = Assets.manifest["sprites"]["prop/" + sprite_name]["h"]
	spr.position = Vector2(0, -h / 2.0 + 2.0)
	holder.add_child(spr)
	if holder is StaticBody2D:
		holder.collision_layer = 1
		holder.collision_mask = 0
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = solid_size
		cs.shape = sh
		cs.position = Vector2(0, -solid_size.y / 2.0)
		holder.add_child(cs)
		# stamp solidity into the nav grid
		var cx := int(pos.x / T)
		var cy := int((pos.y - solid_size.y / 2.0) / T)
		for dx in range(-int(solid_size.x / 2.0 / T + 0.5), int(solid_size.x / 2.0 / T + 0.5) + 1):
			mark_solid(cx + dx, cy)
	(entity_layer if ysort else self).add_child(holder)
	holder.global_position = pos
	return holder


# ------------------------------------------------------------------- tick --
func _physics_process(delta: float) -> void:
	_lod_t -= delta
	if _lod_t <= 0.0:
		_lod_t = 0.3
		_update_lod()
		if Game.player != null and is_instance_valid(Game.player):
			_reveal_around(Game.player.global_position)
	_spawner_t -= delta
	if _spawner_t <= 0.0:
		_spawner_t = 1.0
		_tick_spawners()


func _update_lod() -> void:
	if Game.player == null or not is_instance_valid(Game.player):
		return
	var ppos: Vector2 = Game.player.global_position
	for e in live_enemies:
		if not is_instance_valid(e):
			continue
		var d: float = e.global_position.distance_to(ppos)
		e.lod = 0 if d < 320.0 else (1 if d < 700.0 else 2)


func _tick_spawners() -> void:
	if Game.player == null or not is_instance_valid(Game.player):
		return
	var ppos: Vector2 = Game.player.global_position
	for s in spawners:
		s["alive"] = s["alive"].filter(func(m): return is_instance_valid(m) and not m.dead)
		var d: float = ppos.distance_to(s["pos"])
		if d > 240.0 and d < 520.0 and s["alive"].size() < int(s["max"]):
			s["t"] = float(s.get("t", 0.0)) - 1.0
			if s["t"] <= 0.0:
				s["t"] = randf_range(2.0, 5.0)
				var pool: Array = s["pool"]
				var id := String(pool[rng.randi() % pool.size()])
				var elite := ""
				if randf() < 0.07:
					var keys: Array = Db.elites.keys()
					elite = String(keys[rng.randi() % keys.size()])
				var off := Vector2(randf_range(-40, 40), randf_range(-40, 40))
				var m := spawn_monster(id, int(s["level"]), s["pos"] + off, elite)
				if m != null:
					s["alive"].append(m)


# ---------------------------------------------------------------- minimap --
func _reveal_around(pos: Vector2) -> void:
	var fw := grid_w / 4 + 1
	var cx := int(pos.x / T / 4.0)
	var cy := int(pos.y / T / 4.0)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var x := cx + dx
			var y := cy + dy
			if x >= 0 and y >= 0 and x < fw and y < (grid_h / 4 + 1):
				explored[y * fw + x] = 1


func is_explored(cell_x: int, cell_y: int) -> bool:
	var fw := grid_w / 4 + 1
	var idx := (cell_y / 4) * fw + (cell_x / 4)
	if idx < 0 or idx >= explored.size():
		return false
	return explored[idx] == 1


func minimap_color(tile_name: String) -> Color:
	match tile_name:
		"grass": return Color("38703c")
		"swamp": return Color("4c6128")
		"sand": return Color("cfa861")
		"mountain": return Color("524c63")
		"snow": return Color("cdd9ea")
		"ruins": return Color("6f7a6a")
		"dark": return Color("2c2138")
		"dirt": return Color("73563a")
		"cobble": return Color("807d94")
		"plank": return Color("6e4a32")
		"water": return Color("1a4e5e")
		"swampwater": return Color("2a4430")
	if tile_name.ends_with("_wall") or tile_name.ends_with("_void"):
		return Color("14101e")
	if tile_name.ends_with("_floor"):
		return Color("5c5870")
	return Color("3e3a4d")
