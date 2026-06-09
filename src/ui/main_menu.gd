extends Control
## Title screen: vista background, logo, 3 save slots, class selection.

signal start_game(class_id: String, slot: int, is_load: bool)

const W := preload("res://src/ui/widgets.gd")

var _page: Control = null
var _embers: CPUParticles2D


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Assets.theme
	var bg := TextureRect.new()
	bg.texture = load("res://assets/gen/sheets/menu_bg.png")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(bg)
	_embers = CPUParticles2D.new()
	_embers.amount = 26
	_embers.lifetime = 5.0
	_embers.preprocess = 4.0
	_embers.texture = Assets.atlas("fx/p_dot4")
	_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_embers.emission_rect_extents = Vector2(660, 30)
	_embers.position = Vector2(640, 820)
	_embers.direction = Vector2(0, -1)
	_embers.spread = 20.0
	_embers.gravity = Vector2(8, -26)
	_embers.initial_velocity_min = 24.0
	_embers.initial_velocity_max = 60.0
	_embers.scale_amount_min = 1.0
	_embers.scale_amount_max = 2.6
	_embers.color = Color("f5862e")
	add_child(_embers)
	_show_title()
	Aud.music("title")


func _clear_page() -> void:
	if _page != null:
		_page.queue_free()
	_page = Control.new()
	_page.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_page)


func _show_title() -> void:
	_clear_page()
	var logo := TextureRect.new()
	logo.texture = Assets.atlas("title/logo")
	logo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	logo.position = Vector2(-340, 70)
	logo.custom_minimum_size = Vector2(680, 130)
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_page.add_child(logo)
	var sub := W.label("A realm of seven veils awaits its last bearer", 13, Color("cfc6ad"), false, true)
	sub.set_anchors_preset(Control.PRESET_CENTER_TOP)
	sub.position = Vector2(-200, 212)
	sub.size = Vector2(400, 20)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page.add_child(sub)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-190, -40)
	v.custom_minimum_size = Vector2(380, 0)
	v.add_theme_constant_override("separation", 12)
	_page.add_child(v)
	for slot in [1, 2, 3]:
		v.add_child(_slot_button(slot))
	var quit := W.button("Quit", 14)
	quit.custom_minimum_size = Vector2(0, 44)
	quit.pressed.connect(func() -> void: get_tree().quit())
	v.add_child(quit)
	var credit := W.label("All art, music & sound procedurally generated - CC0", 10, Color("807d94"), false, true)
	credit.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	credit.position = Vector2(-220, -30)
	credit.size = Vector2(440, 16)
	credit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page.add_child(credit)


func _slot_button(slot: int) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	var b := W.button("", 14)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0, 60)
	var summary := SaveGame.slot_summary(slot)
	if summary.is_empty():
		b.text = "Slot %d  -  New Adventure" % slot
		b.pressed.connect(func() -> void: _show_class_select(slot))
	else:
		var cname := String(Db.classes[summary["class_id"]]["name"])
		b.text = "Slot %d  -  %s  Lv %d  (%dm)" % [slot, cname, int(summary["level"]),
			int(float(summary["playtime"]) / 60.0)]
		b.pressed.connect(func() -> void:
			start_game.emit("", slot, true))
		var del := W.button("X", 13)
		del.custom_minimum_size = Vector2(52, 60)
		del.modulate = Color(1, 0.7, 0.7)
		del.pressed.connect(func() -> void:
			SaveGame.delete_slot(slot)
			_show_title())
		h.add_child(b)
		h.add_child(del)
		return h
	h.add_child(b)
	return h


func _show_class_select(slot: int) -> void:
	_clear_page()
	var title := W.label("CHOOSE YOUR VEILBEARER", 22, Color("ffe88a"), true, true)
	title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	title.position = Vector2(-260, 40)
	title.size = Vector2(520, 40)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page.add_child(title)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_CENTER)
	row.position = Vector2(-560, -190)
	row.custom_minimum_size = Vector2(1120, 420)
	row.add_theme_constant_override("separation", 16)
	_page.add_child(row)
	for cid in Db.classes:
		row.add_child(_class_card(String(cid), slot))
	var back := W.button("Back", 14)
	back.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	back.position = Vector2(-80, -60)
	back.custom_minimum_size = Vector2(160, 48)
	back.pressed.connect(_show_title)
	_page.add_child(back)


func _class_card(cid: String, slot: int) -> Control:
	var cls: Dictionary = Db.classes[cid]
	var p := W.panel("panel_dark", 2.0)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var nm := W.label(String(cls["name"]).to_upper(), 17, Color("ffe88a"), true)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(nm)
	var pf := W.icon_rect(Assets.atlas("portrait/" + cid), 110)
	pf.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(pf)
	# animated preview
	var prev := TextureRect.new()
	prev.custom_minimum_size = Vector2(0, 60)
	prev.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	prev.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	v.add_child(prev)
	_animate_preview(prev, cid)
	var desc := W.wrap_label(String(cls["desc"]), 11, Color("e8cf96"))
	desc.custom_minimum_size = Vector2(220, 60)
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(desc)
	v.add_child(W.wrap_label("+ " + String(cls["strengths"]), 10, Color("76c454")))
	v.add_child(W.wrap_label("- " + String(cls["weakness"]), 10, Color("e85d4a")))
	var skill_row := HBoxContainer.new()
	skill_row.add_theme_constant_override("separation", 4)
	skill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(skill_row)
	for sid in cls["skills"]:
		skill_row.add_child(W.icon_rect(Assets.icon(String(Db.skills[sid]["icon"])), 26))
	var go := W.button("Begin", 15)
	go.custom_minimum_size = Vector2(0, 52)
	go.pressed.connect(func() -> void: start_game.emit(cid, slot, false))
	v.add_child(go)
	return p


func _animate_preview(rect: TextureRect, cid: String) -> void:
	var frames: Array = Assets.frames(cid + "/walk_down")
	if frames.is_empty():
		return
	var i := [0]
	rect.texture = frames[0]
	var timer := Timer.new()
	timer.wait_time = 0.12
	timer.autostart = true
	rect.add_child(timer)
	timer.timeout.connect(func() -> void:
		i[0] = (i[0] + 1) % frames.size()
		rect.texture = frames[i[0]])
