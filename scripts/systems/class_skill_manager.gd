class_name ClassSkillManager
extends Node

## ClassSkillManager.gd
## Toram-style Classless Free-Build Skill Tree, Tree Tome & Grimoire Skill Book engine.
## - 1 Shared SP Pool (starts with 2 SP at Level 1, +2 SP per Level Up + Tome bonuses)
## - 8 Open Base Skill Tree Slots: Attack, Magic, Defense, Agility, Vitality, Battle, Support, Fortune
## - Point-Threshold Unlocks per Tree: Tier 1 = 0 SP, Tier 2 = 3 SP, Tier 3 = 6 SP; Nodes scale Lv.0 -> Lv.5
## - 4 Alternate Secret Tree Tomes (Pyromancer, Cryomancer, Nightblade, Vanguard) can replace
##   compatible base tree slots at any time, automatically refunding all SP spent in that slot!
## - 15 Collectible Skill Books freely swappable into [SWAP] Active/Passive Sockets (preserving node Lv.1..5!)
## - 4 Customizable Active Skill Slots: [R] (1), [V] (2), [1] (3), [2] (4)
## - Dynamic Build Title (Adventurer, Spellblade, Iron Paladin, Fortune Hunter, Grand Freelancer, etc.)
## - 100% Backwards-Compatible Save/Load with automatic migration from Wave 9 & Wave 10 saves.

signal tree_tome_unlocked(tome_id: StringName)
signal tree_slot_replaced(slot_id: StringName, new_tree_id: StringName)
signal skill_learned(skill_id: StringName)
signal node_leveled_up(slot_id: StringName, node_id: StringName, new_level: int)
signal socket_swapped(slot_id: StringName, node_id: StringName, new_skill_id: StringName)
signal active_slot_changed(slot_index: int, skill_id: StringName)
signal build_title_changed(new_title: String)
signal skill_tree_changed

# Legacy signal aliases preserved for clean compatibility
signal class_unlocked(class_id: StringName)
signal class_changed(new_class_id: StringName)

const INITIAL_STARTING_SP: int = 2
const SP_PER_LEVEL: int = 2
const TIER_2_REQUIRED_SP: int = 3
const TIER_3_REQUIRED_SP: int = 6
const MAX_ACTIVE_SLOTS: int = 4

const BASE_TREE_SLOTS: Array[StringName] = [
	&"attack", &"magic", &"defense", &"agility",
	&"vitality", &"battle", &"support", &"luck",
]

const ALTERNATE_TOMES: Array[StringName] = [
	&"tome_pyromancer", &"tome_cryomancer", &"tome_nightblade", &"tome_vanguard",
]

const LEGACY_CLASS_TO_TOME: Dictionary = {
	&"swordsman": &"tome_vanguard",
	&"assassin": &"tome_nightblade",
	&"mage": &"tome_pyromancer",
}

const TREE_RESOURCE_PATHS: Dictionary = {
	# 8 Base Free-Build Trees
	&"attack": "res://resources/classes/tree_attack.tres",
	&"magic": "res://resources/classes/tree_magic.tres",
	&"defense": "res://resources/classes/tree_defense.tres",
	&"agility": "res://resources/classes/tree_agility.tres",
	&"vitality": "res://resources/classes/tree_vitality.tres",
	&"battle": "res://resources/classes/tree_battle.tres",
	&"support": "res://resources/classes/tree_support.tres",
	&"luck": "res://resources/classes/tree_luck.tres",
	# 4 Alternate Secret Tree Tomes
	&"tome_pyromancer": "res://resources/classes/tome_pyromancer.tres",
	&"tome_cryomancer": "res://resources/classes/tome_cryomancer.tres",
	&"tome_nightblade": "res://resources/classes/tome_nightblade.tres",
	&"tome_vanguard": "res://resources/classes/tome_vanguard.tres",
}

const SKILL_RESOURCE_PATHS: Dictionary = {
	# 18 Active Skills (Core + 12 Book Actives)
	&"arcane_bolt": "res://resources/skills/arcane_bolt.tres",
	&"whirlwind_slash": "res://resources/skills/whirlwind_slash.tres",
	&"sword_wave": "res://resources/skills/sword_wave.tres",
	&"shadow_step": "res://resources/skills/shadow_step.tres",
	&"phantom_flurry": "res://resources/skills/phantom_flurry.tres",
	&"arcane_nova": "res://resources/skills/arcane_nova.tres",
	&"flame_cleave": "res://resources/skills/flame_cleave.tres",
	&"aegis_shockwave": "res://resources/skills/aegis_shockwave.tres",
	&"venom_kunai": "res://resources/skills/venom_kunai.tres",
	&"mirage_strike": "res://resources/skills/mirage_strike.tres",
	&"meteor_flare": "res://resources/skills/meteor_flare.tres",
	&"frost_lance": "res://resources/skills/frost_lance.tres",
	&"second_wind": "res://resources/skills/second_wind.tres",
	&"brave_aura": "res://resources/skills/brave_aura.tres",
	&"swift_aura": "res://resources/skills/swift_aura.tres",
	&"barrier_aura": "res://resources/skills/barrier_aura.tres",
	&"lucky_strike": "res://resources/skills/lucky_strike.tres",
	&"execution_slash": "res://resources/skills/execution_slash.tres",
	# 3 Passive Collectible Skill Books
	&"vampiric_edge": "res://resources/skills/vampiric_edge.tres",
	&"overcharge_mastery": "res://resources/skills/overcharge_mastery.tres",
	&"fortune_seeker": "res://resources/skills/fortune_seeker.tres",
	# Tree Passives (Base 8 Trees + 4 Alternate Tomes)
	&"power_strike": "res://resources/skills/power_strike.tres",
	&"blade_mastery": "res://resources/skills/blade_mastery.tres",
	&"titan_cleave": "res://resources/skills/titan_cleave.tres",
	&"spellcraft": "res://resources/skills/spellcraft.tres",
	&"mana_flow": "res://resources/skills/mana_flow.tres",
	&"twin_cast_mastery": "res://resources/skills/twin_cast_mastery.tres",
	&"iron_guard": "res://resources/skills/iron_guard.tres",
	&"shield_stance": "res://resources/skills/shield_stance.tres",
	&"riposte_mastery": "res://resources/skills/riposte_mastery.tres",
	&"fleetfoot": "res://resources/skills/fleetfoot.tres",
	&"quick_hands": "res://resources/skills/quick_hands.tres",
	&"ambush": "res://resources/skills/ambush.tres",
	&"vitality_up": "res://resources/skills/vitality_up.tres",
	&"safe_rest": "res://resources/skills/safe_rest.tres",
	&"iron_will": "res://resources/skills/iron_will.tres",
	&"critical_up": "res://resources/skills/critical_up.tres",
	&"lethal_edge": "res://resources/skills/lethal_edge.tres",
	&"battle_trance": "res://resources/skills/battle_trance.tres",
	&"keen_instinct": "res://resources/skills/keen_instinct.tres",
	&"quick_cast": "res://resources/skills/quick_cast.tres",
	&"arcane_flow": "res://resources/skills/arcane_flow.tres",
	&"golden_touch": "res://resources/skills/golden_touch.tres",
	&"treasure_sense": "res://resources/skills/treasure_sense.tres",
	&"jackpot_mastery": "res://resources/skills/jackpot_mastery.tres",
	&"ember_mastery": "res://resources/skills/ember_mastery.tres",
	&"searing_focus": "res://resources/skills/searing_focus.tres",
	&"frost_mastery": "res://resources/skills/frost_mastery.tres",
	&"chill_flow": "res://resources/skills/chill_flow.tres",
	&"shadow_reflex": "res://resources/skills/shadow_reflex.tres",
	&"venom_mastery": "res://resources/skills/venom_mastery.tres",
	&"lethal_precision": "res://resources/skills/lethal_precision.tres",
	&"vanguard_might": "res://resources/skills/vanguard_might.tres",
	&"unbreakable": "res://resources/skills/unbreakable.tres",
}

const HYBRID_BUILD_TITLES: Dictionary = {
	"attack+magic": "Spellblade",
	"attack+defense": "Royal Knight",
	"attack+agility": "Blade Dancer",
	"attack+vitality": "Juggernaut",
	"attack+battle": "Warlord",
	"attack+support": "Battle Marshal",
	"attack+luck": "Golden Slayer",
	"magic+defense": "Runic Warden",
	"magic+agility": "Astral Trickster",
	"magic+vitality": "Blood Archmage",
	"magic+battle": "Arcane Reaper",
	"magic+support": "Arcane Sage",
	"magic+luck": "Alchemist",
	"defense+agility": "Swashbuckler",
	"defense+vitality": "Iron Paladin",
	"defense+battle": "Dreadnought",
	"defense+support": "Aegis Templar",
	"defense+luck": "Vault Guardian",
	"agility+vitality": "Wind Monk",
	"agility+battle": "Phantom Striker",
	"agility+support": "Wind Bard",
	"agility+luck": "Treasure Rogue",
	"vitality+battle": "Crimson Brawler",
	"vitality+support": "High Cleric",
	"vitality+luck": "Gilded Nomad",
	"battle+support": "Valiant Champion",
	"battle+luck": "High Roller",
	"support+luck": "Oracle of Fortune",
	# Iconic Alternate Tome Hybrids
	"attack+tome_pyromancer": "Inferno Knight",
	"magic+tome_pyromancer": "Solar Archmage",
	"defense+tome_cryomancer": "Glacier Warden",
	"magic+tome_cryomancer": "Frost Archmage",
	"luck+tome_nightblade": "Phantom Thief",
	"battle+tome_nightblade": "Reaper Assassin",
	"vitality+tome_vanguard": "Immortal Vanguard",
	"defense+tome_vanguard": "Fortress Commander",
	"tome_cryomancer+tome_pyromancer": "Elemental Sovereign",
	"tome_nightblade+tome_vanguard": "Eclipse Knight",
}

@export var character_stats: CharacterStats = null

var _trees: Dictionary = {}  # StringName -> ClassData
var _skills: Dictionary = {} # StringName -> SkillData

var active_tree_by_slot: Dictionary = {}      # StringName slot_id -> StringName active tree_id
var unlocked_tomes: Array[StringName] = []    # Array of unlocked Alternate Tree Tome IDs
var learned_book_skills: Array[StringName] = []
var skill_points_total: int = INITIAL_STARTING_SP
var node_levels_by_slot: Dictionary = {}      # slot_id -> { node_id: int (1..5) }
var socket_overrides_by_slot: Dictionary = {} # slot_id -> { node_id: StringName skill_id }
var equipped_active_slots: Dictionary = {
	1: &"arcane_bolt",
	2: &"whirlwind_slash",
	3: &"",
	4: &"",
}
var selected_tree_slot: StringName = &"attack"

var _last_synced_level: int = 1
var _cached_build_title: String = "Adventurer"

static var instance: ClassSkillManager = null


func _enter_tree() -> void:
	if instance == null:
		instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	_load_registries()
	_init_default_slots()
	_connect_stats()
	_sync_bonuses_to_stats()


static func get_default() -> ClassSkillManager:
	return instance


func _init_default_slots() -> void:
	for slot_id in BASE_TREE_SLOTS:
		if not active_tree_by_slot.has(slot_id):
			active_tree_by_slot[slot_id] = slot_id
		if not node_levels_by_slot.has(slot_id):
			node_levels_by_slot[slot_id] = {}
		if not socket_overrides_by_slot.has(slot_id):
			socket_overrides_by_slot[slot_id] = {}
	for i in range(1, MAX_ACTIVE_SLOTS + 1):
		if not equipped_active_slots.has(i):
			equipped_active_slots[i] = &"arcane_bolt" if i == 1 else (&"whirlwind_slash" if i == 2 else &"")


func _load_registries() -> void:
	for sid in SKILL_RESOURCE_PATHS.keys():
		var path: String = String(SKILL_RESOURCE_PATHS[sid])
		if ResourceLoader.exists(path):
			var sres := load(path) as SkillData
			if sres and sres.skill_id != &"":
				_skills[sres.skill_id] = sres
	for tid in TREE_RESOURCE_PATHS.keys():
		var path: String = String(TREE_RESOURCE_PATHS[tid])
		if ResourceLoader.exists(path):
			var tres := load(path) as ClassData
			if tres and tres.class_id != &"":
				_trees[tres.class_id] = tres


func register_tree(tdata: ClassData) -> void:
	if tdata and tdata.class_id != &"":
		_trees[tdata.class_id] = tdata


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
		var gained_levels: int = new_level - _last_synced_level
		_last_synced_level = new_level
		skill_points_total += gained_levels * SP_PER_LEVEL
		skill_tree_changed.emit()


func _sync_sp_with_level() -> void:
	var stats := _get_stats()
	var lvl: int = maxi(1, stats.level) if stats else 1
	_last_synced_level = maxi(_last_synced_level, lvl)
	var min_expected_sp: int = INITIAL_STARTING_SP + maxi(0, lvl - 1) * SP_PER_LEVEL
	if skill_points_total < min_expected_sp:
		skill_points_total = min_expected_sp


func grant_skill_points(amount: int) -> void:
	if amount <= 0:
		return
	skill_points_total += amount
	skill_tree_changed.emit()


# ==============================================================================
# TREE & SKILL LOOKUPS
# ==============================================================================

func get_tree_data(tree_id: StringName) -> ClassData:
	if _trees.is_empty():
		_load_registries()
	return _trees.get(tree_id, null) as ClassData


func get_class_data(tree_id: StringName = &"") -> ClassData:
	var tid: StringName = tree_id if tree_id != &"" else get_active_tree_id_for_slot(selected_tree_slot)
	return get_tree_data(tid)


func get_active_tree_id_for_slot(slot_id: StringName) -> StringName:
	_init_default_slots()
	return active_tree_by_slot.get(slot_id, slot_id) as StringName


func get_slot_tree_data(slot_id: StringName) -> ClassData:
	return get_tree_data(get_active_tree_id_for_slot(slot_id))


func is_slot_using_tome(slot_id: StringName) -> bool:
	return get_active_tree_id_for_slot(slot_id) != slot_id


func get_all_base_trees() -> Array[ClassData]:
	if _trees.is_empty():
		_load_registries()
	var out: Array[ClassData] = []
	for sid in BASE_TREE_SLOTS:
		var td := get_tree_data(sid)
		if td:
			out.append(td)
	return out


func get_all_alternate_tomes() -> Array[ClassData]:
	if _trees.is_empty():
		_load_registries()
	var out: Array[ClassData] = []
	for tid in ALTERNATE_TOMES:
		var td := get_tree_data(tid)
		if td:
			out.append(td)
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


# ==============================================================================
# SP ACCOUNTING & NODE LEVELING (POINT-THRESHOLD TORAM PROGRESSION)
# ==============================================================================

func get_tree_invested_sp(slot_id: StringName) -> int:
	_init_default_slots()
	var lv_map: Dictionary = node_levels_by_slot.get(slot_id, {})
	var total: int = 0
	for v in lv_map.values():
		total += maxi(0, int(v))
	return total


func get_total_spent_sp() -> int:
	var total: int = 0
	for sid in BASE_TREE_SLOTS:
		total += get_tree_invested_sp(sid)
	return total


func get_available_skill_points() -> int:
	_sync_sp_with_level()
	return maxi(0, skill_points_total - get_total_spent_sp())


func get_node_level(slot_id: StringName, node_id: StringName) -> int:
	_init_default_slots()
	var lv_map: Dictionary = node_levels_by_slot.get(slot_id, {})
	return maxi(0, int(lv_map.get(node_id, 0)))


func is_node_unlocked(slot_id: StringName, node_id: StringName) -> bool:
	return get_node_level(slot_id, node_id) >= 1


func get_node_required_tree_sp(node: SkillTreeNodeData) -> int:
	if not node:
		return 0
	if node.required_tree_sp > 0:
		return node.required_tree_sp
	match node.tier:
		2:
			return TIER_2_REQUIRED_SP
		3:
			return TIER_3_REQUIRED_SP
		_:
			return 0


func is_node_tier_unlocked(slot_id: StringName, node: SkillTreeNodeData) -> bool:
	if not node:
		return false
	return get_tree_invested_sp(slot_id) >= get_node_required_tree_sp(node)


func can_invest_node(slot_id: StringName, node_id: StringName) -> bool:
	var tdata := get_slot_tree_data(slot_id)
	if not tdata:
		return false
	var nd := tdata.get_node_by_id(node_id)
	if not nd:
		return false
	if not is_node_tier_unlocked(slot_id, nd):
		return false
	var cur_lv: int = get_node_level(slot_id, node_id)
	if cur_lv >= maxi(1, nd.max_level):
		return false
	return get_available_skill_points() >= maxi(1, nd.sp_cost)


func invest_node(slot_id: StringName, node_id: StringName) -> bool:
	if not can_invest_node(slot_id, node_id):
		return false
	_init_default_slots()
	var lv_map: Dictionary = node_levels_by_slot[slot_id]
	var next_lv: int = maxi(0, int(lv_map.get(node_id, 0))) + 1
	lv_map[node_id] = next_lv

	_sync_bonuses_to_stats()
	_check_build_title_change()
	node_leveled_up.emit(slot_id, node_id, next_lv)
	skill_tree_changed.emit()
	return true


func get_node_effective_skill_id(slot_id: StringName, node_id: StringName) -> StringName:
	_init_default_slots()
	var overrides: Dictionary = socket_overrides_by_slot.get(slot_id, {})
	if overrides.has(node_id):
		return overrides[node_id] as StringName
	var tdata := get_slot_tree_data(slot_id)
	if tdata:
		var nd := tdata.get_node_by_id(node_id)
		if nd:
			return nd.default_skill_id
	return &""


# ==============================================================================
# COLLECTIBLE SKILL BOOKS & [SWAP] SOCKET CUSTOMIZATION
# ==============================================================================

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


func swap_socket_skill(slot_id: StringName, node_id: StringName, new_skill_id: StringName) -> bool:
	var tdata := get_slot_tree_data(slot_id)
	if not tdata:
		return false
	var nd := tdata.get_node_by_id(node_id)
	if not nd or not nd.is_customizable_socket:
		return false
	if get_node_level(slot_id, node_id) < 1:
		return false

	_init_default_slots()
	var overrides: Dictionary = socket_overrides_by_slot[slot_id]
	var prev_skill_id: StringName = get_node_effective_skill_id(slot_id, node_id)

	# Reset back to default socket skill (preserving node level!)
	if new_skill_id == &"" or new_skill_id == nd.default_skill_id:
		overrides.erase(node_id)
		_sync_active_slots_after_socket_swap(prev_skill_id, nd.default_skill_id)
		_sync_bonuses_to_stats()
		socket_swapped.emit(slot_id, node_id, nd.default_skill_id)
		skill_tree_changed.emit()
		return true

	var sdata := get_skill_data(new_skill_id)
	if not sdata:
		return false
	if not is_skill_learned(new_skill_id):
		return false
	if not nd.accepts_skill_category(sdata.skill_category):
		return false

	# Prevent equipping the exact same passive skill twice across any unlocked nodes in all 8 trees
	if sdata.is_passive_skill():
		for other_slot in BASE_TREE_SLOTS:
			var other_td := get_slot_tree_data(other_slot)
			if not other_td:
				continue
			for other_nd in other_td.tree_nodes:
				if not other_nd:
					continue
				if other_slot == slot_id and other_nd.node_id == node_id:
					continue
				if get_node_level(other_slot, other_nd.node_id) >= 1:
					if get_node_effective_skill_id(other_slot, other_nd.node_id) == new_skill_id:
						return false

	overrides[node_id] = new_skill_id
	_sync_active_slots_after_socket_swap(prev_skill_id, new_skill_id)
	_sync_bonuses_to_stats()
	socket_swapped.emit(slot_id, node_id, new_skill_id)
	skill_tree_changed.emit()
	return true


func _sync_active_slots_after_socket_swap(old_sid: StringName, new_sid: StringName) -> void:
	if old_sid == &"" or new_sid == &"":
		return
	var new_s := get_skill_data(new_sid)
	if not new_s or not new_s.is_active_skill():
		return
	for i in range(1, MAX_ACTIVE_SLOTS + 1):
		if equipped_active_slots.get(i, &"") == old_sid:
			equipped_active_slots[i] = new_sid
			active_slot_changed.emit(i, new_sid)
			break


func get_compatible_socket_skills(slot_id: StringName, node_id: StringName) -> Array[SkillData]:
	var tdata := get_slot_tree_data(slot_id)
	var out: Array[SkillData] = []
	if not tdata:
		return out
	var nd := tdata.get_node_by_id(node_id)
	if not nd or not nd.is_customizable_socket:
		return out

	var seen: Dictionary = {}
	if nd.default_skill_id != &"":
		var def_s := get_skill_data(nd.default_skill_id)
		if def_s:
			out.append(def_s)
			seen[def_s.skill_id] = true

	for sid in learned_book_skills:
		if seen.has(sid):
			continue
		var sdata := get_skill_data(sid)
		if sdata and nd.accepts_skill_category(sdata.skill_category):
			out.append(sdata)
			seen[sid] = true
	return out


# ==============================================================================
# ALTERNATE SECRET TREE TOMES (SWAP ANY COMPATIBLE TREE SLOT + AUTO REFUND SP!)
# ==============================================================================

func resolve_tome_id(raw_id: StringName) -> StringName:
	if LEGACY_CLASS_TO_TOME.has(raw_id):
		return LEGACY_CLASS_TO_TOME[raw_id] as StringName
	return raw_id


func is_tome_unlocked(tome_id: StringName) -> bool:
	var tid: StringName = resolve_tome_id(tome_id)
	return unlocked_tomes.has(tid)


func unlock_tome(tome_id: StringName, grant_bonus_sp: bool = true) -> bool:
	var tid: StringName = resolve_tome_id(tome_id)
	var td := get_tree_data(tid)
	if not td or not td.is_alternate_tome:
		return false
	if unlocked_tomes.has(tid):
		return false
	unlocked_tomes.append(tid)
	if grant_bonus_sp:
		skill_points_total += 1
	tree_tome_unlocked.emit(tid)
	class_unlocked.emit(tid)
	skill_tree_changed.emit()
	return true


# Backwards-compatible alias for legacy emblem/test callers
func unlock_class(class_or_tome_id: StringName, _auto_switch: bool = true) -> bool:
	return unlock_tome(class_or_tome_id, true)


func is_class_unlocked(class_or_tome_id: StringName) -> bool:
	var tid: StringName = resolve_tome_id(class_or_tome_id)
	if BASE_TREE_SLOTS.has(tid):
		return true
	return is_tome_unlocked(tid)


func get_compatible_tomes_for_slot(slot_id: StringName, only_unlocked: bool = false) -> Array[ClassData]:
	var out: Array[ClassData] = []
	for tid in ALTERNATE_TOMES:
		if only_unlocked and not is_tome_unlocked(tid):
			continue
		var td := get_tree_data(tid)
		if td and td.can_replace_slot(slot_id):
			out.append(td)
	return out


func find_slot_using_tome(tome_id: StringName) -> StringName:
	var tid: StringName = resolve_tome_id(tome_id)
	for slot_id in BASE_TREE_SLOTS:
		if get_active_tree_id_for_slot(slot_id) == tid:
			return slot_id
	return &""


func replace_slot_tree(slot_id: StringName, new_tree_id: StringName) -> bool:
	if not BASE_TREE_SLOTS.has(slot_id):
		return false
	_init_default_slots()
	var target_id: StringName = resolve_tome_id(new_tree_id)
	if target_id == &"":
		target_id = slot_id
	var cur_id: StringName = get_active_tree_id_for_slot(slot_id)
	if cur_id == target_id:
		return false

	if target_id != slot_id:
		if not is_tome_unlocked(target_id):
			return false
		var td := get_tree_data(target_id)
		if not td or not td.can_replace_slot(slot_id):
			return false
		# Prevent the exact same Tome from occupying 2 slots at once
		var existing_slot := find_slot_using_tome(target_id)
		if existing_slot != &"" and existing_slot != slot_id:
			return false

	# Refund 100% of SP invested in this slot automatically back to shared SP pool!
	node_levels_by_slot[slot_id] = {}
	socket_overrides_by_slot[slot_id] = {}
	active_tree_by_slot[slot_id] = target_id

	_prune_invalid_active_slots()
	_sync_bonuses_to_stats()
	_check_build_title_change()
	tree_slot_replaced.emit(slot_id, target_id)
	class_changed.emit(target_id)
	skill_tree_changed.emit()
	return true


# ==============================================================================
# 4 ACTIVE SKILL SLOTS ([R], [V], [1], [2]) & LEVEL SCALING
# ==============================================================================

func get_skill_effective_level(skill_id: StringName) -> int:
	if skill_id == &"":
		return 0
	var best_lv: int = 0
	for slot_id in BASE_TREE_SLOTS:
		var tdata := get_slot_tree_data(slot_id)
		if not tdata:
			continue
		for nd in tdata.tree_nodes:
			if not nd:
				continue
			var lv: int = get_node_level(slot_id, nd.node_id)
			if lv > 0 and get_node_effective_skill_id(slot_id, nd.node_id) == skill_id:
				best_lv = maxi(best_lv, lv)
	if best_lv > 0:
		return best_lv
	if skill_id == &"arcane_bolt" or skill_id == &"whirlwind_slash" or is_skill_learned(skill_id):
		return 1
	return 0


func get_available_active_skills() -> Array[SkillData]:
	var out: Array[SkillData] = []
	var seen: Dictionary = {}

	# 1. Starter foundational skills always accessible (level scales when invested in trees!)
	for def_id in [&"arcane_bolt", &"whirlwind_slash"]:
		var sd := get_skill_data(def_id)
		if sd and sd.is_active_skill():
			out.append(sd)
			seen[def_id] = true

	# 2. All active skills unlocked (Lv >= 1) across all 8 active trees
	for slot_id in BASE_TREE_SLOTS:
		var tdata := get_slot_tree_data(slot_id)
		if not tdata:
			continue
		for nd in tdata.tree_nodes:
			if not nd or get_node_level(slot_id, nd.node_id) < 1:
				continue
			var eff_id: StringName = get_node_effective_skill_id(slot_id, nd.node_id)
			if eff_id != &"" and not seen.has(eff_id):
				var sd := get_skill_data(eff_id)
				if sd and sd.is_active_skill():
					out.append(sd)
					seen[eff_id] = true

	# 3. Learned active Collectible Skill Books (Lv.1 base, scales Lv.1..5 when placed into [SWAP] Socket!)
	for sid in learned_book_skills:
		if seen.has(sid):
			continue
		var sd := get_skill_data(sid)
		if sd and sd.is_active_skill():
			out.append(sd)
			seen[sid] = true

	return out


func is_active_skill_available(skill_id: StringName) -> bool:
	for sd in get_available_active_skills():
		if sd.skill_id == skill_id:
			return true
	return false


func equip_active_skill(slot_index: int, skill_id: StringName) -> bool:
	if slot_index < 1 or slot_index > MAX_ACTIVE_SLOTS:
		return false
	_init_default_slots()

	if skill_id == &"":
		# Slots 3 & 4 can be cleared freely; Slots 1 & 2 fall back cleanly if cleared
		equipped_active_slots[slot_index] = &""
		active_slot_changed.emit(slot_index, &"")
		skill_tree_changed.emit()
		return true

	if not is_active_skill_available(skill_id):
		return false

	var prev_in_target: StringName = equipped_active_slots.get(slot_index, &"") as StringName
	# If this skill is already assigned to another slot, cleanly swap them!
	for other_idx in range(1, MAX_ACTIVE_SLOTS + 1):
		if other_idx != slot_index and equipped_active_slots.get(other_idx, &"") == skill_id:
			equipped_active_slots[other_idx] = prev_in_target
			active_slot_changed.emit(other_idx, prev_in_target)
			break

	equipped_active_slots[slot_index] = skill_id
	active_slot_changed.emit(slot_index, skill_id)
	skill_tree_changed.emit()
	return true


func get_equipped_active_skill_id(slot_index: int) -> StringName:
	if slot_index < 1 or slot_index > MAX_ACTIVE_SLOTS:
		return &""
	_init_default_slots()
	return equipped_active_slots.get(slot_index, &"") as StringName


func get_equipped_active_skill(slot_index: int) -> SkillData:
	var sid := get_equipped_active_skill_id(slot_index)
	return get_skill_data(sid) if sid != &"" else null


func find_equipped_slot_for_skill(skill_id: StringName) -> int:
	if skill_id == &"":
		return 0
	for i in range(1, MAX_ACTIVE_SLOTS + 1):
		if equipped_active_slots.get(i, &"") == skill_id:
			return i
	return 0


func _prune_invalid_active_slots() -> void:
	for i in range(1, MAX_ACTIVE_SLOTS + 1):
		var sid: StringName = equipped_active_slots.get(i, &"") as StringName
		if sid != &"" and not is_active_skill_available(sid):
			var fallback: StringName = &"arcane_bolt" if i == 1 else (&"whirlwind_slash" if i == 2 else &"")
			if fallback != &"" and find_equipped_slot_for_skill(fallback) != 0:
				fallback = &""
			equipped_active_slots[i] = fallback
			active_slot_changed.emit(i, fallback)


func has_any_invested_skill_in_slot_2() -> bool:
	var s2: StringName = get_equipped_active_skill_id(2)
	if s2 == &"":
		return false
	if s2 != &"whirlwind_slash":
		return true
	# If player invested SP directly into Whirlwind Slash node or has spent >= 3 SP total, unlock [V]!
	return get_skill_effective_level(&"whirlwind_slash") >= 1 and get_total_spent_sp() >= 1 and _is_skill_directly_invested(&"whirlwind_slash")


func _is_skill_directly_invested(skill_id: StringName) -> bool:
	for slot_id in BASE_TREE_SLOTS:
		var tdata := get_slot_tree_data(slot_id)
		if not tdata:
			continue
		for nd in tdata.tree_nodes:
			if nd and get_node_level(slot_id, nd.node_id) >= 1 and get_node_effective_skill_id(slot_id, nd.node_id) == skill_id:
				return true
	return false


# ==============================================================================
# RESPEC ALL 8 TREES (PRESERVES ALL LEARNED SKILL BOOKS & UNLOCKED TOMES)
# ==============================================================================

func respec_all_trees(gold_cost: int = 50, stats_override: CharacterStats = null) -> bool:
	var has_any_override: bool = false
	for slot_id in BASE_TREE_SLOTS:
		var ov: Dictionary = socket_overrides_by_slot.get(slot_id, {})
		if not ov.is_empty():
			has_any_override = true
			break
	if get_total_spent_sp() <= 0 and not has_any_override:
		return false

	var stats: CharacterStats = stats_override if stats_override else _get_stats()
	if gold_cost > 0:
		if not stats or not stats.spend_gold(gold_cost):
			return false

	for slot_id in BASE_TREE_SLOTS:
		node_levels_by_slot[slot_id] = {}
		socket_overrides_by_slot[slot_id] = {}

	_prune_invalid_active_slots()
	_sync_bonuses_to_stats()
	_check_build_title_change()
	skill_tree_changed.emit()
	return true


func respec_active_class(gold_cost: int = 50, stats_override: CharacterStats = null) -> bool:
	return respec_all_trees(gold_cost, stats_override)


# ==============================================================================
# DYNAMIC BUILD TITLE & COLOR (AUTO-DETECTED FROM CROSS-TREE SP ALLOCATION)
# ==============================================================================

func _resolve_gear_archetype_override(ranking: Array[Dictionary]) -> Dictionary:
	var eqm := EquipmentManager.get_default()
	if not eqm:
		return {}
	var active_set: StringName = eqm.get_active_armor_set_id()
	var wep := eqm.get_equipped_item(EquipmentData.EquipmentSlot.WEAPON)
	var w_style: StringName = wep.weapon_style if (wep and wep.weapon_style != &"") else &""
	var dom_slot: StringName = (ranking[0]["slot_id"] as StringName) if not ranking.is_empty() else &""

	if w_style == &"bow":
		if active_set == &"arcane" or dom_slot == &"magic":
			return {"title": "Arcane Archer", "color": Color(0.58, 0.84, 1.0, 1.0)}
		if active_set == &"ranger":
			return {"title": "Wind Ranger", "color": Color(0.46, 0.98, 0.64, 1.0)}
		return {"title": "Ranger", "color": Color(0.50, 0.92, 0.58, 1.0)}
	if w_style == &"greatsword":
		if active_set == &"vanguard":
			return {"title": "Iron Juggernaut", "color": Color(1.0, 0.72, 0.32, 1.0)}
		return {"title": "Greatsword Knight", "color": Color(1.0, 0.62, 0.36, 1.0)}
	if w_style == &"staff" and active_set == &"arcane":
		return {"title": "Archmage", "color": Color(0.56, 0.74, 1.0, 1.0)}
	if w_style == &"dagger" and active_set == &"shadow":
		return {"title": "Shadow Assassin", "color": Color(0.84, 0.48, 1.0, 1.0)}
	if active_set != &"":
		match active_set:
			&"arcane":
				return {"title": "Arcane Weaver", "color": Color(0.56, 0.74, 1.0, 1.0)}
			&"ranger":
				return {"title": "Windrunner", "color": Color(0.46, 0.96, 0.62, 1.0)}
			&"shadow":
				return {"title": "Night Stalker", "color": Color(0.80, 0.50, 1.0, 1.0)}
			&"vanguard":
				return {"title": "Iron Vanguard", "color": Color(1.0, 0.78, 0.36, 1.0)}
	return {}


func get_dynamic_build_title() -> String:
	var ranking := _get_sorted_tree_investments()
	var gear_ov := _resolve_gear_archetype_override(ranking)
	if not gear_ov.is_empty():
		return String(gear_ov["title"])
	if ranking.is_empty():
		return "Adventurer"

	# 3+ balanced trees invested -> Grand Freelancer!
	if ranking.size() >= 3:
		var top1_sp: int = int(ranking[0]["sp"])
		var top3_sp: int = int(ranking[2]["sp"])
		if top3_sp >= 3 and (top1_sp - top3_sp) <= 1:
			return "Grand Freelancer"

	# 2 strong trees -> Iconic Hybrid Title!
	if ranking.size() >= 2:
		var sp1: int = int(ranking[0]["sp"])
		var sp2: int = int(ranking[1]["sp"])
		if sp2 >= 2 and float(sp2) >= float(sp1) * 0.5:
			var t1: String = String(ranking[0]["tree_id"])
			var t2: String = String(ranking[1]["tree_id"])
			var pair_key_a: String = "%s+%s" % [t1, t2]
			var pair_key_b: String = "%s+%s" % [t2, t1]
			if HYBRID_BUILD_TITLES.has(pair_key_a):
				return String(HYBRID_BUILD_TITLES[pair_key_a])
			if HYBRID_BUILD_TITLES.has(pair_key_b):
				return String(HYBRID_BUILD_TITLES[pair_key_b])
			# Fallback using base slot names if an unlisted Tome combo was chosen
			var s1: String = String(ranking[0]["slot_id"])
			var s2: String = String(ranking[1]["slot_id"])
			var sk_a: String = "%s+%s" % [s1, s2]
			var sk_b: String = "%s+%s" % [s2, s1]
			if HYBRID_BUILD_TITLES.has(sk_a):
				return String(HYBRID_BUILD_TITLES[sk_a])
			if HYBRID_BUILD_TITLES.has(sk_b):
				return String(HYBRID_BUILD_TITLES[sk_b])

	var dom_id: StringName = ranking[0]["tree_id"] as StringName
	var td := get_tree_data(dom_id)
	if td and not td.single_build_title.is_empty():
		return td.single_build_title
	return "Adventurer"


func get_dynamic_build_color() -> Color:
	var ranking := _get_sorted_tree_investments()
	var gear_ov := _resolve_gear_archetype_override(ranking)
	if not gear_ov.is_empty():
		return gear_ov["color"] as Color
	if ranking.is_empty():
		return Color(0.80, 0.88, 0.98, 1.0)
	if ranking.size() >= 3 and int(ranking[2]["sp"]) >= 3 and (int(ranking[0]["sp"]) - int(ranking[2]["sp"])) <= 1:
		return Color(1.0, 0.88, 0.40, 1.0)
	var td1 := get_tree_data(ranking[0]["tree_id"] as StringName)
	var c1: Color = td1.accent_color if td1 else Color(0.80, 0.88, 0.98, 1.0)
	if ranking.size() >= 2 and int(ranking[1]["sp"]) >= 2 and float(ranking[1]["sp"]) >= float(ranking[0]["sp"]) * 0.5:
		var td2 := get_tree_data(ranking[1]["tree_id"] as StringName)
		if td2:
			return c1.lerp(td2.accent_color, 0.42)
	return c1


func get_dynamic_build_icon() -> Texture2D:
	var ranking := _get_sorted_tree_investments()
	if not ranking.is_empty():
		var td := get_tree_data(ranking[0]["tree_id"] as StringName)
		if td and td.badge_icon:
			return td.badge_icon
	if ResourceLoader.exists("res://assets/ui/class_novice.png"):
		return load("res://assets/ui/class_novice.png") as Texture2D
	return null


func _get_sorted_tree_investments() -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	for slot_id in BASE_TREE_SLOTS:
		var sp: int = get_tree_invested_sp(slot_id)
		if sp > 0:
			list.append({
				"slot_id": slot_id,
				"tree_id": get_active_tree_id_for_slot(slot_id),
				"sp": sp,
			})
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["sp"]) > int(b["sp"])
	)
	return list


func _check_build_title_change() -> void:
	var new_t: String = get_dynamic_build_title()
	if new_t != _cached_build_title:
		_cached_build_title = new_t
		build_title_changed.emit(new_t)


# ==============================================================================
# CROSS-TREE PASSIVE AGGREGATION (LEVEL SCALING Lv.1 -> Lv.5)
# ==============================================================================

func get_aggregated_bonuses() -> Dictionary:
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
		"drop_rate_bonus": 0.0,
	}

	for slot_id in BASE_TREE_SLOTS:
		var tdata := get_slot_tree_data(slot_id)
		if not tdata:
			continue
		for nd in tdata.tree_nodes:
			if not nd:
				continue
			var lv: int = get_node_level(slot_id, nd.node_id)
			if lv <= 0:
				continue
			var eff_sid: StringName = get_node_effective_skill_id(slot_id, nd.node_id)
			if eff_sid == &"":
				continue
			var sdata := get_skill_data(eff_sid)
			if not sdata or sdata.passive_bonuses.is_empty():
				continue
			_merge_passive_bonuses(out, sdata.passive_bonuses, lv)

	# Safe gameplay balance clamps
	out["crit_chance"] = clampf(float(out["crit_chance"]), 0.0, 0.95)
	out["crit_damage_mult"] = clampf(float(out["crit_damage_mult"]), 1.2, 3.2)
	out["attack_speed_mult"] = clampf(float(out["attack_speed_mult"]), 0.70, 2.0)
	out["guard_damage_reduction_bonus"] = clampf(float(out["guard_damage_reduction_bonus"]), 0.0, 0.25)
	out["drop_rate_bonus"] = clampf(float(out["drop_rate_bonus"]), 0.0, 1.0)
	out["skill_cd_mult"] = clampf(float(out["skill_cd_mult"]), 0.40, 1.0)
	out["skill_cost_mult"] = clampf(float(out["skill_cost_mult"]), 0.45, 1.0)
	out["dash_cd_mult"] = clampf(float(out["dash_cd_mult"]), 0.40, 1.0)
	out["dash_stamina_mult"] = clampf(float(out["dash_stamina_mult"]), 0.45, 1.0)
	out["guard_stamina_mult"] = clampf(float(out["guard_stamina_mult"]), 0.40, 1.0)
	out["twin_cast_bonus"] = clampi(int(out["twin_cast_bonus"]), 0, 2)
	return out


func _merge_passive_bonuses(out: Dictionary, pb: Dictionary, lv: int) -> void:
	var scale_i: int = maxi(1, lv)
	var scale_f: float = float(scale_i)
	for k in pb.keys():
		var val: Variant = pb[k]
		match str(k):
			"hp", "atk", "def", "skill_power", "parry_heal", "lifesteal_on_crit_or_kill":
				out[k] = int(out.get(k, 0)) + int(val) * scale_i
			"twin_cast_bonus":
				# Grants +1 extra projectile at Lv.1..3, +2 at Lv.4..5
				out[k] = int(out.get(k, 0)) + (int(val) + (1 if scale_i >= 4 else 0))
			"speed", "crit_chance", "stamina", "heavy_radius_bonus", "aoe_radius_bonus", "guard_damage_reduction_bonus", "parry_crit_bonus", "ambush_crit_bonus", "arcane_hit_stamina_restore", "drop_rate_bonus":
				out[k] = float(out.get(k, 0.0)) + float(val) * scale_f
			"crit_damage_mult", "stamina_regen_mult", "attack_speed_mult", "skill_damage_mult", "combo_damage_mult", "heavy_damage_mult", "gold_mult", "exp_mult":
				out[k] = float(out.get(k, 1.0)) + float(val) * scale_f
			"dash_cd_mult", "dash_stamina_mult", "skill_cd_mult", "skill_cost_mult", "guard_stamina_mult":
				out[k] = maxf(0.40, float(out.get(k, 1.0)) + float(val) * scale_f)


func _sync_bonuses_to_stats() -> void:
	var stats := _get_stats()
	if stats and stats.has_method("set_class_skill_bonuses"):
		stats.set_class_skill_bonuses(get_aggregated_bonuses())


func _get_stats() -> CharacterStats:
	if character_stats and is_instance_valid(character_stats):
		return character_stats
	return CharacterStats.get_default()


func reset_all() -> void:
	active_tree_by_slot.clear()
	unlocked_tomes.clear()
	learned_book_skills.clear()
	skill_points_total = INITIAL_STARTING_SP
	node_levels_by_slot.clear()
	socket_overrides_by_slot.clear()
	equipped_active_slots = {
		1: &"arcane_bolt",
		2: &"whirlwind_slash",
		3: &"",
		4: &"",
	}
	selected_tree_slot = &"attack"
	_last_synced_level = 1
	_cached_build_title = "Adventurer"
	_init_default_slots()
	_sync_bonuses_to_stats()
	skill_tree_changed.emit()


# ==============================================================================
# SAVE / LOAD & AUTOMATIC WAVE 9 / WAVE 10 MIGRATION
# ==============================================================================

func export_save_data() -> Dictionary:
	_sync_sp_with_level()
	var active_trees_out: Dictionary = {}
	for slot_id in BASE_TREE_SLOTS:
		active_trees_out[String(slot_id)] = String(get_active_tree_id_for_slot(slot_id))

	var tomes_out: Array[String] = []
	for tid in unlocked_tomes:
		tomes_out.append(String(tid))

	var books_out: Array[String] = []
	for sid in learned_book_skills:
		books_out.append(String(sid))

	var levels_out: Dictionary = {}
	for slot_id in BASE_TREE_SLOTS:
		var lm: Dictionary = node_levels_by_slot.get(slot_id, {})
		var clean_lm: Dictionary = {}
		for nid in lm.keys():
			var lv: int = int(lm[nid])
			if lv > 0:
				clean_lm[String(nid)] = lv
		if not clean_lm.is_empty():
			levels_out[String(slot_id)] = clean_lm

	var sockets_out: Dictionary = {}
	for slot_id in BASE_TREE_SLOTS:
		var sm: Dictionary = socket_overrides_by_slot.get(slot_id, {})
		var clean_sm: Dictionary = {}
		for nid in sm.keys():
			var sid: StringName = sm[nid] as StringName
			if sid != &"":
				clean_sm[String(nid)] = String(sid)
		if not clean_sm.is_empty():
			sockets_out[String(slot_id)] = clean_sm

	var slots_out: Dictionary = {}
	for i in range(1, MAX_ACTIVE_SLOTS + 1):
		slots_out[str(i)] = String(equipped_active_slots.get(i, &""))

	return {
		"format": "toram_v2",
		"skill_points_total": skill_points_total,
		"active_tree_by_slot": active_trees_out,
		"unlocked_tomes": tomes_out,
		"learned_book_skills": books_out,
		"node_levels_by_slot": levels_out,
		"socket_overrides_by_slot": sockets_out,
		"equipped_active_slots": slots_out,
	}


func import_save_data(data: Dictionary) -> void:
	_load_registries()
	reset_all()

	# Case 1: Wave 9 legacy save (no "class_skills" dictionary)
	if data.is_empty():
		_sync_sp_with_level()
		_sync_bonuses_to_stats()
		_check_build_title_change()
		skill_tree_changed.emit()
		return

	# Case 2: Wave 10 legacy save migration (format missing -> had unlocked_classes & learned_book_skills)
	if str(data.get("format", "")) != "toram_v2":
		var raw_legacy_books: Variant = data.get("learned_book_skills", [])
		if raw_legacy_books is Array:
			for s_str in raw_legacy_books:
				var sid := StringName(str(s_str))
				if get_skill_data(sid) != null and not learned_book_skills.has(sid):
					learned_book_skills.append(sid)
		var raw_legacy_classes: Variant = data.get("unlocked_classes", [])
		if raw_legacy_classes is Array:
			for c_str in raw_legacy_classes:
				var mapped_tome: StringName = resolve_tome_id(StringName(str(c_str)))
				if ALTERNATE_TOMES.has(mapped_tome) and not unlocked_tomes.has(mapped_tome):
					unlocked_tomes.append(mapped_tome)
		# Grant generous full SP so players migrating from Wave 10 can immediately rebuild freely!
		var old_sp: int = maxi(0, int(data.get("skill_points_total", 0)))
		skill_points_total = maxi(INITIAL_STARTING_SP + old_sp + unlocked_tomes.size(), INITIAL_STARTING_SP)
		_sync_sp_with_level()
		_sync_bonuses_to_stats()
		_check_build_title_change()
		skill_tree_changed.emit()
		return

	# Case 3: Native Wave 11 toram_v2 format
	var raw_tomes: Variant = data.get("unlocked_tomes", [])
	if raw_tomes is Array:
		for t_str in raw_tomes:
			var tid: StringName = resolve_tome_id(StringName(str(t_str)))
			if get_tree_data(tid) != null and not unlocked_tomes.has(tid):
				unlocked_tomes.append(tid)

	var raw_books: Variant = data.get("learned_book_skills", [])
	if raw_books is Array:
		for s_str in raw_books:
			var sid := StringName(str(s_str))
			if get_skill_data(sid) != null and not learned_book_skills.has(sid):
				learned_book_skills.append(sid)

	var raw_active_trees: Variant = data.get("active_tree_by_slot", {})
	if raw_active_trees is Dictionary:
		for slot_key in (raw_active_trees as Dictionary).keys():
			var slot_id := StringName(str(slot_key))
			if not BASE_TREE_SLOTS.has(slot_id):
				continue
			var tid := resolve_tome_id(StringName(str((raw_active_trees as Dictionary)[slot_key])))
			var td := get_tree_data(tid)
			if td and (tid == slot_id or (is_tome_unlocked(tid) and td.can_replace_slot(slot_id))):
				active_tree_by_slot[slot_id] = tid

	skill_points_total = maxi(INITIAL_STARTING_SP, int(data.get("skill_points_total", INITIAL_STARTING_SP)))

	var raw_levels: Variant = data.get("node_levels_by_slot", {})
	if raw_levels is Dictionary:
		for slot_key in (raw_levels as Dictionary).keys():
			var slot_id := StringName(str(slot_key))
			if not BASE_TREE_SLOTS.has(slot_id):
				continue
			var td := get_slot_tree_data(slot_id)
			if not td:
				continue
			var src_map: Variant = (raw_levels as Dictionary)[slot_key]
			if src_map is Dictionary:
				var lm: Dictionary = {}
				for n_key in (src_map as Dictionary).keys():
					var nid := StringName(str(n_key))
					var nd := td.get_node_by_id(nid)
					if nd:
						var lv: int = clampi(int((src_map as Dictionary)[n_key]), 0, maxi(1, nd.max_level))
						if lv > 0:
							lm[nid] = lv
				node_levels_by_slot[slot_id] = lm

	var raw_sockets: Variant = data.get("socket_overrides_by_slot", {})
	if raw_sockets is Dictionary:
		for slot_key in (raw_sockets as Dictionary).keys():
			var slot_id := StringName(str(slot_key))
			if not BASE_TREE_SLOTS.has(slot_id):
				continue
			var td := get_slot_tree_data(slot_id)
			if not td:
				continue
			var src_sm: Variant = (raw_sockets as Dictionary)[slot_key]
			if src_sm is Dictionary:
				var sm: Dictionary = {}
				for n_key in (src_sm as Dictionary).keys():
					var nid := StringName(str(n_key))
					var sid := StringName(str((src_sm as Dictionary)[n_key]))
					var nd := td.get_node_by_id(nid)
					if nd and nd.is_customizable_socket and get_skill_data(sid) != null:
						sm[nid] = sid
				socket_overrides_by_slot[slot_id] = sm

	var raw_slots: Variant = data.get("equipped_active_slots", {})
	if raw_slots is Dictionary:
		for i in range(1, MAX_ACTIVE_SLOTS + 1):
			var sid := StringName(str((raw_slots as Dictionary).get(str(i), "")))
			if sid == &"":
				equipped_active_slots[i] = &""
			elif get_skill_data(sid) != null and is_active_skill_available(sid):
				equipped_active_slots[i] = sid

	_prune_invalid_active_slots()
	_sync_sp_with_level()
	_sync_bonuses_to_stats()
	_check_build_title_change()
	skill_tree_changed.emit()
