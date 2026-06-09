extends CanvasLayer
## In-game HUD: portrait/bars, buffs, minimap, quest tracker, XP bar, gold,
## joystick, action cluster (attack + 4 skills + dodge), potions, pet chip,
## boss bar, interact button.

const W := preload("res://src/ui/widgets.gd")
const Joystick := preload("res://src/ui/joystick.gd")

var joystick: Control
var hp_bar: Dictionary
var mp_bar: Dictionary
var xp_bar: Dictionary
var pet_bar: Dictionary
var boss_bar: Dictionary
var boss_box: Control
var boss_name: Label
var level_lbl: Label
var gold_lbl: Label
var clock_lbl: Label
var buffs_box: HBoxContainer
var quest_box: VBoxContainer
var minimap: Control
var skill_btns: Array = []
var attack_btn: Control
var dodge_btn: Control
var interact_btn: Button
var potion_btns: Array = []
var pet_chip: Control
var pet_icon: TextureRect
var msg_lbl: Label
var _msg_t := 0.0
var _minimap_tex: ImageTexture
var _mm_t := 0.0


func _ready() -> void:
	layer = 80
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Assets.theme
	add_child(root)

	joystick = Joystick.new()
	joystick.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(joystick)

	_build_top_left(root)
	_build_top_right(root)
	_build_bottom_right(root)
	_build_bottom_left(root)
	_build_boss_bar(root)
	_build_xp(root)

	msg_lbl = W.label("", 16, Color("ffe88a"), false, true)
	msg_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	msg_lbl.position = Vector2(-200, 120)
	msg_lbl.size = Vector2(400, 30)
	msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(msg_lbl)

	Events.stats_changed.connect(refresh)
	Events.gold_changed.connect(func(_g): refresh())
	Events.quest_updated.connect(func(_q): _refresh_quests())
	Events.quest_completed.connect(func(_q): _refresh_quests())
	Events.pet_changed.connect(_refresh_pet)
	Events.hud_message.connect(_show_message)
	Events.boss_engaged.connect(_on_boss)
	Events.area_changed.connect(func(_a): _on_area_changed())
	Events.player_level_up.connect(_on_level_up)
	refresh()
	_refresh_quests()
	_refresh_pet()


func joystick_vector() -> Vector2:
	return joystick.vector


# ------------------------------------------------------------ construction --
func _build_top_left(root: Control) -> void:
	var box := HBoxContainer.new()
	box.position = Vector2(14, 12)
	root.add_child(box)
	var pf := TextureRect.new()
	pf.texture = Assets.ui_tex("portrait_frame")
	pf.custom_minimum_size = Vector2(72, 72)
	pf.stretch_mode = TextureRect.STRETCH_SCALE
	pf.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.add_child(pf)
	var port := TextureRect.new()
	port.texture = Assets.atlas("portrait/" + String(Game.hero["class_id"]))
	port.set_anchors_preset(Control.PRESET_FULL_RECT)
	port.stretch_mode = TextureRect.STRETCH_SCALE
	port.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pf.add_child(port)
	port.position = Vector2(6, 6)
	port.size = Vector2(60, 60)
	level_lbl = W.label("1", 12, Color("ffe88a"), false, true)
	level_lbl.position = Vector2(2, 50)
	pf.add_child(level_lbl)
	var bars := VBoxContainer.new()
	bars.add_theme_constant_override("separation", 4)
	box.add_child(bars)
	bars.add_child(W.hsep(4))
	hp_bar = W.bar("fill_hp", Vector2(170, 18))
	bars.add_child(hp_bar["root"])
	mp_bar = W.bar("fill_mp", Vector2(140, 14))
	bars.add_child(mp_bar["root"])
	buffs_box = HBoxContainer.new()
	buffs_box.add_theme_constant_override("separation", 3)
	bars.add_child(buffs_box)
	# gold under portrait
	var gold_box := HBoxContainer.new()
	gold_box.position = Vector2(16, 88)
	root.add_child(gold_box)
	gold_box.add_child(W.icon_rect(Assets.ui_tex("g_coin"), 18))
	gold_lbl = W.label("0", 13, Color("ffe88a"))
	gold_box.add_child(gold_lbl)


func _build_top_right(root: Control) -> void:
	var mm_holder := Control.new()
	mm_holder.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mm_holder.position = Vector2(-150, 12)
	mm_holder.size = Vector2(136, 136)
	root.add_child(mm_holder)
	minimap = Control.new()
	minimap.set_anchors_preset(Control.PRESET_FULL_RECT)
	mm_holder.add_child(minimap)
	minimap.draw.connect(_draw_minimap)
	var frame := NinePatchRect.new()
	frame.texture = Assets.ui_tex("minimap_frame")
	for m in ["patch_margin_left", "patch_margin_right", "patch_margin_top", "patch_margin_bottom"]:
		frame.set(m, 6)
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mm_holder.add_child(frame)
	clock_lbl = W.label("9:00", 11, Color("e8cf96"), false, true)
	clock_lbl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	clock_lbl.position = Vector2(-148, 152)
	root.add_child(clock_lbl)
	# pause button
	var pause := Button.new()
	pause.icon = Assets.ui_tex("g_pause")
	pause.custom_minimum_size = Vector2(52, 52)
	pause.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause.position = Vector2(-220, 12)
	pause.expand_icon = false
	pause.pressed.connect(func() -> void:
		Aud.play("open", -6.0)
		Game.menus.toggle_pause())
	root.add_child(pause)
	# quest tracker
	quest_box = VBoxContainer.new()
	quest_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	quest_box.position = Vector2(-280, 170)
	quest_box.size = Vector2(266, 200)
	quest_box.add_theme_constant_override("separation", 2)
	root.add_child(quest_box)


func _round_btn(tex_key: String, icon_tex: Texture2D, size: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(size, size)
	var sb_n := StyleBoxTexture.new()
	sb_n.texture = Assets.ui_tex(tex_key)
	var sb_p := StyleBoxTexture.new()
	sb_p.texture = Assets.ui_tex(tex_key + "_pressed")
	b.add_theme_stylebox_override("normal", sb_n)
	b.add_theme_stylebox_override("hover", sb_n)
	b.add_theme_stylebox_override("pressed", sb_p)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if icon_tex != null:
		var ic := W.icon_rect(icon_tex, int(size * 0.52))
		ic.set_anchors_preset(Control.PRESET_CENTER)
		ic.position = -ic.custom_minimum_size / 2.0
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(ic)
	return b


func _build_bottom_right(root: Control) -> void:
	var cluster := Control.new()
	cluster.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	cluster.position = Vector2(-250, -240)
	cluster.size = Vector2(240, 230)
	root.add_child(cluster)
	# big attack button
	attack_btn = _round_btn("ring_big", Assets.icon(_skill_icon(0)), 96)
	attack_btn.position = Vector2(132, 124)
	attack_btn.button_down.connect(func() -> void: _press_skill(0))
	cluster.add_child(attack_btn)
	# 4 skills in an arc
	var arcpos := [Vector2(20, 130), Vector2(36, 62), Vector2(98, 22), Vector2(168, 8)]
	for i in 4:
		var btn := _round_btn("ring_small", Assets.icon(_skill_icon(i + 1)), 68)
		btn.position = arcpos[i]
		var idx := i + 1
		btn.button_down.connect(func() -> void: _press_skill(idx))
		# radial cooldown overlay
		var cool := TextureProgressBar.new()
		cool.texture_progress = Assets.ui_tex("radial56")
		cool.fill_mode = TextureProgressBar.FILL_COUNTER_CLOCKWISE
		cool.min_value = 0.0
		cool.max_value = 1.0
		cool.value = 0.0
		cool.tint_progress = Color(0, 0, 0, 0.55)
		cool.set_anchors_preset(Control.PRESET_FULL_RECT)
		cool.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(cool)
		var lock := W.icon_rect(Assets.ui_tex("g_lock"), 22)
		lock.set_anchors_preset(Control.PRESET_CENTER)
		lock.position = Vector2(-11, -11)
		lock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(lock)
		btn.set_meta("cool", cool)
		btn.set_meta("lock", lock)
		skill_btns.append(btn)
		cluster.add_child(btn)
	# dodge
	dodge_btn = _round_btn("ring_dodge", Assets.ui_tex("g_arrow_r"), 72)
	dodge_btn.position = Vector2(40, 196)
	dodge_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dodge_btn.position = Vector2(-330, -90)
	dodge_btn.button_down.connect(func() -> void:
		if Game.player != null and is_instance_valid(Game.player):
			Game.player.try_roll())
	root.add_child(dodge_btn)
	# interact
	interact_btn = W.button("", 13)
	interact_btn.custom_minimum_size = Vector2(190, 46)
	interact_btn.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	interact_btn.position = Vector2(-95, -120)
	interact_btn.visible = false
	interact_btn.pressed.connect(func() -> void:
		if Game.player != null and is_instance_valid(Game.player):
			Game.player.interact())
	root.add_child(interact_btn)


func _build_bottom_left(root: Control) -> void:
	# potions
	var pots := HBoxContainer.new()
	pots.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pots.position = Vector2(160, -76)
	pots.add_theme_constant_override("separation", 10)
	root.add_child(pots)
	for pid in ["potion_hp", "potion_mp"]:
		var b := _round_btn("ring_small", Assets.icon(Db.items[pid]["icon"]), 60)
		var pid_c: String = pid
		b.button_down.connect(func() -> void:
			if Game.player != null and is_instance_valid(Game.player):
				Game.player.use_potion(pid_c))
		var cnt := W.label("0", 11, Color.WHITE, false, true)
		cnt.position = Vector2(38, 40)
		cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cnt)
		b.set_meta("count", cnt)
		b.set_meta("pid", pid)
		potion_btns.append(b)
		pots.add_child(b)
	# pet chip
	pet_chip = W.panel("panel_dark", 1.5)
	pet_chip.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pet_chip.position = Vector2(14, -84)
	root.add_child(pet_chip)
	var pbox := HBoxContainer.new()
	pet_chip.add_child(pbox)
	pet_icon = W.icon_rect(null, 40)
	pbox.add_child(pet_icon)
	var pv := VBoxContainer.new()
	pbox.add_child(pv)
	pv.add_child(W.hsep(6))
	pet_bar = W.bar("fill_pet", Vector2(60, 10))
	pv.add_child(pet_bar["root"])


func _build_boss_bar(root: Control) -> void:
	boss_box = VBoxContainer.new()
	boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	boss_box.position = Vector2(-240, 26)
	boss_box.size = Vector2(480, 50)
	boss_box.visible = false
	root.add_child(boss_box)
	boss_name = W.label("", 15, Color("e8d4ff"), false, true)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_box.add_child(boss_name)
	boss_bar = W.bar("fill_boss", Vector2(480, 16))
	boss_box.add_child(boss_bar["root"])


func _build_xp(root: Control) -> void:
	xp_bar = W.bar("fill_xp", Vector2(620, 10))
	xp_bar["root"].set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	xp_bar["root"].position = Vector2(-310, -16)
	root.add_child(xp_bar["root"])


func _skill_icon(idx: int) -> String:
	var ids: Array = Db.classes[Game.hero["class_id"]]["skills"]
	return String(Db.skills[ids[idx]]["icon"])


func _press_skill(idx: int) -> void:
	if Game.player != null and is_instance_valid(Game.player):
		Game.player.try_skill(idx)


# ---------------------------------------------------------------- updates --
func refresh() -> void:
	var p := Game.player
	if p == null or not is_instance_valid(p) or p.stats == null:
		return
	W.set_bar(hp_bar, float(p.hp) / maxf(1.0, float(p.stats.max_hp)))
	W.set_bar(mp_bar, float(p.mp) / maxf(1.0, float(p.stats.max_mp)))
	W.set_bar(xp_bar, float(Game.hero["xp"]) / maxf(1.0, float(Db.xp_to_next(int(Game.hero["level"])))))
	level_lbl.text = str(Game.hero["level"])
	gold_lbl.text = str(Game.gold)
	for b in potion_btns:
		var cnt: Label = b.get_meta("count")
		cnt.text = "x%d" % Game.count_item(String(b.get_meta("pid")))


func _process(delta: float) -> void:
	if Game.state != Game.State.PLAYING:
		return
	var p := Game.player
	if p == null or not is_instance_valid(p):
		return
	# cooldown sweeps + locks
	for i in skill_btns.size():
		var btn: Button = skill_btns[i]
		var cool: TextureProgressBar = btn.get_meta("cool")
		var lock: TextureRect = btn.get_meta("lock")
		var unlocked: bool = p.skills.is_unlocked(i + 1)
		lock.visible = not unlocked
		cool.value = p.skills.cooldown_frac(i + 1) if unlocked else 1.0
	# buffs
	_refresh_buffs(p)
	# clock
	var h := int(Game.clock_hours)
	var m := int(fmod(Game.clock_hours, 1.0) * 60.0)
	clock_lbl.text = "%d:%02d" % [h, m]
	# interact prompt
	var inter: Node = p.current_interactable()
	if inter != null and inter.has_method("interaction_label"):
		var txt: String = inter.interaction_label()
		interact_btn.visible = txt != ""
		interact_btn.text = txt
	else:
		interact_btn.visible = false
	# boss bar
	if boss_box.visible and _boss_ref != null and is_instance_valid(_boss_ref):
		W.set_bar(boss_bar, float(_boss_ref.hp) / maxf(1.0, float(_boss_ref.max_hp)))
		if _boss_ref.dead:
			boss_box.visible = false
	# pet bar
	if pet_chip.visible and Game.pet_node != null and is_instance_valid(Game.pet_node):
		W.set_bar(pet_bar, float(Game.pet_node.hp) / maxf(1.0, float(Game.pet_node.max_hp)))
	# message fade
	if _msg_t > 0.0:
		_msg_t -= delta
		msg_lbl.modulate.a = clampf(_msg_t / 0.5, 0.0, 1.0)
	# minimap redraw at 5 Hz
	_mm_t -= delta
	if _mm_t <= 0.0:
		_mm_t = 0.2
		minimap.queue_redraw()


var _buff_icons: Dictionary = {}
const STATUS_KEYS := ["burn", "chill", "poison", "stun", "weaken", "might",
	"haste", "regen", "stealth", "shieldup"]

func _refresh_buffs(p: Node2D) -> void:
	var active: Array = []
	for k in p.status.effects:
		if k in STATUS_KEYS:
			active.append(k)
	for k in _buff_icons.keys():
		if not k in active:
			_buff_icons[k].queue_free()
			_buff_icons.erase(k)
	for k in active:
		if not _buff_icons.has(k):
			var ic := W.icon_rect(Assets.icon("status_" + String(k)), 22)
			buffs_box.add_child(ic)
			_buff_icons[k] = ic


var _boss_ref: Node = null

func _on_boss(boss: Node) -> void:
	_boss_ref = boss
	boss_box.visible = true
	boss_name.text = String(Db.bosses[boss.boss_id]["name"])
	Game.overlay.boss_banner(String(Db.bosses[boss.boss_id]["name"]),
		String(Db.bosses[boss.boss_id].get("title", "")))


func _on_area_changed() -> void:
	boss_box.visible = false
	_boss_ref = null
	_minimap_tex = null
	refresh()


func _on_level_up(lvl: int) -> void:
	refresh()


func _show_message(text: String, color: Color) -> void:
	msg_lbl.text = text
	msg_lbl.add_theme_color_override("font_color", color)
	msg_lbl.modulate.a = 1.0
	_msg_t = 2.2


func _refresh_quests() -> void:
	for c in quest_box.get_children():
		c.queue_free()
	var shown := 0
	for qid in Game.quests:
		if shown >= 3:
			break
		var st := Game.quest_state(qid)
		if st != "active" and st != "ready":
			continue
		shown += 1
		var q: Dictionary = Db.quests[qid]
		var name_l := W.label(String(q["name"]), 12,
			Color("ffe88a") if st == "ready" else Color("f5e6bd"), false, true)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quest_box.add_child(name_l)
		var prog := W.label("  " + Game.stage_progress_text(qid), 10, Color("cfc6ad"), false, true)
		prog.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		prog.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		quest_box.add_child(prog)


func _refresh_pet() -> void:
	var has_pet: bool = Game.active_pet >= 0 and Game.active_pet < Game.pets_stable.size()
	pet_chip.visible = has_pet
	if has_pet:
		var rec: Dictionary = Game.pets_stable[Game.active_pet]
		var pd: Dictionary = Db.pets[rec["id"]]
		var sprite_name := String(pd["evolved_sprite"] if rec["evolved"] else pd["sprite"])
		pet_icon.texture = Assets.atlas("portrait/" + sprite_name)


func _draw_minimap() -> void:
	var area := Game.current_area
	if area == null or not is_instance_valid(area) or area.minimap_img == null:
		return
	if _minimap_tex == null or _minimap_tex.get_size() != Vector2(area.minimap_img.get_size()):
		_minimap_tex = ImageTexture.create_from_image(area.minimap_img)
	else:
		_minimap_tex.update(area.minimap_img)
	var p := Game.player
	if p == null or not is_instance_valid(p):
		return
	var mm_size := minimap.size
	var ppos: Vector2 = p.global_position / 16.0  # tile coords
	var view_tiles := 56.0
	var src := Rect2(ppos.x - view_tiles / 2.0, ppos.y - view_tiles / 2.0, view_tiles, view_tiles)
	minimap.draw_texture_rect_region(_minimap_tex, Rect2(Vector2.ZERO, mm_size), src)
	# fog: darken unexplored 4x4 cells in view
	var cell_px := mm_size.x / view_tiles * 4.0
	for cy in range(int(src.position.y / 4.0) - 1, int(src.end.y / 4.0) + 1):
		for cx in range(int(src.position.x / 4.0) - 1, int(src.end.x / 4.0) + 1):
			if not area.is_explored(cx * 4, cy * 4):
				var px := (Vector2(cx * 4, cy * 4) - src.position) / view_tiles * mm_size
				minimap.draw_rect(Rect2(px, Vector2(cell_px, cell_px)), Color(0.04, 0.03, 0.07, 0.88))
	# player blip
	minimap.draw_circle(mm_size / 2.0, 3.0, Color("ffe88a"))
	# portals & npcs blips (overworld only)
	if area.area_kind == "overworld":
		for did in area.PORTALS:
			var ppx: Vector2 = (Vector2(area.PORTALS[did]) - src.position) / view_tiles * mm_size
			if Rect2(Vector2.ZERO, mm_size).has_point(ppx) and area.is_explored(area.PORTALS[did].x, area.PORTALS[did].y):
				minimap.draw_circle(ppx, 2.5, Color("bd8af0"))
