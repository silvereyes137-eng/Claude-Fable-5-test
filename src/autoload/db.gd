extends Node
## Aggregates all data tables under one roof: Db.classes, Db.skills, ...

const _Classes := preload("res://src/data/classes.gd")
const _Items := preload("res://src/data/items.gd")
const _Monsters := preload("res://src/data/monsters.gd")
const _Pets := preload("res://src/data/pets.gd")
const _Biomes := preload("res://src/data/biomes.gd")
const _Quests := preload("res://src/data/quests.gd")

var classes: Dictionary = _Classes.CLASSES
var skills: Dictionary = _Classes.SKILLS
var talents: Dictionary = _Classes.TALENTS
var items: Dictionary = _Items.ITEMS
var affixes: Array = _Items.AFFIXES
var loot: Dictionary = _Items.LOOT
var gear_slots: Array = _Items.GEAR_SLOTS
var vendor_stock: Dictionary = _Items.VENDOR_STOCK
var rarity_color: Dictionary = _Items.RARITY_COLOR
var rarity_mult: Dictionary = _Items.RARITY_MULT
var rarity_affixes: Dictionary = _Items.RARITY_AFFIXES
var rarity_order: Array = _Items.RARITY_ORDER
var monsters: Dictionary = _Monsters.MONSTERS
var bosses: Dictionary = _Monsters.BOSSES
var elites: Dictionary = _Monsters.ELITES
var pets: Dictionary = _Pets.PETS
var biomes: Dictionary = _Biomes.BIOMES
var dungeons: Dictionary = _Biomes.DUNGEONS
var quests: Dictionary = _Quests.QUESTS
var npcs: Dictionary = _Quests.NPCS

const PET_EVOLVE_LEVEL := 10


func monster_scaled(id: String, level: int) -> Dictionary:
	return _Monsters.scale_for_level(monsters[id], level)


func pet_stats(pet_id: String, level: int, evolved: bool) -> Dictionary:
	return _Pets.stats_at(pet_id, level, evolved)


func pet_xp_to_next(level: int) -> int:
	return _Pets.xp_to_next(level)


func xp_to_next(level: int) -> int:
	return int(round(28.0 * pow(level, 1.55))) + 40


const LEVEL_CAP := 30

const SCHOOL_COLOR := {
	"physical": Color("e8e4d8"), "fire": Color("f5862e"), "ice": Color("7fd0e8"),
	"arcane": Color("bd8af0"), "poison": Color("a8e84a"), "shadow": Color("8268b3"),
	"holy": Color("ffe88a"),
}
