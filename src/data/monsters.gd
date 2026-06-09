extends RefCounted
## Monster + boss definitions. Stats are LEVEL 1 baselines; enemy.gd scales
## them by level (see scale_for_level). resists: school -> damage multiplier
## taken (0 = immune, 1.5 = weak +50%).

const MONSTERS := {
	"goblin": {
		"name": "Goblin", "sprite": "goblin", "behavior": "skirmish",
		"hp": 26, "atk": 7, "armor": 0, "speed": 74, "xp": 13, "gold_mass": 1.0,
		"aggro": 130.0, "atk_range": 18.0, "atk_cd": 1.3, "school": "physical",
		"resists": {}, "loot": "goblin", "mass": 0.8,
		"notes": "Pack skirmisher; flanks and retreats after striking.",
	},
	"wolf": {
		"name": "Wolf", "sprite": "wolf", "behavior": "circler",
		"hp": 34, "atk": 9, "armor": 0, "speed": 96, "xp": 16,
		"aggro": 170.0, "atk_range": 20.0, "atk_cd": 1.7, "school": "physical",
		"resists": {}, "loot": "wolf", "mass": 1.0, "lunge_speed": 240.0,
		"notes": "Circles prey and lunges with a telegraph.",
	},
	"slime": {
		"name": "Slime", "sprite": "slime", "behavior": "blob",
		"hp": 44, "atk": 8, "armor": 2, "speed": 42, "xp": 15,
		"aggro": 110.0, "atk_range": 16.0, "atk_cd": 1.8, "school": "poison",
		"resists": {"poison": 0.0, "fire": 1.5}, "loot": "slime", "mass": 1.6,
		"split": "slimeling", "split_n": 2,
		"notes": "Splits into slimelings on death. Immune to poison, fears fire.",
	},
	"slimeling": {
		"name": "Slimeling", "sprite": "slimeling", "behavior": "blob",
		"hp": 14, "atk": 4, "armor": 0, "speed": 60, "xp": 5,
		"aggro": 140.0, "atk_range": 12.0, "atk_cd": 1.4, "school": "poison",
		"resists": {"poison": 0.0, "fire": 1.5}, "loot": "slimeling", "mass": 0.6,
	},
	"skeleton": {
		"name": "Skeleton", "sprite": "skeleton", "behavior": "relentless",
		"hp": 38, "atk": 10, "armor": 4, "speed": 58, "xp": 18,
		"aggro": 150.0, "atk_range": 18.0, "atk_cd": 1.6, "school": "physical",
		"resists": {"poison": 0.0, "shadow": 0.25, "arcane": 1.5}, "loot": "skeleton",
		"mass": 1.0, "reassemble": true,
		"notes": "Reassembles once unless shattered by a critical hit.",
	},
	"spider": {
		"name": "Spider", "sprite": "spider", "behavior": "spitter",
		"hp": 30, "atk": 8, "armor": 1, "speed": 88, "xp": 17,
		"aggro": 160.0, "atk_range": 18.0, "atk_cd": 1.5, "school": "poison",
		"resists": {"fire": 1.5}, "loot": "spider", "mass": 0.9,
		"proj": {"fx": "web_ball", "speed": 170.0, "dmg": 0.5, "status": {"chill": 2.5}, "range": 120.0, "cd": 3.5},
		"poison_bite": 3.0,
		"notes": "Webs slow you; bites poison. Burns easily.",
	},
	"orc": {
		"name": "Orc", "sprite": "orc", "behavior": "bruiser",
		"hp": 85, "atk": 14, "armor": 8, "speed": 52, "xp": 30,
		"aggro": 140.0, "atk_range": 22.0, "atk_cd": 2.1, "school": "physical",
		"resists": {"fire": 1.25, "ice": 1.25, "arcane": 1.25}, "loot": "orc",
		"mass": 2.6, "charge": {"speed": 220.0, "range": 110.0, "cd": 6.0},
		"slam": {"radius": 34.0, "dmg": 1.4, "cd": 5.0},
		"notes": "Knockback-proof bruiser. Magic bites him hardest.",
	},
	"shade": {
		"name": "Shade", "sprite": "shade", "behavior": "phantom",
		"hp": 40, "atk": 11, "armor": 0, "speed": 70, "xp": 26,
		"aggro": 180.0, "atk_range": 18.0, "atk_cd": 1.6, "school": "shadow",
		"resists": {"physical": 0.0, "arcane": 1.5, "fire": 1.5, "shadow": 0.25},
		"loot": "shade", "mass": 0.5, "teleport_cd": 5.0, "drain": 0.35,
		"notes": "IMMUNE to physical damage - bring magic. Flees War Cry.",
	},
	"necromancer": {
		"name": "Necromancer", "sprite": "necromancer", "behavior": "summoner",
		"hp": 46, "atk": 12, "armor": 2, "speed": 56, "xp": 34,
		"aggro": 190.0, "atk_range": 150.0, "atk_cd": 2.4, "school": "shadow",
		"resists": {"shadow": 0.25}, "loot": "necromancer", "mass": 1.0,
		"proj": {"fx": "shadow_bolt", "speed": 180.0, "dmg": 1.0, "range": 170.0, "cd": 2.4},
		"summon": {"what": "skeleton", "max": 3, "cd": 7.0},
		"notes": "Raises skeletons; they crumble when he falls.",
	},
}

## Bosses reference a base monster for AI, with stat multipliers, their own
## sprite, and phase scripts handled in boss.gd.
const BOSSES := {
	"warchief": {
		"name": "Grubnak the Warchief", "sprite": "warchief", "base": "goblin",
		"hp_mul": 14.0, "atk_mul": 1.9, "speed": 70, "mass": 4.0, "xp_mul": 10.0,
		"summon": {"what": "goblin", "max": 3, "cd": 9.0},
		"title": "Tyrant of the Verdant Hollow",
	},
	"slime_mother": {
		"name": "The Slime Mother", "sprite": "slime_mother", "base": "slime",
		"hp_mul": 18.0, "atk_mul": 1.7, "speed": 38, "mass": 6.0, "xp_mul": 11.0,
		"split": "slime", "split_n": 3,
		"title": "Broodheart of the Sunken Fane",
	},
	"bone_colossus": {
		"name": "Bone Colossus", "sprite": "bone_colossus", "base": "skeleton",
		"hp_mul": 16.0, "atk_mul": 2.2, "speed": 46, "mass": 6.0, "xp_mul": 12.0,
		"slam": {"radius": 44.0, "dmg": 1.6, "cd": 6.0}, "reassemble": false,
		"title": "Warden of the Tomb of Ash",
	},
	"orc_warlord": {
		"name": "Skarn the Warlord", "sprite": "orc_warlord", "base": "orc",
		"hp_mul": 13.0, "atk_mul": 1.8, "speed": 56, "mass": 6.0, "xp_mul": 12.0,
		"title": "Iron Fist of Kragmaw Hold",
	},
	"broodmother": {
		"name": "Velkis the Broodmother", "sprite": "broodmother", "base": "spider",
		"hp_mul": 15.0, "atk_mul": 1.9, "speed": 74, "mass": 5.0, "xp_mul": 13.0,
		"summon": {"what": "spider", "max": 3, "cd": 8.0},
		"title": "Terror of the Shattered Archive",
	},
	"shade_lord": {
		"name": "The Shade Lord", "sprite": "shade_lord", "base": "shade",
		"hp_mul": 15.0, "atk_mul": 2.0, "speed": 66, "mass": 4.0, "xp_mul": 13.0,
		"teleport_cd": 3.5,
		"title": "Hollow King of Frostgrave",
	},
	"lich": {
		"name": "Vhorlak the Archnecromancer", "sprite": "lich", "base": "necromancer",
		"hp_mul": 22.0, "atk_mul": 2.2, "speed": 52, "mass": 6.0, "xp_mul": 20.0,
		"summon": {"what": "skeleton", "max": 4, "cd": 6.0},
		"proj": {"fx": "shadow_bolt", "speed": 200.0, "dmg": 1.2, "range": 190.0, "cd": 1.8},
		"title": "He Who Dims the Veil", "final": true,
	},
}

## Elite affixes (minibosses / rare spawns).
const ELITES := {
	"fierce": {"name": "Fierce", "hp_mul": 2.6, "atk_mul": 1.4, "tint": Color(1.3, 0.85, 0.85), "xp_mul": 3.0},
	"frostbound": {"name": "Frostbound", "hp_mul": 2.4, "atk_mul": 1.2, "tint": Color(0.8, 1.0, 1.35),
		"chill_aura": 60.0, "xp_mul": 3.0},
	"vampiric": {"name": "Vampiric", "hp_mul": 2.8, "atk_mul": 1.15, "tint": Color(1.2, 0.8, 1.2),
		"lifesteal": 0.5, "xp_mul": 3.2},
	"colossal": {"name": "Colossal", "hp_mul": 3.6, "atk_mul": 1.5, "tint": Color(1.1, 1.05, 0.8),
		"scale": 1.35, "xp_mul": 3.6},
}

static func scale_for_level(stats: Dictionary, level: int) -> Dictionary:
	var s := stats.duplicate(true)
	var f: float = 1.0 + 0.22 * (level - 1) + 0.022 * (level - 1) * (level - 1)
	s["hp"] = int(s["hp"] * f)
	s["atk"] = int(ceil(s["atk"] * (1.0 + 0.16 * (level - 1))))
	s["armor"] = int(s.get("armor", 0) + level * 0.6)
	s["xp"] = int(s["xp"] * (1.0 + 0.3 * (level - 1)))
	return s
