extends Node
## Global signal bus.

signal damage_dealt(target: Node, packet)
signal enemy_died(enemy: Node, monster_id: String)
signal boss_died(boss_id: String)
signal player_died
signal player_level_up(level: int)
signal pet_level_up(level: int)
signal xp_gained(amount: int)
signal gold_changed(gold: int)
signal item_picked(item: Dictionary)
signal inventory_changed
signal equipment_changed
signal quest_updated(quest_id: String)
signal quest_completed(quest_id: String)
signal area_changed(area_id: String)
signal secret_found(secret_id: String)
signal chest_opened(chest_id: String)
signal dungeon_cleared(dungeon_id: String)
signal sigil_collected(sigil_id: String)
signal pet_changed
signal hud_message(text: String, color: Color)
signal toast(icon: String, text: String)
signal stats_changed
signal talent_changed
signal hour_changed(hour: float)
signal boss_engaged(boss: Node)
signal game_won
