extends CanvasLayer
## Topmost layer: fade transitions, toasts, boss banners, level-up splash,
## game over / victory screens.

const W := preload("res://src/ui/widgets.gd")

var root: Control
var fade_rect: ColorRect
var toast_box: VBoxContainer
var _busy := false


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Assets.theme
	add_child(root)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0.04, 0.03, 0.07, 0.0)
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade_rect)
	toast_box = VBoxContainer.new()
	toast_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_box.position = Vector2(-180, 64)
	toast_box.add_theme_constant_override("separation", 6)
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_box)
	Events.toast.connect(show_toast)
	Events.player_level_up.connect(_level_up_splash)
	Events.player_died.connect(_game_over)
	Events.game_won.connect(_victory)


func transition(mid_callback: Callable) -> void:
	if _busy:
		mid_callback.call()
		return
	_busy = true
	fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(fade_rect, "color:a", 1.0, 0.22)
	tw.tween_callback(mid_callback)
	tw.tween_interval(0.08)
	tw.tween_property(fade_rect, "color:a", 0.0, 0.3)
	tw.tween_callback(func() -> void:
		_busy = false
		fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE)


func show_toast(icon: String, text: String) -> void:
	if toast_box.get_child_count() > 4:
		toast_box.get_child(0).queue_free()
	var p := W.panel("tooltip", 2.0)
	p.modulate.a = 0.0
	toast_box.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	p.add_child(h)
	h.add_child(W.icon_rect(Assets.ui_tex("g_" + icon) if Assets.has_sprite("ui/g_" + icon)
		else Assets.ui_tex("g_star"), 20))
	h.add_child(W.label(text, 13))
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(p, "modulate:a", 1.0, 0.18)
	tw.tween_interval(2.4)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


func boss_banner(boss_name: String, title: String) -> void:
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.position = Vector2(-300, -120)
	v.size = Vector2(600, 90)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(v)
	var n := W.label(boss_name, 26, Color("e8d4ff"), true, true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(n)
	var t := W.label(title, 13, Color("8268b3"), false, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	v.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(v, "modulate:a", 1.0, 0.4)
	tw.tween_interval(2.2)
	tw.tween_property(v, "modulate:a", 0.0, 0.6)
	tw.tween_callback(v.queue_free)


func _level_up_splash(lvl: int) -> void:
	Aud.play("levelup")
	if Game.player != null and is_instance_valid(Game.player):
		preload("res://src/entities/vfx.gd").spawn("levelup", Game.player.global_position, 1.6)
		Game.player.heal(int(Game.player.stats.max_hp * 0.3))
		Game.player.refresh_stats()
	var l := W.label("LEVEL %d!" % lvl, 30, Color("ffe88a"), true, true)
	l.set_anchors_preset(Control.PRESET_CENTER)
	l.position = Vector2(-160, -160)
	l.size = Vector2(320, 50)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(l)
	l.scale = Vector2(0.4, 0.4)
	l.pivot_offset = l.size / 2.0
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)
	show_toast("plus", "+3 stat points, +1 talent point")


func _end_panel(title: String, title_color: Color, lines: Array, btn_text: String,
		btn_cb: Callable) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.07, 0.0)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_CENTER)
	v.custom_minimum_size = Vector2(460, 300)
	v.position = Vector2(-230, -150)
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	dim.add_child(v)
	var t := W.label(title, 34, title_color, true, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	for line in lines:
		var l := W.label(String(line), 14, Color("e8cf96"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var b := W.button(btn_text, 16)
	b.custom_minimum_size = Vector2(280, 56)
	b.pressed.connect(func() -> void:
		dim.queue_free()
		btn_cb.call())
	v.add_child(b)
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(dim, "color:a", 0.85, 0.8)


func _game_over() -> void:
	_end_panel("YOU HAVE FALLEN", Color("e85d4a"),
		["The veil dims a little more...",
		 "Level %d  -  %d gold" % [int(Game.hero["level"]), Game.gold]],
		"Rise Again in Brighthaven", func() -> void:
			Game.hero["xp"] = int(int(Game.hero["xp"]) * 0.9)
			Game.respawn())


func _victory() -> void:
	_end_panel("THE DAWN HOLDS", Color("ffe88a"),
		["Vhorlak is no more. Emberveil is saved.",
		 "Level %d  -  %s playtime" % [int(Game.hero["level"]), _fmt_time(Game.playtime)],
		 "The realm remains yours to wander."],
		"Continue Exploring", func() -> void:
			Game.state = Game.State.PLAYING
			Game.save_to_slot())


func _fmt_time(secs: float) -> String:
	return "%d:%02d" % [int(secs / 3600.0), int(fmod(secs, 3600.0) / 60.0)]
