class_name PetManager
extends Node

## PetManager.gd
## Classic Ragnarok Online Pet Companion Manager for Petualang Untidar.
## Manages 5 collectible pets, Loyalty (0..100), Feeding, Custom Nicknames,
## Taming via Sweet Taming Apple, Passive Aura scaling, Auto-Loot radius, and Save/Load.

signal pet_unlocked(pet_id: StringName)
signal active_pet_changed(pet_id: StringName)
signal pet_loyalty_changed(pet_id: StringName, new_loyalty: int, tier_name: String)
signal pet_fed(pet_id: StringName, food_id: StringName, delta_loyalty: int)
signal pet_nickname_changed(pet_id: StringName, new_nickname: String)

const PET_ORDER: Array[StringName] = [
	&"pet_poring",
	&"pet_hopper",
	&"pet_wolf_pup",
	&"pet_fox_spirit",
	&"pet_golden_scarab",
]

const PET_CATALOG: Dictionary = {
	&"pet_poring": {
		"name": "Pink Poring",
		"species": "Water Slime",
		"egg_id": &"egg_poring",
		"tame_targets": ["poring", "meadow_blob", "slime"],
		"loot_radius": 72.0,
		"combat_assist": false,
		"dig_gold_bonus": 0,
		"sheet": "res://assets/pets/pet_poring.png",
		"icon": "res://assets/items/egg_poring.png",
		"accent": Color(1.0, 0.58, 0.78, 1.0),
		"base_bonuses": {"drop_rate_bonus": 0.15, "gold_mult": 0.15},
		"aura_desc": "+15% Luck Drop & +15% Koin (+22% saat Loyal ★)",
		"obtain_hint": "Beli Poring Egg di Toko/Kafra, atau jinakkan Meadow Blob / Slime.",
	},
	&"pet_hopper": {
		"name": "Fluffy Hopper",
		"species": "Meadow Rabbit",
		"egg_id": &"egg_hopper",
		"tame_targets": ["hopper", "fluffy_hopper"],
		"loot_radius": 68.0,
		"combat_assist": false,
		"dig_gold_bonus": 0,
		"sheet": "res://assets/pets/pet_hopper.png",
		"icon": "res://assets/items/egg_hopper.png",
		"accent": Color(0.96, 0.84, 0.62, 1.0),
		"base_bonuses": {"speed": 12.0, "crit_chance": 0.08},
		"aura_desc": "+12 SPD & +8% Crit (+18 SPD & +12% Crit saat Loyal ★)",
		"obtain_hint": "Beli Hopper Egg di Toko/Kafra, atau jinakkan Fluffy Hopper di Greenwind Plains.",
	},
	&"pet_wolf_pup": {
		"name": "Timber Wolf Pup",
		"species": "Forest Wolf",
		"egg_id": &"egg_wolf_pup",
		"tame_targets": ["wolf", "timber_wolf", "tomb_hound"],
		"loot_radius": 68.0,
		"combat_assist": true,
		"dig_gold_bonus": 0,
		"sheet": "res://assets/pets/pet_wolf_pup.png",
		"icon": "res://assets/items/egg_wolf_pup.png",
		"accent": Color(0.76, 0.86, 0.98, 1.0),
		"base_bonuses": {"atk": 8},
		"aura_desc": "+8 ATK (+12 ATK Loyal ★) + Gigitan Combat Assist tiap 3.5d!",
		"obtain_hint": "Jinakkan Timber Wolf di Moonshade Forest atau drop langka Field MVP.",
	},
	&"pet_fox_spirit": {
		"name": "Moonlight Fox Kit",
		"species": "Arcane Spirit",
		"egg_id": &"egg_fox_spirit",
		"tame_targets": ["ninetail", "fox", "kitsune"],
		"loot_radius": 72.0,
		"combat_assist": false,
		"dig_gold_bonus": 0,
		"sheet": "res://assets/pets/pet_fox_spirit.png",
		"icon": "res://assets/items/egg_fox_spirit.png",
		"accent": Color(0.62, 0.82, 1.0, 1.0),
		"base_bonuses": {"skill_power": 10, "stamina_regen_mult": 0.20},
		"aura_desc": "+10 Skill Pwr & +20% STA Regen (+15 / +30% saat Loyal ★)",
		"obtain_hint": "Jinakkan Ember Nine-Tail di Moonshade Crypt atau drop MVP Kitsune.",
	},
	&"pet_golden_scarab": {
		"name": "Golden Scarab",
		"species": "Desert Guardian",
		"egg_id": &"egg_golden_scarab",
		"tame_targets": ["strider", "scorpion", "sand_strider"],
		"loot_radius": 76.0,
		"combat_assist": false,
		"dig_gold_bonus": 5,
		"sheet": "res://assets/pets/pet_golden_scarab.png",
		"icon": "res://assets/items/egg_golden_scarab.png",
		"accent": Color(1.0, 0.86, 0.34, 1.0),
		"base_bonuses": {"def": 6, "hp": 40},
		"aura_desc": "+6 DEF & +40 HP (+9 DEF & +60 HP Loyal ★) + Gali +5G saat Auto-Loot!",
		"obtain_hint": "Jinakkan Sand Strider di Sunscorch Ruins atau drop MVP Pharaoh/Osiris.",
	},
}

const EGG_TO_PET: Dictionary = {
	&"egg_poring": &"pet_poring",
	&"egg_hopper": &"pet_hopper",
	&"egg_wolf_pup": &"pet_wolf_pup",
	&"egg_fox_spirit": &"pet_fox_spirit",
	&"egg_golden_scarab": &"pet_golden_scarab",
}

const FOOD_LOYALTY_VALUES: Dictionary = {
	&"pet_food": 15,
	&"river_carp": 25,
	&"crystal_trout": 25,
}

@export var character_stats: CharacterStats

var _owned_pets: Array[StringName] = []
var _active_pet_id: StringName = &""
var _loyalty_by_pet: Dictionary = {}   # StringName -> int (0..100)
var _nicknames_by_pet: Dictionary = {} # StringName -> String

static var instance: PetManager = null


func _enter_tree() -> void:
	if instance == null:
		instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	if not character_stats:
		character_stats = CharacterStats.get_default()


static func get_default() -> PetManager:
	return instance


static func get_pet_definition(pet_id: StringName) -> Dictionary:
	return (PET_CATALOG.get(pet_id, {}) as Dictionary)


static func get_pet_id_for_egg(egg_item_id: StringName) -> StringName:
	return EGG_TO_PET.get(egg_item_id, &"") as StringName


static func is_pet_egg_item(item_id: StringName) -> bool:
	return EGG_TO_PET.has(item_id)


static func get_loyalty_tier_info(loyalty: int) -> Dictionary:
	var lv: int = clampi(loyalty, 0, 100)
	if lv >= 90:
		return {"name": "Loyal ★", "mult": 1.50, "color": Color(1.0, 0.88, 0.30, 1.0), "is_loyal": true}
	if lv >= 60:
		return {"name": "Cordial", "mult": 1.25, "color": Color(0.46, 0.98, 0.64, 1.0), "is_loyal": false}
	if lv >= 25:
		return {"name": "Friendly", "mult": 1.00, "color": Color(0.56, 0.88, 1.0, 1.0), "is_loyal": false}
	return {"name": "Shy", "mult": 0.85, "color": Color(0.76, 0.78, 0.86, 1.0), "is_loyal": false}


func has_pet(pet_id: StringName) -> bool:
	return pet_id in _owned_pets


func get_owned_pets() -> Array[StringName]:
	return _owned_pets.duplicate()


func get_active_pet_id() -> StringName:
	return _active_pet_id


func get_pet_loyalty(pet_id: StringName) -> int:
	if not has_pet(pet_id):
		return 0
	return clampi(int(_loyalty_by_pet.get(pet_id, 30)), 0, 100)


func get_pet_nickname(pet_id: StringName) -> String:
	var custom: String = String(_nicknames_by_pet.get(pet_id, "")).strip_edges()
	if not custom.is_empty():
		return custom
	var def := get_pet_definition(pet_id)
	return String(def.get("name", String(pet_id)))


func set_pet_nickname(pet_id: StringName, raw_name: String) -> void:
	if not has_pet(pet_id):
		return
	var cleaned: String = raw_name.strip_edges().substr(0, 16)
	if cleaned.is_empty():
		_nicknames_by_pet.erase(pet_id)
	else:
		_nicknames_by_pet[pet_id] = cleaned
	pet_nickname_changed.emit(pet_id, get_pet_nickname(pet_id))


func unlock_pet(pet_id: StringName, auto_summon: bool = true) -> bool:
	if not PET_CATALOG.has(pet_id):
		return false
	var newly_unlocked: bool = false
	if not has_pet(pet_id):
		_owned_pets.append(pet_id)
		_loyalty_by_pet[pet_id] = 30 # Friendly starter loyalty
		newly_unlocked = true
		pet_unlocked.emit(pet_id)
	if auto_summon and (_active_pet_id == &"" or newly_unlocked):
		summon_pet(pet_id)
	else:
		sync_bonuses_to_stats()
	return newly_unlocked


func hatch_egg_from_inventory(inv: InventoryManager, slot_index: int) -> Dictionary:
	if not inv or not inv.is_valid_slot(slot_index):
		return {"ok": false, "reason": "invalid_slot"}
	var sd := inv.get_slot_data(slot_index)
	if sd.is_empty() or sd.get("is_empty", true):
		return {"ok": false, "reason": "empty"}
	var item := sd.get("item_data") as ItemData
	if not item or not is_pet_egg_item(item.item_id):
		return {"ok": false, "reason": "not_egg"}
	var pet_id: StringName = get_pet_id_for_egg(item.item_id)
	if has_pet(pet_id):
		# Already owned -> grants +20 loyalty bond instead of wasting the egg!
		if not inv.remove_item_from_slot(slot_index, 1):
			return {"ok": false, "reason": "remove_failed"}
		var new_lv: int = add_pet_loyalty(pet_id, 20)
		return {"ok": true, "already_owned": true, "pet_id": pet_id, "loyalty": new_lv}
	if not inv.remove_item_from_slot(slot_index, 1):
		return {"ok": false, "reason": "remove_failed"}
	unlock_pet(pet_id, true)
	return {"ok": true, "already_owned": false, "pet_id": pet_id, "loyalty": get_pet_loyalty(pet_id)}


func summon_pet(pet_id: StringName) -> bool:
	if not has_pet(pet_id):
		return false
	_active_pet_id = pet_id
	sync_bonuses_to_stats()
	active_pet_changed.emit(_active_pet_id)
	return true


func rest_pet() -> void:
	if _active_pet_id == &"":
		return
	_active_pet_id = &""
	sync_bonuses_to_stats()
	active_pet_changed.emit(&"")


func add_pet_loyalty(pet_id: StringName, delta: int) -> int:
	if not has_pet(pet_id) or delta == 0:
		return get_pet_loyalty(pet_id)
	var cur: int = get_pet_loyalty(pet_id)
	var next_lv: int = clampi(cur + delta, 0, 100)
	_loyalty_by_pet[pet_id] = next_lv
	var tier := get_loyalty_tier_info(next_lv)
	pet_loyalty_changed.emit(pet_id, next_lv, String(tier["name"]))
	if pet_id == _active_pet_id:
		sync_bonuses_to_stats()
	if next_lv >= 90 and is_inside_tree():
		var dm := get_node_or_null("/root/DataManager")
		if dm and dm.has_method("unlock_achievement"):
			dm.unlock_achievement(&"best_friend")
	return next_lv


func find_available_pet_food(inv: InventoryManager) -> StringName:
	if not inv:
		return &""
	# Prefer Pet Food first, then caught fish!
	for fid in [&"pet_food", &"river_carp", &"crystal_trout"]:
		if inv.has_item(fid, 1):
			return fid
	return &""


func feed_pet(pet_id: StringName, food_item_id: StringName = &"", inv: InventoryManager = null) -> Dictionary:
	if not has_pet(pet_id):
		return {"ok": false, "reason": "not_owned"}
	var target_inv: InventoryManager = inv if inv else InventoryManager.get_default()
	var fid: StringName = food_item_id
	if fid == &"":
		fid = find_available_pet_food(target_inv)
	if fid == &"" or not FOOD_LOYALTY_VALUES.has(fid):
		return {"ok": false, "reason": "no_food"}
	if target_inv:
		if not target_inv.has_item(fid, 1):
			return {"ok": false, "reason": "no_food"}
		if not target_inv.remove_item(fid, 1):
			return {"ok": false, "reason": "remove_failed"}
	var gain: int = int(FOOD_LOYALTY_VALUES[fid])
	var new_lv: int = add_pet_loyalty(pet_id, gain)
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"pet_happy", 0.04)
	pet_fed.emit(pet_id, fid, gain)
	return {
		"ok": true,
		"pet_id": pet_id,
		"food_id": fid,
		"gain": gain,
		"loyalty": new_lv,
		"tier": String(get_loyalty_tier_info(new_lv)["name"]),
	}


func find_tameable_pet_for_enemy(enemy: BaseEnemy) -> StringName:
	if not enemy or enemy.is_dead:
		return &""
	var eid_str: String = String(enemy.enemy_type_id).to_lower()
	var ename_str: String = enemy.name.to_lower()
	for pid in PET_ORDER:
		var def := get_pet_definition(pid)
		var targets: Array = def.get("tame_targets", []) as Array
		for t in targets:
			var tok: String = String(t).to_lower()
			if tok in eid_str or tok in ename_str:
				return pid
	return &""


func attempt_tame_nearby(player: Node2D, inv: InventoryManager = null, slot_index: int = -1, force_success: bool = false) -> Dictionary:
	if not player or not player.is_inside_tree():
		return {"ok": false, "consumed": false, "reason": "no_player"}
	var best_enemy: BaseEnemy = null
	var best_pet_id: StringName = &""
	var best_dist: float = 120.0
	for node in player.get_tree().get_nodes_in_group(&"enemy"):
		var en := node as BaseEnemy
		if not en or not is_instance_valid(en) or en.is_dead:
			continue
		var d: float = player.global_position.distance_to(en.global_position)
		if d > best_dist:
			continue
		var pid: StringName = find_tameable_pet_for_enemy(en)
		if pid != &"":
			best_dist = d
			best_enemy = en
			best_pet_id = pid

	if best_enemy == null or best_pet_id == &"":
		return {"ok": false, "consumed": false, "reason": "no_target"}

	# Consume 1 taming_treat safely
	var target_inv: InventoryManager = inv if inv else InventoryManager.get_default()
	if target_inv:
		if slot_index >= 0 and target_inv.is_valid_slot(slot_index):
			if not target_inv.remove_item_from_slot(slot_index, 1):
				return {"ok": false, "consumed": false, "reason": "no_item"}
		else:
			if not target_inv.remove_item(&"taming_treat", 1):
				return {"ok": false, "consumed": false, "reason": "no_item"}

	var hp_ratio: float = 1.0
	if best_enemy.health_component and best_enemy.health_component.max_health > 0:
		hp_ratio = float(best_enemy.health_component.current_health) / float(best_enemy.health_component.max_health)
	var chance: float = 0.78 if hp_ratio < 0.60 else 0.48
	var success: bool = force_success or (randf() < chance)

	if success:
		var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		if am and am.has_method("play_sfx_by_id"):
			am.play_sfx_by_id(&"pet_happy", 0.04)
		var already: bool = has_pet(best_pet_id)
		if already:
			var lv := add_pet_loyalty(best_pet_id, 20)
			return {"ok": true, "consumed": true, "pet_id": best_pet_id, "already_owned": true, "loyalty": lv, "target_pos": best_enemy.global_position}
		unlock_pet(best_pet_id, true)
		return {"ok": true, "consumed": true, "pet_id": best_pet_id, "already_owned": false, "loyalty": get_pet_loyalty(best_pet_id), "target_pos": best_enemy.global_position}

	return {"ok": false, "consumed": true, "reason": "escaped", "pet_id": best_pet_id, "target_pos": best_enemy.global_position}


func get_active_pet_loot_radius() -> float:
	if _active_pet_id == &"" or not has_pet(_active_pet_id):
		return 0.0
	return float(get_pet_definition(_active_pet_id).get("loot_radius", 68.0))


func get_active_pet_bonuses() -> Dictionary:
	var out: Dictionary = {
		"hp": 0,
		"atk": 0,
		"def": 0,
		"speed": 0.0,
		"crit_chance": 0.0,
		"skill_power": 0,
		"stamina_regen_mult": 0.0,
		"gold_mult": 0.0,
		"drop_rate_bonus": 0.0,
	}
	if _active_pet_id == &"" or not has_pet(_active_pet_id):
		return out
	var def := get_pet_definition(_active_pet_id)
	var base_b: Dictionary = def.get("base_bonuses", {}) as Dictionary
	var mult: float = float(get_loyalty_tier_info(get_pet_loyalty(_active_pet_id))["mult"])
	for k in base_b.keys():
		var v: Variant = base_b[k]
		match str(k):
			"hp", "atk", "def", "skill_power":
				out[k] = int(round(float(v) * mult))
			"speed", "crit_chance", "stamina_regen_mult", "gold_mult", "drop_rate_bonus":
				out[k] = float(v) * mult
	return out


func sync_bonuses_to_stats() -> void:
	var stats := character_stats if character_stats else CharacterStats.get_default()
	if stats and stats.has_method("set_pet_bonuses"):
		stats.set_pet_bonuses(get_active_pet_bonuses(), true)


func export_save_data() -> Dictionary:
	var owned_arr: Array[String] = []
	for pid in _owned_pets:
		owned_arr.append(String(pid))
	var loy_dict: Dictionary = {}
	for k in _loyalty_by_pet.keys():
		loy_dict[String(k)] = clampi(int(_loyalty_by_pet[k]), 0, 100)
	var nick_dict: Dictionary = {}
	for k in _nicknames_by_pet.keys():
		nick_dict[String(k)] = String(_nicknames_by_pet[k])
	return {
		"owned_pets": owned_arr,
		"active_pet_id": String(_active_pet_id),
		"loyalty_by_pet": loy_dict,
		"nicknames_by_pet": nick_dict,
	}


func import_save_data(data: Dictionary) -> void:
	_owned_pets.clear()
	_active_pet_id = &""
	_loyalty_by_pet.clear()
	_nicknames_by_pet.clear()

	if not data.is_empty():
		var raw_owned: Variant = data.get("owned_pets", [])
		if raw_owned is Array:
			for p_val in raw_owned:
				var pid := StringName(str(p_val))
				if PET_CATALOG.has(pid) and not (pid in _owned_pets):
					_owned_pets.append(pid)
		var raw_loy: Variant = data.get("loyalty_by_pet", {})
		if raw_loy is Dictionary:
			for lk in (raw_loy as Dictionary).keys():
				var pid := StringName(str(lk))
				if pid in _owned_pets:
					_loyalty_by_pet[pid] = clampi(int((raw_loy as Dictionary)[lk]), 0, 100)
		for pid in _owned_pets:
			if not _loyalty_by_pet.has(pid):
				_loyalty_by_pet[pid] = 30
		var raw_nicks: Variant = data.get("nicknames_by_pet", {})
		if raw_nicks is Dictionary:
			for nk in (raw_nicks as Dictionary).keys():
				var pid := StringName(str(nk))
				if pid in _owned_pets:
					var cleaned := str((raw_nicks as Dictionary)[nk]).strip_edges().substr(0, 16)
					if not cleaned.is_empty():
						_nicknames_by_pet[pid] = cleaned
		var raw_act := StringName(str(data.get("active_pet_id", "")))
		if raw_act != &"" and raw_act in _owned_pets:
			_active_pet_id = raw_act

	sync_bonuses_to_stats()
	active_pet_changed.emit(_active_pet_id)
