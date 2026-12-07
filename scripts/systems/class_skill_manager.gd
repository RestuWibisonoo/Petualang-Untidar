class_name ClassSkillManager
extends Node

## ClassSkillManager.gd
## Central RPG Class (Job), Collectible Skill Book (Grimoire), and Customizable Skill Tree controller.
## Mounted on Player alongside CharacterStats, InventoryManager, and EquipmentManager.
## Supports unlocking Classes via Class Emblem items, learning Skills from Skill Books,
## unlocking 3-tier Skill Tree nodes with SP, swapping skills into [SWAP] Socket Nodes,
## equipping active [R]/[V] skill loadouts, Respec, and full backwards-compatible Save/Load.

signal class_unlocked(class_id: StringName)
signal class_changed(new_class_id: StringName)
signal skill_learned(skill_id: StringName)
signal tree_node_unlocked(class_id: StringName, node_id: StringName)
signal socket_swapped(class_id: StringName, node_id: StringName, new_skill_id: StringName)
signal active_slot_changed(class_id: StringName, slot_index: int, skill_id: StringName)
signal skill_tree_changed

const CLASS_RESOURCE_PATHS: Dictionary = {
	&"novice": "res://resources/classes/novice.tres",
	&"swordsman": "res://resources/classes/swordsman.tres",
	&"assassin": "res://resources/classes/assassin.tres",
	&"mage": "res://resources/classes/mage.tres",
}

const SKILL_RESOURCE_PATHS: Dictionary = {
	# Core Class Active Skills (6)
	&"arcane_bolt": "res://resources/skills/arcane_bolt.tres",
	&"whirlwind_slash": "res://resources/skills/whirlwind_slash.tres",
	&"sword_wave": "res://resources/skills/sword_wave.tres",
	&"shadow_step": "res://resources/skills/shadow_step.tres",
	&"phantom_flurry": "res://resources/skills/phantom_flurry.tres",
	&"arcane_nova": "res://resources/skills/arcane_nova.tres",
	# Active Book Skills (7)
	&"flame_cleave": "res://resources/skills/flame_cleave.tres",
	&"aegis_shockwave": "res://resources/skills/aegis_shockwave.tres",
	&"venom_kunai": "res://resources/skills/venom_kunai.tres",
	&"mirage_strike": "res://resources/skills/mirage_strike.tres",
	&"meteor_flare": "res://resources/skills/meteor_flare.tres",
	&"frost_lance": "res://resources/skills/frost_lance.tres",
	&"second_wind": "res://resources/skills/second_wind.tres",
	# Passive Book Skills (3)
	&"vampiric_edge": "res://resources/skills/vampiric_edge.tres",
	&"overcharge_mastery": "res://resources/skills/overcharge_mastery.tres",
	&"fortune_seeker": "res://resources/skills/fortune_seeker.tres",
	# Novice Tree Passives (3)
	&"novice_vitality": "res://resources/skills/novice_vitality.tres",
	&"novice_strength": "res://resources/skills/novice_strength.tres",
	&"novice_endurance": "res://resources/skills/novice_endurance.tres",
	# Swordsman Tree Passives (5)
	&"iron_guard": "res://resources/skills/iron_guard.tres",
	&"blade_edge": "res://resources/skills/blade_edge.tres",
	&"riposte_mastery": "res://resources/skills/riposte_mastery.tres",
	&"titan_cleave": "res://resources/skills/titan_cleave.tres",
	&"blade_tempest": "res://resources/skills/blade_tempest.tres",
	# Assassin Tree Passives (5)
	&"fleetfoot": "res://resources/skills/fleetfoot.tres",
	&"keen_instinct": "res://resources/skills/keen_instinct.tres",
	&"ambush": "res://resources/skills/ambush.tres",
	&"lethal_precision": "res://resources/skills/lethal_precision.tres",
	&"nightblade_dance": "res://resources/skills/nightblade_dance.tres",
	# Mage Tree Passives (5)
	&"mana_flow": "res://resources/skills/mana_flow.tres",
	&"spellcraft": "res://resources/skills/spellcraft.tres",
	&"arcane_resonance": "res://resources/skills/arcane_resonance.tres",
	&"twin_cast_mastery": "res://resources/skills/twin_cast_mastery.tres",
	&"astral_overload": "res://resources/skills/astral_overload.tres",
}

const CLASS_ORDER: Array[StringName] = [&"novice", &"swordsman", &"assassin", &"mage"]

@export var character_stats: CharacterStats = null

var _classes: Dictionary = {} # StringName -> ClassData
var _skills: Dictionary = {}  # StringName -> SkillData

var active_class_id: StringName = &"novice"
var unlocked_classes: Array[StringName] = [&"novice"]
var learned_book_skills: Array[StringName] = []
var skill_points_total: int = 0
var skill_points_spent_per_class: Dictionary = {} # StringName -> int
var unlocked_nodes_by_class: Dictionary = {}      # StringName -> Array[StringName]
var socket_overrides_by_class: Dictionary = {}    # StringName -> Dictionary (node_id -> skill_id)
var equipped_active_slots_by_class: Dictionary = {} # StringName -> Dictionary (1 -> skill_id, 2 -> skill_id)

var _last_synced_level: int = 1

static var instance: ClassSkillManager = null


func _enter_tree() -> void:
	if instance == null:
		instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	_load_registries()
	_ensure_class_state(&"novice")
	_connect_stats()
	_sync_bonuses_to_stats()


static func get_default() -> ClassSkillManager:
	return instance


func _load_registries() -> void:
	for sid in SKILL_RESOURCE_PATHS.keys():
		var path: String = String(SKILL_RESOURCE_PATHS[sid])
		if ResourceLoader.exists(path):
			var sres := load(path) as SkillData
			if sres and sres.skill_id != &"":
				_skills[sres.skill_id] = sres
	for cid in CLASS_RESOURCE_PATHS.keys():
		var path: String = String(CLASS_RESOURCE_PATHS[cid])
		if ResourceLoader.exists(path):
			var cres := load(path) as ClassData
			if cres and cres.class_id != &"":
				_classes[cres.class_id] = cres


func register_class(cdata: ClassData) -> void:
	if cdata and cdata.class_id != &"":
		_classes[cdata.class_id] = cdata


func register_skill(sdata: SkillData) -> void:
	if sdata and sdata.skill_id != &"":
		_skills[sdata.skill_id] = sdata


func bind_character_stats(stats: CharacterStats) -> void:
	character_stats = stats
	_connect_stats()
	_sync_sp_with_level()
	_sync_bonuses_to_stats()


func _connect_stats() -> void:
	var stats := _get_stats()
	if not stats:
		return
	if not stats.level_up.is_connected(_on_stats_level_up):
		stats.level_up.connect(_on_stats_level_up)
	_sync_sp_with_level()


func _on_stats_level_up(new_level: int, _available_stat_points: int) -> void:
	if new_level > _last_synced_level:
		var gained: int = new_level - _last_synced_level
		_last_synced_level = new_level
		skill_points_total += gained
		skill_tree_changed.emit()


func _sync_sp_with_level() -> void:
	var stats := _get_stats()
	if not stats:
		return
	var lvl: int = maxi(1, stats.level)
	_last_synced_level = maxi(_last_synced_level, lvl)
	var min_expected_sp: int = maxi(0, lvl - 1)
	if skill_points_total < min_expected_sp:
		skill_points_total = min_expected_sp


func grant_skill_points(amount: int) -> void:
	if amount <= 0:
		return
	skill_points_total += amount
	skill_tree_changed.emit()


func get_class_data(class_id: StringName = &"") -> ClassData:
	if _classes.is_empty():
		_load_registries()
	var cid: StringName = class_id if class_id != &"" else active_class_id
	return _classes.get(cid, null) as ClassData


func get_all_classes() -> Array[ClassData]:
	if _classes.is_empty():
		_load_registries()
	var out: Array[ClassData] = []
	for cid in CLASS_ORDER:
		if _classes.has(cid):
			out.append(_classes[cid] as ClassData)
	for cid in _classes.keys():
		if not CLASS_ORDER.has(cid):
			out.append(_classes[cid] as ClassData)
	return out


func get_skill_data(skill_id: StringName) -> SkillData:
	if _skills.is_empty():
		_load_registries()
	return _skills.get(skill_id, null) as SkillData


func get_all_book_skills() -> Array[SkillData]:
	if _skills.is_empty():
		_load_registries()
	var out: Array[SkillData] = []
	for s in _skills.values():
		var sd := s as SkillData
		if sd and sd.is_book_skill:
			out.append(sd)
	return out


func is_class_unlocked(class_id: StringName) -> bool:
	return unlocked_classes.has(class_id)


func unlock_class(class_id: StringName, auto_switch: bool = true) -> bool:
	var cdata := get_class_data(class_id)
	if not cdata:
		return false
	if is_class_unlocked(class_id):
		if auto_switch and active_class_id != class_id:
			return switch_class(class_id)
		return false
	unlocked_classes.append(class_id)
	_ensure_class_state(class_id)
	class_unlocked.emit(class_id)
	if auto_switch:
		switch_class(class_id)
	else:
		skill_tree_changed.emit()
	return true


func switch_class(class_id: StringName) -> bool:
	if not is_class_unlocked(class_id):
		return false
	var cdata := get_class_data(class_id)
	if not cdata:
		return false
	_ensure_class_state(class_id)
	active_class_id = class_id
	_sync_bonuses_to_stats()
	class_changed.emit(class_id)
	skill_tree_changed.emit()
	return true


func is_skill_learned(skill_id: StringName) -> bool:
	return learned_book_skills.has(skill_id)


func learn_skill_from_book(skill_id: StringName) -> bool:
	var sdata := get_skill_data(skill_id)
	if not sdata or skill_id == &"":
		return false
	if is_skill_learned(skill_id):
		return false
	learned_book_skills.append(skill_id)
	skill_learned.emit(skill_id)
	skill_tree_changed.emit()
	return true


func is_skill_compatible_with_class(skill_id: StringName, class_id: StringName = &"") -> bool:
	var sdata := get_skill_data(skill_id)
	if not sdata:
		return false
	var cid: StringName = class_id if class_id != &"" else active_class_id
	return sdata.is_compatible_with(cid)


func get_spent_skill_points(class_id: StringName = &"") -> int:
	var cid: StringName = class_id if class_id != &"" else active_class_id
	return maxi(0, int(skill_points_spent_per_class.get(cid, 0)))


func get_available_skill_points(class_id: StringName = &"") -> int:
	_sync_sp_with_level()
	return maxi(0, skill_points_total - get_spent_skill_points(class_id))


func is_node_unlocked(node_id: StringName, class_id: StringName = &"") -> bool:
	var cid: StringName = class_id if class_id != &"" else active_class_id
	var arr: Array = unlocked_nodes_by_class.get(cid, [])
	return arr.has(node_id)


func can_unlock_tree_node(node_id: StringName, class_id: StringName = &"") -> bool:
	var cid: StringName = class_id if class_id != &"" else active_class_id
	var cdata := get_class_data(cid)
	if not cdata:
		return false
	var node := cdata.get_node_by_id(node_id)
	if not node:
		return false
	if is_node_unlocked(node_id, cid):
		return false
	if get_available_skill_points(cid) < maxi(1, node.sp_cost):
		return false
	for prereq_id in node.prerequisite_node_ids:
		if not is_node_unlocked(prereq_id, cid):
			return false
	return true


func unlock_tree_node(node_id: StringName) -> bool:
	var cid: StringName = active_class_id
	if not can_unlock_tree_node(node_id, cid):
		return false
	var cdata := get_class_data(cid)
	var node := cdata.get_node_by_id(node_id)
	_ensure_class_state(cid)

	var unlocked_list: Array = unlocked_nodes_by_class[cid]
	unlocked_list.append(node_id)
	skill_points_spent_per_class[cid] = get_spent_skill_points(cid) + maxi(1, node.sp_cost)

	_sync_bonuses_to_stats()
	tree_node_unlocked.emit(cid, node_id)
	skill_tree_changed.emit()
	return true


func get_node_effective_skill_id(node_id: StringName, class_id: StringName = &"") -> StringName:
	var cid: StringName = class_id if class_id != &"" else active_class_id
	var overrides: Dictionary = socket_overrides_by_class.get(cid, {})
	if overrides.has(node_id):
		return overrides[node_id] as StringName
	var cdata := get_class_data(cid)
	if cdata:
		var node := cdata.get_node_by_id(node_id)
		if node:
			return node.default_skill_id
	return &""


func swap_socket_skill(node_id: StringName, new_skill_id: StringName) -> bool:
	var cid: StringName = active_class_id
	var cdata := get_class_data(cid)
	if not cdata:
		return false
	var node := cdata.get_node_by_id(node_id)
	if not node or not node.is_customizable_socket:
		return false
	if not is_node_unlocked(node_id, cid):
		return false

	_ensure_class_state(cid)
	var overrides: Dictionary = socket_overrides_by_class[cid]
	var prev_skill_id: StringName = get_node_effective_skill_id(node_id, cid)

	# Reset to default socket state
	if new_skill_id == &"" or new_skill_id == node.default_skill_id:
		overrides.erase(node_id)
		_sync_active_slot_after_socket_swap(cid, prev_skill_id, node.default_skill_id)
		_sync_bonuses_to_stats()
		socket_swapped.emit(cid, node_id, node.default_skill_id)
		skill_tree_changed.emit()
		return true

	# Validate custom skill from Grimoire Book Library
	var sdata := get_skill_data(new_skill_id)
	if not sdata:
		return false
	if not is_skill_learned(new_skill_id):
		return false
	if not sdata.is_compatible_with(cid):
		return false
	if not node.accepts_skill_category(sdata.skill_category):
		return false

	# Prevent equipping the exact same passive skill in two different sockets on the same class
	if sdata.is_passive_skill():
		for other_node in cdata.tree_nodes:
			if other_node and other_node.node_id != node_id and is_node_unlocked(other_node.node_id, cid):
				if get_node_effective_skill_id(other_node.node_id, cid) == new_skill_id:
					return false

	overrides[node_id] = new_skill_id
	_sync_active_slot_after_socket_swap(cid, prev_skill_id, new_skill_id)
	_sync_bonuses_to_stats()
	socket_swapped.emit(cid, node_id, new_skill_id)
	skill_tree_changed.emit()
	return true


func _sync_active_slot_after_socket_swap(cid: StringName, old_sid: StringName, new_sid: StringName) -> void:
	if new_sid == &"":
		return
	var new_s := get_skill_data(new_sid)
	if not new_s or not new_s.is_active_skill():
		return
	var slots: Dictionary = equipped_active_slots_by_class.get(cid, {})
	if old_sid != &"":
		if slots.get(1, &"") == old_sid:
			slots[1] = new_sid
			active_slot_changed.emit(cid, 1, new_sid)
		elif slots.get(2, &"") == old_sid:
			slots[2] = new_sid
			active_slot_changed.emit(cid, 2, new_sid)


func get_compatible_socket_skills(node_id: StringName, class_id: StringName = &"") -> Array[SkillData]:
	var cid: StringName = class_id if class_id != &"" else active_class_id
	var cdata := get_class_data(cid)
	var out: Array[SkillData] = []
	if not cdata:
		return out
	var node := cdata.get_node_by_id(node_id)
	if not node or not node.is_customizable_socket:
		return out

	var seen: Dictionary = {}
	if node.default_skill_id != &"":
		var def_s := get_skill_data(node.default_skill_id)
		if def_s:
			out.append(def_s)
			seen[def_s.skill_id] = true

	for sid in learned_book_skills:
		if seen.has(sid):
			continue
		var sdata := get_skill_data(sid)
		if sdata and sdata.is_compatible_with(cid) and node.accepts_skill_category(sdata.skill_category):
			out.append(sdata)
			seen[sid] = true
	return out


func get_available_active_skills(class_id: StringName = &"") -> Array[SkillData]:
	var cid: StringName = class_id if class_id != &"" else active_class_id
	var cdata := get_class_data(cid)
	var out: Array[SkillData] = []
	var seen: Dictionary = {}

	if cdata:
		for def_id in [cdata.default_skill_slot_1, cdata.default_skill_slot_2]:
			if def_id != &"" and not seen.has(def_id):
				var sd := get_skill_data(def_id)
				if sd and sd.is_active_skill():
					out.append(sd)
					seen[def_id] = true
		for nd in cdata.tree_nodes:
			if nd and is_node_unlocked(nd.node_id, cid):
				var eff_id: StringName = get_node_effective_skill_id(nd.node_id, cid)
				if eff_id != &"" and not seen.has(eff_id):
					var sd := get_skill_data(eff_id)
					if sd and sd.is_active_skill() and sd.is_compatible_with(cid):
						out.append(sd)
						seen[eff_id] = true

	for sid in learned_book_skills:
		if seen.has(sid):
			continue
		var sd := get_skill_data(sid)
		if sd and sd.is_active_skill() and sd.is_compatible_with(cid):
			out.append(sd)
			seen[sid] = true

	return out


func equip_active_skill(slot_index: int, skill_id: StringName) -> bool:
	if slot_index != 1 and slot_index != 2:
		return false
	var cid: StringName = active_class_id
	var avail := get_available_active_skills(cid)
	var found: bool = false
	for sd in avail:
		if sd.skill_id == skill_id:
			found = true
			break
	if not found:
		return false

	_ensure_class_state(cid)
	var slots: Dictionary = equipped_active_slots_by_class[cid]
	var other_slot: int = 2 if slot_index == 1 else 1
	var prev_in_slot: StringName = slots.get(slot_index, &"") as StringName
	# If the skill is currently on the other slot, cleanly swap them!
	if slots.get(other_slot, &"") == skill_id and prev_in_slot != &"":
		slots[other_slot] = prev_in_slot
		active_slot_changed.emit(cid, other_slot, prev_in_slot)
	slots[slot_index] = skill_id
	active_slot_changed.emit(cid, slot_index, skill_id)
	skill_tree_changed.emit()
	return true


func get_equipped_active_skill_id(slot_index: int, class_id: StringName = &"") -> StringName:
	var cid: StringName = class_id if class_id != &"" else active_class_id
	_ensure_class_state(cid)
	var slots: Dictionary = equipped_active_slots_by_class.get(cid, {})
	var sid: StringName = slots.get(slot_index, &"") as StringName
	if sid != &"":
		return sid
	var cdata := get_class_data(cid)
	if cdata:
		return cdata.default_skill_slot_1 if slot_index == 1 else cdata.default_skill_slot_2
	return &"arcane_bolt" if slot_index == 1 else &"whirlwind_slash"


func get_equipped_active_skill(slot_index: int, class_id: StringName = &"") -> SkillData:
	return get_skill_data(get_equipped_active_skill_id(slot_index, class_id))


func respec_active_class(gold_cost: int = 50, stats_override: CharacterStats = null) -> bool:
	var cid: StringName = active_class_id
	var spent: int = get_spent_skill_points(cid)
	var overrides: Dictionary = socket_overrides_by_class.get(cid, {})
	if spent <= 0 and overrides.is_empty():
		return false

	var stats: CharacterStats = stats_override if stats_override else _get_stats()
	if gold_cost > 0:
		if not stats or not stats.spend_gold(gold_cost):
			return false

	unlocked_nodes_by_class[cid] = []
	socket_overrides_by_class[cid] = {}
	skill_points_spent_per_class[cid] = 0
	var cdata := get_class_data(cid)
	if cdata:
		equipped_active_slots_by_class[cid] = {
			1: cdata.default_skill_slot_1,
			2: cdata.default_skill_slot_2,
		}
	_sync_bonuses_to_stats()
	skill_tree_changed.emit()
	return true


func get_aggregated_bonuses(class_id: StringName = &"") -> Dictionary:
	var cid: StringName = class_id if class_id != &"" else active_class_id
	var cdata := get_class_data(cid)

	var out: Dictionary = {
		"hp": 0,
		"atk": 0,
		"def": 0,
		"speed": 0.0,
		"crit_chance": 0.0,
		"crit_damage_mult": 1.5,
		"stamina": 0.0,
		"stamina_regen_mult": 1.0,
		"attack_speed_mult": 1.0,
		"skill_power": 0,
		"dash_cd_mult": 1.0,
		"dash_stamina_mult": 1.0,
		"skill_cd_mult": 1.0,
		"skill_damage_mult": 1.0,
		"skill_cost_mult": 1.0,
		"combo_damage_mult": 1.0,
		"heavy_damage_mult": 1.0,
		"heavy_radius_bonus": 0.0,
		"aoe_radius_bonus": 0.0,
		"guard_stamina_mult": 1.0,
		"guard_damage_reduction_bonus": 0.0,
		"parry_crit_bonus": 0.0,
		"parry_heal": 0,
		"ambush_crit_bonus": 0.0,
		"arcane_hit_stamina_restore": 0.0,
		"twin_cast_bonus": 0,
		"lifesteal_on_crit_or_kill": 0,
		"gold_mult": 1.0,
		"exp_mult": 1.0,
	}

	if cdata:
		out["hp"] = int(out["hp"]) + cdata.bonus_hp
		out["atk"] = int(out["atk"]) + cdata.bonus_atk
		out["def"] = int(out["def"]) + cdata.bonus_def
		out["speed"] = float(out["speed"]) + cdata.bonus_speed
		out["crit_chance"] = float(out["crit_chance"]) + cdata.bonus_crit_chance
		out["stamina"] = float(out["stamina"]) + cdata.bonus_stamina
		out["stamina_regen_mult"] = float(out["stamina_regen_mult"]) * cdata.stamina_regen_mult
		out["attack_speed_mult"] = float(out["attack_speed_mult"]) * cdata.attack_speed_mult
		out["skill_power"] = int(out["skill_power"]) + cdata.bonus_skill_power

		for nd in cdata.tree_nodes:
			if not nd or not is_node_unlocked(nd.node_id, cid):
				continue
			var eff_sid: StringName = get_node_effective_skill_id(nd.node_id, cid)
			if eff_sid == &"":
				continue
			var sdata := get_skill_data(eff_sid)
			if not sdata or sdata.passive_bonuses.is_empty():
				continue
			_merge_passive_bonuses(out, sdata.passive_bonuses)

	return out


func _merge_passive_bonuses(out: Dictionary, pb: Dictionary) -> void:
	for k in pb.keys():
		var val: Variant = pb[k]
		match str(k):
			"hp", "atk", "def", "skill_power", "parry_heal", "twin_cast_bonus", "lifesteal_on_crit_or_kill":
				out[k] = int(out.get(k, 0)) + int(val)
			"speed", "crit_chance", "stamina", "heavy_radius_bonus", "aoe_radius_bonus", "guard_damage_reduction_bonus", "parry_crit_bonus", "ambush_crit_bonus", "arcane_hit_stamina_restore":
				out[k] = float(out.get(k, 0.0)) + float(val)
			"crit_damage_mult", "stamina_regen_mult", "attack_speed_mult", "skill_damage_mult", "combo_damage_mult", "heavy_damage_mult", "gold_mult", "exp_mult":
				# Additive bonus multipliers stored as deltas e.g. +0.30 -> 1.5 + 0.30 = 1.80
				out[k] = float(out.get(k, 1.0)) + float(val)
			"dash_cd_mult", "dash_stamina_mult", "skill_cd_mult", "skill_cost_mult", "guard_stamina_mult":
				# Reduction multipliers stored as negative deltas e.g. -0.25 -> 1.0 - 0.25 = 0.75 (clamped >= 0.4)
				out[k] = maxf(0.4, float(out.get(k, 1.0)) + float(val))


func _ensure_class_state(cid: StringName) -> void:
	if not unlocked_nodes_by_class.has(cid):
		unlocked_nodes_by_class[cid] = []
	if not socket_overrides_by_class.has(cid):
		socket_overrides_by_class[cid] = {}
	if not skill_points_spent_per_class.has(cid):
		skill_points_spent_per_class[cid] = 0
	if not equipped_active_slots_by_class.has(cid):
		var cdata := get_class_data(cid)
		if cdata:
			equipped_active_slots_by_class[cid] = {
				1: cdata.default_skill_slot_1,
				2: cdata.default_skill_slot_2,
			}
		else:
			equipped_active_slots_by_class[cid] = {1: &"arcane_bolt", 2: &"whirlwind_slash"}


func _sync_bonuses_to_stats() -> void:
	var stats := _get_stats()
	if stats and stats.has_method("set_class_skill_bonuses"):
		stats.set_class_skill_bonuses(get_aggregated_bonuses())


func _get_stats() -> CharacterStats:
	if character_stats and is_instance_valid(character_stats):
		return character_stats
	return CharacterStats.get_default()


func reset_all() -> void:
	active_class_id = &"novice"
	unlocked_classes = [&"novice"]
	learned_book_skills.clear()
	skill_points_total = 0
	skill_points_spent_per_class.clear()
	unlocked_nodes_by_class.clear()
	socket_overrides_by_class.clear()
	equipped_active_slots_by_class.clear()
	_last_synced_level = 1
	_ensure_class_state(&"novice")
	_sync_bonuses_to_stats()
	skill_tree_changed.emit()


func export_save_data() -> Dictionary:
	_sync_sp_with_level()
	var u_classes: Array[String] = []
	for cid in unlocked_classes:
		u_classes.append(String(cid))

	var l_skills: Array[String] = []
	for sid in learned_book_skills:
		l_skills.append(String(sid))

	var spent_map: Dictionary = {}
	for cid in skill_points_spent_per_class.keys():
		spent_map[String(cid)] = int(skill_points_spent_per_class[cid])

	var nodes_map: Dictionary = {}
	for cid in unlocked_nodes_by_class.keys():
		var arr: Array[String] = []
		for nid in unlocked_nodes_by_class[cid]:
			arr.append(String(nid))
		nodes_map[String(cid)] = arr

	var sockets_map: Dictionary = {}
	for cid in socket_overrides_by_class.keys():
		var sm: Dictionary = {}
		var src: Dictionary = socket_overrides_by_class[cid]
		for nid in src.keys():
			sm[String(nid)] = String(src[nid])
		if not sm.is_empty():
			sockets_map[String(cid)] = sm

	var active_slots_map: Dictionary = {}
	for cid in equipped_active_slots_by_class.keys():
		var sl: Dictionary = equipped_active_slots_by_class[cid]
		active_slots_map[String(cid)] = {
			"1": String(sl.get(1, &"")),
			"2": String(sl.get(2, &"")),
		}

	return {
		"active_class_id": String(active_class_id),
		"unlocked_classes": u_classes,
		"learned_book_skills": l_skills,
		"skill_points_total": skill_points_total,
		"skill_points_spent_per_class": spent_map,
		"unlocked_nodes_by_class": nodes_map,
		"socket_overrides_by_class": sockets_map,
		"equipped_active_slots_by_class": active_slots_map,
	}


func import_save_data(data: Dictionary) -> void:
	_load_registries()
	reset_all()
	if data.is_empty():
		_sync_sp_with_level()
		_sync_bonuses_to_stats()
		return

	var raw_classes: Variant = data.get("unlocked_classes", ["novice"])
	if raw_classes is Array:
		for c_str in raw_classes:
			var cid := StringName(str(c_str))
			if get_class_data(cid) != null and not unlocked_classes.has(cid):
				unlocked_classes.append(cid)
				_ensure_class_state(cid)

	var raw_books: Variant = data.get("learned_book_skills", [])
	if raw_books is Array:
		for s_str in raw_books:
			var sid := StringName(str(s_str))
			if get_skill_data(sid) != null and not learned_book_skills.has(sid):
				learned_book_skills.append(sid)

	skill_points_total = maxi(0, int(data.get("skill_points_total", 0)))

	var raw_spent: Variant = data.get("skill_points_spent_per_class", {})
	if raw_spent is Dictionary:
		for c_key in (raw_spent as Dictionary).keys():
			var cid := StringName(str(c_key))
			skill_points_spent_per_class[cid] = maxi(0, int((raw_spent as Dictionary)[c_key]))

	var raw_nodes: Variant = data.get("unlocked_nodes_by_class", {})
	if raw_nodes is Dictionary:
		for c_key in (raw_nodes as Dictionary).keys():
			var cid := StringName(str(c_key))
			var cdata := get_class_data(cid)
			if not cdata:
				continue
			var list: Array = []
			var src: Variant = (raw_nodes as Dictionary)[c_key]
			if src is Array:
				for n_str in src:
					var nid := StringName(str(n_str))
					if cdata.get_node_by_id(nid) != null and not list.has(nid):
						list.append(nid)
			unlocked_nodes_by_class[cid] = list

	var raw_sockets: Variant = data.get("socket_overrides_by_class", {})
	if raw_sockets is Dictionary:
		for c_key in (raw_sockets as Dictionary).keys():
			var cid := StringName(str(c_key))
			var sm: Dictionary = {}
			var src: Variant = (raw_sockets as Dictionary)[c_key]
			if src is Dictionary:
				for n_key in (src as Dictionary).keys():
					var nid := StringName(str(n_key))
					var sid := StringName(str((src as Dictionary)[n_key]))
					if get_skill_data(sid) != null:
						sm[nid] = sid
			socket_overrides_by_class[cid] = sm

	var raw_slots: Variant = data.get("equipped_active_slots_by_class", {})
	if raw_slots is Dictionary:
		for c_key in (raw_slots as Dictionary).keys():
			var cid := StringName(str(c_key))
			_ensure_class_state(cid)
			var src: Variant = (raw_slots as Dictionary)[c_key]
			if src is Dictionary:
				var s1 := StringName(str((src as Dictionary).get("1", "")))
				var s2 := StringName(str((src as Dictionary).get("2", "")))
				if s1 != &"" and get_skill_data(s1) != null:
					equipped_active_slots_by_class[cid][1] = s1
				if s2 != &"" and get_skill_data(s2) != null:
					equipped_active_slots_by_class[cid][2] = s2

	var saved_active := StringName(str(data.get("active_class_id", "novice")))
	if is_class_unlocked(saved_active):
		active_class_id = saved_active
	else:
		active_class_id = &"novice"

	_ensure_class_state(active_class_id)
	_sync_sp_with_level()
	_sync_bonuses_to_stats()
	class_changed.emit(active_class_id)
	skill_tree_changed.emit()
