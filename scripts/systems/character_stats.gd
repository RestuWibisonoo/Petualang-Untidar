class_name CharacterStats
extends Node

## CharacterStats.gd
## Central character attributes, progression, and combat stats manager.
## Computes effective attributes from Base Stats + Equipment Bonuses + Allocated Stat Points.
## Manages EXP accumulation, level up thresholds, and stat point distributions.

signal stats_changed
signal exp_changed(current_exp: int, exp_to_next_level: int)
signal level_up(new_level: int, available_stat_points: int)
signal health_changed(current: int, max_val: int)
signal gold_changed(new_gold: int)
signal guild_rank_changed(new_rank: StringName, guild_points: int)
signal buffs_changed

const GUILD_RANK_THRESHOLDS: Array[Dictionary] = [
	{"rank": &"E", "points": 0},
	{"rank": &"D", "points": 100},
	{"rank": &"C", "points": 250},
	{"rank": &"B", "points": 450},
	{"rank": &"A", "points": 700},
	{"rank": &"S", "points": 1000},
]

@export var base_max_health: int = 100
@export var base_attack: int = 15
@export var base_defense: int = 0
@export var base_movement_speed: float = 120.0

@export var health_per_point: int = 10
@export var attack_per_point: int = 2
@export var defense_per_point: int = 1
@export var stat_points_per_level: int = 3

@export var base_exp_requirement: int = 100
@export var exp_growth_factor: float = 1.4

var level: int = 1
var current_exp: int = 0
var exp_to_next_level: int = 100
var available_stat_points: int = 0
var gold: int = 0
var guild_points: int = 0
var guild_rank: StringName = &"E"

var allocated_health_points: int = 0
var allocated_attack_points: int = 0
var allocated_defense_points: int = 0

var max_health: int = 100
var current_health: int = 100
var attack: int = 15
var defense: int = 0
var movement_speed: float = 120.0
var crit_chance: float = 0.0
var crit_damage_mult: float = 1.5
var attack_speed_mult: float = 1.0
var max_stamina_bonus: float = 0.0
var skill_power: int = 0
var drop_rate_bonus: float = 0.0

var _last_equipment_bonuses: Dictionary = {}
var _last_class_skill_bonuses: Dictionary = {}
var _last_card_bonuses: Dictionary = {}
var _last_gear_archetype_bonuses: Dictionary = {}
var _last_pet_bonuses: Dictionary = {}
var _last_merc_bonuses: Dictionary = {}
var _last_codex_bonuses: Dictionary = {}
var health_component_ref: HealthComponent = null
var active_buffs: Array[Dictionary] = []
var active_weapon_element: StringName = &""
var weapon_element_timer: float = 0.0

static var instance: CharacterStats = null


func _enter_tree() -> void:
	if instance == null:
		instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	exp_to_next_level = get_exp_required_for_level(level)
	current_health = base_max_health
	recalculate()


static func get_default() -> CharacterStats:
	return instance


func get_exp_required_for_level(lvl: int) -> int:
	if lvl <= 1:
		return base_exp_requirement
	return int(base_exp_requirement * pow(float(lvl), exp_growth_factor))


func set_class_skill_bonuses(bonuses: Dictionary) -> void:
	_last_class_skill_bonuses = bonuses.duplicate()
	recalculate()


func set_card_bonuses(bonuses: Dictionary, do_recalc: bool = true) -> void:
	_last_card_bonuses = bonuses.duplicate()
	if do_recalc:
		recalculate()


func set_gear_archetype_bonuses(bonuses: Dictionary, do_recalc: bool = true) -> void:
	_last_gear_archetype_bonuses = bonuses.duplicate()
	if do_recalc:
		recalculate()


func set_pet_bonuses(bonuses: Dictionary, do_recalc: bool = true) -> void:
	_last_pet_bonuses = bonuses.duplicate()
	if do_recalc:
		recalculate()


func set_mercenary_bonuses(bonuses: Dictionary, do_recalc: bool = true) -> void:
	_last_merc_bonuses = bonuses.duplicate()
	if do_recalc:
		recalculate()


func set_codex_bonuses(bonuses: Dictionary, do_recalc: bool = true) -> void:
	_last_codex_bonuses = bonuses.duplicate()
	if do_recalc:
		recalculate()


func get_pet_bonuses() -> Dictionary:
	return _last_pet_bonuses


func get_mercenary_bonuses() -> Dictionary:
	return _last_merc_bonuses


func get_codex_bonuses() -> Dictionary:
	return _last_codex_bonuses


func get_card_bonuses() -> Dictionary:
	return _last_card_bonuses


func get_gear_archetype_bonuses() -> Dictionary:
	return _last_gear_archetype_bonuses


func get_class_skill_bonuses() -> Dictionary:
	if _last_card_bonuses.is_empty() and _last_gear_archetype_bonuses.is_empty() and _last_pet_bonuses.is_empty() and _last_merc_bonuses.is_empty() and _last_codex_bonuses.is_empty():
		return _last_class_skill_bonuses
	var merged: Dictionary = _last_class_skill_bonuses.duplicate()
	merged["skill_power"] = int(merged.get("skill_power", 0)) + int(_last_card_bonuses.get("skill_power", 0)) + int(_last_gear_archetype_bonuses.get("skill_power", 0)) + int(_last_pet_bonuses.get("skill_power", 0)) + int(_last_merc_bonuses.get("skill_power", 0)) + int(_last_codex_bonuses.get("skill_power", 0))
	merged["skill_damage_mult"] = float(merged.get("skill_damage_mult", 1.0)) + float(_last_card_bonuses.get("skill_damage_mult", 0.0))
	merged["skill_cd_mult"] = clampf(float(merged.get("skill_cd_mult", 1.0)) + float(_last_card_bonuses.get("skill_cd_mult", 0.0)) + float(_last_gear_archetype_bonuses.get("skill_cd_mult", 0.0)), 0.35, 1.0)
	merged["skill_cost_mult"] = clampf(float(merged.get("skill_cost_mult", 1.0)) + float(_last_card_bonuses.get("skill_cost_mult", 0.0)), 0.40, 1.0)
	merged["dash_cd_mult"] = clampf(float(merged.get("dash_cd_mult", 1.0)) + float(_last_gear_archetype_bonuses.get("dash_cd_mult", 0.0)), 0.40, 1.0)
	merged["guard_damage_reduction_bonus"] = clampf(float(merged.get("guard_damage_reduction_bonus", 0.0)) + float(_last_card_bonuses.get("guard_damage_reduction_bonus", 0.0)) + float(_last_gear_archetype_bonuses.get("guard_damage_reduction_bonus", 0.0)), 0.0, 0.35)
	merged["lifesteal_on_crit_or_kill"] = int(merged.get("lifesteal_on_crit_or_kill", 0)) + int(_last_card_bonuses.get("lifesteal_on_crit_or_kill", 0))
	merged["stamina_regen_mult"] = float(merged.get("stamina_regen_mult", 1.0)) + float(_last_card_bonuses.get("stamina_regen_mult", 0.0)) + float(_last_gear_archetype_bonuses.get("stamina_regen_mult", 0.0)) + float(_last_pet_bonuses.get("stamina_regen_mult", 0.0)) + float(_last_merc_bonuses.get("stamina_regen_mult", 0.0))
	merged["gold_mult"] = float(merged.get("gold_mult", 1.0)) + float(_last_card_bonuses.get("gold_mult", 0.0)) + float(_last_pet_bonuses.get("gold_mult", 0.0)) + float(_last_codex_bonuses.get("gold_mult", 0.0))
	merged["drop_rate_bonus"] = clampf(float(merged.get("drop_rate_bonus", 0.0)) + float(_last_card_bonuses.get("drop_rate_bonus", 0.0)) + float(_last_pet_bonuses.get("drop_rate_bonus", 0.0)) + float(_last_codex_bonuses.get("drop_rate_bonus", 0.0)), 0.0, 1.0)
	return merged


func recalculate(equipment_bonuses: Dictionary = {}) -> void:
	if not equipment_bonuses.is_empty():
		_last_equipment_bonuses = equipment_bonuses

	var eq_hp: int = int(_last_equipment_bonuses.get("health", 0))
	var eq_atk: int = int(_last_equipment_bonuses.get("attack", 0))
	var eq_def: int = int(_last_equipment_bonuses.get("defense", 0))
	var eq_spd: float = float(_last_equipment_bonuses.get("movement_speed", 0.0))
	var eq_crit: float = float(_last_equipment_bonuses.get("crit_chance", 0.0))
	var eq_atk_spd: float = float(_last_equipment_bonuses.get("attack_speed_bonus", 0.0))

	var cs_hp: int = int(_last_class_skill_bonuses.get("hp", 0))
	var cs_atk: int = int(_last_class_skill_bonuses.get("atk", 0))
	var cs_def: int = int(_last_class_skill_bonuses.get("def", 0))
	var cs_spd: float = float(_last_class_skill_bonuses.get("speed", 0.0))
	var cs_crit: float = float(_last_class_skill_bonuses.get("crit_chance", 0.0))
	var cs_crit_dmg: float = float(_last_class_skill_bonuses.get("crit_damage_mult", 1.5))
	var cs_atk_spd_mult: float = float(_last_class_skill_bonuses.get("attack_speed_mult", 1.0))
	var cs_sta: float = float(_last_class_skill_bonuses.get("stamina", 0.0))
	var cs_spow: int = int(_last_class_skill_bonuses.get("skill_power", 0))
	var cs_drop: float = float(_last_class_skill_bonuses.get("drop_rate_bonus", 0.0))

	var cd_hp: int = int(_last_card_bonuses.get("hp", 0))
	var cd_atk: int = int(_last_card_bonuses.get("atk", 0))
	var cd_def: int = int(_last_card_bonuses.get("def", 0))
	var cd_spd: float = float(_last_card_bonuses.get("speed", 0.0))
	var cd_crit: float = float(_last_card_bonuses.get("crit_chance", 0.0))
	var cd_atk_spd: float = float(_last_card_bonuses.get("attack_speed_bonus", 0.0))
	var cd_sta: float = float(_last_card_bonuses.get("stamina", 0.0))
	var cd_spow: int = int(_last_card_bonuses.get("skill_power", 0))
	var cd_drop: float = float(_last_card_bonuses.get("drop_rate_bonus", 0.0))

	var ga_hp: int = int(_last_gear_archetype_bonuses.get("hp", 0))
	var ga_atk: int = int(_last_gear_archetype_bonuses.get("atk", 0))
	var ga_def: int = int(_last_gear_archetype_bonuses.get("def", 0))
	var ga_spd: float = float(_last_gear_archetype_bonuses.get("speed", 0.0))
	var ga_crit: float = float(_last_gear_archetype_bonuses.get("crit_chance", 0.0))
	var ga_crit_dmg: float = float(_last_gear_archetype_bonuses.get("crit_damage_mult", 0.0))
	var ga_atk_spd: float = float(_last_gear_archetype_bonuses.get("attack_speed_bonus", 0.0))
	var ga_sta: float = float(_last_gear_archetype_bonuses.get("stamina", 0.0))
	var ga_spow: int = int(_last_gear_archetype_bonuses.get("skill_power", 0))

	var pet_hp: int = int(_last_pet_bonuses.get("hp", 0))
	var pet_atk: int = int(_last_pet_bonuses.get("atk", 0))
	var pet_def: int = int(_last_pet_bonuses.get("def", 0))
	var pet_spd: float = float(_last_pet_bonuses.get("speed", 0.0))
	var pet_crit: float = float(_last_pet_bonuses.get("crit_chance", 0.0))
	var pet_spow: int = int(_last_pet_bonuses.get("skill_power", 0))
	var pet_drop: float = float(_last_pet_bonuses.get("drop_rate_bonus", 0.0))

	var mc_hp: int = int(_last_merc_bonuses.get("hp", 0))
	var mc_def: int = int(_last_merc_bonuses.get("def", 0))
	var mc_spd: float = float(_last_merc_bonuses.get("speed", 0.0))
	var mc_crit: float = float(_last_merc_bonuses.get("crit_chance", 0.0))
	var mc_spow: int = int(_last_merc_bonuses.get("skill_power", 0))

	var cx_hp: int = int(_last_codex_bonuses.get("hp", 0))
	var cx_atk: int = int(_last_codex_bonuses.get("atk", 0))
	var cx_def: int = int(_last_codex_bonuses.get("def", 0))
	var cx_crit: float = float(_last_codex_bonuses.get("crit_chance", 0.0))
	var cx_spow: int = int(_last_codex_bonuses.get("skill_power", 0))
	var cx_drop: float = float(_last_codex_bonuses.get("drop_rate_bonus", 0.0))

	var b_tot: Dictionary = get_buff_totals()
	var b_atk: int = int(b_tot["atk"])
	var b_def: int = int(b_tot["def"])
	var b_spd_mult: float = float(b_tot["speed_mult"])

	max_health = base_max_health + (allocated_health_points * health_per_point) + eq_hp + cs_hp + cd_hp + ga_hp + pet_hp + mc_hp + cx_hp
	attack = base_attack + (allocated_attack_points * attack_per_point) + eq_atk + cs_atk + cd_atk + ga_atk + pet_atk + cx_atk + b_atk
	defense = base_defense + (allocated_defense_points * defense_per_point) + eq_def + cs_def + cd_def + ga_def + pet_def + mc_def + cx_def + b_def
	movement_speed = (base_movement_speed + eq_spd + cs_spd + cd_spd + ga_spd + pet_spd + mc_spd) * (1.0 + b_spd_mult)
	crit_chance = clampf(eq_crit + cs_crit + cd_crit + ga_crit + pet_crit + mc_crit + cx_crit, 0.0, 0.95)
	crit_damage_mult = maxf(1.2, cs_crit_dmg + ga_crit_dmg)
	attack_speed_mult = clampf(cs_atk_spd_mult + eq_atk_spd + cd_atk_spd + ga_atk_spd, 0.65, 2.0)
	max_stamina_bonus = maxf(0.0, cs_sta + cd_sta + ga_sta)
	skill_power = maxi(0, cs_spow + cd_spow + ga_spow + pet_spow + mc_spow + cx_spow)
	drop_rate_bonus = clampf(cs_drop + cd_drop + pet_drop + cx_drop, 0.0, 1.0)

	# Current health must never exceed max_health
	if health_component_ref and is_instance_valid(health_component_ref):
		health_component_ref.max_health = max_health
		current_health = health_component_ref.current_health
	else:
		current_health = mini(current_health, max_health)

	stats_changed.emit()
	health_changed.emit(current_health, max_health)

	# Forward to global EventBus if available
	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("player_health_changed"):
		event_bus.player_health_changed.emit(current_health, max_health)


func sync_with_player(player: Node2D) -> void:
	if not player:
		return

	if "defense" in player:
		player.defense = defense

	if "walk_speed" in player:
		player.walk_speed = movement_speed

	var vel_comp: Node = player.get_node_or_null("VelocityComponent")
	if vel_comp and "max_speed" in vel_comp:
		vel_comp.max_speed = movement_speed

	var health_comp: HealthComponent = player.get_node_or_null("HealthComponent") as HealthComponent
	if health_comp:
		health_component_ref = health_comp
		health_comp.max_health = max_health
		health_comp.current_health = mini(health_comp.current_health, max_health)
		current_health = health_comp.current_health

	var hurtbox: Node = player.get_node_or_null("HurtboxComponent")
	if hurtbox and "defense" in hurtbox:
		hurtbox.defense = defense

	if "max_stamina" in player and "current_stamina" in player:
		var target_max_sta: float = 100.0 + max_stamina_bonus
		if not is_equal_approx(float(player.max_stamina), target_max_sta):
			var prev_max: float = maxf(1.0, float(player.max_stamina))
			player.max_stamina = target_max_sta
			player.current_stamina = minf(target_max_sta, float(player.current_stamina) + maxf(0.0, target_max_sta - prev_max))
			var eb_s := _get_event_bus()
			if eb_s and eb_s.has_signal("player_stamina_changed"):
				eb_s.player_stamina_changed.emit(float(player.current_stamina), target_max_sta)


func set_health_from_component(current: int, max_val: int) -> void:
	var changed: bool = (current_health != current or max_health != max_val)
	current_health = current
	max_health = max_val
	if changed:
		health_changed.emit(current_health, max_health)
		var event_bus := _get_event_bus()
		if event_bus and event_bus.has_signal("player_health_changed"):
			event_bus.player_health_changed.emit(current_health, max_health)


func add_experience(amount: int) -> void:
	if amount <= 0:
		return

	current_exp += amount
	var leveled_up_count: int = 0

	while current_exp >= exp_to_next_level:
		current_exp -= exp_to_next_level
		level += 1
		available_stat_points += stat_points_per_level
		exp_to_next_level = get_exp_required_for_level(level)
		leveled_up_count += 1
		level_up.emit(level, available_stat_points)

		var event_bus := _get_event_bus()
		if event_bus and event_bus.has_signal("player_leveled_up"):
			event_bus.player_leveled_up.emit(level, available_stat_points)

	recalculate()
	exp_changed.emit(current_exp, exp_to_next_level)

	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("exp_gained"):
		event_bus.exp_gained.emit(amount, current_exp, exp_to_next_level)


func allocate_stat_point(stat_name: StringName, points: int = 1) -> bool:
	if points <= 0 or available_stat_points < points:
		return false

	match stat_name:
		&"health":
			allocated_health_points += points
		&"attack":
			allocated_attack_points += points
		&"defense":
			allocated_defense_points += points
		_:
			return false

	available_stat_points -= points
	recalculate()
	return true


func heal(amount: int) -> void:
	if amount <= 0:
		return
	if health_component_ref and is_instance_valid(health_component_ref):
		health_component_ref.heal(amount)
	else:
		current_health = mini(max_health, current_health + amount)
		health_changed.emit(current_health, max_health)
		var event_bus := _get_event_bus()
		if event_bus and event_bus.has_signal("player_health_changed"):
			event_bus.player_health_changed.emit(current_health, max_health)


func take_damage(amount: int) -> void:
	if amount <= 0:
		return
	if health_component_ref and is_instance_valid(health_component_ref):
		health_component_ref.take_damage(amount)
	else:
		current_health = maxi(0, current_health - amount)
		health_changed.emit(current_health, max_health)
		var event_bus := _get_event_bus()
		if event_bus and event_bus.has_signal("player_health_changed"):
			event_bus.player_health_changed.emit(current_health, max_health)


func _get_event_bus() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/EventBus")
	return null


func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	gold_changed.emit(gold)
	var eb := _get_event_bus()
	if eb and eb.has_signal("gold_changed"):
		eb.gold_changed.emit(gold)


func spend_gold(amount: int) -> bool:
	if amount <= 0:
		return true
	if gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	var eb := _get_event_bus()
	if eb and eb.has_signal("gold_changed"):
		eb.gold_changed.emit(gold)
	return true


static func rank_to_tier(rank: StringName) -> int:
	match rank:
		&"D": return 1
		&"C": return 2
		&"B": return 3
		&"A": return 4
		&"S": return 5
		_: return 0


static func get_rank_color(rank: StringName) -> Color:
	match rank:
		&"D": return Color(0.42, 0.88, 0.56, 1.0)  # Emerald Adventurer
		&"C": return Color(0.36, 0.78, 1.0, 1.0)   # Sapphire Vanguard
		&"B": return Color(0.84, 0.52, 1.0, 1.0)   # Royal Violet Elite
		&"A": return Color(1.0, 0.58, 0.28, 1.0)   # Flame Vanguard Rank A
		&"S": return Color(1.0, 0.88, 0.26, 1.0)   # Legendary Gold Rank S
		_: return Color(0.82, 0.86, 0.94, 1.0)     # Novice Rank E


func get_guild_rank_tier() -> int:
	return rank_to_tier(guild_rank)


func get_next_rank_points() -> int:
	for entry in GUILD_RANK_THRESHOLDS:
		var req: int = int(entry["points"])
		if guild_points < req:
			return req
	return int(GUILD_RANK_THRESHOLDS[GUILD_RANK_THRESHOLDS.size() - 1]["points"])


func add_guild_points(amount: int, announce: bool = true) -> void:
	if amount <= 0:
		return
	var prev_rank: StringName = guild_rank
	guild_points += amount
	_recompute_guild_rank(prev_rank, announce)


func promote_guild_rank_to(min_rank: StringName, announce: bool = true) -> void:
	if min_rank == &"":
		return
	var target_tier: int = rank_to_tier(min_rank)
	if get_guild_rank_tier() >= target_tier:
		return
	var prev_rank: StringName = guild_rank
	for entry in GUILD_RANK_THRESHOLDS:
		if entry["rank"] == min_rank:
			guild_points = maxi(guild_points, int(entry["points"]))
			break
	guild_rank = min_rank
	_emit_rank_update(prev_rank, announce)


func _recompute_guild_rank(prev_rank: StringName, announce: bool) -> void:
	var best_rank: StringName = &"E"
	for entry in GUILD_RANK_THRESHOLDS:
		if guild_points >= int(entry["points"]):
			best_rank = entry["rank"] as StringName
	if rank_to_tier(best_rank) > rank_to_tier(guild_rank):
		guild_rank = best_rank
	_emit_rank_update(prev_rank, announce)


func _emit_rank_update(prev_rank: StringName, announce: bool) -> void:
	guild_rank_changed.emit(guild_rank, guild_points)
	var eb := _get_event_bus()
	if eb and eb.has_signal("guild_rank_changed"):
		eb.guild_rank_changed.emit(guild_rank, guild_points)
	if announce and guild_rank != prev_rank and is_inside_tree():
		var audio_mgr := get_node_or_null("/root/AudioManager")
		if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
			audio_mgr.play_sfx_by_id(&"level_up", 0.04)
		if eb and eb.has_signal("show_floating_text"):
			var pos: Vector2 = Vector2(320.0, 110.0)
			var players := get_tree().get_nodes_in_group(&"player")
			if not players.is_empty() and players[0] is Node2D:
				pos = (players[0] as Node2D).global_position + Vector2(0.0, -30.0)
			eb.show_floating_text.emit("NAIK GUILD RANK %s!" % String(guild_rank), pos, get_rank_color(guild_rank))


func reset_allocated_stats() -> void:
	var total_points: int = allocated_health_points + allocated_attack_points + allocated_defense_points
	available_stat_points += total_points
	allocated_health_points = 0
	allocated_attack_points = 0
	allocated_defense_points = 0
	recalculate()


func apply_timed_buff(
	buff_id: StringName,
	label: String,
	duration: float,
	atk_bonus: int = 0,
	def_bonus: int = 0,
	speed_mult_bonus: float = 0.0,
	stamina_regen_bonus: float = 0.0,
	accent_color: Color = Color(1.0, 0.86, 0.36)
) -> void:
	if buff_id == &"" or duration <= 0.0:
		return
	var entry: Dictionary = {
		"id": buff_id,
		"label": label,
		"atk_bonus": atk_bonus,
		"def_bonus": def_bonus,
		"speed_mult_bonus": speed_mult_bonus,
		"stamina_regen_bonus": stamina_regen_bonus,
		"remaining": duration,
		"duration": duration,
		"color": accent_color,
	}
	var replaced: bool = false
	for i in range(active_buffs.size()):
		if active_buffs[i].get("id", &"") == buff_id:
			active_buffs[i] = entry
			replaced = true
			break
	if not replaced:
		active_buffs.append(entry)
	recalculate()
	buffs_changed.emit()


func tick_buffs(delta: float) -> void:
	if active_buffs.is_empty() or delta <= 0.0:
		return
	var expired_any: bool = false
	for i in range(active_buffs.size() - 1, -1, -1):
		var rem: float = float(active_buffs[i].get("remaining", 0.0)) - delta
		if rem <= 0.0:
			active_buffs.remove_at(i)
			expired_any = true
		else:
			active_buffs[i]["remaining"] = rem
	if weapon_element_timer > 0.0:
		weapon_element_timer = maxf(0.0, weapon_element_timer - delta)
		if weapon_element_timer <= 0.0:
			active_weapon_element = &""
			expired_any = true
	if expired_any:
		recalculate()
		buffs_changed.emit()


func apply_weapon_element(elem: StringName, duration: float = 90.0) -> void:
	if elem == &"" or elem == &"neutral" or duration <= 0.0:
		clear_weapon_element()
		return
	active_weapon_element = elem
	weapon_element_timer = duration
	buffs_changed.emit()


func get_active_weapon_element() -> StringName:
	if weapon_element_timer > 0.0 and active_weapon_element != &"":
		return active_weapon_element
	return &"neutral"


func get_weapon_element_time_left() -> float:
	return maxf(0.0, weapon_element_timer) if active_weapon_element != &"" else 0.0


func clear_weapon_element() -> void:
	if active_weapon_element == &"" and weapon_element_timer <= 0.0:
		return
	active_weapon_element = &""
	weapon_element_timer = 0.0
	buffs_changed.emit()


func get_buff_totals() -> Dictionary:
	var tot_atk: int = 0
	var tot_def: int = 0
	var tot_spd_mult: float = 0.0
	var tot_sta_regen: float = 0.0
	for b in active_buffs:
		tot_atk += int(b.get("atk_bonus", 0))
		tot_def += int(b.get("def_bonus", 0))
		tot_spd_mult += float(b.get("speed_mult_bonus", 0.0))
		tot_sta_regen += float(b.get("stamina_regen_bonus", 0.0))
	return {
		"atk": tot_atk,
		"def": tot_def,
		"speed_mult": tot_spd_mult,
		"stamina_regen_mult": 1.0 + tot_sta_regen,
	}


func get_stamina_regen_multiplier() -> float:
	var mult: float = float(_last_class_skill_bonuses.get("stamina_regen_mult", 1.0)) + float(_last_card_bonuses.get("stamina_regen_mult", 0.0))
	if active_buffs.is_empty():
		return mult
	var bonus: float = 0.0
	for b in active_buffs:
		bonus += float(b.get("stamina_regen_bonus", 0.0))
	return mult * (1.0 + bonus)


func get_gold_multiplier() -> float:
	return float(_last_class_skill_bonuses.get("gold_mult", 1.0)) + float(_last_card_bonuses.get("gold_mult", 0.0))


func get_exp_multiplier() -> float:
	return float(_last_class_skill_bonuses.get("exp_mult", 1.0))


func get_drop_rate_bonus() -> float:
	return drop_rate_bonus


func get_active_buffs() -> Array[Dictionary]:
	return active_buffs


func clear_buffs() -> void:
	if active_buffs.is_empty():
		return
	active_buffs.clear()
	recalculate()
	buffs_changed.emit()


func reset_all() -> void:
	level = 1
	current_exp = 0
	exp_to_next_level = get_exp_required_for_level(1)
	available_stat_points = 0
	allocated_health_points = 0
	allocated_attack_points = 0
	allocated_defense_points = 0
	gold = 0
	guild_points = 0
	guild_rank = &"E"
	_last_equipment_bonuses.clear()
	_last_class_skill_bonuses.clear()
	_last_card_bonuses.clear()
	active_buffs.clear()
	active_weapon_element = &""
	weapon_element_timer = 0.0
	current_health = base_max_health
	recalculate()
	buffs_changed.emit()
	gold_changed.emit(gold)
	guild_rank_changed.emit(guild_rank, guild_points)


func export_save_data() -> Dictionary:
	var saved_buffs: Array[Dictionary] = []
	for b in active_buffs:
		var rem: float = float(b.get("remaining", 0.0))
		if rem <= 0.1:
			continue
		var c: Color = b.get("color", Color(1.0, 0.86, 0.36)) as Color
		saved_buffs.append({
			"id": String(b.get("id", &"")),
			"label": str(b.get("label", "")),
			"atk_bonus": int(b.get("atk_bonus", 0)),
			"def_bonus": int(b.get("def_bonus", 0)),
			"speed_mult_bonus": snappedf(float(b.get("speed_mult_bonus", 0.0)), 0.001),
			"stamina_regen_bonus": snappedf(float(b.get("stamina_regen_bonus", 0.0)), 0.001),
			"remaining": snappedf(rem, 0.1),
			"duration": snappedf(float(b.get("duration", rem)), 0.1),
			"color": [snappedf(c.r, 0.01), snappedf(c.g, 0.01), snappedf(c.b, 0.01)],
		})
	var payload: Dictionary = {
		"level": level,
		"current_exp": current_exp,
		"available_stat_points": available_stat_points,
		"allocated_health_points": allocated_health_points,
		"allocated_attack_points": allocated_attack_points,
		"allocated_defense_points": allocated_defense_points,
		"gold": gold,
		"guild_points": guild_points,
		"guild_rank": String(guild_rank),
	}
	if not saved_buffs.is_empty():
		payload["active_buffs"] = saved_buffs
	if active_weapon_element != &"" and weapon_element_timer > 0.1:
		payload["weapon_element"] = String(active_weapon_element)
		payload["weapon_element_timer"] = snappedf(weapon_element_timer, 0.1)
	return payload


func import_save_data(data: Dictionary) -> void:
	level = maxi(1, int(data.get("level", 1)))
	exp_to_next_level = get_exp_required_for_level(level)
	current_exp = clampi(int(data.get("current_exp", 0)), 0, maxi(0, exp_to_next_level - 1))
	available_stat_points = maxi(0, int(data.get("available_stat_points", 0)))
	allocated_health_points = maxi(0, int(data.get("allocated_health_points", 0)))
	allocated_attack_points = maxi(0, int(data.get("allocated_attack_points", 0)))
	allocated_defense_points = maxi(0, int(data.get("allocated_defense_points", 0)))
	gold = maxi(0, int(data.get("gold", 0)))
	guild_points = maxi(0, int(data.get("guild_points", 0)))
	var saved_rank_str: String = str(data.get("guild_rank", "E"))
	guild_rank = StringName(saved_rank_str) if not saved_rank_str.is_empty() else &"E"
	active_buffs.clear()
	var raw_buffs: Variant = data.get("active_buffs", [])
	if raw_buffs is Array:
		for rb in raw_buffs:
			if not (rb is Dictionary):
				continue
			var rbd := rb as Dictionary
			var bid := StringName(str(rbd.get("id", "")))
			var rem: float = float(rbd.get("remaining", 0.0))
			if bid == &"" or rem <= 0.1:
				continue
			var col := Color(1.0, 0.86, 0.36)
			var col_raw: Variant = rbd.get("color", null)
			if col_raw is Array and (col_raw as Array).size() >= 3:
				col = Color(float(col_raw[0]), float(col_raw[1]), float(col_raw[2]), 1.0)
			active_buffs.append({
				"id": bid,
				"label": str(rbd.get("label", String(bid))),
				"atk_bonus": int(rbd.get("atk_bonus", 0)),
				"def_bonus": int(rbd.get("def_bonus", 0)),
				"speed_mult_bonus": float(rbd.get("speed_mult_bonus", 0.0)),
				"stamina_regen_bonus": float(rbd.get("stamina_regen_bonus", 0.0)),
				"remaining": rem,
				"duration": maxf(rem, float(rbd.get("duration", rem))),
				"color": col,
			})
	var saved_elem: String = str(data.get("weapon_element", ""))
	var saved_elem_t: float = float(data.get("weapon_element_timer", 0.0))
	if not saved_elem.is_empty() and saved_elem_t > 0.1:
		active_weapon_element = StringName(saved_elem)
		weapon_element_timer = saved_elem_t
	else:
		active_weapon_element = &""
		weapon_element_timer = 0.0
	recalculate()
	buffs_changed.emit()
	gold_changed.emit(gold)
	guild_rank_changed.emit(guild_rank, guild_points)
	var eb := _get_event_bus()
	if eb:
		if eb.has_signal("gold_changed"):
			eb.gold_changed.emit(gold)
		if eb.has_signal("guild_rank_changed"):
			eb.guild_rank_changed.emit(guild_rank, guild_points)
	exp_changed.emit(current_exp, exp_to_next_level)
