extends StaticBody2D
## Configurable world object: chest / portal / brazier / secret cache /
## breakable pot / dungeon stairs / cracked wall.

const Pickup := preload("res://src/entities/pickup.gd")
const Vfx := preload("res://src/entities/vfx.gd")

var kind := "chest"
var uid := ""              # persistence key in Game.flags
var payload: Dictionary = {}
var spr: AnimatedSprite2D
var static_spr: Sprite2D
var opened := false
var _light: PointLight2D


func setup(p_kind: String, p_uid: String, p_payload: Dictionary = {}) -> void:
	kind = p_kind
	uid = p_uid
	payload = p_payload
	collision_mask = 0
	spr = AnimatedSprite2D.new()
	add_child(spr)
	static_spr = Sprite2D.new()
	add_child(static_spr)
	opened = uid != "" and bool(Game.flags.get(uid, false))
	var solid := true
	var interact_r := 20.0
	match kind:
		"chest":
			static_spr.texture = Assets.atlas("prop/" + ("chest_%s_open" if opened else "chest_%s") % String(payload.get("tier", "wood")))
			static_spr.offset = Vector2(0, -7)
		"portal":
			spr.sprite_frames = Assets.sprite_frames("prop")
			spr.play("portal")
			spr.offset = Vector2(0, -21)
			solid = false
			interact_r = 26.0
			_light = PointLight2D.new()
			_light.texture = Assets.light_tex()
			_light.texture_scale = 2.2
			_light.color = Color("8a55d6")
			_light.energy = 0.7
			add_child(_light)
		"brazier":
			spr.sprite_frames = Assets.sprite_frames("prop")
			spr.offset = Vector2(0, -10)
			if opened:
				_ignite(false)
			else:
				spr.play("brazier")
				spr.stop()
				spr.frame = 0
				spr.modulate = Color(0.5, 0.5, 0.6)
		"secret":
			solid = false
			spr.sprite_frames = Assets.sprite_frames("fx")
			if not opened:
				spr.play("sparkle")
				spr.modulate = Color(1, 1, 1, 0.75)
			interact_r = 14.0
		"pot":
			static_spr.texture = Assets.atlas("prop/pot")
			static_spr.offset = Vector2(0, -6)
			if opened:
				visible = false
				solid = false
		"stairs":
			solid = false
			interact_r = 16.0
			# stairs drawn by the tilemap; this is just the trigger
		"cracked_wall":
			solid = false   # the wall tile itself blocks; this trigger sits in front
			interact_r = 18.0
	if solid and not opened:
		collision_layer = 1
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(12, 8)
		cs.shape = sh
		cs.position = Vector2(0, 0)
		add_child(cs)
	else:
		collision_layer = 0
	var inter := Area2D.new()
	inter.collision_layer = 16
	inter.collision_mask = 0
	var ics := CollisionShape2D.new()
	var ish := CircleShape2D.new()
	ish.radius = interact_r
	ics.shape = ish
	inter.add_child(ics)
	add_child(inter)
	if kind == "secret":
		var trigger := Area2D.new()
		trigger.collision_layer = 0
		trigger.collision_mask = 2
		var tcs := CollisionShape2D.new()
		var tsh := CircleShape2D.new()
		tsh.radius = 12.0
		tcs.shape = tsh
		trigger.add_child(tcs)
		add_child(trigger)
		trigger.area_entered.connect(func(_a): interact.call_deferred())


func _ignite(play_sound: bool) -> void:
	spr.play("brazier")
	spr.modulate = Color.WHITE
	if _light == null:
		_light = PointLight2D.new()
		_light.texture = Assets.light_tex()
		_light.texture_scale = 2.6
		_light.color = Color("f5862e")
		_light.energy = 0.85
		_light.position = Vector2(0, -12)
		add_child(_light)
	if play_sound:
		Aud.play("fire_cast", -6.0)


func interaction_label() -> String:
	match kind:
		"chest": return "Open chest" if not opened else ""
		"portal": return String(payload.get("label", "Enter"))
		"brazier": return "Light brazier" if not opened else ""
		"secret": return ""
		"pot": return "Smash pot" if not opened else ""
		"stairs": return String(payload.get("label", "Descend"))
		"cracked_wall": return "Break wall"
	return ""


func interact() -> void:
	match kind:
		"chest":
			if opened:
				return
			opened = true
			if uid != "":
				Game.flags[uid] = true
			static_spr.texture = Assets.atlas("prop/chest_%s_open" % String(payload.get("tier", "wood")))
			Aud.play("chest")
			var table := String(payload.get("table", "chest_wood"))
			var ilvl := int(payload.get("ilvl", Game.hero["level"]))
			for i in int(payload.get("rolls", 1)):
				Pickup.drop_loot(table, global_position + Vector2(0, 8), ilvl)
			if payload.has("visit_flag"):
				Game.notify_visit_flag(String(payload["visit_flag"]))
				Events.toast.emit("quest", String(payload.get("visit_text", "You found something!")))
		"portal":
			var dest := String(payload.get("dest", "overworld"))
			if payload.get("locked_by_sigils", false) and Game.sigils_owned() < 3:
				Events.hud_message.emit("The citadel is sealed. Three Ember Sigils are needed.", Color("bd8af0"))
				Aud.play("error")
				return
			Aud.play("portal")
			Game.change_area(dest, String(payload.get("spawn", "entrance")))
		"brazier":
			if opened:
				return
			opened = true
			if uid != "":
				Game.notify_brazier(uid)
			_ignite(true)
			Events.toast.emit("quest", "Brazier lit!")
		"secret":
			if opened:
				return
			opened = true
			if uid != "":
				Game.flags[uid] = true
			spr.stop()
			spr.visible = false
			Aud.play("secret")
			Vfx.spawn("levelup", global_position, 1.0)
			Events.secret_found.emit(uid)
			Events.toast.emit("star", "Hidden cache discovered!")
			Pickup.drop_loot("chest_iron", global_position, int(payload.get("ilvl", Game.hero["level"])))
			Pickup.drop_loot("chest_wood", global_position, int(payload.get("ilvl", Game.hero["level"])))
		"pot":
			if opened:
				return
			opened = true
			if uid != "":
				Game.flags[uid] = true
			visible = false
			collision_layer = 0
			Aud.play("hit_metal", -10.0)
			Vfx.spawn("smoke", global_position, 0.7)
			if randf() < 0.5:
				Pickup.drop_loot("chest_wood", global_position, int(payload.get("ilvl", 1)))
		"stairs":
			if Game.current_area != null and Game.current_area.has_method("next_floor"):
				Game.current_area.next_floor()
		"cracked_wall":
			Aud.play("explosion", -8.0)
			Vfx.spawn("smoke", global_position, 1.2)
			Game.shake(3.0)
			if Game.current_area != null and Game.current_area.has_method("open_secret_wall"):
				Game.current_area.open_secret_wall(payload)
			queue_free()
