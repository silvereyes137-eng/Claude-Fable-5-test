extends RefCounted
## Base items, affix pools, rarity rules, loot tables, vendor stock.

const RARITY_ORDER := ["common", "uncommon", "rare", "epic", "legendary"]
const RARITY_COLOR := {
	"common": Color("c8c8c8"), "uncommon": Color("5fd35f"), "rare": Color("5a9ae0"),
	"epic": Color("b06ae8"), "legendary": Color("ffa53d"),
}
const RARITY_MULT := {"common": 1.0, "uncommon": 1.12, "rare": 1.28, "epic": 1.5, "legendary": 1.75}
const RARITY_AFFIXES := {"common": 0, "uncommon": 1, "rare": 2, "epic": 3, "legendary": 4}

## slot: weapon/armor/helm/boots/ring/amulet/use/material
const ITEMS := {
	# weapons (tier scales with item level brackets 1/8/16)
	"sword_0": {"name": "Soldier Sword", "slot": "weapon", "wtype": "sword", "icon": "sword_0", "tier": 0, "atk": 7},
	"sword_1": {"name": "Knight Blade", "slot": "weapon", "wtype": "sword", "icon": "sword_1", "tier": 1, "atk": 15},
	"sword_2": {"name": "Runed Greatblade", "slot": "weapon", "wtype": "sword", "icon": "sword_2", "tier": 2, "atk": 26},
	"staff_fire_0": {"name": "Ember Staff", "slot": "weapon", "wtype": "staff_fire", "icon": "staff_fire_0", "tier": 0, "atk": 7},
	"staff_fire_1": {"name": "Pyre Staff", "slot": "weapon", "wtype": "staff_fire", "icon": "staff_fire_1", "tier": 1, "atk": 15},
	"staff_fire_2": {"name": "Sunflare Scepter", "slot": "weapon", "wtype": "staff_fire", "icon": "staff_fire_2", "tier": 2, "atk": 26},
	"staff_arcane_0": {"name": "Apprentice Rod", "slot": "weapon", "wtype": "staff_arcane", "icon": "staff_arcane_0", "tier": 0, "atk": 7},
	"staff_arcane_1": {"name": "Aether Rod", "slot": "weapon", "wtype": "staff_arcane", "icon": "staff_arcane_1", "tier": 1, "atk": 15},
	"staff_arcane_2": {"name": "Singularity Staff", "slot": "weapon", "wtype": "staff_arcane", "icon": "staff_arcane_2", "tier": 2, "atk": 26},
	"dagger_0": {"name": "Bandit Knife", "slot": "weapon", "wtype": "dagger", "icon": "dagger_0", "tier": 0, "atk": 6},
	"dagger_1": {"name": "Viper Fang", "slot": "weapon", "wtype": "dagger", "icon": "dagger_1", "tier": 1, "atk": 13},
	"dagger_2": {"name": "Nightpiercer", "slot": "weapon", "wtype": "dagger", "icon": "dagger_2", "tier": 2, "atk": 23},
	# armor
	"armor_light_0": {"name": "Padded Tunic", "slot": "armor", "atype": "light", "icon": "armor_light_0", "tier": 0, "armor": 4},
	"armor_light_1": {"name": "Wanderer Garb", "slot": "armor", "atype": "light", "icon": "armor_light_1", "tier": 1, "armor": 9},
	"armor_light_2": {"name": "Shadowweave", "slot": "armor", "atype": "light", "icon": "armor_light_2", "tier": 2, "armor": 15},
	"armor_heavy_0": {"name": "Chain Vest", "slot": "armor", "atype": "heavy", "icon": "armor_heavy_0", "tier": 0, "armor": 7},
	"armor_heavy_1": {"name": "Plate Hauberk", "slot": "armor", "atype": "heavy", "icon": "armor_heavy_1", "tier": 1, "armor": 14},
	"armor_heavy_2": {"name": "Bulwark Plate", "slot": "armor", "atype": "heavy", "icon": "armor_heavy_2", "tier": 2, "armor": 23},
	"helm_0": {"name": "Iron Helm", "slot": "helm", "icon": "helm_0", "tier": 0, "armor": 3},
	"helm_1": {"name": "Crested Helm", "slot": "helm", "icon": "helm_1", "tier": 1, "armor": 8},
	"boots_0": {"name": "Traveler Boots", "slot": "boots", "icon": "boots_0", "tier": 0, "armor": 2, "speed": 4},
	"boots_1": {"name": "Windstride Boots", "slot": "boots", "icon": "boots_1", "tier": 1, "armor": 5, "speed": 8},
	# jewelry
	"ring_red": {"name": "Ring of Embers", "slot": "ring", "icon": "ring_red", "tier": 1, "crit": 4},
	"ring_blue": {"name": "Tidekeeper Ring", "slot": "ring", "icon": "ring_blue", "tier": 1, "mp": 20},
	"ring_purple": {"name": "Voidband", "slot": "ring", "icon": "ring_purple", "tier": 2, "cdr": 0.08},
	"amulet_gold": {"name": "Sunblessed Amulet", "slot": "amulet", "icon": "amulet_gold", "tier": 1, "hp": 25},
	"amulet_green": {"name": "Verdant Charm", "slot": "amulet", "icon": "amulet_green", "tier": 1, "hp_regen": 1.0},
	"amulet_dark": {"name": "Duskward Talisman", "slot": "amulet", "icon": "amulet_dark", "tier": 2, "resist_shadow": 0.25},
	# consumables
	"potion_hp": {"name": "Health Potion", "slot": "use", "icon": "potion_hp", "heal": 0.4, "price": 25, "stack": true},
	"potion_hp_l": {"name": "Greater Health Potion", "slot": "use", "icon": "potion_hp_l", "heal": 0.75, "price": 70, "stack": true},
	"potion_mp": {"name": "Mana Potion", "slot": "use", "icon": "potion_mp", "mana": 0.5, "price": 30, "stack": true},
	"food_bread": {"name": "Crusty Bread", "slot": "use", "icon": "food_bread", "heal": 0.15, "buff": {"regen": 20.0}, "price": 10, "stack": true},
	"food_meat": {"name": "Roast Haunch", "slot": "use", "icon": "food_meat", "heal": 0.2, "buff": {"might": 30.0}, "price": 22, "stack": true},
	# pet eggs
	"egg_ember": {"name": "Ember Egg", "slot": "use", "icon": "egg_ember", "egg": "ember_imp", "price": 250},
	"egg_moss": {"name": "Moss Egg", "slot": "use", "icon": "egg_moss", "egg": "moss_sprite", "price": 250},
	"egg_frost": {"name": "Frost Egg", "slot": "use", "icon": "egg_frost", "egg": "frost_owl", "price": 250},
	"egg_shadow": {"name": "Shadow Egg", "slot": "use", "icon": "egg_shadow", "egg": "shadow_cat", "price": 250},
	# quest / story
	"sigil_dawn": {"name": "Sigil of Dawn", "slot": "quest", "icon": "sigil_dawn", "desc": "Warm as a remembered sunrise."},
	"sigil_stone": {"name": "Sigil of Stone", "slot": "quest", "icon": "sigil_stone", "desc": "Heavy with the patience of mountains."},
	"sigil_stars": {"name": "Sigil of Stars", "slot": "quest", "icon": "sigil_stars", "desc": "It hums with distant light."},
	"locket": {"name": "Tarnished Locket", "slot": "quest", "icon": "amulet_gold", "desc": "Someone misses this dearly."},
	# materials
	"mat_pelt": {"name": "Wolf Pelt", "slot": "material", "icon": "mat_pelt", "price": 8, "stack": true},
	"mat_ear": {"name": "Goblin Ear", "slot": "material", "icon": "mat_ear", "price": 5, "stack": true},
	"mat_fang": {"name": "Sharp Fang", "slot": "material", "icon": "mat_fang", "price": 7, "stack": true},
	"mat_web": {"name": "Web Silk", "slot": "material", "icon": "mat_web", "price": 9, "stack": true},
	"mat_dust": {"name": "Slime Dust", "slot": "material", "icon": "mat_dust", "price": 6, "stack": true},
	"mat_essence": {"name": "Shadow Essence", "slot": "material", "icon": "mat_essence", "price": 18, "stack": true},
	"mat_bone": {"name": "Ancient Bone", "slot": "material", "icon": "mat_bone", "price": 7, "stack": true},
	"mat_venom": {"name": "Venom Gland", "slot": "material", "icon": "mat_venom", "price": 11, "stack": true},
	"mat_gem": {"name": "Arcane Gem", "slot": "material", "icon": "mat_gem", "price": 40, "stack": true},
}

## Affixes roll onto gear by rarity. stats merge into the item.
const AFFIXES := [
	{"id": "ember", "name": "of Embers", "stats": {"school_fire": 0.10}},
	{"id": "frost", "name": "of Deep Winter", "stats": {"school_ice": 0.10}},
	{"id": "void", "name": "of the Void", "stats": {"school_arcane": 0.10}},
	{"id": "fangs", "name": "of Fangs", "stats": {"crit": 4}},
	{"id": "slaughter", "name": "of Slaughter", "stats": {"crit_dmg": 0.20}},
	{"id": "bear", "name": "of the Bear", "stats": {"hp": 30}},
	{"id": "owl", "name": "of the Owl", "stats": {"mp": 25}},
	{"id": "turtle", "name": "of the Turtle", "stats": {"armor": 8}},
	{"id": "wind", "name": "of the Wind", "stats": {"speed": 7}},
	{"id": "leech", "name": "of Leeching", "stats": {"lifesteal": 0.04}},
	{"id": "echo", "name": "of Echoes", "stats": {"cdr": 0.06}},
	{"id": "dawn", "name": "of Dawn", "stats": {"hp_regen": 1.2}},
	{"id": "warding", "name": "of Warding", "stats": {"resist_shadow": 0.15, "resist_arcane": 0.10}},
	{"id": "venom", "name": "of Venom", "stats": {"poison_on_hit": 0.15}},
	{"id": "titan", "name": "of the Titan", "stats": {"str": 3, "vit": 2}},
	{"id": "sage", "name": "of the Sage", "stats": {"int": 4}},
	{"id": "fox", "name": "of the Fox", "stats": {"agi": 4}},
]

## Loot tables: list of {what, w(eight), n:[min,max]}. "gold" special.
const LOOT := {
	"goblin": [{"what": "gold", "w": 50, "n": [3, 9]}, {"what": "mat_ear", "w": 35},
		{"what": "gear", "w": 9}, {"what": "potion_hp", "w": 6}],
	"wolf": [{"what": "gold", "w": 35, "n": [2, 7]}, {"what": "mat_pelt", "w": 38},
		{"what": "mat_fang", "w": 18}, {"what": "food_meat", "w": 9}],
	"slime": [{"what": "gold", "w": 45, "n": [2, 6]}, {"what": "mat_dust", "w": 40},
		{"what": "potion_mp", "w": 8}, {"what": "gear", "w": 7}],
	"skeleton": [{"what": "gold", "w": 40, "n": [4, 10]}, {"what": "mat_bone", "w": 38},
		{"what": "gear", "w": 14}, {"what": "potion_hp", "w": 8}],
	"spider": [{"what": "gold", "w": 30, "n": [2, 8]}, {"what": "mat_web", "w": 40},
		{"what": "mat_venom", "w": 22}, {"what": "gear", "w": 8}],
	"orc": [{"what": "gold", "w": 40, "n": [8, 18]}, {"what": "gear", "w": 28},
		{"what": "potion_hp", "w": 16}, {"what": "food_meat", "w": 16}],
	"shade": [{"what": "gold", "w": 28, "n": [6, 14]}, {"what": "mat_essence", "w": 46},
		{"what": "gear", "w": 18}, {"what": "mat_gem", "w": 8}],
	"necromancer": [{"what": "gold", "w": 30, "n": [10, 22]}, {"what": "mat_gem", "w": 20},
		{"what": "gear", "w": 30}, {"what": "mat_essence", "w": 20}],
	"slimeling": [{"what": "gold", "w": 70, "n": [1, 3]}, {"what": "mat_dust", "w": 30}],
	"boss": [{"what": "gear", "w": 70, "rarity_min": "rare"}, {"what": "gold", "w": 30, "n": [60, 140]}],
	"chest_wood": [{"what": "gold", "w": 45, "n": [10, 30]}, {"what": "gear", "w": 30},
		{"what": "potion_hp", "w": 15}, {"what": "food_bread", "w": 10}],
	"chest_iron": [{"what": "gold", "w": 35, "n": [25, 60]}, {"what": "gear", "w": 45, "rarity_min": "uncommon"},
		{"what": "potion_hp_l", "w": 12}, {"what": "mat_gem", "w": 8}],
	"chest_epic": [{"what": "gear", "w": 70, "rarity_min": "epic"}, {"what": "gold", "w": 20, "n": [80, 200]},
		{"what": "egg_random", "w": 10}],
}

## What "gear" can roll, by slot weights.
const GEAR_SLOTS := [
	{"slot": "weapon", "w": 26}, {"slot": "armor", "w": 26}, {"slot": "helm", "w": 14},
	{"slot": "boots", "w": 14}, {"slot": "ring", "w": 11}, {"slot": "amulet", "w": 9},
]

const VENDOR_STOCK := {
	"smith": ["sword_0", "sword_1", "staff_fire_0", "staff_fire_1", "staff_arcane_0",
		"staff_arcane_1", "dagger_0", "dagger_1", "armor_light_0", "armor_light_1",
		"armor_heavy_0", "armor_heavy_1", "helm_0", "boots_0"],
	"alch": ["potion_hp", "potion_hp", "potion_hp_l", "potion_mp", "potion_mp", "food_bread"],
	"pets": ["egg_ember", "egg_moss", "egg_frost", "egg_shadow"],
	"inn": ["food_bread", "food_bread", "food_meat", "potion_hp"],
	"trader_t2": ["sword_1", "staff_fire_1", "staff_arcane_1", "dagger_1", "armor_light_1",
		"armor_heavy_1", "helm_1", "boots_1", "potion_hp", "potion_mp"],
	"trader_t3": ["sword_2", "staff_fire_2", "staff_arcane_2", "dagger_2", "armor_light_2",
		"armor_heavy_2", "ring_red", "ring_blue", "amulet_gold", "potion_hp_l"],
}
