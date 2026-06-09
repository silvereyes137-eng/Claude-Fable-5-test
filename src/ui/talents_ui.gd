extends VBoxContainer
## Talent tree: 3 branches x 5 tiers. Tap a node to learn it.

const W := preload("res://src/ui/widgets.gd")

var detail: Label


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	_build()
	Events.talent_changed.connect(_build)


func _build() -> void:
	for c in get_children():
		c.queue_free()
	var data: Dictionary = Db.talents[Game.hero["class_id"]]
	var head := HBoxContainer.new()
	add_child(head)
	head.add_child(W.label("TALENTS", 18, Color("ffe88a"), true))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var pts := int(Game.hero["talent_points"])
	head.add_child(W.label("Points: %d" % pts, 15,
		Color("76c454") if pts > 0 else Color("a6a5b8")))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(cols)
	for b in 3:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 6)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(col)
		var bname := W.label(String(data["branches"][b]).to_upper(), 13, Color("d99a2b"))
		bname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(bname)
		for tier in 5:
			var node := _find_node(data["nodes"], b, tier)
			if node.is_empty():
				continue
			col.add_child(_node_button(node))
	detail = W.wrap_label("Tap a talent to learn it. Each tier requires the one above.",
		11, Color("a6a5b8"))
	add_child(detail)


func _find_node(nodes: Array, branch: int, tier: int) -> Dictionary:
	for n in nodes:
		if int(n["branch"]) == branch and int(n["tier"]) == tier:
			return n
	return {}


func _node_button(node: Dictionary) -> Control:
	var learned: bool = String(node["id"]) in Game.hero["talents"]
	var b := Button.new()
	b.custom_minimum_size = Vector2(0, 58)
	var style := "rarity_uncommon" if learned else "slot"
	b.add_theme_stylebox_override("normal", Assets.nine(style, 2.0))
	b.add_theme_stylebox_override("hover", Assets.nine(style, 2.0))
	b.add_theme_stylebox_override("pressed", Assets.nine("rarity_rare", 2.0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(v)
	var nl := W.label(String(node["name"]), 12,
		Color("b3e077") if learned else Color("f5e6bd"))
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nl)
	var dl := W.label(String(node["desc"]), 9, Color("a6a5b8"))
	dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(dl)
	b.pressed.connect(func() -> void:
		if learned:
			detail.text = "%s - already learned." % String(node["name"])
			return
		if Game.learn_talent(String(node["id"])):
			detail.text = "Learned %s!" % String(node["name"])
		else:
			detail.text = "Requires a point and the previous tier in this branch."
			Aud.play("error", -10.0))
	return b
