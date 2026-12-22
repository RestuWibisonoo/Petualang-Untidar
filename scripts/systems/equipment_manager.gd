class_name EquipmentManager
extends Node

## EquipmentManager.gd
## Manages player equipment slots (Weapon, Head, Body, Accessory).
## Guarantees atomic equip/unequip swaps, stat recalculations, and modular visual synchronization.

signal equipment_changed(slot: EquipmentData.EquipmentSlot, item_data: EquipmentData)
signal secondary_weapon_changed(item_data: EquipmentData)
signal extra_accessory_changed(extra_index: int, item_data: EquipmentData)
signal card_changed(slot: EquipmentData.EquipmentSlot, card_data: ItemData)
signal stats_recalculated(bonuses: Dictionary)
signal equipment_upgraded(item_id: StringName, new_level: int)

const MAX_UPGRADE_LEVEL: int = 7
const SAFE_REFINE_LIMIT: int = 4
const EXTRA_ACCESSORY_SLOTS: int = 2 # Total 3 Accessory slots (ACCESSORY + 2 extra)

const ARMOR_SET_DEFINITIONS: Dictionary = {
	&"arcane": {
		"name": "Arcane Robe",
		"summary": "+12 Skill Power, +25 STA, -15% Skill CD",
		"color": Color(0.56, 0.72, 1.0, 1.0),
		"bonuses": {
			"skill_power": 12,
			"stamina": 25.0,
			"skill_cd_mult": -0.15,
			"stamina_regen_mult": 0.20,
		},
	},
	&"ranger": {
		"name": "Windrunner",
		"summary": "+22 SPD, +12% Crit, +14% ASPD",
		"color": Color(0.46, 0.96, 0.62, 1.0),
		"bonuses": {
			"speed": 22.0,
			"crit_chance": 0.12,
			"attack_speed_bonus": 0.14,
		},
	},
	&"shadow": {
		"name": "Shadowstrike",
		"summary": "+15% Crit, +25% Crit DMG, -20% Dash CD",
		"color": Color(0.78, 0.50, 1.0, 1.0),
		"bonuses": {
			"crit_chance": 0.15,
			"crit_damage_mult": 0.25,
			"dash_cd_mult": -0.20,
		},
	},
	&"vanguard": {
		"name": "Iron Vanguard",
		"summary": "+75 HP, +10 DEF, +15% Guard",
		"color": Color(1.0, 0.78, 0.36, 1.0),
		"bonuses": {
			"hp": 75,
			"def": 10,
			"guard_damage_reduction_bonus": 0.15,
		},
	},
}

@export var inventory_manager: InventoryManager
@export var character_stats: CharacterStats
@export var modular_visuals: ModularVisuals

var _equipped_items: Dictionary = {} # EquipmentData.EquipmentSlot -> EquipmentData
var _secondary_weapon: EquipmentData = null # Holstered Weapon Slot 2 ([Tab] quick swap; grants 0 stats until active)
var _extra_accessories: Array[EquipmentData] = [null, null] # Terraria-style Accessory slots #2 & #3
var _upgrade_levels: Dictionary = {} # StringName (item_id) -> int (1..7)
var _socketed_cards: Dictionary = {} # EquipmentData.EquipmentSlot -> ItemData (Monster Card)

static var instance: EquipmentManager = null


func _enter_tree() -> void:
	if instance == null:
		instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	if not inventory_manager:
		inventory_manager = InventoryManager.get_default()
	if not character_stats:
		character_stats = CharacterStats.get_default()


static func get_default() -> EquipmentManager:
	return instance


func get_equipped_item(slot: EquipmentData.EquipmentSlot) -> EquipmentData:
	return _equipped_items.get(slot, null)


func has_equipped(slot: EquipmentData.EquipmentSlot) -> bool:
	return _equipped_items.has(slot) and _equipped_items[slot] != null


func get_all_equipped() -> Dictionary:
	return _equipped_items.duplicate()


func get_item_upgrade_level(item_id: StringName) -> int:
	if item_id == &"":
		return 0
	return clampi(int(_upgrade_levels.get(item_id, 0)), 0, MAX_UPGRADE_LEVEL)


func get_slot_upgrade_level(slot: EquipmentData.EquipmentSlot) -> int:
	var item := get_equipped_item(slot)
	if not item:
		return 0
	return get_item_upgrade_level(item.item_id)


func set_item_upgrade_level(item_id: StringName, level: int) -> void:
	if item_id == &"":
		return
	var clamped: int = clampi(level, 0, MAX_UPGRADE_LEVEL)
	if clamped <= 0:
		_upgrade_levels.erase(item_id)
	else:
		_upgrade_levels[item_id] = clamped
	recalculate_stats()
	equipment_upgraded.emit(item_id, clamped)
	if clamped >= 5 and is_inside_tree():
		var dm := get_node_or_null("/root/DataManager")
		if dm and dm.has_method("unlock_achievement"):
			dm.unlock_achievement(&"over_refiner")


func get_formatted_item_name(item: EquipmentData) -> String:
	if not item:
		return ""
	var lv: int = get_item_upgrade_level(item.item_id)
	return "+%d %s" % [lv, item.item_name] if lv > 0 else item.item_name


func get_upgrade_stat_bonus(item: EquipmentData, level: int) -> Dictionary:
	var lv: int = clampi(level, 0, MAX_UPGRADE_LEVEL)
	if item == null or lv <= 0:
		return {"attack": 0, "defense": 0, "health": 0, "movement_speed": 0.0, "crit_chance": 0.0}
	var over_lv: int = maxi(0, lv - SAFE_REFINE_LIMIT)
	match item.equipment_slot:
		EquipmentData.EquipmentSlot.WEAPON:
			return {
				"attack": lv * 3 + over_lv * 2,
				"defense": 0,
				"health": 0,
				"movement_speed": float(lv) * 2.0,
				"crit_chance": float(over_lv) * 0.025,
			}
		EquipmentData.EquipmentSlot.BODY, EquipmentData.EquipmentSlot.HEAD:
			return {
				"attack": 0,
				"defense": lv * 2 + over_lv,
				"health": lv * 15 + over_lv * 10,
				"movement_speed": 0.0,
				"crit_chance": 0.0,
			}
		EquipmentData.EquipmentSlot.ACCESSORY:
			return {
				"attack": lv * 2 + over_lv,
				"defense": lv,
				"health": lv * 10 + over_lv * 5,
				"movement_speed": float(lv) * 2.0,
				"crit_chance": float(over_lv) * 0.02,
			}
		_:
			return {"attack": 0, "defense": 0, "health": 0, "movement_speed": 0.0, "crit_chance": 0.0}


func get_total_bonuses() -> Dictionary:
	var total_atk: int = 0
	var total_def: int = 0
	var total_hp: int = 0
	var total_spd: float = 0.0
	var total_crit: float = 0.0
	var total_atk_spd: float = 0.0

	var active_items: Array[EquipmentData] = []
	for slot in _equipped_items.keys():
		var item: EquipmentData = _equipped_items[slot] as EquipmentData
		if item:
			active_items.append(item)
	for extra_acc in _extra_accessories:
		if extra_acc:
			active_items.append(extra_acc)

	for item in active_items:
		total_atk += item.attack_bonus
		total_def += item.defense_bonus
		total_hp += item.health_bonus
		total_spd += item.movement_speed_bonus
		total_crit += item.bonus_crit_chance
		total_atk_spd += item.attack_speed_bonus
		var up_lv: int = get_item_upgrade_level(item.item_id)
		if up_lv > 0:
			var up_b := get_upgrade_stat_bonus(item, up_lv)
			total_atk += int(up_b["attack"])
			total_def += int(up_b["defense"])
			total_hp += int(up_b["health"])
			total_spd += float(up_b["movement_speed"])
			total_crit += float(up_b.get("crit_chance", 0.0))

	return {
		"attack": total_atk,
		"defense": total_def,
		"health": total_hp,
		"movement_speed": total_spd,
		"crit_chance": total_crit,
		"attack_speed_bonus": total_atk_spd,
	}


func get_secondary_weapon() -> EquipmentData:
	return _secondary_weapon


func get_extra_accessory(extra_index: int) -> EquipmentData:
	if extra_index < 0 or extra_index >= _extra_accessories.size():
		return null
	return _extra_accessories[extra_index]


func get_all_accessories() -> Array[EquipmentData]:
	var out: Array[EquipmentData] = []
	out.append(get_equipped_item(EquipmentData.EquipmentSlot.ACCESSORY))
	for a in _extra_accessories:
		out.append(a)
	return out


func get_active_armor_set_id() -> StringName:
	var head := get_equipped_item(EquipmentData.EquipmentSlot.HEAD)
	var body := get_equipped_item(EquipmentData.EquipmentSlot.BODY)
	if not head or not body:
		return &""
	if head.armor_set_id == &"" or head.armor_set_id != body.armor_set_id:
		return &""
	if not ARMOR_SET_DEFINITIONS.has(head.armor_set_id):
		return &""
	return head.armor_set_id


func get_active_armor_set_info() -> Dictionary:
	var sid: StringName = get_active_armor_set_id()
	if sid == &"":
		return {}
	var def: Dictionary = ARMOR_SET_DEFINITIONS[sid] as Dictionary
	return {
		"set_id": sid,
		"name": String(def.get("name", String(sid).capitalize())),
		"summary": String(def.get("summary", "")),
		"color": def.get("color", Color(0.56, 0.90, 1.0)) as Color,
		"pieces": 2,
		"bonuses": (def.get("bonuses", {}) as Dictionary).duplicate(),
	}


func get_gear_archetype_bonuses() -> Dictionary:
	var out: Dictionary = {
		"hp": 0,
		"atk": 0,
		"def": 0,
		"speed": 0.0,
		"crit_chance": 0.0,
		"crit_damage_mult": 0.0,
		"attack_speed_bonus": 0.0,
		"stamina": 0.0,
		"stamina_regen_mult": 0.0,
		"skill_power": 0,
		"skill_cd_mult": 0.0,
		"dash_cd_mult": 0.0,
		"guard_damage_reduction_bonus": 0.0,
	}
	# Sum extra item properties (skill_power & stamina) from active gear + 3 accessories
	var active_items: Array[EquipmentData] = []
	for slot in _equipped_items.keys():
		var item: EquipmentData = _equipped_items[slot] as EquipmentData
		if item:
			active_items.append(item)
	for extra_acc in _extra_accessories:
		if extra_acc:
			active_items.append(extra_acc)
	for item in active_items:
		out["skill_power"] = int(out["skill_power"]) + item.bonus_skill_power
		out["stamina"] = float(out["stamina"]) + item.bonus_stamina

	# Add 2-piece Armor Set Bonus if active
	var sid: StringName = get_active_armor_set_id()
	if sid != &"" and ARMOR_SET_DEFINITIONS.has(sid):
		var sb: Dictionary = (ARMOR_SET_DEFINITIONS[sid] as Dictionary).get("bonuses", {}) as Dictionary
		for k in sb.keys():
			var v: Variant = sb[k]
			match str(k):
				"hp", "atk", "def", "skill_power":
					out[k] = int(out.get(k, 0)) + int(v)
				_:
					out[k] = float(out.get(k, 0.0)) + float(v)
	return out


func equip_secondary_weapon_from_inventory(slot_index: int) -> bool:
	var inv := _get_inv()
	if not inv or not inv.is_valid_slot(slot_index):
		return false
	var slot_data := inv.get_slot_data(slot_index)
	if slot_data.is_empty() or slot_data.get("is_empty", true) or not (slot_data.get("item_data") is EquipmentData):
		return false
	var preview := slot_data["item_data"] as EquipmentData
	if preview.equipment_slot != EquipmentData.EquipmentSlot.WEAPON:
		return false
	var old_sec: EquipmentData = _secondary_weapon
	var old_qty: int = 1 if old_sec != null else 0
	var new_sec := inv.replace_slot_item(slot_index, old_sec, old_qty) as EquipmentData
	if not new_sec:
		return false
	_secondary_weapon = new_sec
	secondary_weapon_changed.emit(_secondary_weapon)
	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("equipment_changed"):
		event_bus.equipment_changed.emit(&"secondary_weapon", _secondary_weapon)
	return true


func equip_secondary_weapon_direct(item_data: EquipmentData) -> bool:
	if item_data == null or item_data.equipment_slot != EquipmentData.EquipmentSlot.WEAPON:
		return false
	var inv := _get_inv()
	var old_sec: EquipmentData = _secondary_weapon
	if old_sec != null and inv:
		if not inv.can_fit_item(old_sec, 1):
			return false
		if inv.add_item(old_sec, 1) < 1:
			return false
	_secondary_weapon = item_data
	secondary_weapon_changed.emit(_secondary_weapon)
	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("equipment_changed"):
		event_bus.equipment_changed.emit(&"secondary_weapon", _secondary_weapon)
	return true


func unequip_secondary_weapon_to_inventory() -> bool:
	if _secondary_weapon == null:
		return false
	var inv := _get_inv()
	var old_sec: EquipmentData = _secondary_weapon
	if inv:
		if not inv.can_fit_item(old_sec, 1):
			return false
		if inv.add_item(old_sec, 1) < 1:
			return false
	_secondary_weapon = null
	secondary_weapon_changed.emit(null)
	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("equipment_changed"):
		event_bus.equipment_changed.emit(&"secondary_weapon", null)
	return true


func swap_active_weapon() -> bool:
	var primary := get_equipped_item(EquipmentData.EquipmentSlot.WEAPON)
	var secondary := _secondary_weapon
	if primary == null and secondary == null:
		return false
	if secondary == null:
		return false
	_secondary_weapon = primary
	if secondary != null:
		_equipped_items[EquipmentData.EquipmentSlot.WEAPON] = secondary
	else:
		_equipped_items.erase(EquipmentData.EquipmentSlot.WEAPON)
	_on_equipment_updated(EquipmentData.EquipmentSlot.WEAPON, secondary, primary)
	secondary_weapon_changed.emit(_secondary_weapon)
	return true


func equip_extra_accessory_from_inventory(slot_index: int, extra_index: int) -> bool:
	if extra_index < 0 or extra_index >= _extra_accessories.size():
		return false
	var inv := _get_inv()
	if not inv or not inv.is_valid_slot(slot_index):
		return false
	var slot_data := inv.get_slot_data(slot_index)
	if slot_data.is_empty() or slot_data.get("is_empty", true) or not (slot_data.get("item_data") is EquipmentData):
		return false
	var preview := slot_data["item_data"] as EquipmentData
	if preview.equipment_slot != EquipmentData.EquipmentSlot.ACCESSORY:
		return false
	var old_acc: EquipmentData = _extra_accessories[extra_index]
	var old_qty: int = 1 if old_acc != null else 0
	var new_acc := inv.replace_slot_item(slot_index, old_acc, old_qty) as EquipmentData
	if not new_acc:
		return false
	_extra_accessories[extra_index] = new_acc
	recalculate_stats()
	_sync_extra_accessory_visuals()
	extra_accessory_changed.emit(extra_index, new_acc)
	equipment_changed.emit(EquipmentData.EquipmentSlot.ACCESSORY, get_equipped_item(EquipmentData.EquipmentSlot.ACCESSORY))
	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("equipment_changed"):
		event_bus.equipment_changed.emit(StringName("accessory_%d" % (extra_index + 2)), new_acc)
	return true


func equip_extra_accessory_direct(item_data: EquipmentData, extra_index: int) -> bool:
	if item_data == null or item_data.equipment_slot != EquipmentData.EquipmentSlot.ACCESSORY:
		return false
	if extra_index < 0 or extra_index >= _extra_accessories.size():
		return false
	var inv := _get_inv()
	var old_acc: EquipmentData = _extra_accessories[extra_index]
	if old_acc != null and inv:
		if not inv.can_fit_item(old_acc, 1):
			return false
		if inv.add_item(old_acc, 1) < 1:
			return false
	_extra_accessories[extra_index] = item_data
	recalculate_stats()
	_sync_extra_accessory_visuals()
	extra_accessory_changed.emit(extra_index, item_data)
	equipment_changed.emit(EquipmentData.EquipmentSlot.ACCESSORY, get_equipped_item(EquipmentData.EquipmentSlot.ACCESSORY))
	return true


func unequip_extra_accessory_to_inventory(extra_index: int) -> bool:
	if extra_index < 0 or extra_index >= _extra_accessories.size():
		return false
	var old_acc: EquipmentData = _extra_accessories[extra_index]
	if old_acc == null:
		return false
	var inv := _get_inv()
	if inv:
		if not inv.can_fit_item(old_acc, 1):
			return false
		if inv.add_item(old_acc, 1) < 1:
			return false
	_extra_accessories[extra_index] = null
	recalculate_stats()
	_sync_extra_accessory_visuals()
	extra_accessory_changed.emit(extra_index, null)
	equipment_changed.emit(EquipmentData.EquipmentSlot.ACCESSORY, get_equipped_item(EquipmentData.EquipmentSlot.ACCESSORY))
	return true


func get_equipped_weapon_style() -> StringName:
	var wep := get_equipped_item(EquipmentData.EquipmentSlot.WEAPON)
	if wep and wep.weapon_style != &"":
		return wep.weapon_style
	return &"sword"


## Atomically equips an item from the specified inventory slot.
## Swaps with currently equipped item in-place if one already exists.
func equip_from_inventory(slot_index: int) -> bool:
	var inv := _get_inv()
	if not inv or not inv.is_valid_slot(slot_index):
		return false

	var slot_data := inv.get_slot_data(slot_index)
	if slot_data.is_empty() or slot_data.get("is_empty", true) or not (slot_data.get("item_data") is EquipmentData):
		return false

	var new_equip_preview := slot_data["item_data"] as EquipmentData
	var target_slot := new_equip_preview.equipment_slot

	# Terraria-style 3 Accessory slots: if Slot #1 is filled, auto-fill empty Slot #2 or #3 first!
	if target_slot == EquipmentData.EquipmentSlot.ACCESSORY and has_equipped(EquipmentData.EquipmentSlot.ACCESSORY):
		for extra_idx in range(_extra_accessories.size()):
			if _extra_accessories[extra_idx] == null:
				return equip_extra_accessory_from_inventory(slot_index, extra_idx)

	var old_equip := get_equipped_item(target_slot)
	var old_qty := 1 if old_equip != null else 0

	# Atomic Swap via InventoryManager official mutation API:
	var new_equip := inv.replace_slot_item(slot_index, old_equip, old_qty) as EquipmentData
	if not new_equip:
		return false

	_equipped_items[target_slot] = new_equip
	_on_equipment_updated(target_slot, new_equip, old_equip)
	return true


## Directly equips an item (useful for initial loadout or testing).
## If an old item was equipped, attempts to return it to inventory.
## Rejects atomically if inventory cannot fit the old item.
func equip_item_direct(item_data: EquipmentData) -> bool:
	if item_data == null:
		return false

	var target_slot := item_data.equipment_slot
	if int(target_slot) < 0 or int(target_slot) > 3:
		return false

	# Terraria-style 3 Accessory slots: auto-fill empty Slot #2 or #3 before swapping #1
	if target_slot == EquipmentData.EquipmentSlot.ACCESSORY and has_equipped(EquipmentData.EquipmentSlot.ACCESSORY):
		for extra_idx in range(_extra_accessories.size()):
			if _extra_accessories[extra_idx] == null:
				return equip_extra_accessory_direct(item_data, extra_idx)

	var inv := _get_inv()
	var old_equip := get_equipped_item(target_slot)

	if old_equip != null:
		if inv and not inv.can_fit_item(old_equip, 1):
			# Inventory full: cannot unequip old item safely -> reject
			return false
		if inv:
			var added := inv.add_item(old_equip, 1)
			if added < 1:
				return false

	_equipped_items[target_slot] = item_data
	_on_equipment_updated(target_slot, item_data, old_equip)
	return true


## Atomically unequips an item to inventory.
## Rejects if inventory has no available space (item remains safely equipped).
func unequip_to_inventory(slot: EquipmentData.EquipmentSlot) -> bool:
	if not has_equipped(slot):
		return false

	var inv := _get_inv()
	var old_equip := get_equipped_item(slot)

	if inv:
		if not inv.can_fit_item(old_equip, 1):
			# Inventory full -> reject unequip atomically without losing item
			return false
		var added := inv.add_item(old_equip, 1)
		if added < 1:
			return false

	_equipped_items.erase(slot)
	_on_equipment_updated(slot, null, old_equip)
	return true


## Unequips directly without inventory interaction (for tests or dropping).
func unequip_direct(slot: EquipmentData.EquipmentSlot) -> EquipmentData:
	if not has_equipped(slot):
		return null

	var old_equip := get_equipped_item(slot)
	_equipped_items.erase(slot)
	_on_equipment_updated(slot, null, old_equip)
	return old_equip


func get_socketed_card(slot: EquipmentData.EquipmentSlot) -> ItemData:
	return _socketed_cards.get(slot, null) as ItemData


func has_socketed_card(slot: EquipmentData.EquipmentSlot) -> bool:
	return _socketed_cards.has(slot) and _socketed_cards[slot] != null


func get_all_socketed_cards() -> Dictionary:
	return _socketed_cards.duplicate()


func get_card_bonuses() -> Dictionary:
	var out: Dictionary = {
		"hp": 0,
		"atk": 0,
		"def": 0,
		"speed": 0.0,
		"crit_chance": 0.0,
		"attack_speed_bonus": 0.0,
		"stamina": 0.0,
		"stamina_regen_mult": 0.0,
		"skill_power": 0,
		"skill_damage_mult": 0.0,
		"skill_cd_mult": 0.0,
		"skill_cost_mult": 0.0,
		"guard_damage_reduction_bonus": 0.0,
		"lifesteal_on_crit_or_kill": 0,
		"gold_mult": 0.0,
		"drop_rate_bonus": 0.0,
	}
	for slot in _socketed_cards.keys():
		var card: ItemData = _socketed_cards[slot] as ItemData
		if not card or card.card_bonuses.is_empty():
			continue
		for k in card.card_bonuses.keys():
			var v: Variant = card.card_bonuses[k]
			match str(k):
				"hp", "atk", "def", "skill_power", "lifesteal_on_crit_or_kill":
					out[k] = int(out.get(k, 0)) + int(v)
				"speed", "crit_chance", "attack_speed_bonus", "stamina", "stamina_regen_mult", "skill_damage_mult", "skill_cd_mult", "skill_cost_mult", "guard_damage_reduction_bonus", "gold_mult", "drop_rate_bonus":
					out[k] = float(out.get(k, 0.0)) + float(v)
	return out


func socket_card_from_inventory(slot_index: int) -> bool:
	var inv := _get_inv()
	if not inv or not inv.is_valid_slot(slot_index):
		return false
	var slot_data := inv.get_slot_data(slot_index)
	if slot_data.is_empty() or slot_data.get("is_empty", true):
		return false
	var card := slot_data.get("item_data") as ItemData
	if not card or card.item_type != ItemData.ItemType.MONSTER_CARD:
		return false
	var target_idx: int = clampi(card.card_target_slot, 0, 3)
	var target_slot: EquipmentData.EquipmentSlot = target_idx as EquipmentData.EquipmentSlot
	var old_card := get_socketed_card(target_slot)
	var qty: int = int(slot_data.get("quantity", 1))

	if old_card != null:
		if qty == 1:
			var swapped := inv.replace_slot_item(slot_index, old_card, 1) as ItemData
			if not swapped:
				return false
		else:
			if not inv.can_fit_item(old_card, 1):
				return false
			if not inv.remove_item_from_slot(slot_index, 1):
				return false
			inv.add_item(old_card, 1)
	else:
		if not inv.remove_item_from_slot(slot_index, 1):
			return false

	_socketed_cards[target_slot] = card
	recalculate_stats()
	card_changed.emit(target_slot, card)
	_notify_card_achievement()
	return true


func socket_card_direct(card: ItemData) -> bool:
	if not card or card.item_type != ItemData.ItemType.MONSTER_CARD:
		return false
	var target_slot: EquipmentData.EquipmentSlot = clampi(card.card_target_slot, 0, 3) as EquipmentData.EquipmentSlot
	var old_card := get_socketed_card(target_slot)
	var inv := _get_inv()
	if old_card != null and inv:
		if not inv.can_fit_item(old_card, 1):
			return false
		inv.add_item(old_card, 1)
	_socketed_cards[target_slot] = card
	recalculate_stats()
	card_changed.emit(target_slot, card)
	_notify_card_achievement()
	return true


func unsocket_card_to_inventory(slot: EquipmentData.EquipmentSlot) -> bool:
	if not has_socketed_card(slot):
		return false
	var old_card := get_socketed_card(slot)
	var inv := _get_inv()
	if inv:
		if not inv.can_fit_item(old_card, 1):
			return false
		if inv.add_item(old_card, 1) < 1:
			return false
	_socketed_cards.erase(slot)
	recalculate_stats()
	card_changed.emit(slot, null)
	return true


func _notify_card_achievement() -> void:
	if not is_inside_tree():
		return
	var dm := get_node_or_null("/root/DataManager")
	if dm and dm.has_method("unlock_achievement"):
		dm.unlock_achievement(&"card_collector")


func recalculate_stats() -> void:
	var stats := _get_stats()
	var bonuses := get_total_bonuses()

	if stats:
		if stats.has_method("set_card_bonuses"):
			stats.set_card_bonuses(get_card_bonuses(), false)
		if stats.has_method("set_gear_archetype_bonuses"):
			stats.set_gear_archetype_bonuses(get_gear_archetype_bonuses(), false)
		stats.recalculate(bonuses)

	stats_recalculated.emit(bonuses)


func sync_modular_visuals(vis: ModularVisuals) -> void:
	if not vis:
		return

	# Restore all standard equipment layers to their scene defaults (e.g., UNTIDAR alma mater outfit)
	# before reapplying currently equipped items, clearing any leftover textures from unequipped gear.
	var equipment_layers: Array[StringName] = [
		ModularVisuals.LAYER_WEAPON,
		ModularVisuals.LAYER_HEADGEAR,
		ModularVisuals.LAYER_ARMOR,
		ModularVisuals.LAYER_ACCESSORY_FRONT,
		ModularVisuals.LAYER_ACCESSORY_BACK
	]
	for layer_name in equipment_layers:
		if vis.has_layer(layer_name):
			if vis.has_method("restore_default_layer"):
				vis.restore_default_layer(layer_name)
			else:
				vis.set_layer_texture(layer_name, null)
				vis.set_layer_visible(layer_name, false)

	# Apply all currently equipped items (Weapon, Head, Body)
	for slot in _equipped_items.keys():
		if slot == EquipmentData.EquipmentSlot.ACCESSORY:
			continue
		var equip: EquipmentData = _equipped_items[slot]
		_apply_visual_layer(vis, slot, equip)

	# Apply all 3 Accessory slots (#1 + extra #2 & #3) cleanly across Front & Back layers!
	_apply_all_accessory_visuals(vis)


func _resolve_modular_visuals() -> ModularVisuals:
	var vis := modular_visuals
	if not vis and get_parent():
		vis = get_parent().get_node_or_null("ModularVisuals") as ModularVisuals
	return vis


func _sync_extra_accessory_visuals() -> void:
	var vis := _resolve_modular_visuals()
	if vis:
		_apply_all_accessory_visuals(vis)


func _apply_all_accessory_visuals(vis: ModularVisuals) -> void:
	if not vis:
		return
	for acc_layer in [ModularVisuals.LAYER_ACCESSORY_FRONT, ModularVisuals.LAYER_ACCESSORY_BACK]:
		if vis.has_layer(acc_layer):
			if vis.has_method("restore_default_layer"):
				vis.restore_default_layer(acc_layer)
			else:
				vis.set_layer_texture(acc_layer, null)
				vis.set_layer_visible(acc_layer, false)

	for acc in get_all_accessories():
		if not acc:
			continue
		var target_layer: StringName = ModularVisuals.LAYER_ACCESSORY_FRONT
		if acc.visual_layer != &"":
			target_layer = _normalize_visual_layer(acc.visual_layer)
		if vis.has_layer(target_layer):
			if acc.visual_texture != null:
				vis.set_layer_texture(target_layer, acc.visual_texture)
				vis.set_layer_visible(target_layer, true)
			elif target_layer == ModularVisuals.LAYER_ACCESSORY_FRONT:
				vis.set_layer_visible(target_layer, true)


func _on_equipment_updated(slot: EquipmentData.EquipmentSlot, item_data: EquipmentData, previous_item: EquipmentData = null) -> void:
	recalculate_stats()

	var vis := _resolve_modular_visuals()
	if vis:
		if slot == EquipmentData.EquipmentSlot.ACCESSORY:
			_apply_all_accessory_visuals(vis)
		else:
			_apply_visual_layer(vis, slot, item_data, previous_item)

	equipment_changed.emit(slot, item_data)

	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("equipment_changed"):
		event_bus.equipment_changed.emit(get_slot_string_name(slot), item_data)


func _get_event_bus() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/EventBus")
	return null


func _normalize_visual_layer(layer_name: StringName) -> StringName:
	if layer_name == &"":
		return &""
	match String(layer_name).strip_edges().to_lower():
		"weapon":
			return ModularVisuals.LAYER_WEAPON
		"armor", "body":
			return ModularVisuals.LAYER_ARMOR
		"headgear", "head":
			return ModularVisuals.LAYER_HEADGEAR
		"accessory_front", "accessoryfront", "accessory":
			return ModularVisuals.LAYER_ACCESSORY_FRONT
		"accessory_back", "accessoryback":
			return ModularVisuals.LAYER_ACCESSORY_BACK
		_:
			return layer_name


func _apply_visual_layer(vis: ModularVisuals, slot: EquipmentData.EquipmentSlot, item_data: EquipmentData, previous_item: EquipmentData = null) -> void:
	if not vis:
		return

	var default_layer := _get_default_layer_for_slot(slot)

	# If there was a previous item with a distinct custom visual layer, restore its default
	var prev_layer: StringName = _normalize_visual_layer(previous_item.visual_layer) if previous_item else &""
	if previous_item and prev_layer != &"" and prev_layer != default_layer:
		if vis.has_layer(prev_layer):
			if vis.has_method("restore_default_layer"):
				vis.restore_default_layer(prev_layer)
			else:
				vis.set_layer_texture(prev_layer, null)
				vis.set_layer_visible(prev_layer, false)

	var target_layer := default_layer
	if item_data and item_data.visual_layer != &"":
		target_layer = _normalize_visual_layer(item_data.visual_layer)

	if vis.has_layer(target_layer):
		if item_data != null:
			if item_data.visual_texture != null:
				vis.set_layer_texture(target_layer, item_data.visual_texture)
			vis.set_layer_visible(target_layer, true)
		else:
			if vis.has_method("restore_default_layer"):
				vis.restore_default_layer(target_layer)
			else:
				vis.set_layer_texture(target_layer, null)
				vis.set_layer_visible(target_layer, false)

	# If the new item data used a custom layer different from default, restore default layer cleanly
	if target_layer != default_layer and vis.has_layer(default_layer):
		if vis.has_method("restore_default_layer"):
			vis.restore_default_layer(default_layer)
		else:
			vis.set_layer_texture(default_layer, null)
			vis.set_layer_visible(default_layer, false)


func _get_default_layer_for_slot(slot: EquipmentData.EquipmentSlot) -> StringName:
	match slot:
		EquipmentData.EquipmentSlot.WEAPON:
			return ModularVisuals.LAYER_WEAPON
		EquipmentData.EquipmentSlot.HEAD:
			return ModularVisuals.LAYER_HEADGEAR
		EquipmentData.EquipmentSlot.BODY:
			return ModularVisuals.LAYER_ARMOR
		EquipmentData.EquipmentSlot.ACCESSORY:
			return ModularVisuals.LAYER_ACCESSORY_FRONT
		_:
			return &""


func get_slot_string_name(slot: EquipmentData.EquipmentSlot) -> StringName:
	match slot:
		EquipmentData.EquipmentSlot.WEAPON:
			return &"weapon"
		EquipmentData.EquipmentSlot.HEAD:
			return &"head"
		EquipmentData.EquipmentSlot.BODY:
			return &"body"
		EquipmentData.EquipmentSlot.ACCESSORY:
			return &"accessory"
		_:
			return &"unknown"


func _get_inv() -> InventoryManager:
	if inventory_manager:
		return inventory_manager
	return InventoryManager.get_default()


func _get_stats() -> CharacterStats:
	if character_stats:
		return character_stats
	return CharacterStats.get_default()


func export_save_data() -> Dictionary:
	var result: Dictionary = {}
	for slot in _equipped_items.keys():
		var item: EquipmentData = _equipped_items[slot] as EquipmentData
		if item and item.item_id != &"":
			result[String(get_slot_string_name(slot))] = String(item.item_id)
	if not _upgrade_levels.is_empty():
		var up_dict: Dictionary = {}
		for k in _upgrade_levels.keys():
			var lv: int = clampi(int(_upgrade_levels[k]), 0, MAX_UPGRADE_LEVEL)
			if lv > 0:
				up_dict[String(k)] = lv
		if not up_dict.is_empty():
			result["upgrades"] = up_dict
	if not _socketed_cards.is_empty():
		var card_dict: Dictionary = {}
		for slot in _socketed_cards.keys():
			var c_item: ItemData = _socketed_cards[slot] as ItemData
			if c_item and c_item.item_id != &"":
				card_dict[String(get_slot_string_name(slot))] = String(c_item.item_id)
		if not card_dict.is_empty():
			result["cards"] = card_dict
	if _secondary_weapon and _secondary_weapon.item_id != &"":
		result["secondary_weapon"] = String(_secondary_weapon.item_id)
	var extra_acc_saved: Array[String] = []
	var has_any_extra: bool = false
	for ea in _extra_accessories:
		if ea and ea.item_id != &"":
			extra_acc_saved.append(String(ea.item_id))
			has_any_extra = true
		else:
			extra_acc_saved.append("")
	if has_any_extra:
		result["extra_accessories"] = extra_acc_saved
	return result


func import_save_data(data: Dictionary, item_resolver: Callable) -> void:
	_equipped_items.clear()
	_secondary_weapon = null
	_extra_accessories = [null, null]
	_upgrade_levels.clear()
	_socketed_cards.clear()

	var up_raw: Variant = data.get("upgrades", null)
	if up_raw is Dictionary:
		for uk in (up_raw as Dictionary).keys():
			var lv: int = clampi(int((up_raw as Dictionary)[uk]), 0, MAX_UPGRADE_LEVEL)
			if lv > 0:
				_upgrade_levels[StringName(str(uk))] = lv

	var slot_map: Dictionary = {
		"weapon": EquipmentData.EquipmentSlot.WEAPON,
		"head": EquipmentData.EquipmentSlot.HEAD,
		"body": EquipmentData.EquipmentSlot.BODY,
		"accessory": EquipmentData.EquipmentSlot.ACCESSORY
	}

	if item_resolver.is_valid():
		for slot_key in slot_map.keys():
			if data.has(slot_key):
				var item_id := StringName(str(data[slot_key]))
				var resolved := item_resolver.call(item_id) as EquipmentData
				if resolved:
					var slot_enum: EquipmentData.EquipmentSlot = slot_map[slot_key]
					_equipped_items[slot_enum] = resolved
		var cards_raw: Variant = data.get("cards", null)
		if cards_raw is Dictionary:
			for c_key in slot_map.keys():
				if (cards_raw as Dictionary).has(c_key):
					var c_id := StringName(str((cards_raw as Dictionary)[c_key]))
					var c_res := item_resolver.call(c_id) as ItemData
					if c_res and c_res.item_type == ItemData.ItemType.MONSTER_CARD:
						var c_slot: EquipmentData.EquipmentSlot = slot_map[c_key]
						_socketed_cards[c_slot] = c_res
		if data.has("secondary_weapon"):
			var sec_id := StringName(str(data["secondary_weapon"]))
			if sec_id != &"":
				var sec_res := item_resolver.call(sec_id) as EquipmentData
				if sec_res and sec_res.equipment_slot == EquipmentData.EquipmentSlot.WEAPON:
					_secondary_weapon = sec_res
		var extra_raw: Variant = data.get("extra_accessories", null)
		if extra_raw is Array:
			var arr := extra_raw as Array
			for idx in range(mini(arr.size(), _extra_accessories.size())):
				var aid := StringName(str(arr[idx]))
				if aid != &"":
					var a_res := item_resolver.call(aid) as EquipmentData
					if a_res and a_res.equipment_slot == EquipmentData.EquipmentSlot.ACCESSORY:
						_extra_accessories[idx] = a_res

	recalculate_stats()

	var vis := modular_visuals
	if not vis and get_parent():
		vis = get_parent().get_node_or_null("ModularVisuals") as ModularVisuals
	if vis:
		sync_modular_visuals(vis)

	for slot_enum in slot_map.values():
		var eq: EquipmentData = _equipped_items.get(slot_enum, null) as EquipmentData
		equipment_changed.emit(slot_enum, eq)
		var cd: ItemData = _socketed_cards.get(slot_enum, null) as ItemData
		card_changed.emit(slot_enum, cd)
	secondary_weapon_changed.emit(_secondary_weapon)
	for idx in range(_extra_accessories.size()):
		extra_accessory_changed.emit(idx, _extra_accessories[idx])
