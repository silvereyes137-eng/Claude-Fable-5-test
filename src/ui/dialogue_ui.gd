extends Control
## NPC conversation: portrait, lines, quest offers/turn-ins, shop & rest hooks.

signal closed
signal shop_requested(vendor_id: String)

const W := preload("res://src/ui/widgets.gd")

var npc_id := ""
var _body: Label
var _btns: VBoxContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	theme = Assets.theme
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.03, 0.07, 0.5)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := W.panel("panel_paper", 2.5)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.custom_minimum_size = Vector2(860, 280)
	panel.position = Vector2(-430, -310)
	add_child(panel)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	panel.add_child(h)
	var data: Dictionary = Db.npcs[npc_id]
	var pv := VBoxContainer.new()
	h.add_child(pv)
	var pf := TextureRect.new()
	pf.texture = Assets.atlas("portrait/" + String(data["sprite"]))
	pf.custom_minimum_size = Vector2(110, 110)
	pf.stretch_mode = TextureRect.STRETCH_SCALE
	pf.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	pv.add_child(pf)
	var nm := W.label(String(data["name"]), 14, Color("6e4312"))
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(nm)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	h.add_child(right)
	_body = W.wrap_label("", 14, Color("3a2820"))
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.custom_minimum_size = Vector2(540, 0)
	right.add_child(_body)
	_btns = VBoxContainer.new()
	_btns.add_theme_constant_override("separation", 6)
	right.add_child(_btns)
	_refresh()


func _refresh() -> void:
	for c in _btns.get_children():
		c.queue_free()
	var data: Dictionary = Db.npcs[npc_id]
	# 1) quest ready to turn in?
	for qid in data.get("quests", []):
		if Game.quest_state(qid) == "ready":
			var q: Dictionary = Db.quests[qid]
			_body.text = String(q.get("done_text", "Well done."))
			_add_btn("Complete: %s" % String(q["name"]), func() -> void:
				Game.turn_in(qid)
				_refresh())
			_add_leave()
			return
	# 2) quest to offer?
	for qid in data.get("quests", []):
		if Game.can_offer(qid):
			var q: Dictionary = Db.quests[qid]
			_body.text = String(q.get("intro", "..."))
			_add_btn("Accept: %s" % String(q["name"]), func() -> void:
				Game.accept_quest(qid)
				_refresh())
			if data.has("vendor"):
				_add_btn("Browse wares", func() -> void:
					shop_requested.emit(String(data["vendor"])))
			_add_leave()
			return
	# 3) default chatter + services
	var lines: Array = data.get("lines", ["..."])
	_body.text = String(lines[randi() % lines.size()])
	if data.has("vendor"):
		_add_btn("Browse wares", func() -> void:
			shop_requested.emit(String(data["vendor"])))
	if data.get("rest", false):
		_add_btn("Rest (full heal + save)", func() -> void:
			if Game.player != null and is_instance_valid(Game.player):
				Game.player.heal(Game.player.stats.max_hp)
				Game.player.restore_mana(Game.player.stats.max_mp)
				Game.player.status.clear_all()
			Game.clock_hours = 9.0
			Game.save_to_slot()
			Aud.play("heal")
			Events.toast.emit("heart", "You feel rested. Game saved.")
			closed.emit())
	_add_leave()


func _add_btn(text: String, cb: Callable) -> void:
	var b := W.button(text, 14)
	b.pressed.connect(cb)
	_btns.add_child(b)


func _add_leave() -> void:
	_add_btn("Leave", func() -> void: closed.emit())
