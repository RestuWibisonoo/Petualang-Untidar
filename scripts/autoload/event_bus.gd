extends Node

## EventBus.gd
## Central global event bus for Petualang Untidar.
## Decouples systems by providing event-driven communication via signals.

# --- Player & Character Signals ---
signal player_health_changed(current: int, max_val: int)
signal player_stamina_changed(current: float, max_val: float)
signal player_died
signal player_leveled_up(new_level: int, stat_points: int)
signal exp_gained(amount: int, current_exp: int, required_exp: int)
signal gold_changed(new_gold: int)
signal guild_rank_changed(new_rank: StringName, guild_points: int)

# --- Combat & Feedback Signals ---
signal damage_dealt(target: Node2D, amount: int, is_critical: bool)
signal show_floating_text(text: String, world_pos: Vector2, color: Color)
signal combat_combo_updated(hit_count: int, total_damage: int, last_stage_label: String)

# --- Inventory & Equipment Signals ---
signal item_collected(item_id: StringName, amount: int)
signal inventory_updated
signal equipment_changed(slot: StringName, item_data: Resource)

# --- Quest & World Signals ---
signal quest_accepted(quest_id: StringName)
signal quest_progress_updated(quest_id: StringName, current_step: int, total_steps: int)
signal quest_completed(quest_id: StringName)
signal quest_reward_claimed(quest_id: StringName)
signal enemy_defeated(enemy_id: StringName)
signal enemy_defeated_at(enemy_id: StringName, position: Vector2, exp_reward: int, loot_table: LootTable, enemy_instance_id: int)
signal npc_interacted(npc_id: StringName)
signal breakable_broken(prop_kind: StringName, position: Vector2)
signal area_entered(area_id: StringName)

# --- State & Flow Signals ---
signal game_state_changed(previous_state: int, new_state: int)
signal scene_change_requested(scene_path: String)

# --- UI & Dialogue Signals ---
signal dialogue_started(dialogue_id: StringName)
signal dialogue_ended
signal info_panel_requested(title: String, content: String)
signal info_panel_closed
signal achievement_unlocked(achievement_id: StringName, title: String, desc: String)


func _ready() -> void:
	print("[EventBus] Initialized.")

