extends CanvasLayer
## Modal host: pause hub (Inventory/Character/Talents/Quests/Pets/Map/Settings),
## dialogue, vendor, item popups. Pauses the tree while open.

const W := preload("res://src/ui/widgets.gd")

const TABS := [
	["inventory", "g_bag", "Inventory"],
	["character", "g_shield", "Character"],
	["talents", "g_book", "Talents"],
	["quests", "g_quest", "Quests"],
	["pets", "g_paw", "Pets"],
	["map", "g_map", "Map"],
	["settings", "g_gear", "Settings"],
]
const SCREENS := {
	"inventory": preload("res://src/ui/inventory_ui.gd"),
	"character": preload("res://src/ui/character_ui.gd"),
	"talents": preload("res://src/ui/talents_ui.gd"),
	"quests": preload("res://src/ui/quests_ui.gd"),
	"pets": preload("res://src/ui/pets_ui.gd"),
	"map": preload("res://src/ui/map_ui.gd"),
	"settings": preload("res://src/ui/settings_ui.gd"),
}

var root: Control
var hub: Control = null
var content: PanelContainer = null
var dialogue: Control = null
var vendor: Control = null
var popup: Control = null
var current_tab := ""


func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = Assets.theme
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("menu") and Game.state == Game.State.PLAYING:
		toggle_pause()


func any_open() -> bool:
	return hub != null or dialogue != null or vendor != null


func toggle_pause() -> void:
	if vendor != null:
		_close_vendor()
		return
	if dialogue != null:
		_close_dialogue()
		return
	if hub != null:
		close_pause()
	else:
		open_pause("inventory")


func open_pause(tab: String) -> void:
	if hub != null:
		open_tab(tab)
		return
	get_tree().paused = true
	hub = Control.new()
	hub.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(hub)
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.07, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	hub.add_child(dim)
	var main := W.panel("panel_paper", 2.5)
	main.set_anchors_preset(Control.PRESET_CENTER)
	main.custom_minimum_size = Vector2(1020, 660)
	main.position = Vector2(-510, -330)
	hub.add_child(main)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 10)
	main.add_child(cols)
	# tab column
	var tabs := VBoxContainer.new()
	tabs.add_theme_constant_override("separation", 6)
	tabs.custom_minimum_size = Vector2(190, 0)
	cols.add_child(tabs)
	tabs.add_child(W.label("EMBERVEIL", 18, Color("6e4312"), true))
	tabs.add_child(W.hsep(4))
	for t in TABS:
		var b := W.button(String(t[2]), 14)
		b.icon = Assets.ui_tex(String(t[1]))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(0, 52)
		var tab_id := String(t[0])
		b.pressed.connect(func() -> void: open_tab(tab_id))
		tabs.add_child(b)
	tabs.add_child(W.hsep(10))
	var resume := W.button("Resume", 15)
	resume.custom_minimum_size = Vector2(0, 56)
	resume.pressed.connect(close_pause)
	tabs.add_child(resume)
	# content
	content = W.panel("panel_dark", 2.0)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_child(content)
	open_tab(tab)
	Aud.play("open", -6.0)


func open_tab(tab: String) -> void:
	current_tab = tab
	for c in content.get_children():
		c.queue_free()
	var screen: Control = SCREENS[tab].new()
	content.add_child(screen)


func close_pause() -> void:
	if hub != null:
		hub.queue_free()
		hub = null
		content = null
	close_popup()
	get_tree().paused = false
	Aud.play("close", -6.0)
	Game.save_to_slot()


# -------------------------------------------------------------- dialogue --
func open_dialogue(npc_id: String) -> void:
	if dialogue != null:
		_close_dialogue()
	get_tree().paused = true
	dialogue = preload("res://src/ui/dialogue_ui.gd").new()
	dialogue.npc_id = npc_id
	dialogue.closed.connect(_close_dialogue)
	dialogue.shop_requested.connect(func(vid: String) -> void:
		_close_dialogue()
		open_vendor(vid))
	root.add_child(dialogue)


func _close_dialogue() -> void:
	if dialogue != null:
		dialogue.queue_free()
		dialogue = null
	if hub == null and vendor == null:
		get_tree().paused = false


func open_vendor(vendor_id: String) -> void:
	get_tree().paused = true
	vendor = preload("res://src/ui/vendor_ui.gd").new()
	vendor.vendor_id = vendor_id
	vendor.closed.connect(_close_vendor)
	root.add_child(vendor)


func _close_vendor() -> void:
	if vendor != null:
		vendor.queue_free()
		vendor = null
	if hub == null and dialogue == null:
		get_tree().paused = false


# ----------------------------------------------------------------- popup --
func show_item_popup(it: Dictionary, actions: Dictionary) -> void:
	## actions: {"Equip": Callable, "Use": Callable, ...}
	close_popup()
	popup = W.panel("panel_dark", 2.0)
	popup.set_anchors_preset(Control.PRESET_CENTER)
	popup.custom_minimum_size = Vector2(360, 0)
	root.add_child(popup)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	popup.add_child(v)
	var base: Dictionary = Db.items[it["id"]]
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	v.add_child(head)
	head.add_child(W.icon_rect(Assets.icon(String(base["icon"])), 44))
	var titles := VBoxContainer.new()
	head.add_child(titles)
	var rarity := String(it.get("rarity", "common"))
	titles.add_child(W.label(preload("res://src/core/loot.gd").display_name(it), 15,
		Db.rarity_color[rarity]))
	titles.add_child(W.label(rarity.capitalize() + "  ilvl %d" % int(it.get("ilvl", 1)), 11,
		Color("a6a5b8")))
	var body := W.wrap_label(W.item_tooltip_text(it), 13, Color("e8cf96"))
	body.custom_minimum_size = Vector2(330, 0)
	v.add_child(body)
	# compare with equipped
	var slot := String(base.get("slot", ""))
	if slot in ["weapon", "armor", "helm", "boots", "ring", "amulet"] and Game.equipment.has(slot):
		var eq: Dictionary = Game.equipment[slot]
		if eq != it:
			v.add_child(W.label("Equipped: " + preload("res://src/core/loot.gd").display_name(eq), 11,
				Color("807d94")))
			var cmp := W.wrap_label(W.item_tooltip_text(eq), 11, Color("807d94"))
			cmp.custom_minimum_size = Vector2(330, 0)
			v.add_child(cmp)
	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 8)
	v.add_child(btns)
	for action_name in actions:
		var b := W.button(String(action_name), 14)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cb: Callable = actions[action_name]
		b.pressed.connect(func() -> void:
			close_popup()
			cb.call())
		btns.add_child(b)
	var close_b := W.button("Close", 14)
	close_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_b.pressed.connect(close_popup)
	btns.add_child(close_b)
	popup.reset_size()
	popup.position = -popup.size / 2.0


func close_popup() -> void:
	if popup != null:
		popup.queue_free()
		popup = null
