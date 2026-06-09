extends Node2D
## Pooled pickups: xp orbs, gold coins, items. Magnet toward player.

const Loot := preload("res://src/core/loot.gd")

var kind := "xp"      # xp / gold / item
var value := 1
var item: Dictionary = {}
var spr: AnimatedSprite2D
var icon_spr: Sprite2D
var glow: AnimatedSprite2D
var _vel := Vector2.ZERO
var _t := 0.0
var _collect_delay := 0.35


func _init() -> void:
	spr = AnimatedSprite2D.new()
	add_child(spr)
	glow = AnimatedSprite2D.new()
	add_child(glow)
	icon_spr = Sprite2D.new()
	icon_spr.scale = Vector2(0.85, 0.85)
	add_child(icon_spr)


func setup(p_kind: String, pos: Vector2, opts: Dictionary = {}) -> void:
	kind = p_kind
	global_position = pos
	value = int(opts.get("value", 1))
	item = opts.get("item", {})
	_t = 0.0
	_collect_delay = 0.35
	visible = true
	_vel = Vector2(randf_range(-40, 40), randf_range(-55, -25))
	spr.sprite_frames = Assets.sprite_frames("fx")
	spr.visible = false
	glow.visible = false
	icon_spr.visible = false
	match kind:
		"xp":
			spr.visible = true
			spr.play("xp_orb")
		"gold":
			spr.visible = true
			spr.play("coin")
		"item":
			icon_spr.visible = true
			icon_spr.texture = Assets.icon(String(Db.items[item["id"]]["icon"]))
			glow.visible = true
			glow.sprite_frames = Assets.sprite_frames("fx")
			glow.play("item_glow")
			glow.modulate = Db.rarity_color[String(item.get("rarity", "common"))]
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_t += delta
	if _t > 30.0:  # despawn timeout
		_done()
		return
	_collect_delay -= delta
	# initial scatter hop
	if _t < 0.4:
		position += _vel * delta
		_vel = _vel.move_toward(Vector2.ZERO, 160.0 * delta)
		return
	var p := Game.player
	if p == null or not is_instance_valid(p) or p.dead:
		return
	var d := global_position.distance_to(p.global_position)
	var magnet_r := 56.0 if kind != "item" else 36.0
	if d < magnet_r and _collect_delay <= 0.0:
		var speed := 180.0 + (magnet_r - d) * 6.0
		global_position = global_position.move_toward(p.global_position, speed * delta)
		if global_position.distance_to(p.global_position) < 10.0:
			_collect(p)


func _collect(p: Node2D) -> void:
	match kind:
		"xp":
			Game.add_xp(value)
		"gold":
			Game.add_gold(value)
			Aud.play("coin", -8.0)
		"item":
			Game.add_item(item)
			Aud.play("equip", -4.0)
			Events.toast.emit("bag", "%s%s" % [Loot.display_name(item),
				(" x%d" % value) if value > 1 else ""])
			Events.item_picked.emit(item)
	_done()


func _done() -> void:
	set_physics_process(false)
	Pools.release("pickup", self)


static func drop_loot(table_id: String, pos: Vector2, ilvl: int) -> void:
	var rolls := Loot.roll_table(table_id, ilvl)
	for r in rolls:
		match String(r["kind"]):
			"gold":
				var n := int(r["n"])
				var coins := clampi(n / 6 + 1, 1, 4)
				for i in coins:
					var c: Node2D = Pools.acquire("pickup")
					Game.current_area.entity_layer.add_child(c)
					c.setup("gold", pos + Vector2(randf_range(-6, 6), randf_range(-6, 6)),
						{"value": maxi(1, n / coins)})
			"item":
				var it: Node2D = Pools.acquire("pickup")
				Game.current_area.entity_layer.add_child(it)
				it.setup("item", pos, {"item": r["item"]})


static func drop_xp(amount: int, pos: Vector2) -> void:
	var orbs := clampi(amount / 12 + 1, 1, 5)
	for i in orbs:
		var o: Node2D = Pools.acquire("pickup")
		Game.current_area.entity_layer.add_child(o)
		o.setup("xp", pos + Vector2(randf_range(-8, 8), randf_range(-8, 8)),
			{"value": maxi(1, amount / orbs)})
