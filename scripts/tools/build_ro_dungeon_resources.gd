extends SceneTree

## build_ro_dungeon_resources.gd
## Deterministic resource builder for Wave 14 (Ragnarok Online Classic Part 2):
## - 3 Elemental Converters (converter_fire, converter_frost, converter_holy)
## - 2 RO Refine Ores (oridecon_shard, elunium_shard)
## - 2 Epic Crafted Equipment (oridecon_claymore, valkyrie_circlet) with 128x128 modular sheets
## - 8 New Monster Cards (bringing total Monster Cards to 20!)
## - 10 Dungeon Monster & MVP Loot Tables
## - 2 RO Dungeon Hunting Quests (quest_ro_crypt, quest_ro_pyramid)
##
## Run via: godot --headless --script scripts/tools/build_ro_dungeon_resources.gd

func _init() -> void:
	_build_converters_and_ores()
	_build_epic_equipment()
	_build_dungeon_cards()
	_build_dungeon_loot_tables()
	_build_dungeon_quests()
	print("[RODungeonResources] All Wave 14 items, ores, gear, 8 cards, 10 loot tables & 2 quests built cleanly!")
	quit(0)


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	if err != OK:
		printerr("[RODungeonResources] FAILED saving %s -> err=%d" % [path, err])


func _load_tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _make_item(id: StringName, nm: String, desc: String, icon_path: String, itype: ItemData.ItemType, rar: ItemData.Rarity, sell_v: int, stackable: bool = true) -> ItemData:
	var it := ItemData.new()
	it.item_id = id
	it.item_name = nm
	it.description = desc
	it.icon = _load_tex(icon_path)
	it.item_type = itype
	it.rarity = rar
	it.sell_value = sell_v
	it.is_stackable = stackable
	it.max_stack = 99 if stackable else 1
	return it


func _build_converters_and_ores() -> void:
	_save(_make_item(
		&"converter_fire", "Fire Converter",
		"Gulungan alkimia RO: melapisi serangan senjata dengan Elemen API selama 90 detik (1.5x vs Earth & Undead!).",
		"res://assets/items/converter_fire.png", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.UNCOMMON, 22
	), "res://resources/items/converter_fire.tres")

	_save(_make_item(
		&"converter_frost", "Frost Converter",
		"Gulungan alkimia RO: melapisi serangan senjata dengan Elemen ES selama 90 detik (1.5x vs Fire!).",
		"res://assets/items/converter_frost.png", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.UNCOMMON, 22
	), "res://resources/items/converter_frost.tres")

	_save(_make_item(
		&"converter_holy", "Holy Scroll",
		"Gulungan suci RO: melapisi serangan senjata dengan Elemen HOLY selama 90 detik (1.35x vs Undead & Water!).",
		"res://assets/items/converter_holy.png", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.RARE, 28
	), "res://resources/items/converter_holy.tres")

	_save(_make_item(
		&"oridecon_shard", "Oridecon Shard",
		"Bijih logam merah-emas langka untuk Over-Refine senjata (+5 s/d +7) & menempa Oridecon Claymore.",
		"res://assets/items/oridecon_shard.png", ItemData.ItemType.MATERIAL, ItemData.Rarity.RARE, 65
	), "res://resources/items/oridecon_shard.tres")

	_save(_make_item(
		&"elunium_shard", "Elunium Shard",
		"Bijih kristal safir langka untuk Over-Refine armor/helm/aksesoris (+5 s/d +7) & menempa Valkyrie Circlet.",
		"res://assets/items/elunium_shard.png", ItemData.ItemType.MATERIAL, ItemData.Rarity.RARE, 65
	), "res://resources/items/elunium_shard.tres")


func _build_epic_equipment() -> void:
	var claymore := EquipmentData.new()
	claymore.item_id = &"oridecon_claymore"
	claymore.item_name = "Oridecon Claymore"
	claymore.description = "Pedang besar ditempa dari Oridecon murni — bilah merah-emas berdaya tebas tinggi."
	claymore.icon = _load_tex("res://assets/items/oridecon_claymore.png")
	claymore.item_type = ItemData.ItemType.WEAPON
	claymore.rarity = ItemData.Rarity.EPIC
	claymore.sell_value = 260
	claymore.is_stackable = false
	claymore.max_stack = 1
	claymore.equipment_slot = EquipmentData.EquipmentSlot.WEAPON
	claymore.weapon_style = &"sword"
	claymore.attack_bonus = 24
	claymore.bonus_crit_chance = 0.12
	claymore.attack_speed_bonus = 0.08
	claymore.visual_layer = &"Weapon"
	claymore.visual_texture = _load_tex("res://assets/characters/equipment/oridecon_claymore_sheet.png")
	_save(claymore, "res://resources/equipment/oridecon_claymore.tres")

	var circlet := EquipmentData.new()
	circlet.item_id = &"valkyrie_circlet"
	circlet.item_name = "Valkyrie Circlet"
	circlet.description = "Mahkota bersayap perak-emas ditempa dari Elunium — simbol petualang penakluk dungeon."
	circlet.icon = _load_tex("res://assets/items/valkyrie_circlet.png")
	circlet.item_type = ItemData.ItemType.ARMOR
	circlet.rarity = ItemData.Rarity.EPIC
	circlet.sell_value = 240
	circlet.is_stackable = false
	circlet.max_stack = 1
	circlet.equipment_slot = EquipmentData.EquipmentSlot.HEAD
	circlet.defense_bonus = 7
	circlet.health_bonus = 40
	circlet.movement_speed_bonus = 12.0
	circlet.bonus_crit_chance = 0.06
	circlet.visual_layer = &"Headgear"
	circlet.visual_texture = _load_tex("res://assets/characters/equipment/valkyrie_circlet_sheet.png")
	_save(circlet, "res://resources/equipment/valkyrie_circlet.tres")


func _build_dungeon_cards() -> void:
	# target_slot: 0=WEAPON, 1=HEAD, 2=BODY, 3=ACCESSORY
	var card_specs: Array[Dictionary] = [
		{
			"id": &"card_crypt_zombie", "name": "Crypt Zombie Card", "slot": 2, "mvp": false, "rar": ItemData.Rarity.RARE, "sell": 110,
			"desc": "Kartu Zombi Kuil: +35 HP, +3 DEF & +2 HP Lifesteal saat Crit/Kill.",
			"bonuses": {"hp": 35, "def": 3, "lifesteal_on_crit_or_kill": 2},
		},
		{
			"id": &"card_bone_archer", "name": "Bone Archer Card", "slot": 0, "mvp": false, "rar": ItemData.Rarity.RARE, "sell": 120,
			"desc": "Kartu Pemanah Tengkorak: +7 ATK, +7% Crit & +6% Attack Speed.",
			"bonuses": {"atk": 7, "crit_chance": 0.07, "attack_speed_bonus": 0.06},
		},
		{
			"id": &"card_phantom_wisp", "name": "Phantom Wisp Card", "slot": 1, "mvp": false, "rar": ItemData.Rarity.RARE, "sell": 125,
			"desc": "Kartu Roh Kuil: +18 Max Stamina, +20% Regen STA & -10% Biaya Skill.",
			"bonuses": {"stamina": 18.0, "stamina_regen_mult": 0.20, "skill_cost_mult": -0.10},
		},
		{
			"id": &"card_ember_ninetail", "name": "Ember Nine-Tail Card", "slot": 3, "mvp": false, "rar": ItemData.Rarity.RARE, "sell": 135,
			"desc": "Kartu Rubah Api: +14 SPD, +5 Skill Power & +8% Skill DMG.",
			"bonuses": {"speed": 14.0, "skill_power": 5, "skill_damage_mult": 0.08},
		},
		{
			"id": &"card_empress_kitsune_mvp", "name": "Empress Kitsune Card", "slot": 1, "mvp": true, "rar": ItemData.Rarity.LEGENDARY, "sell": 440,
			"desc": "[MVP CARD] Ratu Moonshade Crypt: +10 Skill Power, +15% Skill DMG, -15% Skill CD & +16 SPD!",
			"bonuses": {"skill_power": 10, "skill_damage_mult": 0.15, "skill_cd_mult": -0.15, "speed": 16.0},
		},
		{
			"id": &"card_tomb_hound", "name": "Tomb Hound Card", "slot": 3, "mvp": false, "rar": ItemData.Rarity.RARE, "sell": 140,
			"desc": "Kartu Anjing Piramida: +12% Attack Speed, +8% Crit & +12 SPD.",
			"bonuses": {"attack_speed_bonus": 0.12, "crit_chance": 0.08, "speed": 12.0},
		},
		{
			"id": &"card_obsidian_minotaur", "name": "Obsidian Minotaur Card", "slot": 0, "mvp": false, "rar": ItemData.Rarity.EPIC, "sell": 180,
			"desc": "Kartu Minotaur Api: +11 ATK, +30 HP & +4% Crit Chance.",
			"bonuses": {"atk": 11, "hp": 30, "crit_chance": 0.04},
		},
		{
			"id": &"card_sovereign_osiris_mvp", "name": "Sovereign Osiris Card", "slot": 2, "mvp": true, "rar": ItemData.Rarity.LEGENDARY, "sell": 550,
			"desc": "[MVP CARD] Penguasa Sunscorch Pyramid: +70 HP, +8 ATK, +6 DEF, +4 Lifesteal & +20% Drop Rate!",
			"bonuses": {"hp": 70, "atk": 8, "def": 6, "lifesteal_on_crit_or_kill": 4, "drop_rate_bonus": 0.20},
		},
	]

	for cs in card_specs:
		var cid: StringName = cs["id"] as StringName
		var card := _make_item(
			cid, String(cs["name"]), String(cs["desc"]),
			"res://assets/items/%s.png" % String(cid),
			ItemData.ItemType.MONSTER_CARD, cs["rar"] as ItemData.Rarity, int(cs["sell"]), true
		)
		card.card_target_slot = int(cs["slot"])
		card.card_bonuses = (cs["bonuses"] as Dictionary).duplicate()
		card.is_mvp_card = bool(cs["mvp"])
		_save(card, "res://resources/items/%s.tres" % String(cid))


func _make_drop(item_path: String, chance: float, min_q: int = 1, max_q: int = 1) -> LootDropEntry:
	var e := LootDropEntry.new()
	e.item_data = load(item_path) as ItemData
	e.drop_chance = chance
	e.min_quantity = min_q
	e.max_quantity = max_q
	return e


func _make_loot_table(tid: StringName, entries: Array[LootDropEntry]) -> LootTable:
	var lt := LootTable.new()
	lt.table_id = tid
	lt.entries = entries
	return lt


func _build_dungeon_loot_tables() -> void:
	var tables: Dictionary = {
		"ro_crypt_zombie_loot": [
			_make_drop("res://resources/items/ancient_bandage.tres", 0.55, 1, 2),
			_make_drop("res://resources/items/elunium_shard.tres", 0.22, 1, 1),
			_make_drop("res://resources/items/converter_holy.tres", 0.14, 1, 1),
			_make_drop("res://resources/items/card_crypt_zombie.tres", 0.14, 1, 1),
		],
		"ro_bone_archer_loot": [
			_make_drop("res://resources/items/oridecon_shard.tres", 0.26, 1, 1),
			_make_drop("res://resources/items/fly_wing.tres", 0.22, 1, 2),
			_make_drop("res://resources/items/card_bone_archer.tres", 0.14, 1, 1),
		],
		"ro_phantom_wisp_loot": [
			_make_drop("res://resources/items/spore_cap.tres", 0.50, 1, 2),
			_make_drop("res://resources/items/elunium_shard.tres", 0.28, 1, 1),
			_make_drop("res://resources/items/converter_frost.tres", 0.18, 1, 1),
			_make_drop("res://resources/items/card_phantom_wisp.tres", 0.14, 1, 1),
		],
		"ro_ember_ninetail_loot": [
			_make_drop("res://resources/items/oridecon_shard.tres", 0.30, 1, 1),
			_make_drop("res://resources/items/converter_fire.tres", 0.24, 1, 1),
			_make_drop("res://resources/items/card_ember_ninetail.tres", 0.14, 1, 1),
		],
		"ro_empress_kitsune_mvp_loot": [
			_make_drop("res://resources/items/oridecon_shard.tres", 0.90, 1, 2),
			_make_drop("res://resources/items/elunium_shard.tres", 0.90, 1, 2),
			_make_drop("res://resources/items/card_empress_kitsune_mvp.tres", 0.40, 1, 1),
			_make_drop("res://resources/items/converter_holy.tres", 0.65, 1, 2),
		],
		"ro_tomb_hound_loot": [
			_make_drop("res://resources/items/ancient_bandage.tres", 0.60, 1, 2),
			_make_drop("res://resources/items/oridecon_shard.tres", 0.28, 1, 1),
			_make_drop("res://resources/items/card_tomb_hound.tres", 0.14, 1, 1),
		],
		"ro_gilded_serpent_loot": [
			_make_drop("res://resources/items/elunium_shard.tres", 0.34, 1, 1),
			_make_drop("res://resources/items/converter_frost.tres", 0.22, 1, 1),
			_make_drop("res://resources/items/fly_wing.tres", 0.24, 1, 2),
		],
		"ro_obsidian_minotaur_loot": [
			_make_drop("res://resources/items/oridecon_shard.tres", 0.44, 1, 2),
			_make_drop("res://resources/items/converter_fire.tres", 0.25, 1, 1),
			_make_drop("res://resources/items/card_obsidian_minotaur.tres", 0.15, 1, 1),
		],
		"ro_jackal_warden_loot": [
			_make_drop("res://resources/items/elunium_shard.tres", 0.45, 1, 2),
			_make_drop("res://resources/items/converter_holy.tres", 0.28, 1, 1),
			_make_drop("res://resources/items/ancient_bandage.tres", 0.55, 1, 2),
		],
		"ro_sovereign_osiris_mvp_loot": [
			_make_drop("res://resources/items/oridecon_shard.tres", 1.0, 2, 3),
			_make_drop("res://resources/items/elunium_shard.tres", 1.0, 2, 3),
			_make_drop("res://resources/equipment/oridecon_claymore.tres", 0.35, 1, 1),
			_make_drop("res://resources/items/card_sovereign_osiris_mvp.tres", 0.45, 1, 1),
		],
	}
	for tname in tables.keys():
		var entries: Array[LootDropEntry] = []
		for e in tables[tname]:
			entries.append(e as LootDropEntry)
		_save(_make_loot_table(StringName(String(tname)), entries), "res://resources/enemies/%s.tres" % String(tname))


func _make_obj(oid: StringName, otype: QuestObjectiveData.ObjectiveType, tid: StringName, req: int, desc: String) -> QuestObjectiveData:
	var o := QuestObjectiveData.new()
	o.objective_id = oid
	o.objective_type = otype
	o.target_id = tid
	o.required_amount = req
	o.description = desc
	return o


func _build_dungeon_quests() -> void:
	# 1. Moonshade Crypt Hunt
	var q1 := QuestData.new()
	q1.quest_id = &"quest_ro_crypt"
	q1.title = "Pembersihan Moonshade Crypt"
	q1.description = "Roh dan monster undead memenuhi ruang bawah tanah Moonshade Crypt. Bawa Fire Converter atau Holy Scroll untuk membersihkan Crypt Zombie & Bone Archer!"
	q1.quest_giver_id = &"npc_kafra_crypt"
	q1.objectives = [
		_make_obj(&"kill_crypt_zombie", QuestObjectiveData.ObjectiveType.KILL_ENEMY, &"crypt_zombie", 3, "Kalahkan 3 Crypt Zombie di Moonshade Crypt"),
		_make_obj(&"kill_bone_archer", QuestObjectiveData.ObjectiveType.KILL_ENEMY, &"bone_archer", 2, "Kalahkan 2 Bone Archer di Moonshade Crypt"),
	]
	q1.reward_exp = 340
	q1.reward_gold = 220
	q1.reward_items = [
		{"item": load("res://resources/items/oridecon_shard.tres"), "quantity": 2},
		{"item": load("res://resources/items/converter_holy.tres"), "quantity": 2},
	]
	_save(q1, "res://resources/quests/quest_ro_crypt.tres")

	# 2. Sunscorch Pyramid Throne
	var q2 := QuestData.new()
	q2.quest_id = &"quest_ro_pyramid"
	q2.title = "Tahta Sovereign Osiris"
	q2.description = "Tembus jantung Sunscorch Pyramid, taklukkan Obsidian Minotaur serta Jackal Warden, lalu jatuhkan Endgame MVP Sovereign Osiris!"
	q2.quest_giver_id = &"npc_kafra_pyramid"
	q2.objectives = [
		_make_obj(&"kill_minotaur", QuestObjectiveData.ObjectiveType.KILL_ENEMY, &"obsidian_minotaur", 3, "Kalahkan 3 Obsidian Minotaur di Sunscorch Pyramid"),
		_make_obj(&"kill_osiris", QuestObjectiveData.ObjectiveType.KILL_ENEMY, &"sovereign_osiris_mvp", 1, "Kalahkan Endgame MVP Sovereign Osiris"),
	]
	q2.reward_exp = 720
	q2.reward_gold = 450
	q2.reward_items = [
		{"item": load("res://resources/items/elunium_shard.tres"), "quantity": 3},
		{"item": load("res://resources/equipment/valkyrie_circlet.tres"), "quantity": 1},
	]
	_save(q2, "res://resources/quests/quest_ro_pyramid.tres")
