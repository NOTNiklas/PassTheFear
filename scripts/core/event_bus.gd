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
## VS-01s region systems.
## A lasting world flag was set or cleared (lever pulled, gate opened, event cleared). GameState.set_flag.
signal world_flag_changed(flag: String, on: bool)
## A waypoint was discovered (its area id). GameState.discover_waypoint.
signal waypoint_discovered(area_id: String)
## A quest item entered or left the quest bag. GameState.give_quest_item / take_quest_item.
signal quest_item_changed(item_id: String, have: bool)
## The player opened a conversation with an NPC (GameUI shows the dialogue panel).
signal dialogue_opened(npc_id: String)
## QA-04: a player action the tutorial listens for: "dodge", "flask_life", "flask_mana", "skill_<slot>".
signal player_action(action: String)
## QA-04: an item could not be picked up because the inventory has no room.
signal inventory_full
