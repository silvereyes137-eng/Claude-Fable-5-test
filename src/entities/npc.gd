extends StaticBody2D
## Town/outpost NPC: idle animation, quest indicator, dialogue on interact.

var npc_id := ""
var data: Dictionary = {}
var sprite: AnimatedSprite2D
var _indicator: Sprite2D
var _bob_t := 0.0


func setup(p_id: String) -> void:
	npc_id = p_id
	data = Db.npcs[p_id]
	collision_layer = 1
	collision_mask = 0
	var cs := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 6.0
	cs.shape = sh
	cs.position = Vector2(0, 6)
	add_child(cs)
	var shadow := Sprite2D.new()
	shadow.texture = Assets.atlas("fx/shadow_blob")
	shadow.scale = Vector2(0.8, 0.8)
	shadow.position = Vector2(0, 10)
	add_child(shadow)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = Assets.sprite_frames(String(data["sprite"]))
	sprite.play("idle_down")
	add_child(sprite)
	var inter := Area2D.new()
	inter.collision_layer = 16
	inter.collision_mask = 0
	var ics := CollisionShape2D.new()
	var ish := CircleShape2D.new()
	ish.radius = 18.0
	ics.shape = ish
	inter.add_child(ics)
	add_child(inter)
	_indicator = Sprite2D.new()
	_indicator.position = Vector2(0, -20)
	add_child(_indicator)
	Events.quest_updated.connect(func(_q): _refresh_indicator())
	Events.quest_completed.connect(func(_q): _refresh_indicator())
	_refresh_indicator()


func _refresh_indicator() -> void:
	_indicator.visible = false
	for qid in data.get("quests", []):
		if Game.quest_state(qid) == "ready":
			_indicator.texture = Assets.ui_tex("g_quest_done")
			_indicator.visible = true
			return
	for qid in data.get("quests", []):
		if Game.can_offer(qid):
			_indicator.texture = Assets.ui_tex("g_quest")
			_indicator.visible = true
			return


func _process(delta: float) -> void:
	if _indicator.visible:
		_bob_t += delta * 3.0
		_indicator.position.y = -20 + sin(_bob_t) * 1.5


func interact() -> void:
	if Game.menus != null:
		Game.menus.open_dialogue(npc_id)


func interaction_label() -> String:
	return "Talk to " + String(data["name"])
