extends VBoxContainer
## Quest log: active, ready-to-turn-in, and completed quests.

const W := preload("res://src/ui/widgets.gd")


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	add_child(W.label("QUEST LOG", 18, Color("ffe88a"), true))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	var groups := [["READY TO TURN IN", "ready", Color("ffe88a")],
		["ACTIVE", "active", Color("76c454")],
		["COMPLETED", "done", Color("807d94")]]
	var any := false
	for g in groups:
		var ids: Array = []
		for qid in Game.quests:
			if Game.quest_state(qid) == String(g[1]):
				ids.append(qid)
		if ids.is_empty():
			continue
		any = true
		list.add_child(W.label(String(g[0]), 13, g[2]))
		for qid in ids:
			list.add_child(_quest_card(qid, String(g[1])))
	if not any:
		list.add_child(W.wrap_label("No quests yet. Talk to the folk of Brighthaven - look for the golden marks above their heads.", 13, Color("cfc6ad")))


func _quest_card(qid: String, state: String) -> Control:
	var q: Dictionary = Db.quests[qid]
	var p := W.panel("tooltip", 2.0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var head := HBoxContainer.new()
	v.add_child(head)
	var main_tag := "  [MAIN]" if q.get("main", false) else ""
	head.add_child(W.label(String(q["name"]) + main_tag, 14,
		Color("e8d4ff") if q.get("main", false) else Color("f5e6bd")))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	head.add_child(W.label(Db.npcs[q["giver"]]["name"], 10, Color("a6a5b8")))
	if state != "done":
		v.add_child(W.label("- " + Game.stage_progress_text(qid), 12, Color("d99a2b")))
		var r: Dictionary = q.get("rewards", {})
		var parts: Array = []
		if r.has("xp"):
			parts.append("%d XP" % int(r["xp"]))
		if r.has("gold"):
			parts.append("%dg" % int(r["gold"]))
		if r.has("item"):
			parts.append(String(Db.items[r["item"]]["name"]))
		if r.has("gear_rarity"):
			parts.append(String(r["gear_rarity"]).capitalize() + " gear")
		if parts.size() > 0:
			v.add_child(W.label("Reward: " + ", ".join(parts), 10, Color("76c454")))
	else:
		v.add_child(W.label(String(q.get("done_text", "Complete.")), 10, Color("807d94")))
	return p
