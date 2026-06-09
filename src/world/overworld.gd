extends "res://src/world/area.gd"
## The seamless overworld: 7 biomes, Brighthaven, outposts, roads, portals,
## secrets, roaming spawns, day/night cycle. Deterministic (fixed seed).

const SEED := 1408
const W := 320
const H := 320

const SITES := {
	"forest": Vector2i(160, 162),
	"swamp": Vector2i(248, 205),
	"desert": Vector2i(165, 272),
	"mountain": Vector2i(74, 86),
	"snow": Vector2i(168, 38),
	"ruins": Vector2i(48, 190),
	"darklands": Vector2i(266, 58),
}
const SITE_BIAS := {"forest": 0.78, "swamp": 1.0, "desert": 1.0, "mountain": 1.0,
	"snow": 1.05, "ruins": 1.05, "darklands": 1.1}
const TOWN := Vector2i(160, 162)
const PORTALS := {
	"verdant_hollow": Vector2i(196, 138),
	"sunken_fane": Vector2i(252, 214),
	"tomb_of_ash": Vector2i(168, 280),
	"kragmaw_hold": Vector2i(70, 80),
	"frostgrave_depths": Vector2i(170, 32),
	"shattered_archive": Vector2i(42, 196),
	"citadel_of_dusk": Vector2i(272, 50),
}
const OUTPOSTS := {
	"swamp": Vector2i(240, 196), "desert": Vector2i(156, 262), "mountain": Vector2i(84, 98),
}
const SECRETS := {
	"secret_grove": Vector2i(128, 128), "secret_dunes": Vector2i(196, 268),
	"secret_ruin": Vector2i(60, 214),
}

var _noise := FastNoiseLite.new()
var _warp := FastNoiseLite.new()
var _biome_cache: PackedByteArray
var _biome_names: Array = []
var _reserved: Dictionary = {}    # Vector2i -> true (no props/spawns)
var _music_t := 0.0
var _lamps: Array = []


func _init() -> void:
	area_kind = "overworld"
	grid_w = W
	grid_h = H


func _ready() -> void:
	rng.seed = SEED
	_noise.seed = SEED
	_noise.frequency = 0.012
	_warp.seed = SEED + 7
	_warp.frequency = 0.05
	_build_layers()
	_biome_names = SITES.keys()
	_gen_ground()
	_carve_roads()
	_stamp_town()
	_stamp_outposts()
	_place_portals()
	_place_secrets()
	_scatter_props()
	_make_spawners()
	_finish_build()
	Events.hour_changed.connect(func(_h): _apply_clock())
	_apply_clock()


func biome_at(x: int, y: int) -> String:
	if _biome_cache.is_empty():
		_biome_cache = PackedByteArray()
		_biome_cache.resize(W * H)
		_biome_cache.fill(255)
	var idx := y * W + x
	if _biome_cache[idx] != 255:
		return _biome_names[_biome_cache[idx]]
	var wx := x + _warp.get_noise_2d(x, y) * 26.0
	var wy := y + _warp.get_noise_2d(x + 999, y - 999) * 26.0
	var best := 0
	var best_d := 1e18
	for i in _biome_names.size():
		var s: Vector2i = SITES[_biome_names[i]]
		var d: float = (Vector2(s.x, s.y) - Vector2(wx, wy)).length_squared() \
			* float(SITE_BIAS[_biome_names[i]])
		if d < best_d:
			best_d = d
			best = i
	_biome_cache[idx] = best
	return _biome_names[best]


func _gen_ground() -> void:
	for y in H:
		for x in W:
			var b := biome_at(x, y)
			var bd: Dictionary = Db.biomes[b]
			var gname := String(bd["ground"])
			# water pockets
			var wlevel := float(bd.get("water_level", 0.0))
			var n := _noise.get_noise_2d(x, y)
			var is_water := false
			if wlevel > 0.0 and n > 1.0 - wlevel * 1.3:
				is_water = true
				gname = String(bd.get("water", "water"))
			elif b == "forest" and n > 0.62:
				is_water = true
				gname = "water"
			# world border
			if x < 3 or y < 3 or x >= W - 3 or y >= H - 3:
				is_water = false
				gname = String(bd["ground"])
			set_ground_auto(x, y, gname)
			if is_water:
				mark_solid(x, y)
				_reserved[Vector2i(x, y)] = true
			minimap_img.set_pixel(x, y, minimap_color(gname))
	# hard border
	for i in W:
		for edge in [Vector2i(i, 0), Vector2i(i, H - 1), Vector2i(0, i), Vector2i(W - 1, i)]:
			mark_solid(edge.x, edge.y)


func _carve_roads() -> void:
	for dest in OUTPOSTS.values():
		_carve_road(TOWN, dest)
	for did in PORTALS:
		_carve_road(TOWN if did != "citadel_of_dusk" else SITES["darklands"], PORTALS[did])
	_carve_road(SITES["darklands"], PORTALS["citadel_of_dusk"])


func _carve_road(from: Vector2i, to: Vector2i) -> void:
	var p := Vector2(from.x, from.y)
	var goal := Vector2(to.x, to.y)
	var guard := 0
	while p.distance_to(goal) > 1.5 and guard < 2000:
		guard += 1
		var dir := (goal - p).normalized()
		dir = dir.rotated(rng.randf_range(-0.45, 0.45))
		p += dir
		var x := int(round(p.x))
		var y := int(round(p.y))
		for dy in range(0, 2):
			for dx in range(0, 2):
				var cx := clampi(x + dx, 1, W - 2)
				var cy := clampi(y + dy, 1, H - 2)
				set_ground_auto(cx, cy, "dirt")
				solid[cy * W + cx] = 0
				_reserved[Vector2i(cx, cy)] = true
				minimap_img.set_pixel(cx, cy, minimap_color("dirt"))


func _reserve_rect(cx: int, cy: int, w: int, h: int, tile: String = "") -> void:
	for y in range(cy - h / 2, cy + h / 2 + 1):
		for x in range(cx - w / 2, cx + w / 2 + 1):
			if x < 1 or y < 1 or x >= W - 1 or y >= H - 1:
				continue
			_reserved[Vector2i(x, y)] = true
			if tile != "":
				set_ground_auto(x, y, tile)
				solid[y * W + x] = 0
				minimap_img.set_pixel(x, y, minimap_color(tile))


func _wpos(c: Vector2i) -> Vector2:
	return Vector2(c.x * T + T / 2.0, c.y * T + T / 2.0)


func _stamp_town() -> void:
	var c := TOWN
	_reserve_rect(c.x, c.y, 30, 24, "cobble")
	var base := _wpos(c)
	# buildings: name, offset(tiles), collider size
	var plan := [
		["inn", Vector2(-9, -7), Vector2(74, 26)],
		["smithy", Vector2(9, -7), Vector2(58, 24)],
		["house_a", Vector2(-10, 5), Vector2(58, 24)],
		["alchemist", Vector2(10, 5), Vector2(50, 22)],
		["pethouse", Vector2(0, 9), Vector2(46, 20)],
		["house_b", Vector2(0, -10), Vector2(50, 22)],
	]
	for b in plan:
		place_prop(String(b[0]), base + Vector2(b[1]) * T, Vector2(b[2]))
	place_prop("well", base, Vector2(20, 10))
	place_prop("stall", base + Vector2(4 * T, -2 * T), Vector2(36, 12))
	for off in [Vector2(-6, -3), Vector2(6, -3), Vector2(-6, 6), Vector2(6, 6)]:
		var lamp := place_prop("lamp_lit", base + off * T, Vector2(4, 4))
		_lamps.append(lamp)
		var light := PointLight2D.new()
		light.texture = Assets.light_tex()
		light.texture_scale = 2.2
		light.color = Color("ffd166")
		light.energy = 0.0
		light.position = Vector2(0, -20)
		lamp.add_child(light)
	for off in [Vector2(-3, 2), Vector2(3, 3)]:
		place_prop("crate", base + off * T, Vector2(12, 8))
	place_prop("barrel", base + Vector2(5, 2) * T, Vector2(10, 8))
	# NPCs
	spawn_npc("elder", base + Vector2(-2 * T, 2 * T))
	spawn_npc("captain", base + Vector2(8 * T, 2 * T))
	spawn_npc("blacksmith", base + Vector2(9 * T, -4 * T))
	spawn_npc("alchemist", base + Vector2(10 * T, 8 * T))
	spawn_npc("petkeeper", base + Vector2(0, 12 * T))
	spawn_npc("innkeeper", base + Vector2(-9 * T, -4 * T))
	spawn_npc("villager_f", base + Vector2(-5 * T, 8 * T))
	spawn_npc("villager_m", base + Vector2(3 * T, 6 * T))
	spawn_points["town"] = base + Vector2(0, 4 * T)
	spawn_points["default"] = spawn_points["town"]
	# town chest
	spawn_interactable("chest", "chest_town", base + Vector2(-4 * T, -6 * T),
		{"tier": "wood", "table": "chest_wood", "ilvl": 2})


func _stamp_outposts() -> void:
	var defs := {
		"swamp": {"trader": "trader_swamp", "extra": "locket"},
		"desert": {"trader": "trader_desert", "extra": ""},
		"mountain": {"trader": "trader_mountain", "extra": "braziers"},
	}
	for b in OUTPOSTS:
		var c: Vector2i = OUTPOSTS[b]
		_reserve_rect(c.x, c.y, 10, 8, "dirt")
		var base := _wpos(c)
		place_prop("tent", base + Vector2(-2 * T, -T), Vector2(28, 12))
		place_prop("campfire", base + Vector2(T, T), Vector2(10, 6))
		var fire_light := PointLight2D.new()
		fire_light.texture = Assets.light_tex()
		fire_light.texture_scale = 2.4
		fire_light.color = Color("f5862e")
		fire_light.energy = 0.8
		fire_light.position = base + Vector2(T, T / 2.0)
		add_child(fire_light)
		place_prop("crate", base + Vector2(3 * T, -T), Vector2(12, 8))
		spawn_npc(String(defs[b]["trader"]), base + Vector2(0, 0))
		spawn_points["outpost_" + b] = base + Vector2(0, 2 * T)
		match String(defs[b]["extra"]):
			"locket":
				spawn_interactable("chest", "chest_locket", base + Vector2(-4 * T, 2 * T),
					{"tier": "wood", "table": "chest_wood", "ilvl": 5,
					 "visit_flag": "found_locket", "visit_text": "You found the tarnished locket!"})
			"braziers":
				var road_to := PORTALS["kragmaw_hold"]
				for i in 3:
					var tpos: Vector2i = c + Vector2i(
						int((road_to.x - c.x) * (i + 1) / 4.0) + rng.randi_range(-2, 2),
						int((road_to.y - c.y) * (i + 1) / 4.0) + rng.randi_range(-2, 2))
					_reserve_rect(tpos.x, tpos.y, 3, 3)
					spawn_interactable("brazier", "brazier_%d" % (i + 1), _wpos(tpos))


func _place_portals() -> void:
	for did in PORTALS:
		var c: Vector2i = PORTALS[did]
		_reserve_rect(c.x, c.y, 7, 7)
		var dd: Dictionary = Db.dungeons[did]
		var pos := _wpos(c)
		spawn_interactable("portal", "", pos, {
			"dest": did, "spawn": "entrance",
			"label": "Enter " + String(dd["name"]),
			"locked_by_sigils": dd.get("locked_by_sigils", false),
		})
		place_prop("signpost", pos + Vector2(-2 * T, T), Vector2(6, 4))
		spawn_points["portal_" + did] = pos + Vector2(0, 2.2 * T)
		minimap_img.set_pixel(c.x, c.y, Color("bd8af0"))


func _place_secrets() -> void:
	for sid in SECRETS:
		var c: Vector2i = SECRETS[sid]
		_reserve_rect(c.x, c.y, 4, 4)
		spawn_interactable("secret", sid, _wpos(c), {"ilvl": Game.hero.get("level", 3)})


func _scatter_props() -> void:
	var town_rect := Rect2i(TOWN - Vector2i(17, 14), Vector2i(34, 28))
	for y in range(4, H - 4, 2):
		for x in range(4, W - 4, 2):
			var cell := Vector2i(x, y)
			if _reserved.has(cell) or town_rect.has_point(cell):
				continue
			if is_solid_cell(x, y):
				continue
			var b := biome_at(x, y)
			var bd: Dictionary = Db.biomes[b]
			var r := rng.randf()
			if r < float(bd["tree_density"]):
				var trees: Array = bd["trees"]
				var tname := String(trees[rng.randi() % trees.size()])
				if tname == "reeds_prop":
					set_tile(decor, x, y, "reeds")
					continue
				place_prop(tname, _wpos(cell) + Vector2(rng.randf_range(-4, 4), rng.randf_range(-4, 4)),
					Vector2(10, 6))
				minimap_img.set_pixel(x, y, Color("1f4a2c") if b in ["forest", "swamp"] else minimap_color(String(bd["ground"])).darkened(0.25))
			elif r < float(bd["tree_density"]) + float(bd["prop_density"]):
				var props: Array = bd["props"]
				var pname := String(props[rng.randi() % props.size()])
				if pname == "reeds_prop":
					continue
				place_prop(pname, _wpos(cell), Vector2(10, 6))
			elif r < float(bd["tree_density"]) + float(bd["prop_density"]) + float(bd["decor_density"]):
				var dec: Array = bd["decor"]
				set_tile(decor, x, y, String(dec[rng.randi() % dec.size()]))


func _make_spawners() -> void:
	var town_rect := Rect2i(TOWN - Vector2i(22, 18), Vector2i(44, 36))
	for b in Db.biomes:
		var bd: Dictionary = Db.biomes[b]
		var site: Vector2i = SITES[b]
		var count := 14
		for i in count:
			var attempts := 0
			while attempts < 10:
				attempts += 1
				var p := site + Vector2i(rng.randi_range(-55, 55), rng.randi_range(-55, 55))
				if p.x < 6 or p.y < 6 or p.x >= W - 6 or p.y >= H - 6:
					continue
				if town_rect.has_point(p) or is_solid_cell(p.x, p.y):
					continue
				if biome_at(p.x, p.y) != b:
					continue
				spawners.append({
					"pos": _wpos(p), "pool": bd["spawns_day"], "pool_night": bd["spawns_night"],
					"level": int(bd["tier"]) * 4 - 2, "max": 3, "alive": [], "t": 0.0,
				})
				break


func _tick_spawners() -> void:
	# swap pools by day/night
	for s in spawners:
		if Game.is_night() and s.has("pool_night"):
			s["pool"] = s["pool_night"]
		elif s.has("pool_night"):
			var b := biome_at(int(s["pos"].x / T), int(s["pos"].y / T))
			s["pool"] = Db.biomes[b]["spawns_day"]
	super._tick_spawners()


# --------------------------------------------------------------- ambience --
func _process(delta: float) -> void:
	_music_t -= delta
	if _music_t <= 0.0:
		_music_t = 2.0
		_update_audio_zone()


func _update_audio_zone() -> void:
	if Game.player == null or not is_instance_valid(Game.player):
		return
	var p: Vector2 = Game.player.global_position
	var b := biome_at(clampi(int(p.x / T), 0, W - 1), clampi(int(p.y / T), 0, H - 1))
	var bd: Dictionary = Db.biomes[b]
	var town_rect := Rect2(TOWN.x * T - 15 * T, TOWN.y * T - 12 * T, 30 * T, 24 * T)
	if town_rect.has_point(p):
		Aud.music("town")
		Aud.ambient("birds" if not Game.is_night() else "crickets")
	else:
		Aud.music(String(bd["music"]))
		Aud.ambient(String(bd["ambient_night" if Game.is_night() else "ambient_day"]))


func _apply_clock() -> void:
	var h := Game.clock_hours
	var night := Color(0.42, 0.44, 0.72)
	var day := Color(1.0, 1.0, 1.0)
	var dusk := Color(1.0, 0.78, 0.62)
	var col: Color
	if h < 5.0:
		col = night
	elif h < 7.5:
		col = night.lerp(dusk, (h - 5.0) / 2.5)
	elif h < 9.0:
		col = dusk.lerp(day, (h - 7.5) / 1.5)
	elif h < 18.0:
		col = day
	elif h < 20.5:
		col = day.lerp(dusk, (h - 18.0) / 2.5)
	elif h < 22.0:
		col = dusk.lerp(night, (h - 20.5) / 1.5)
	else:
		col = night
	modulate_node.color = col
	for lamp in _lamps:
		if is_instance_valid(lamp) and lamp.get_child_count() > 1:
			var light: Node = lamp.get_child(lamp.get_child_count() - 1)
			if light is PointLight2D:
				light.energy = 1.0 if Game.is_night() else 0.0
