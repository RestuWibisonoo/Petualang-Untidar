extends SceneTree

## build_gear_archetype_resources.gd
## Generates all 15 Wave 15 EquipmentData .tres resources (Bow, Greatsword, 4 Armor Sets & 3 Accessories).
## Pure fantasy RPG naming (ZERO "Tidar").

func _init() -> void:
	print("=== Building Wave 15 Gear Archetype Resources ===")
	_build_weapons()
	_build_armor_sets()
	_build_accessories()
	print("=== Wave 15 Gear Archetype Resources built cleanly! ===")
	quit(0)


func _load_tex(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	if err != OK:
		push_error("Failed to save %s (err %d)" % [path, err])
	else:
		print("  Saved: %s" % path)


func _make_equip(cfg: Dictionary) -> EquipmentData:
	var eq := EquipmentData.new()
	eq.item_id = cfg["id"] as StringName
	eq.item_name = String(cfg["name"])
	eq.description = String(cfg["desc"])
	eq.equipment_slot = cfg["slot"] as EquipmentData.EquipmentSlot
	eq.item_type = ItemData.ItemType.WEAPON if eq.equipment_slot == EquipmentData.EquipmentSlot.WEAPON else ItemData.ItemType.ARMOR
	eq.rarity = cfg["rarity"] as ItemData.Rarity
	eq.sell_value = int(cfg.get("sell", 50))
	eq.is_stackable = false
	eq.max_stack = 1
	eq.attack_bonus = int(cfg.get("atk", 0))
	eq.defense_bonus = int(cfg.get("def", 0))
	eq.health_bonus = int(cfg.get("hp", 0))
	eq.movement_speed_bonus = float(cfg.get("spd", 0.0))
	eq.bonus_crit_chance = float(cfg.get("crit", 0.0))
	eq.attack_speed_bonus = float(cfg.get("aspd", 0.0))
	eq.bonus_skill_power = int(cfg.get("spow", 0))
	eq.bonus_stamina = float(cfg.get("sta", 0.0))
	eq.weapon_style = cfg.get("style", &"sword") as StringName
	eq.archetype_tag = cfg.get("arch", &"") as StringName
	eq.armor_set_id = cfg.get("set_id", &"") as StringName
	eq.icon = _load_tex(String(cfg.get("icon", "")))
	eq.visual_layer = cfg.get("vlayer", &"") as StringName
	var vtex_path: String = String(cfg.get("vtex", ""))
	if not vtex_path.is_empty():
		eq.visual_texture = _load_tex(vtex_path)
	return eq


func _build_weapons() -> void:
	var list: Array[Dictionary] = [
		{
			"id": &"hunter_shortbow", "name": "Hunter Shortbow",
			"desc": "Busur pemburu ringan. Serangan dasar menembak anak panah cepat; Heavy [L] melepas 3-Arrow Volley.",
			"slot": EquipmentData.EquipmentSlot.WEAPON, "rarity": ItemData.Rarity.UNCOMMON, "sell": 42,
			"atk": 11, "spd": 6.0, "crit": 0.10, "aspd": 0.10, "style": &"bow", "arch": &"ranger",
			"icon": "res://assets/items/hunter_shortbow.png",
			"vlayer": &"Weapon", "vtex": "res://assets/characters/equipment/hunter_shortbow_sheet.png",
		},
		{
			"id": &"windrunner_longbow", "name": "Windrunner Longbow",
			"desc": "Busur panjang berkah angin kuno dengan akurasi kritikal tinggi dan panah tembus jarak jauh.",
			"slot": EquipmentData.EquipmentSlot.WEAPON, "rarity": ItemData.Rarity.EPIC, "sell": 120,
			"atk": 20, "spd": 12.0, "crit": 0.18, "aspd": 0.16, "style": &"bow", "arch": &"ranger",
			"icon": "res://assets/items/windrunner_longbow.png",
			"vlayer": &"Weapon", "vtex": "res://assets/characters/equipment/windrunner_longbow_sheet.png",
		},
		{
			"id": &"titan_greatsword", "name": "Titan Greatsword",
			"desc": "Pedang besar berat berdaya tebas raksasa (+25% damage, jangkauan lebar & knockback kuat).",
			"slot": EquipmentData.EquipmentSlot.WEAPON, "rarity": ItemData.Rarity.UNCOMMON, "sell": 48,
			"atk": 16, "def": 3, "hp": 25, "style": &"greatsword", "arch": &"heavy",
			"icon": "res://assets/items/titan_greatsword.png",
			"vlayer": &"Weapon", "vtex": "res://assets/characters/equipment/titan_greatsword_sheet.png",
		},
		{
			"id": &"dragonbone_halberd", "name": "Dragonbone Halberd",
			"desc": "Tombak kapak tulang naga kuno dengan ayunan raksasa penghancur barisan musuh.",
			"slot": EquipmentData.EquipmentSlot.WEAPON, "rarity": ItemData.Rarity.EPIC, "sell": 135,
			"atk": 28, "def": 6, "hp": 45, "crit": 0.10, "style": &"greatsword", "arch": &"heavy",
			"icon": "res://assets/items/dragonbone_halberd.png",
			"vlayer": &"Weapon", "vtex": "res://assets/characters/equipment/dragonbone_halberd_sheet.png",
		},
	]
	for cfg in list:
		_save(_make_equip(cfg), "res://resources/equipment/%s.tres" % String(cfg["id"]))


func _build_armor_sets() -> void:
	var list: Array[Dictionary] = [
		{
			"id": &"arcane_hood", "name": "Arcane Hood",
			"desc": "Tudung penyihir safir (Set Arcane Robe 2/2: +12 Skill Power, +25 STA, -15% Skill CD).",
			"slot": EquipmentData.EquipmentSlot.HEAD, "rarity": ItemData.Rarity.RARE, "sell": 55,
			"def": 3, "hp": 15, "spow": 6, "sta": 15.0, "arch": &"mage", "set_id": &"arcane",
			"icon": "res://assets/items/arcane_hood.png",
			"vlayer": &"Headgear", "vtex": "res://assets/characters/equipment/arcane_hood_sheet.png",
		},
		{
			"id": &"arcane_robe", "name": "Arcane Robe",
			"desc": "Jubah sihir berlapis rune (Set Arcane Robe 2/2: +12 Skill Power, +25 STA, -15% Skill CD).",
			"slot": EquipmentData.EquipmentSlot.BODY, "rarity": ItemData.Rarity.RARE, "sell": 70,
			"def": 5, "hp": 25, "spow": 8, "sta": 20.0, "arch": &"mage", "set_id": &"arcane",
			"icon": "res://assets/items/arcane_robe.png",
			"vlayer": &"Armor", "vtex": "res://assets/characters/equipment/arcane_robe_sheet.png",
		},
		{
			"id": &"ranger_hood", "name": "Ranger Hood",
			"desc": "Tudung penjelajah hutan (Set Windrunner 2/2: +22 SPD, +12% Crit, +14% ASPD).",
			"slot": EquipmentData.EquipmentSlot.HEAD, "rarity": ItemData.Rarity.RARE, "sell": 55,
			"def": 3, "hp": 15, "spd": 10.0, "crit": 0.06, "arch": &"ranger", "set_id": &"ranger",
			"icon": "res://assets/items/ranger_hood.png",
			"vlayer": &"Headgear", "vtex": "res://assets/characters/equipment/ranger_hood_sheet.png",
		},
		{
			"id": &"ranger_cloak", "name": "Ranger Cloak",
			"desc": "Jubah pemburu lincah (Set Windrunner 2/2: +22 SPD, +12% Crit, +14% ASPD).",
			"slot": EquipmentData.EquipmentSlot.BODY, "rarity": ItemData.Rarity.RARE, "sell": 70,
			"def": 5, "hp": 25, "spd": 12.0, "aspd": 0.08, "arch": &"ranger", "set_id": &"ranger",
			"icon": "res://assets/items/ranger_cloak.png",
			"vlayer": &"Armor", "vtex": "res://assets/characters/equipment/ranger_cloak_sheet.png",
		},
		{
			"id": &"shadow_mask", "name": "Shadow Mask",
			"desc": "Topeng bayangan pembunuh (Set Shadowstrike 2/2: +15% Crit, +25% Crit DMG, -20% Dash CD).",
			"slot": EquipmentData.EquipmentSlot.HEAD, "rarity": ItemData.Rarity.EPIC, "sell": 95,
			"def": 4, "hp": 20, "crit": 0.08, "aspd": 0.10, "arch": &"assassin", "set_id": &"shadow",
			"icon": "res://assets/items/shadow_mask.png",
			"vlayer": &"Headgear", "vtex": "res://assets/characters/equipment/shadow_mask_sheet.png",
		},
		{
			"id": &"shadow_garb", "name": "Shadow Garb",
			"desc": "Baju tempur gelap gesit (Set Shadowstrike 2/2: +15% Crit, +25% Crit DMG, -20% Dash CD).",
			"slot": EquipmentData.EquipmentSlot.BODY, "rarity": ItemData.Rarity.EPIC, "sell": 115,
			"def": 7, "hp": 30, "spd": 14.0, "crit": 0.08, "arch": &"assassin", "set_id": &"shadow",
			"icon": "res://assets/items/shadow_garb.png",
			"vlayer": &"Armor", "vtex": "res://assets/characters/equipment/shadow_garb_sheet.png",
		},
		{
			"id": &"vanguard_helm", "name": "Vanguard Helm",
			"desc": "Helm baja ksatria garda depan (Set Iron Vanguard 2/2: +75 HP, +10 DEF, +15% Guard).",
			"slot": EquipmentData.EquipmentSlot.HEAD, "rarity": ItemData.Rarity.EPIC, "sell": 95,
			"def": 7, "hp": 40, "arch": &"heavy", "set_id": &"vanguard",
			"icon": "res://assets/items/vanguard_helm.png",
			"vlayer": &"Headgear", "vtex": "res://assets/characters/equipment/vanguard_helm_sheet.png",
		},
		{
			"id": &"vanguard_plate", "name": "Vanguard Plate",
			"desc": "Zirah pelat baja tebal (Set Iron Vanguard 2/2: +75 HP, +10 DEF, +15% Guard).",
			"slot": EquipmentData.EquipmentSlot.BODY, "rarity": ItemData.Rarity.EPIC, "sell": 120,
			"def": 11, "hp": 65, "arch": &"heavy", "set_id": &"vanguard",
			"icon": "res://assets/items/vanguard_plate.png",
			"vlayer": &"Armor", "vtex": "res://assets/characters/equipment/vanguard_plate_sheet.png",
		},
	]
	for cfg in list:
		_save(_make_equip(cfg), "res://resources/equipment/%s.tres" % String(cfg["id"]))


func _build_accessories() -> void:
	var list: Array[Dictionary] = [
		{
			"id": &"mana_crystal_charm", "name": "Mana Crystal Charm",
			"desc": "Kristal sihir murni yang memperkuat daya skill dan kapasitas stamina.",
			"slot": EquipmentData.EquipmentSlot.ACCESSORY, "rarity": ItemData.Rarity.RARE, "sell": 55,
			"spow": 10, "sta": 25.0, "arch": &"mage",
			"icon": "res://assets/items/mana_crystal_charm.png",
		},
		{
			"id": &"feather_boots_charm", "name": "Feather Boots Charm",
			"desc": "Jimat sayap ringan yang meningkatkan kecepatan gerak & kecepatan serang secara drastis.",
			"slot": EquipmentData.EquipmentSlot.ACCESSORY, "rarity": ItemData.Rarity.RARE, "sell": 60,
			"spd": 20.0, "aspd": 0.10, "arch": &"ranger",
			"icon": "res://assets/items/feather_boots_charm.png",
		},
		{
			"id": &"berserker_fang_ring", "name": "Berserker Fang Ring",
			"desc": "Cincin taring kuno pemberi kekuatan serang ganas dan peluang kritikal tinggi.",
			"slot": EquipmentData.EquipmentSlot.ACCESSORY, "rarity": ItemData.Rarity.EPIC, "sell": 95,
			"atk": 8, "hp": 20, "crit": 0.12, "arch": &"heavy",
			"icon": "res://assets/items/berserker_fang_ring.png",
		},
	]
	for cfg in list:
		_save(_make_equip(cfg), "res://resources/equipment/%s.tres" % String(cfg["id"]))
