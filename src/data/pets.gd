extends RefCounted
## Pet species, abilities and evolution data. Pets level independently
## (50% of player XP share) and evolve at level 10.

const EVOLVE_LEVEL := 10

const PETS := {
	"ember_imp": {
		"name": "Ember Imp", "evolved_name": "Infernal Imp",
		"sprite": "ember_imp", "evolved_sprite": "infernal_imp",
		"hp": 30, "atk": 6, "speed": 110,
		"ability": "firebolt", "ability_cd": 2.5, "range": 110.0,
		"evolved_ability": "fireball", "evolved_cd": 2.8,
		"desc": "Hurls firebolts. Evolves into an Infernal Imp whose bolts explode.",
	},
	"moss_sprite": {
		"name": "Moss Sprite", "evolved_name": "Grove Guardian",
		"sprite": "moss_sprite", "evolved_sprite": "grove_guardian",
		"hp": 36, "atk": 3, "speed": 100,
		"ability": "heal", "ability_cd": 4.0, "heal_pct": 0.03,
		"evolved_ability": "heal_aura", "evolved_cd": 4.0, "evolved_heal_pct": 0.05,
		"desc": "Mends your wounds. The Grove Guardian also cleanses poison.",
	},
	"frost_owl": {
		"name": "Frost Owl", "evolved_name": "Blizzard Owl",
		"sprite": "frost_owl", "evolved_sprite": "blizzard_owl",
		"hp": 28, "atk": 5, "speed": 120,
		"ability": "frostbolt", "ability_cd": 2.6, "range": 120.0,
		"evolved_ability": "frostnova", "evolved_cd": 6.0,
		"desc": "Chilling bolts. The Blizzard Owl periodically freezes packs.",
	},
	"shadow_cat": {
		"name": "Shadow Cat", "evolved_name": "Phantom Panther",
		"sprite": "shadow_cat", "evolved_sprite": "phantom_panther",
		"hp": 32, "atk": 8, "speed": 130,
		"ability": "pounce", "ability_cd": 3.0, "range": 90.0, "crit": 25,
		"evolved_ability": "pounce_execute", "evolved_cd": 3.0, "execute": 0.15,
		"desc": "Pounces with savage crits. The Phantom Panther executes the weak.",
	},
}

static func xp_to_next(level: int) -> int:
	return int(round(22.0 * pow(level, 1.5))) + 30

static func stats_at(pet_id: String, level: int, evolved: bool) -> Dictionary:
	var base: Dictionary = PETS[pet_id]
	var f: float = 1.0 + 0.18 * (level - 1)
	var evo_f: float = 1.45 if evolved else 1.0
	return {
		"hp": int(base["hp"] * f * evo_f),
		"atk": int(ceil(base["atk"] * f * evo_f)),
		"speed": base["speed"] + (10 if evolved else 0),
	}
