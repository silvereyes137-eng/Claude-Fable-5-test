extends Control
## Vendor: buy from stock, sell from inventory.

signal closed

const W := preload("res://src/ui/widgets.gd")
const Loot := preload("res://src/core/loot.gd")

var vendor_id := ""
var _gold_lbl: Label
var _buy_grid: GridContainer
var _sell_grid: GridContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Assets.theme
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.07, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := W.panel("panel_paper", 2.5)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(980, 620)
	panel.position = Vector2(-490, -310)
	add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	head.add_child(W.label("TRADING POST", 18, Color("6e4312"), true))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	head.add_child(W.icon_rect(Assets.ui_tex("g_coin"), 22))
	_gold_lbl = W.label(str(Game.gold), 16, Color("6e4312"))
	head.add_child(_gold_lbl)
	var close_b := W.button("X", 14)
	close_b.custom_minimum_size = Vector2(48, 40)
	close_b.pressed.connect(func() -> void: closed.emit())
	head.add_child(close_b)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)
	# buy column
	var buy_v := VBoxContainer.new()
	buy_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(buy_v)
	buy_v.add_child(W.label("BUY", 14, Color("3a2820")))
	var buy_scroll := ScrollContainer.new()
	buy_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	buy_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	buy_v.add_child(buy_scroll)
	_buy_grid = GridContainer.new()
	_buy_grid.columns = 5
	_buy_grid.add_theme_constant_override("h_separation", 8)
	_buy_grid.add_theme_constant_override("v_separation", 8)
	buy_scroll.add_child(_buy_grid)
	# sell column
	var sell_v := VBoxContainer.new()
	sell_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(sell_v)
	sell_v.add_child(W.label("SELL (tap your items)", 14, Color("3a2820")))
	var sell_scroll := ScrollContainer.new()
	sell_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sell_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sell_v.add_child(sell_scroll)
	_sell_grid = GridContainer.new()
	_sell_grid.columns = 6
	_sell_grid.add_theme_constant_override("h_separation", 8)
	_sell_grid.add_theme_constant_override("v_separation", 8)
	sell_scroll.add_child(_sell_grid)
	_rebuild()
	Events.inventory_changed.connect(_rebuild)
	Events.gold_changed.connect(func(_g): _gold_lbl.text = str(Game.gold))


func _rebuild() -> void:
	for c in _buy_grid.get_children():
		c.queue_free()
	for c in _sell_grid.get_children():
		c.queue_free()
	var stock: Array = Db.vendor_stock.get(vendor_id, [])
	for item_id in stock:
		var price := Game.buy_price(item_id)
		var cell := VBoxContainer.new()
		var it := Loot.make_item(item_id, "common", maxi(1, int(Game.hero["level"])))
		var slot := W.item_slot(it, 64)
		var iid := String(item_id)
		slot.pressed.connect(func() -> void: _buy(iid, price))
		cell.add_child(slot)
		var pl := W.label("%dg" % price, 11,
			Color("3a2820") if Game.gold >= price else Color("aa2533"))
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(pl)
		_buy_grid.add_child(cell)
	for i in Game.inventory.size():
		var it2: Dictionary = Game.inventory[i]
		if String(Db.items[it2["id"]].get("slot", "")) == "quest":
			continue
		var cell2 := VBoxContainer.new()
		var slot2 := W.item_slot(it2, 56)
		var idx := i
		var value := Game.item_value(it2)
		slot2.pressed.connect(func() -> void:
			Game.menus.show_item_popup(Game.inventory[idx],
				{"Sell for %dg" % value: func() -> void: Game.sell_item(idx)}))
		cell2.add_child(slot2)
		var vl := W.label("%dg" % value, 10, Color("3a2820"))
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell2.add_child(vl)
		_sell_grid.add_child(cell2)


func _buy(item_id: String, price: int) -> void:
	if Game.gold < price:
		Events.hud_message.emit("Not enough gold!", Color("e85d4a"))
		Aud.play("error", -8.0)
		return
	Game.add_gold(-price)
	var rarity := "common"
	var base: Dictionary = Db.items[item_id]
	if String(base.get("slot", "")) in ["weapon", "armor", "helm", "boots", "ring", "amulet"]:
		rarity = "uncommon" if randf() < 0.35 else "common"
	Game.add_item(Loot.make_item(item_id, rarity, maxi(1, int(Game.hero["level"]))))
	Aud.play("coin")
	Events.toast.emit("bag", "Bought %s" % String(base["name"]))
