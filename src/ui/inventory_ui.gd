extends VBoxContainer
## Inventory grid with use/equip via item popup.

const W := preload("res://src/ui/widgets.gd")
const Loot := preload("res://src/core/loot.gd")


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	var head := HBoxContainer.new()
	add_child(head)
	head.add_child(W.label("INVENTORY", 18, Color("ffe88a"), true))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(W.icon_rect(Assets.ui_tex("g_coin"), 20))
	head.add_child(W.label(str(Game.gold), 15, Color("ffe88a")))
	var sort_b := W.button("Sort", 12)
	sort_b.custom_minimum_size = Vector2(90, 36)
	sort_b.pressed.connect(func() -> void:
		Game.inventory.sort_custom(_sort_items)
		_rebuild())
	head.add_child(sort_b)
	_rebuild()
	Events.inventory_changed.connect(_rebuild)


func _sort_items(a: Dictionary, b: Dictionary) -> bool:
	var sa := String(Db.items[a["id"]].get("slot", "z"))
	var sb := String(Db.items[b["id"]].get("slot", "z"))
	if sa != sb:
		return sa < sb
	return Db.rarity_order.find(a.get("rarity", "common")) > Db.rarity_order.find(b.get("rarity", "common"))


func _rebuild() -> void:
	if get_child_count() > 1:
		get_child(1).queue_free()
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 12
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for i in Game.inventory.size():
		var it: Dictionary = Game.inventory[i]
		var slot := W.item_slot(it, 56)
		var idx := i
		slot.pressed.connect(func() -> void: _on_item(idx))
		grid.add_child(slot)
	for i in range(Game.inventory.size(), maxi(36, Game.inventory.size() + 6)):
		grid.add_child(W.item_slot({}, 56))


func _on_item(idx: int) -> void:
	if idx >= Game.inventory.size():
		return
	var it: Dictionary = Game.inventory[idx]
	var base: Dictionary = Db.items[it["id"]]
	var actions := {}
	var slot := String(base.get("slot", ""))
	if slot == "use":
		actions["Use"] = func() -> void:
			Game.use_item(idx)
	elif slot in ["weapon", "armor", "helm", "boots", "ring", "amulet"]:
		actions["Equip"] = func() -> void:
			Game.equip(idx)
	actions["Sell %dg" % Game.item_value(it)] = func() -> void:
		Game.sell_item(idx)
	Game.menus.show_item_popup(it, actions)
