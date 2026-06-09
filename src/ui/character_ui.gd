extends HBoxContainer
## Character sheet: paper-doll equipment + derived stats + point allocation.

const W := preload("res://src/ui/widgets.gd")
const Loot := preload("res://src/core/loot.gd")

const SLOT_NAMES := ["weapon", "helm", "armor", "boots", "ring", "amulet"]


func _ready() -> void:
	add_theme_constant_override("separation", 16)
	_build()
	Events.equipment_changed.connect(_refresh)
	Events.stats_changed.connect(_refresh)


func _build() -> void:
	for c in get_children():
		c.queue_free()
	var cls: Dictionary = Db.classes[Game.hero["class_id"]]
	# left: doll
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(300, 0)
	left.add_theme_constant_override("separation", 8)
	add_child(left)
	left.add_child(W.label(String(cls["name"]).to_upper() + "  -  LEVEL %d" % int(Game.hero["level"]),
		16, Color("ffe88a"), true))
	var doll := HBoxContainer.new()
	doll.add_theme_constant_override("separation", 10)
	left.add_child(doll)
	var slots_l := VBoxContainer.new()
	slots_l.add_theme_constant_override("separation", 8)
	doll.add_child(slots_l)
	var pf := TextureRect.new()
	pf.texture = Assets.atlas("portrait/" + String(Game.hero["class_id"]))
	pf.custom_minimum_size = Vector2(120, 120)
	pf.stretch_mode = TextureRect.STRETCH_SCALE
	pf.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	doll.add_child(pf)
	var slots_r := VBoxContainer.new()
	slots_r.add_theme_constant_override("separation", 8)
	doll.add_child(slots_r)
	for i in SLOT_NAMES.size():
		var sname: String = SLOT_NAMES[i]
		var it: Dictionary = Game.equipment.get(sname, {})
		var btn := W.item_slot(it, 56)
		btn.tooltip_text = sname.capitalize()
		btn.pressed.connect(func() -> void: _on_slot(sname))
		(slots_l if i % 2 == 0 else slots_r).add_child(btn)
		var lab := W.label(sname.capitalize(), 9, Color("a6a5b8"))
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		(slots_l if i % 2 == 0 else slots_r).add_child(lab)
	left.add_child(W.wrap_label(String(cls["desc"]), 11, Color("cfc6ad")))
	left.add_child(W.label("Strengths: " + String(cls["strengths"]), 10, Color("76c454")))
	left.add_child(W.label("Weakness: " + String(cls["weakness"]), 10, Color("e85d4a")))

	# right: stats + allocation
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 6)
	add_child(right)
	var pts := int(Game.hero["stat_points"])
	right.add_child(W.label("Stat points: %d" % pts, 14,
		Color("76c454") if pts > 0 else Color("a6a5b8")))
	var p := Game.player
	if p == null or p.stats == null:
		return
	var s = p.stats
	var alloc_grid := GridContainer.new()
	alloc_grid.columns = 3
	alloc_grid.add_theme_constant_override("h_separation", 10)
	alloc_grid.add_theme_constant_override("v_separation", 6)
	right.add_child(alloc_grid)
	var stat_rows := [
		["str", "STR", s.str_v, "+2 attack (warrior/rogue)"],
		["agi", "AGI", s.agi_v, "+0.4% crit"],
		["int", "INT", s.int_v, "+2 magic attack, +mana"],
		["vit", "VIT", s.vit_v, "+6 HP, +armor"],
	]
	for row in stat_rows:
		alloc_grid.add_child(W.label("%s  %d" % [row[1], row[2]], 15))
		alloc_grid.add_child(W.label(String(row[3]), 10, Color("a6a5b8")))
		if pts > 0:
			var b := W.button("+", 16)
			b.custom_minimum_size = Vector2(44, 36)
			var key := String(row[0])
			b.pressed.connect(func() -> void:
				Game.alloc_stat(key)
				_build())
			alloc_grid.add_child(b)
		else:
			alloc_grid.add_child(W.hsep(4))
	right.add_child(W.hsep(8))
	var derived := [
		"HP  %d / %d" % [p.hp, s.max_hp],
		"Mana  %d / %d" % [p.mp, s.max_mp],
		"Attack  %d" % s.atk,
		"Crit  %.1f%%   Crit dmg  x%.2f" % [s.crit, s.crit_dmg],
		"Armor  %d" % int(s.armor),
		"Move speed  %d" % int(s.speed),
		"Cooldown reduction  %d%%" % int(s.cdr * 100),
		"HP regen  %.1f/s   MP regen  %.1f/s" % [s.hp_regen, s.mp_regen],
	]
	for d in derived:
		right.add_child(W.label(d, 13, Color("e8cf96")))
	var xp_need := Db.xp_to_next(int(Game.hero["level"]))
	right.add_child(W.label("XP  %d / %d" % [int(Game.hero["xp"]), xp_need], 12, Color("d99a2b")))


func _refresh() -> void:
	_build()


func _on_slot(sname: String) -> void:
	if not Game.equipment.has(sname):
		return
	var it: Dictionary = Game.equipment[sname]
	Game.menus.show_item_popup(it, {
		"Unequip": func() -> void:
			Game.unequip(sname),
	})
