extends RefCounted
## Shared UI builders so every screen looks consistent.

const Loot := preload("res://src/core/loot.gd")


static func panel(style: String = "panel_dark", scale: float = 2.0) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Assets.nine(style, scale))
	return p


static func label(text: String, size: int = 14, color: Color = Color("f5e6bd"),
		big_font: bool = false, outlined: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	var f: FontFile = Assets.font
	if big_font and outlined:
		f = Assets.font_out_big
	elif big_font:
		f = Assets.font_big
	elif outlined:
		f = Assets.font_out
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func wrap_label(text: String, size: int = 14, color: Color = Color("f5e6bd")) -> Label:
	var l := label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, font_size: int = 14) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", font_size)
	b.custom_minimum_size = Vector2(0, 40)
	b.pressed.connect(func() -> void: Aud.play("click", -8.0))
	return b


static func icon_rect(tex: Texture2D, px: int = 32) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.custom_minimum_size = Vector2(px, px)
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return t


static func hsep(px: int = 8) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(px, px)
	return c


static func bar(fill_key: String, size: Vector2) -> Dictionary:
	## Returns {root, fill} - fill width set via set_frac
	var root := PanelContainer.new()
	root.add_theme_stylebox_override("panel", Assets.nine("bar_frame", 1.0))
	root.custom_minimum_size = size
	var holder := Control.new()
	holder.clip_contents = true
	root.add_child(holder)
	var fill := NinePatchRect.new()
	fill.texture = Assets.ui_tex(fill_key)
	fill.patch_margin_left = 2
	fill.patch_margin_right = 2
	fill.patch_margin_top = 2
	fill.patch_margin_bottom = 2
	fill.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	holder.add_child(fill)
	return {"root": root, "fill": fill, "holder": holder}


static func set_bar(b: Dictionary, frac: float) -> void:
	var holder: Control = b["holder"]
	var fill: NinePatchRect = b["fill"]
	fill.position = Vector2.ZERO
	fill.size = Vector2(maxf(0.0, holder.size.x * clampf(frac, 0.0, 1.0)), holder.size.y)
	fill.visible = frac > 0.01


## Inventory slot: dark inset + icon + rarity frame + count label.
static func item_slot(it: Dictionary, px: int = 52) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(px, px)
	b.add_theme_stylebox_override("normal", Assets.nine("slot", 2.0))
	b.add_theme_stylebox_override("hover", Assets.nine("slot", 2.0))
	b.add_theme_stylebox_override("pressed", Assets.nine("rarity_uncommon", 2.0))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if not it.is_empty():
		var base: Dictionary = Db.items[it["id"]]
		var icon := icon_rect(Assets.icon(String(base["icon"])), px - 18)
		icon.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(icon)
		var rarity := String(it.get("rarity", "common"))
		if rarity != "common":
			var frame := NinePatchRect.new()
			frame.texture = Assets.ui_tex("rarity_" + rarity)
			for m in ["patch_margin_left", "patch_margin_right", "patch_margin_top", "patch_margin_bottom"]:
				frame.set(m, 7)
			frame.set_anchors_preset(Control.PRESET_FULL_RECT)
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			b.add_child(frame)
		var n := int(it.get("n", 1))
		if n > 1:
			var cnt := label("x%d" % n, 9, Color.WHITE, false, true)
			cnt.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
			cnt.position = Vector2(px - 24, px - 16)
			cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(cnt)
	b.pressed.connect(func() -> void: Aud.play("click", -10.0))
	return b


static func item_tooltip_text(it: Dictionary) -> String:
	var base: Dictionary = Db.items[it["id"]]
	var lines: Array = []
	if it.has("atk") or base.has("atk"):
		lines.append("ATK %d" % int(it.get("atk", base.get("atk", 0))))
	if it.has("armor") or base.has("armor"):
		lines.append("Armor %d" % int(it.get("armor", base.get("armor", 0))))
	for k in ["speed", "crit", "hp", "mp"]:
		if base.has(k):
			lines.append("%s +%s" % [k.to_upper(), str(base[k])])
	for k in it.get("stats", {}):
		lines.append("%s +%s" % [String(k).capitalize(), str(it["stats"][k])])
	if base.has("heal"):
		lines.append("Restores %d%% HP" % int(base["heal"] * 100))
	if base.has("mana"):
		lines.append("Restores %d%% MP" % int(base["mana"] * 100))
	if base.has("egg"):
		lines.append("Hatches: %s" % Db.pets[base["egg"]]["name"])
	if base.has("desc"):
		lines.append(String(base["desc"]))
	return "\n".join(lines)
