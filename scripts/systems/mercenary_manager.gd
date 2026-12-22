class_name MercenaryManager
extends Node

## MercenaryManager.gd
## Classic RO AI Party Mercenary Manager for Petualang Untidar.
## Manages 3 unique AI party companions (Sir Aldric, Lyra, Sera), contract recruitment,
## active summoning/resting, passive party auras synced to CharacterStats, and Save/Load.

signal mercenary_recruited(merc_id: StringName)
signal active_mercenary_changed(merc_id: StringName)

const MERC_ORDER: Array[StringName] = [
	&"merc_vanguard",
	&"merc_archer",
	&"merc_cleric",
]

const MERC_CATALOG: Dictionary = {
	&"merc_vanguard": {
		"name": "Sir Aldric",
		"title": "Shield Knight",
		"role": "Tank / Melee Frontliner",
		"contract_id": &"contract_vanguard",
		"sheet": "res://assets/mercenaries/merc_vanguard.png",
		"icon": "res://assets/items/contract_vanguard.png",
		"accent": Color(0.56, 0.80, 1.0, 1.0),
		"aura_bonuses": {"def": 4, "hp": 25},
		"aura_desc": "Aura: +4 DEF & +25 HP • Menyerang melee (<=150px) & Provoke aggro musuh!",
		"obtain_hint": "Beli Kontrak Sir Aldric (140G) di Toko Kantin / Pos Kafra.",
	},
	&"merc_archer": {
		"name": "Lyra",
		"title": "Wind Ranger",
		"role": "Ranged Wind DPS",
		"contract_id": &"contract_archer",
		"sheet": "res://assets/mercenaries/merc_archer.png",
		"icon": "res://assets/items/contract_archer.png",
		"accent": Color(0.48, 0.98, 0.64, 1.0),
		"aura_bonuses": {"crit_chance": 0.08, "speed": 8.0},
		"aura_desc": "Aura: +8% Crit & +8 SPD • Menembak Panah Angin tiap 1.15d (<=200px)!",
		"obtain_hint": "Beli Kontrak Lyra (160G) di Toko Kantin / Pos Kafra.",
	},
	&"merc_cleric": {
		"name": "Sera",
		"title": "High Acolyte",
		"role": "Healer & Holy Support",
		"contract_id": &"contract_cleric",
		"sheet": "res://assets/mercenaries/merc_cleric.png",
		"icon": "res://assets/items/contract_cleric.png",
		"accent": Color(1.0, 0.90, 0.44, 1.0),
		"aura_bonuses": {"stamina_regen_mult": 0.15, "skill_power": 6},
		"aura_desc": "Aura: +15% STA Regen & +6 Skill Pwr • Auto-Heal (+28..45 HP saat <65% HP) & Holy Bolt!",
		"obtain_hint": "Beli Kontrak Sera (180G) di Toko Kantin / Pos Kafra.",
	},
}

const CONTRACT_TO_MERC: Dictionary = {
	&"contract_vanguard": &"merc_vanguard",
	&"contract_archer": &"merc_archer",
	&"contract_cleric": &"merc_cleric",
}

@export var character_stats: CharacterStats

var _owned_mercs: Array[StringName] = []
var _active_merc_id: StringName = &""

static var instance: MercenaryManager = null


func _enter_tree() -> void:
	if instance == null:
		instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	if not character_stats:
		character_stats = CharacterStats.get_default()


static func get_default() -> MercenaryManager:
	return instance


static func get_merc_definition(merc_id: StringName) -> Dictionary:
	return MERC_CATALOG.get(merc_id, {}) as Dictionary


static func is_contract_item(item_id: StringName) -> bool:
	return CONTRACT_TO_MERC.has(item_id)


static func get_merc_id_for_contract(contract_item_id: StringName) -> StringName:
	return CONTRACT_TO_MERC.get(contract_item_id, &"") as StringName


func has_mercenary(merc_id: StringName) -> bool:
	return merc_id in _owned_mercs


func get_owned_mercenaries() -> Array[StringName]:
	return _owned_mercs.duplicate()


func get_active_mercenary_id() -> StringName:
	return _active_merc_id


func recruit_mercenary(merc_id: StringName, auto_summon: bool = true) -> bool:
	if not MERC_CATALOG.has(merc_id):
		return false
	var newly_recruited: bool = false
	if not has_mercenary(merc_id):
		_owned_mercs.append(merc_id)
		newly_recruited = true
		mercenary_recruited.emit(merc_id)
	if auto_summon:
		summon_mercenary(merc_id)
	else:
		sync_bonuses_to_stats()
	_unlock_party_achievement()
	return newly_recruited


func recruit_from_inventory(inv: InventoryManager, slot_index: int) -> Dictionary:
	if not inv or not inv.is_valid_slot(slot_index):
		return {"ok": false, "reason": "invalid_slot"}
	var sd := inv.get_slot_data(slot_index)
	if sd.is_empty() or sd.get("is_empty", true):
		return {"ok": false, "reason": "empty"}
	var item := sd.get("item_data") as ItemData
	if not item or not is_contract_item(item.item_id):
		return {"ok": false, "reason": "not_contract"}
	var mid: StringName = get_merc_id_for_contract(item.item_id)
	if has_mercenary(mid):
		summon_mercenary(mid)
		return {"ok": true, "already_owned": true, "merc_id": mid}
	if not inv.remove_item_from_slot(slot_index, 1):
		return {"ok": false, "reason": "remove_failed"}
	recruit_mercenary(mid, true)
	return {"ok": true, "already_owned": false, "merc_id": mid}


func summon_mercenary(merc_id: StringName) -> bool:
	if not has_mercenary(merc_id):
		return false
	_active_merc_id = merc_id
	sync_bonuses_to_stats()
	active_mercenary_changed.emit(_active_merc_id)
	_unlock_party_achievement()
	return true


func rest_mercenary() -> void:
	if _active_merc_id == &"":
		return
	_active_merc_id = &""
	sync_bonuses_to_stats()
	active_mercenary_changed.emit(&"")


func _unlock_party_achievement() -> void:
	if is_inside_tree():
		var dm := get_node_or_null("/root/DataManager")
		if dm and dm.has_method("unlock_achievement"):
			dm.unlock_achievement(&"party_leader")


func get_active_mercenary_bonuses() -> Dictionary:
	var out: Dictionary = {
		"hp": 0,
		"def": 0,
		"speed": 0.0,
		"crit_chance": 0.0,
		"skill_power": 0,
		"stamina_regen_mult": 0.0,
	}
	if _active_merc_id == &"" or not has_mercenary(_active_merc_id):
		return out
	var def := get_merc_definition(_active_merc_id)
	var aura: Dictionary = def.get("aura_bonuses", {}) as Dictionary
	for k in aura.keys():
		out[k] = aura[k]
	return out


func sync_bonuses_to_stats() -> void:
	var stats := character_stats if character_stats else CharacterStats.get_default()
	if stats and stats.has_method("set_mercenary_bonuses"):
		stats.set_mercenary_bonuses(get_active_mercenary_bonuses(), true)


func export_save_data() -> Dictionary:
	var owned_arr: Array[String] = []
	for mid in _owned_mercs:
		owned_arr.append(String(mid))
	return {
		"owned_mercs": owned_arr,
		"active_merc_id": String(_active_merc_id),
	}


func import_save_data(data: Dictionary) -> void:
	_owned_mercs.clear()
	_active_merc_id = &""
	if not data.is_empty():
		var raw_owned: Variant = data.get("owned_mercs", [])
		if raw_owned is Array:
			for m_val in raw_owned:
				var mid := StringName(str(m_val))
				if MERC_CATALOG.has(mid) and not (mid in _owned_mercs):
					_owned_mercs.append(mid)
		var raw_act := StringName(str(data.get("active_merc_id", "")))
		if raw_act != &"" and raw_act in _owned_mercs:
			_active_merc_id = raw_act
	sync_bonuses_to_stats()
	active_mercenary_changed.emit(_active_merc_id)
