extends VBoxContainer
## Pet stable: set active, watch XP, evolution states, release.

const W := preload("res://src/ui/widgets.gd")


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	_build()
	Events.pet_changed.connect(_build)


func _build() -> void:
	for c in get_children():
		c.queue_free()
	add_child(W.label("PET STABLE", 18, Color("ffe88a"), true))
	if Game.pets_stable.is_empty():
		add_child(W.wrap_label("No companions yet. Lulu at the pet house sells eggs - or find them as rare treasure. Hatch an egg from your inventory.",
			13, Color("cfc6ad")))
		return
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	for i in Game.pets_stable.size():
		list.add_child(_pet_card(i))


func _pet_card(idx: int) -> Control:
	var rec: Dictionary = Game.pets_stable[idx]
	var pd: Dictionary = Db.pets[rec["id"]]
	var evolved := bool(rec["evolved"])
	var p := W.panel("tooltip", 2.0)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(h)
	var sprite_name := String(pd["evolved_sprite"] if evolved else pd["sprite"])
	h.add_child(W.icon_rect(Assets.atlas("portrait/" + sprite_name), 64))
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 4)
	h.add_child(v)
	var name_row := HBoxContainer.new()
	v.add_child(name_row)
	var pname := String(pd["evolved_name"] if evolved else pd["name"])
	name_row.add_child(W.label(pname, 15, Color("e8d4ff") if evolved else Color("f5e6bd")))
	if idx == Game.active_pet:
		name_row.add_child(W.label("  [ACTIVE]", 11, Color("76c454")))
	v.add_child(W.label("Level %d%s" % [int(rec["level"]),
		"  -  EVOLVED" if evolved else "  -  evolves at %d" % Db.PET_EVOLVE_LEVEL], 11,
		Color("d99a2b")))
	var xp_need := Db.pet_xp_to_next(int(rec["level"]))
	var bar := W.bar("fill_pet", Vector2(220, 12))
	v.add_child(bar["root"])
	# bar fill needs a frame to size; defer
	call_deferred("_set_bar_later", bar, float(rec["xp"]) / maxf(1.0, float(xp_need)))
	v.add_child(W.wrap_label(String(pd["desc"]), 10, Color("a6a5b8")))
	var btns := VBoxContainer.new()
	btns.add_theme_constant_override("separation", 6)
	h.add_child(btns)
	if idx != Game.active_pet:
		var act := W.button("Set Active", 12)
		act.pressed.connect(func() -> void: Game.set_active_pet(idx))
		btns.add_child(act)
	else:
		var rest := W.button("Rest", 12)
		rest.pressed.connect(func() -> void: Game.set_active_pet(-1))
		btns.add_child(rest)
	var rel := W.button("Release", 11)
	rel.modulate = Color(1, 0.75, 0.75)
	rel.pressed.connect(func() -> void:
		Game.menus.show_item_popup({"id": "egg_moss", "rarity": "common"},
			{"Really release %s" % pname: func() -> void: Game.release_pet(idx)}))
	btns.add_child(rel)
	return p


func _set_bar_later(bar: Dictionary, frac: float) -> void:
	W.set_bar(bar, frac)
