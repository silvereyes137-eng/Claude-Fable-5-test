extends Node
## JSON save slots at user://saves/slot_<n>.json + settings at user://settings.json.

const SAVE_DIR := "user://saves"
const VERSION := 1


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	load_settings.call_deferred()  # deferred: Game autoload loads after us


func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [SAVE_DIR, slot]


func has_slot(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func slot_summary(slot: int) -> Dictionary:
	if not has_slot(slot):
		return {}
	var f := FileAccess.open(slot_path(slot), FileAccess.READ)
	var data: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return {}
	return {
		"class_id": data.get("hero", {}).get("class_id", "warrior"),
		"level": data.get("hero", {}).get("level", 1),
		"playtime": data.get("playtime", 0.0),
		"area": data.get("area", "overworld"),
	}


func write_slot(slot: int, data: Dictionary) -> void:
	data["version"] = VERSION
	var f := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


func read_slot(slot: int) -> Dictionary:
	if not has_slot(slot):
		return {}
	var f := FileAccess.open(slot_path(slot), FileAccess.READ)
	var data: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	return data if typeof(data) == TYPE_DICTIONARY else {}


func delete_slot(slot: int) -> void:
	if has_slot(slot):
		DirAccess.remove_absolute(slot_path(slot))


func save_settings() -> void:
	var f := FileAccess.open("user://settings.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({
		"music": Aud.music_volume, "sfx": Aud.sfx_volume,
		"shake": Game.shake_enabled, "dmg_numbers": Game.dmg_numbers_enabled,
	}))
	f.close()


func load_settings() -> void:
	if not FileAccess.file_exists("user://settings.json"):
		return
	var f := FileAccess.open("user://settings.json", FileAccess.READ)
	var d: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(d) != TYPE_DICTIONARY:
		return
	Aud.music_volume = float(d.get("music", 0.8))
	Aud.sfx_volume = float(d.get("sfx", 0.9))
	Aud.apply_volumes.call_deferred()
	Game.set_deferred("shake_enabled", bool(d.get("shake", true)))
	Game.set_deferred("dmg_numbers_enabled", bool(d.get("dmg_numbers", true)))
