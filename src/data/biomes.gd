extends RefCounted
## Biome definitions: tiles, props, spawns, music — and the seven dungeons.

const BIOMES := {
	"forest": {
		"name": "Emberwood", "tier": 1, "ground": "grass", "music": "forest",
		"ambient_day": "birds", "ambient_night": "crickets",
		"trees": ["tree_oak", "tree_oak2", "tree_pine"], "tree_density": 0.085,
		"props": ["rock_0", "bush", "bush_berry", "rock_1"], "prop_density": 0.012,
		"decor": ["flowers", "tuft", "pebbles"], "decor_density": 0.05,
		"spawns_day": ["goblin", "slime", "wolf"], "spawns_night": ["wolf", "goblin", "shade"],
		"spawn_density": 0.0016,
	},
	"swamp": {
		"name": "Mirefen", "tier": 2, "ground": "swamp", "music": "swamp",
		"ambient_day": "swamp", "ambient_night": "crickets",
		"trees": ["tree_swamp", "tree_dead"], "tree_density": 0.06,
		"props": ["rock_0", "reeds_prop", "rock_1"], "prop_density": 0.008,
		"decor": ["reeds", "tuft", "moss"], "decor_density": 0.06,
		"water": "swampwater", "water_level": 0.34,
		"spawns_day": ["slime", "spider", "goblin"], "spawns_night": ["slime", "shade", "spider"],
		"spawn_density": 0.0019,
	},
	"desert": {
		"name": "Ashen Dunes", "tier": 3, "ground": "sand", "music": "desert",
		"ambient_day": "wind", "ambient_night": "wind",
		"trees": ["cactus", "tree_palm"], "tree_density": 0.022,
		"props": ["rock_1", "rock_2", "bones_pile"], "prop_density": 0.01,
		"decor": ["pebbles", "bones_decal"], "decor_density": 0.03,
		"spawns_day": ["skeleton", "spider", "goblin"], "spawns_night": ["skeleton", "shade"],
		"spawn_density": 0.0017,
	},
	"mountain": {
		"name": "Kragmaw Peaks", "tier": 3, "ground": "mountain", "music": "mountain",
		"ambient_day": "wind", "ambient_night": "wind",
		"trees": ["tree_pine"], "tree_density": 0.03,
		"props": ["rock_1", "rock_2", "rock_0"], "prop_density": 0.05,
		"decor": ["pebbles"], "decor_density": 0.05,
		"spawns_day": ["orc", "wolf", "goblin"], "spawns_night": ["orc", "wolf", "shade"],
		"spawn_density": 0.0016,
	},
	"snow": {
		"name": "Frostveil", "tier": 4, "ground": "snow", "music": "snow",
		"ambient_day": "wind", "ambient_night": "wind",
		"trees": ["tree_snowpine"], "tree_density": 0.06,
		"props": ["rock_1", "rock_0"], "prop_density": 0.02,
		"decor": ["snowtuft", "pebbles"], "decor_density": 0.04,
		"spawns_day": ["wolf", "skeleton", "orc"], "spawns_night": ["shade", "wolf", "skeleton"],
		"spawn_density": 0.0017,
	},
	"ruins": {
		"name": "Shattered Reach", "tier": 4, "ground": "ruins", "music": "ruins",
		"ambient_day": "wind", "ambient_night": "crickets",
		"trees": ["pillar", "pillar_broken", "tree_dead"], "tree_density": 0.035,
		"props": ["rock_1", "grave_0", "grave_1", "bones_pile"], "prop_density": 0.02,
		"decor": ["moss", "pebbles", "bones_decal"], "decor_density": 0.05,
		"spawns_day": ["spider", "skeleton", "shade"], "spawns_night": ["shade", "necromancer", "spider"],
		"spawn_density": 0.0019,
	},
	"darklands": {
		"name": "The Darklands", "tier": 5, "ground": "dark", "music": "darklands",
		"ambient_day": "cave", "ambient_night": "cave",
		"trees": ["tree_dead"], "tree_density": 0.045,
		"props": ["crystal", "grave_1", "bones_pile", "rock_1"], "prop_density": 0.02,
		"decor": ["embers_decal", "bones_decal"], "decor_density": 0.04,
		"spawns_day": ["shade", "necromancer", "skeleton"], "spawns_night": ["shade", "necromancer", "orc"],
		"spawn_density": 0.0021,
	},
}

const DUNGEONS := {
	"verdant_hollow": {
		"name": "Verdant Hollow", "biome": "forest", "theme": "cave", "tier": 1,
		"floors": 2, "boss": "warchief", "sigil": "sigil_dawn",
		"monsters": ["goblin", "slime", "wolf"], "level": 2,
	},
	"sunken_fane": {
		"name": "Sunken Fane", "biome": "swamp", "theme": "cave", "tier": 2,
		"floors": 2, "boss": "slime_mother", "sigil": "",
		"monsters": ["slime", "spider", "goblin"], "level": 5,
	},
	"tomb_of_ash": {
		"name": "Tomb of Ash", "biome": "desert", "theme": "tomb", "tier": 3,
		"floors": 3, "boss": "bone_colossus", "sigil": "",
		"monsters": ["skeleton", "spider", "slime"], "level": 9,
	},
	"kragmaw_hold": {
		"name": "Kragmaw Hold", "biome": "mountain", "theme": "keep", "tier": 3,
		"floors": 3, "boss": "orc_warlord", "sigil": "sigil_stone",
		"monsters": ["orc", "goblin", "wolf"], "level": 12,
	},
	"frostgrave_depths": {
		"name": "Frostgrave Depths", "biome": "snow", "theme": "keep", "tier": 4,
		"floors": 3, "boss": "shade_lord", "sigil": "",
		"monsters": ["shade", "skeleton", "wolf"], "level": 16,
	},
	"shattered_archive": {
		"name": "Shattered Archive", "biome": "ruins", "theme": "tomb", "tier": 4,
		"floors": 3, "boss": "broodmother", "sigil": "sigil_stars",
		"monsters": ["spider", "shade", "necromancer"], "level": 19,
	},
	"citadel_of_dusk": {
		"name": "Citadel of Dusk", "biome": "darklands", "theme": "citadel", "tier": 5,
		"floors": 3, "boss": "lich", "sigil": "",
		"monsters": ["skeleton", "shade", "necromancer", "orc"], "level": 23,
		"locked_by_sigils": true,
	},
}
