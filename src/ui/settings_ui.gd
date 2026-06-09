extends VBoxContainer
## Settings: volumes, toggles, save & quit.

const W := preload("res://src/ui/widgets.gd")


func _ready() -> void:
	add_theme_constant_override("separation", 14)
	add_child(W.label("SETTINGS", 18, Color("ffe88a"), true))
	_slider("Music volume", Aud.music_volume, func(v: float) -> void:
		Aud.music_volume = v
		Aud.apply_volumes())
	_slider("Sound effects", Aud.sfx_volume, func(v: float) -> void:
		Aud.sfx_volume = v
		Aud.apply_volumes()
		Aud.play("click", -6.0))
	_toggle("Screen shake", Game.shake_enabled, func(v: bool) -> void:
		Game.shake_enabled = v)
	_toggle("Damage numbers", Game.dmg_numbers_enabled, func(v: bool) -> void:
		Game.dmg_numbers_enabled = v)
	add_child(W.hsep(10))
	var save_b := W.button("Save Game", 15)
	save_b.pressed.connect(func() -> void:
		Game.save_to_slot()
		SaveGame.save_settings()
		Events.toast.emit("check", "Game saved."))
	add_child(save_b)
	var quit_b := W.button("Save & Quit to Title", 15)
	quit_b.pressed.connect(func() -> void:
		Game.save_to_slot()
		SaveGame.save_settings()
		Game.menus.close_pause()
		Game.get_node("/root/Main").to_main_menu())
	add_child(quit_b)
	add_child(W.hsep(6))
	add_child(W.label("Emberveil - generated worlds, hand-tuned chaos.", 10, Color("a6a5b8")))
	add_child(W.label("Slot %d  -  Playtime %d min" % [Game.slot, int(Game.playtime / 60.0)],
		10, Color("a6a5b8")))


func _slider(label_text: String, value: float, cb: Callable) -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	add_child(v)
	v.add_child(W.label(label_text, 13))
	var s := HSlider.new()
	s.min_value = 0.0
	s.max_value = 1.0
	s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(360, 36)
	s.value_changed.connect(cb)
	v.add_child(s)


func _toggle(label_text: String, value: bool, cb: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	add_child(h)
	var b := W.button("ON" if value else "OFF", 13)
	b.custom_minimum_size = Vector2(90, 40)
	b.pressed.connect(func() -> void:
		var now: bool = b.text != "ON"
		b.text = "ON" if now else "OFF"
		cb.call(now))
	h.add_child(b)
	h.add_child(W.label(label_text, 13))
