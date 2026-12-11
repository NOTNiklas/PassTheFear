extends Node
## Global signal hub for loosely coupled systems (UI, audio, quests, progression).

signal player_spawned(player: Node)
signal player_died
signal enemy_killed(enemy_id: String, position: Vector3, xp: float, is_boss: bool)
signal damage_number(position: Vector3, amount: float, is_crit: bool, damage_type: String, to_player: bool)
signal hit_feedback(position: Vector3, damage_type: String)
signal reaction_triggered(position: Vector3, text: String, color: Color)
signal item_picked(item: ItemInstance)
signal inventory_changed
signal equipment_changed
signal player_stats_changed
signal xp_changed(current: float, needed: float, level: int)
signal level_up(level: int)
signal boss_engaged(display_name: String, combatant: Node)
signal boss_phase_changed(phase: int)
signal boss_defeated(enemy_id: String)
signal quest_updated(quest_id: String)
signal message(text: String, color: Color)
signal area_entered(area_id: String)
## SaveManager wrote a slot (HUD save indicator).
signal game_saved(slot: int)
signal interact_prompt(text: String)
signal skills_changed
signal ui_panel_toggled(panel: String, open: bool)
## Hub services (Day 13): "stash" | "trader"
signal service_opened(kind: String)
