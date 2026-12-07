class_name EquipmentManager
extends Node

## EquipmentManager.gd
## Manages player equipment slots (Weapon, Head, Body, Accessory).
## Guarantees atomic equip/unequip swaps, stat recalculations, and modular visual synchronization.

signal equipment_changed(slot: EquipmentData.EquipmentSlot, item_data: EquipmentData)
signal stats_recalculated(bonuses: Dictionary)
signal equipment_upgraded(item_id: StringName, new_level: int)

const MAX_UPGRADE_LEVEL: int = 3

@export var inventory_manager: InventoryManager
@export var character_stats: CharacterStats
@export var modular_visuals: ModularVisuals

var _equipped_items: Dictionary = {} # EquipmentData.EquipmentSlot -> EquipmentData
var _upgrade_levels: Dictionary = {} # StringName (item_id) -> int (1..3)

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


func get_upgrade_stat_bonus(item: EquipmentData, level: int) -> Dictionary:
	var lv: int = clampi(level, 0, MAX_UPGRADE_LEVEL)
	if item == null or lv <= 0:
		return {"attack": 0, "defense": 0, "health": 0, "movement_speed": 0.0}
	match item.equipment_slot:
		EquipmentData.EquipmentSlot.WEAPON:
			return {"attack": lv * 3, "defense": 0, "health": 0, "movement_speed": float(lv) * 2.0}
		EquipmentData.EquipmentSlot.BODY, EquipmentData.EquipmentSlot.HEAD:
			return {"attack": 0, "defense": lv * 2, "health": lv * 15, "movement_speed": 0.0}
		EquipmentData.EquipmentSlot.ACCESSORY:
			return {"attack": lv * 2, "defense": lv, "health": lv * 10, "movement_speed": float(lv) * 2.0}
		_:
			return {"attack": 0, "defense": 0, "health": 0, "movement_speed": 0.0}


func get_total_bonuses() -> Dictionary:
	var total_atk: int = 0
	var total_def: int = 0
	var total_hp: int = 0
	var total_spd: float = 0.0
	var total_crit: float = 0.0
	var total_atk_spd: float = 0.0

	for slot in _equipped_items.keys():
		var item: EquipmentData = _equipped_items[slot]
		if item:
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

	return {
		"attack": total_atk,
		"defense": total_def,
		"health": total_hp,
		"movement_speed": total_spd,
		"crit_chance": total_crit,
		"attack_speed_bonus": total_atk_spd,
	}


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


func recalculate_stats() -> void:
	var stats := _get_stats()
	var bonuses := get_total_bonuses()

	if stats:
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

	# Apply all currently equipped items
	for slot in _equipped_items.keys():
		var equip: EquipmentData = _equipped_items[slot]
		_apply_visual_layer(vis, slot, equip)


func _on_equipment_updated(slot: EquipmentData.EquipmentSlot, item_data: EquipmentData, previous_item: EquipmentData = null) -> void:
	recalculate_stats()

	var vis := modular_visuals
	if not vis and get_parent():
		vis = get_parent().get_node_or_null("ModularVisuals") as ModularVisuals
	if vis:
		_apply_visual_layer(vis, slot, item_data, previous_item)

	equipment_changed.emit(slot, item_data)

	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("equipment_changed"):
		event_bus.equipment_changed.emit(get_slot_string_name(slot), item_data)


func _get_event_bus() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/EventBus")
	return null


func _apply_visual_layer(vis: ModularVisuals, slot: EquipmentData.EquipmentSlot, item_data: EquipmentData, previous_item: EquipmentData = null) -> void:
	if not vis:
		return

	var default_layer := _get_default_layer_for_slot(slot)

	# If there was a previous item with a distinct custom visual layer, restore its default
	if previous_item and previous_item.visual_layer != &"" and previous_item.visual_layer != default_layer:
		if vis.has_layer(previous_item.visual_layer):
			if vis.has_method("restore_default_layer"):
				vis.restore_default_layer(previous_item.visual_layer)
			else:
				vis.set_layer_texture(previous_item.visual_layer, null)
				vis.set_layer_visible(previous_item.visual_layer, false)

	var target_layer := default_layer
	if item_data and item_data.visual_layer != &"":
		target_layer = item_data.visual_layer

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
	return result


func import_save_data(data: Dictionary, item_resolver: Callable) -> void:
	_equipped_items.clear()
	_upgrade_levels.clear()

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

	recalculate_stats()

	var vis := modular_visuals
	if not vis and get_parent():
		vis = get_parent().get_node_or_null("ModularVisuals") as ModularVisuals
	if vis:
		sync_modular_visuals(vis)

	for slot_enum in slot_map.values():
		var eq: EquipmentData = _equipped_items.get(slot_enum, null) as EquipmentData
		equipment_changed.emit(slot_enum, eq)
