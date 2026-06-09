extends RefCounted
## Procedural dungeon floor: scattered rooms + L-corridors + special rooms.
## Returns a plan dict consumed by dungeon.gd.

const GRID := 52


static func generate(seed_v: int, floor_idx: int, is_last: bool) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v + floor_idx * 7919
	var cells := PackedByteArray()  # 0 void, 1 floor
	cells.resize(GRID * GRID)
	var rooms: Array = []  # Rect2i

	var tries := 0
	while rooms.size() < 9 + floor_idx and tries < 220:
		tries += 1
		var w := rng.randi_range(6, 11)
		var h := rng.randi_range(5, 9)
		var x := rng.randi_range(3, GRID - w - 3)
		var y := rng.randi_range(3, GRID - h - 3)
		var r := Rect2i(x, y, w, h)
		var ok := true
		for other in rooms:
			if r.grow(2).intersects(other):
				ok = false
				break
		if ok:
			rooms.append(r)
	# boss room: enlarge the room farthest from room 0
	if is_last and rooms.size() > 2:
		var far_i := _farthest_room(rooms)
		var br: Rect2i = rooms[far_i]
		br = Rect2i(clampi(br.position.x - 2, 3, GRID - 16), clampi(br.position.y - 2, 3, GRID - 14), 14, 11)
		rooms[far_i] = br

	for r in rooms:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				cells[y * GRID + x] = 1
	# corridors: chain + one loop
	var order := range(rooms.size())
	for i in range(1, rooms.size()):
		_corridor(cells, rooms[order[i - 1]].get_center(), rooms[order[i]].get_center(), rng)
	if rooms.size() > 4:
		_corridor(cells, rooms[1].get_center(), rooms[rooms.size() - 2].get_center(), rng)

	# classify special rooms
	var far := _farthest_room(rooms)
	var plan := {
		"cells": cells, "rooms": rooms, "grid": GRID,
		"entrance": 0, "boss_room": far if is_last else -1,
		"stairs_room": far if not is_last else -1,
		"treasure_room": -1, "secret_room": -1, "miniboss_room": -1,
	}
	# treasure: smallest room that's not entrance/far
	var smallest := -1
	var small_area := 9999
	for i in rooms.size():
		if i == 0 or i == far:
			continue
		var a: int = rooms[i].size.x * rooms[i].size.y
		if a < small_area:
			small_area = a
			smallest = i
	plan["treasure_room"] = smallest
	# miniboss: middle-distance room
	var mb := -1
	var best := -1.0
	for i in rooms.size():
		if i == 0 or i == far or i == smallest:
			continue
		var d: float = Vector2(rooms[i].get_center() - rooms[0].get_center()).length()
		if d > best:
			best = d
			mb = i
	plan["miniboss_room"] = mb
	# secret room: carve a hidden 4x4 next to a random room edge
	var sec := _carve_secret(cells, rooms, rng)
	plan["secret_room"] = sec  # {"rect": Rect2i, "door": Vector2i} or {}
	return plan


static func _corridor(cells: PackedByteArray, a: Vector2i, b: Vector2i, rng: RandomNumberGenerator) -> void:
	var x := a.x
	var y := a.y
	var horizontal_first := rng.randf() < 0.5
	if horizontal_first:
		while x != b.x:
			x += signi(b.x - x)
			_stamp(cells, x, y)
		while y != b.y:
			y += signi(b.y - y)
			_stamp(cells, x, y)
	else:
		while y != b.y:
			y += signi(b.y - y)
			_stamp(cells, x, y)
		while x != b.x:
			x += signi(b.x - x)
			_stamp(cells, x, y)


static func _stamp(cells: PackedByteArray, x: int, y: int) -> void:
	for dy in range(0, 2):
		for dx in range(0, 2):
			var cx := clampi(x + dx, 1, GRID - 2)
			var cy := clampi(y + dy, 1, GRID - 2)
			cells[cy * GRID + cx] = 1


static func _farthest_room(rooms: Array) -> int:
	var far := 1
	var best := -1.0
	var origin: Vector2i = rooms[0].get_center()
	for i in range(1, rooms.size()):
		var d: float = Vector2(rooms[i].get_center() - origin).length()
		if d > best:
			best = d
			far = i
	return far


static func _carve_secret(cells: PackedByteArray, rooms: Array, rng: RandomNumberGenerator) -> Dictionary:
	for attempt in 40:
		var r: Rect2i = rooms[rng.randi_range(1, rooms.size() - 1)]
		# try right edge
		var side := rng.randi_range(0, 3)
		var door: Vector2i
		var rect: Rect2i
		match side:
			0:
				door = Vector2i(r.end.x, rng.randi_range(r.position.y + 1, r.end.y - 2))
				rect = Rect2i(door.x + 1, door.y - 2, 4, 4)
			1:
				door = Vector2i(r.position.x - 1, rng.randi_range(r.position.y + 1, r.end.y - 2))
				rect = Rect2i(door.x - 4, door.y - 2, 4, 4)
			2:
				door = Vector2i(rng.randi_range(r.position.x + 1, r.end.x - 2), r.end.y)
				rect = Rect2i(door.x - 2, door.y + 1, 4, 4)
			_:
				door = Vector2i(rng.randi_range(r.position.x + 1, r.end.x - 2), r.position.y - 1)
				rect = Rect2i(door.x - 2, door.y - 4, 4, 4)
		if rect.position.x < 2 or rect.position.y < 2 or rect.end.x >= GRID - 2 or rect.end.y >= GRID - 2:
			continue
		var clear := true
		for y in range(rect.position.y - 1, rect.end.y + 1):
			for x in range(rect.position.x - 1, rect.end.x + 1):
				if cells[y * GRID + x] == 1:
					clear = false
					break
			if not clear:
				break
		if not clear:
			continue
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				cells[y * GRID + x] = 1
		return {"rect": rect, "door": door}
	return {}
