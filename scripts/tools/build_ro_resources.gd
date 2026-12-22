extends SceneTree

## build_ro_resources.gd
## Deterministic builder for Wave 13 Ragnarok Online Classic resources:
## - 2 Classic Consumables (fly_wing, butterfly_wing)
## - 3 Field Materials (clover_leaf, spore_cap, ancient_bandage)
## - 2 Rare Field Equipment (sunblade_saber, desert_mantle)
## - 12 Monster Cards (incl. 3 MVP Cards!)
## - 15 Monster Loot Tables
## - 3 RO Field Hunting Quests (quest_ro_plains, quest_ro_forest, quest_ro_ruins)
##
## Run via: godot --headless --script scripts/tools/build_ro_resources.gd

func _init() -> void:
	_build_consumables_and_materials()
	_build_equipment()
	_build_monster_cards()
	_build_loot_tables()
	_build_quests()
	print("[ROResources] All Wave 13 items, cards, gear, loot tables & quests built cleanly!")
	quit(0)


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	if err != OK:
		printerr("[ROResources] FAILED saving %s -> err=%d" % [path, err])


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


func _build_consumables_and_materials() -> void:
	_save(_make_item(
		&"fly_wing", "Fly Wing",
		"Sayap ajaib khas petualang RO: teleport instan ke titik aman acak di Field terbuka!",
		"res://assets/items/fly_wing.png", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.COMMON, 8
	), "res://resources/items/fly_wing.tres")

	_save(_make_item(
		&"butterfly_wing", "Butterfly Wing",
		"Sayap kupu-kupu biru: langsung teleport pulang ke Gerbang Kampus Tuguran dari mana saja!",
		"res://assets/items/butterfly_wing.png", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.UNCOMMON, 18
	), "res://resources/items/butterfly_wing.tres")

	_save(_make_item(
		&"clover_leaf", "Four-Leaf Clover",
		"Daun semanggi hijau dari padang Greenwind Plains. Bernilai jual tinggi di toko.",
		"res://assets/items/clover_leaf.png", ItemData.ItemType.MATERIAL, ItemData.Rarity.COMMON, 14
	), "res://resources/items/clover_leaf.tres")

	_save(_make_item(
		&"spore_cap", "Glowing Spore Cap",
		"Tudung jamur bercahaya dari Moonshade Forest, dicari para alkemis.",
		"res://assets/items/spore_cap.png", ItemData.ItemType.MATERIAL, ItemData.Rarity.UNCOMMON, 24
	), "res://resources/items/spore_cap.tres")

	_save(_make_item(
		&"ancient_bandage", "Ancient Bandage",
		"Perban kuno berenergi dari Sunscorch Ruins. Bahan tempa bernilai tinggi.",
		"res://assets/items/ancient_bandage.png", ItemData.ItemType.MATERIAL, ItemData.Rarity.RARE, 38
	), "res://resources/items/ancient_bandage.tres")


func _build_equipment() -> void:
	var saber := EquipmentData.new()
	saber.item_id = &"sunblade_saber"
	saber.item_name = "Sunblade Saber"
	saber.description = "Pedang lengkung keemasan ditempa dari cahaya gurun Sunscorch Ruins."
	saber.icon = _load_tex("res://assets/items/sunblade_saber.png")
	saber.item_type = ItemData.ItemType.WEAPON
	saber.rarity = ItemData.Rarity.EPIC
	saber.sell_value = 180
	saber.is_stackable = false
	saber.max_stack = 1
	saber.equipment_slot = EquipmentData.EquipmentSlot.WEAPON
	saber.weapon_style = &"sword"
	saber.attack_bonus = 18
	saber.bonus_crit_chance = 0.10
	saber.attack_speed_bonus = 0.10
	saber.visual_layer = &"Weapon"
	saber.visual_texture = _load_tex("res://assets/characters/equipment/sunblade_saber_sheet.png")
	_save(saber, "res://resources/equipment/sunblade_saber.tres")

	var mantle := EquipmentData.new()
	mantle.item_id = &"desert_mantle"
	mantle.item_name = "Desert Mantle"
	mantle.description = "Jubah pelindung penjelajah gurun berlapis kain sutra & perisai pasir."
	mantle.icon = _load_tex("res://assets/items/desert_mantle.png")
	mantle.item_type = ItemData.ItemType.ARMOR
	mantle.rarity = ItemData.Rarity.RARE
	mantle.sell_value = 140
	mantle.is_stackable = false
	mantle.max_stack = 1
	mantle.equipment_slot = EquipmentData.EquipmentSlot.BODY
	mantle.defense_bonus = 10
	mantle.health_bonus = 45
	mantle.movement_speed_bonus = 10.0
	mantle.visual_layer = &"Armor"
	mantle.visual_texture = _load_tex("res://assets/characters/equipment/desert_mantle_sheet.png")
	_save(mantle, "res://resources/equipment/desert_mantle.tres")


func _build_monster_cards() -> void:
	# target_slot: 0=WEAPON, 1=HEAD, 2=BODY, 3=ACCESSORY
	var cards: Array[Dictionary] = [
		{
			"id": &"card_meadow_poring", "name": "Meadow Blob Card", "slot": 3, "mvp": false, "rar": ItemData.Rarity.UNCOMMON, "sell": 65,
			"desc": "Kartu monster kenyal dari Greenwind Plains. Meningkatkan HP, Drop & Regen STA.",
			"bonuses": {"hp": 15, "drop_rate_bonus": 0.05, "stamina_regen_mult": 0.10},
		},
		{
			"id": &"card_fluffy_hopper", "name": "Fluffy Hopper Card", "slot": 3, "mvp": false, "rar": ItemData.Rarity.UNCOMMON, "sell": 70,
			"desc": "Kartu kelinci lincah padang rumput. Menambah kecepatan gerak & Crit.",
			"bonuses": {"speed": 14.0, "crit_chance": 0.04},
		},
		{
			"id": &"card_silk_larva", "name": "Silk Larva Card", "slot": 2, "mvp": false, "rar": ItemData.Rarity.UNCOMMON, "sell": 70,
			"desc": "Kartu ulat sutra kenyal. Mempertebal Max HP & DEF zirah.",
			"bonuses": {"hp": 30, "def": 2},
		},
		{
			"id": &"card_bard_cricket", "name": "Meadow Cricket Card", "slot": 0, "mvp": false, "rar": ItemData.Rarity.RARE, "sell": 90,
			"desc": "Kartu belalang pendekar. Mempercepat ayunan senjata & serangan.",
			"bonuses": {"atk": 3, "attack_speed_bonus": 0.08},
		},
		{
			"id": &"card_king_poring_mvp", "name": "King Poring Card", "slot": 2, "mvp": true, "rar": ItemData.Rarity.LEGENDARY, "sell": 280,
			"desc": "[MVP CARD] Esensi Raja Slime! Lonjakan besar HP, DEF, Regen STA & Luck Drop.",
			"bonuses": {"hp": 65, "def": 4, "stamina_regen_mult": 0.15, "drop_rate_bonus": 0.10},
		},
		{
			"id": &"card_forest_shroom", "name": "Shroomling Card", "slot": 1, "mvp": false, "rar": ItemData.Rarity.RARE, "sell": 95,
			"desc": "Kartu jamur bercahaya. Memperbesar kapasitas Stamina & Skill Power.",
			"bonuses": {"stamina": 15.0, "skill_power": 4, "skill_cost_mult": -0.08},
		},
		{
			"id": &"card_timber_wolf", "name": "Timber Wolf Card", "slot": 0, "mvp": false, "rar": ItemData.Rarity.RARE, "sell": 110,
			"desc": "Kartu serigala pemburu kawanan. Meningkatkan ATK & Critical Chance tajam.",
			"bonuses": {"atk": 5, "crit_chance": 0.08},
		},
		{
			"id": &"card_moss_treant", "name": "Moss Treant Card", "slot": 2, "mvp": false, "rar": ItemData.Rarity.RARE, "sell": 115,
			"desc": "Kartu roh pohon berlumut. Memperkuat HP, DEF & pertahanan Guard.",
			"bonuses": {"hp": 40, "def": 4, "guard_damage_reduction_bonus": 0.08},
		},
		{
			"id": &"card_kitsune_mvp", "name": "Moonlight Fox Card", "slot": 1, "mvp": true, "rar": ItemData.Rarity.LEGENDARY, "sell": 340,
			"desc": "[MVP CARD] Esensi Rubah Ekor Sembilan! Boost dahsyat Skill Power, CD & Speed.",
			"bonuses": {"skill_power": 10, "skill_damage_mult": 0.15, "skill_cd_mult": -0.14, "speed": 12.0},
		},
		{
			"id": &"card_ember_scorpion", "name": "Ember Scorpion Card", "slot": 0, "mvp": false, "rar": ItemData.Rarity.EPIC, "sell": 140,
			"desc": "Kartu kalajengking bara gurun. Meningkatkan ATK, Crit & Attack Speed.",
			"bonuses": {"atk": 6, "crit_chance": 0.06, "attack_speed_bonus": 0.10},
		},
		{
			"id": &"card_ruin_mummy", "name": "Ruin Mummy Card", "slot": 3, "mvp": false, "rar": ItemData.Rarity.EPIC, "sell": 150,
			"desc": "Kartu mumi penjaga makam kuno. Memberi Lifesteal, Koin+ & Drop Rate+.",
			"bonuses": {"lifesteal_on_crit_or_kill": 4, "gold_mult": 0.18, "drop_rate_bonus": 0.08},
		},
		{
			"id": &"card_pharaoh_mvp", "name": "Pharaoh Guardian Card", "slot": 0, "mvp": true, "rar": ItemData.Rarity.LEGENDARY, "sell": 420,
			"desc": "[MVP CARD] Pusaka Firaun Agung! +12 ATK, +10% Crit, -18% Biaya Skill & Lifesteal.",
			"bonuses": {"atk": 12, "crit_chance": 0.10, "skill_cost_mult": -0.18, "lifesteal_on_crit_or_kill": 6},
		},
	]
	for c in cards:
		var cid: StringName = c["id"] as StringName
		var it := _make_item(
			cid, String(c["name"]), String(c["desc"]),
			"res://assets/items/%s.png" % String(cid),
			ItemData.ItemType.MONSTER_CARD, c["rar"] as ItemData.Rarity, int(c["sell"]), true
		)
		it.card_target_slot = int(c["slot"])
		it.card_bonuses = (c["bonuses"] as Dictionary).duplicate()
		it.is_mvp_card = bool(c["mvp"])
		_save(it, "res://resources/items/%s.tres" % String(cid))


func _make_drop(item_path: String, chance: float, min_q: int = 1, max_q: int = 1) -> LootDropEntry:
	var e := LootDropEntry.new()
	e.item_data = load(item_path) as ItemData
	e.drop_chance = chance
	e.min_quantity = min_q
	e.max_quantity = max_q
	return e


func _build_loot_tables() -> void:
	var tables: Dictionary = {
		"ro_meadow_poring": [
			_make_drop("res://resources/items/clover_leaf.tres", 0.55, 1, 2),
			_make_drop("res://resources/items/fly_wing.tres", 0.18, 1, 1),
			_make_drop("res://resources/items/card_meadow_poring.tres", 0.12, 1, 1),
		],
		"ro_fluffy_hopper": [
			_make_drop("res://resources/items/clover_leaf.tres", 0.50, 1, 2),
			_make_drop("res://resources/items/health_potion.tres", 0.20, 1, 1),
			_make_drop("res://resources/items/card_fluffy_hopper.tres", 0.12, 1, 1),
		],
		"ro_silk_larva": [
			_make_drop("res://resources/items/clover_leaf.tres", 0.55, 1, 2),
			_make_drop("res://resources/items/card_silk_larva.tres", 0.12, 1, 1),
		],
		"ro_bard_cricket": [
			_make_drop("res://resources/items/clover_leaf.tres", 0.45, 1, 2),
			_make_drop("res://resources/items/fly_wing.tres", 0.25, 1, 2),
			_make_drop("res://resources/items/card_bard_cricket.tres", 0.12, 1, 1),
		],
		"ro_king_poring_mvp": [
			_make_drop("res://resources/items/health_potion.tres", 1.0, 2, 3),
			_make_drop("res://resources/items/butterfly_wing.tres", 0.85, 1, 2),
			_make_drop("res://resources/items/card_king_poring_mvp.tres", 0.35, 1, 1),
		],
		"ro_forest_shroom": [
			_make_drop("res://resources/items/spore_cap.tres", 0.60, 1, 2),
			_make_drop("res://resources/items/card_forest_shroom.tres", 0.12, 1, 1),
		],
		"ro_timber_wolf": [
			_make_drop("res://resources/items/wild_fang.tres", 0.55, 1, 2),
			_make_drop("res://resources/items/fly_wing.tres", 0.22, 1, 1),
			_make_drop("res://resources/items/card_timber_wolf.tres", 0.12, 1, 1),
		],
		"ro_moss_treant": [
			_make_drop("res://resources/items/spore_cap.tres", 0.60, 1, 2),
			_make_drop("res://resources/items/stamina_tonic.tres", 0.22, 1, 1),
			_make_drop("res://resources/items/card_moss_treant.tres", 0.12, 1, 1),
		],
		"ro_forest_grizzly": [
			_make_drop("res://resources/items/wild_fang.tres", 0.65, 1, 2),
			_make_drop("res://resources/items/health_potion.tres", 0.35, 1, 2),
			_make_drop("res://resources/items/card_moss_treant.tres", 0.10, 1, 1),
		],
		"ro_kitsune_mvp": [
			_make_drop("res://resources/items/stamina_tonic.tres", 1.0, 2, 3),
			_make_drop("res://resources/items/butterfly_wing.tres", 0.90, 1, 2),
			_make_drop("res://resources/items/card_kitsune_mvp.tres", 0.35, 1, 1),
		],
		"ro_sand_strider": [
			_make_drop("res://resources/items/fly_wing.tres", 0.35, 1, 2),
			_make_drop("res://resources/items/ancient_bandage.tres", 0.40, 1, 1),
			_make_drop("res://resources/items/card_fluffy_hopper.tres", 0.10, 1, 1),
		],
		"ro_ember_scorpion": [
			_make_drop("res://resources/items/ancient_bandage.tres", 0.55, 1, 2),
			_make_drop("res://resources/items/card_ember_scorpion.tres", 0.12, 1, 1),
		],
		"ro_ruin_mummy": [
			_make_drop("res://resources/items/ancient_bandage.tres", 0.65, 1, 2),
			_make_drop("res://resources/items/butterfly_wing.tres", 0.22, 1, 1),
			_make_drop("res://resources/items/card_ruin_mummy.tres", 0.12, 1, 1),
		],
		"ro_sand_golem": [
			_make_drop("res://resources/items/crystal_core.tres", 0.45, 1, 1),
			_make_drop("res://resources/items/ancient_bandage.tres", 0.60, 1, 2),
		],
		"ro_pharaoh_mvp": [
			_make_drop("res://resources/items/crystal_core.tres", 1.0, 2, 3),
			_make_drop("res://resources/equipment/sunblade_saber.tres", 0.45, 1, 1),
			_make_drop("res://resources/items/card_pharaoh_mvp.tres", 0.35, 1, 1),
		],
	}
	for tname in tables.keys():
		var lt := LootTable.new()
		lt.table_id = StringName(tname)
		var arr: Array[LootDropEntry] = []
		for ent in tables[tname]:
			arr.append(ent as LootDropEntry)
		lt.entries = arr
		_save(lt, "res://resources/enemies/%s_loot.tres" % tname)


func _make_obj(oid: StringName, otype: int, target: StringName, req: int, desc: String) -> QuestObjectiveData:
	var o := QuestObjectiveData.new()
	o.objective_id = oid
	o.objective_type = otype as QuestObjectiveData.ObjectiveType
	o.target_id = target
	o.required_amount = req
	o.description = desc
	return o


func _build_quests() -> void:
	# 1. Greenwind Plains Expedition
	var q1 := QuestData.new()
	q1.quest_id = &"quest_ro_plains"
	q1.title = "Ekspedisi Padang Greenwind"
	q1.description = "Pos Kafra Selatan membutuhkan bantuan membersihkan padang rumput Greenwind Plains. Buru Meadow Blob, Meadow Cricket, dan uji nyalimu melawan King Poring!"
	q1.quest_giver_id = &"npc_kafra_plains"
	q1.objectives = [
		_make_obj(&"hunt_poring", 0, &"meadow_poring", 4, "Kalahkan 4 Meadow Blob di Greenwind Plains."),
		_make_obj(&"hunt_cricket", 0, &"bard_cricket", 2, "Kalahkan 2 Meadow Cricket di padang utara."),
		_make_obj(&"hunt_king_poring", 0, &"king_poring_mvp", 1, "Tumbangkan Field MVP: King Poring!"),
	]
	q1.reward_exp = 320
	q1.reward_gold = 160
	q1.reward_guild_points = 90
	q1.required_guild_rank = &"E"
	q1.reward_items = [
		{"item": load("res://resources/items/fly_wing.tres"), "quantity": 3},
		{"item": load("res://resources/items/card_meadow_poring.tres"), "quantity": 1},
	]
	_save(q1, "res://resources/quests/quest_ro_plains.tres")

	# 2. Moonshade Forest Mystery
	var q2 := QuestData.new()
	q2.quest_id = &"quest_ro_forest"
	q2.title = "Misteri Hutan Moonshade"
	q2.description = "Kawanan serigala dan roh pohon berlumut mengamuk di Moonshade Forest. Manfaatkan kelemahan elemen Api melawan mereka dan hadapi Moonlight Fox!"
	q2.quest_giver_id = &"npc_kafra_forest"
	q2.objectives = [
		_make_obj(&"hunt_wolf", 0, &"timber_wolf", 3, "Kalahkan 3 Timber Wolf di Moonshade Forest."),
		_make_obj(&"hunt_treant", 0, &"moss_treant", 3, "Kalahkan 3 Moss Treant (lemah Api!)."),
		_make_obj(&"hunt_kitsune", 0, &"kitsune_mvp", 1, "Tumbangkan Field MVP: Moonlight Fox!"),
	]
	q2.reward_exp = 520
	q2.reward_gold = 260
	q2.reward_guild_points = 120
	q2.required_guild_rank = &"E"
	q2.reward_items = [
		{"item": load("res://resources/items/butterfly_wing.tres"), "quantity": 2},
		{"item": load("res://resources/items/book_flame_cleave.tres"), "quantity": 1},
	]
	_save(q2, "res://resources/quests/quest_ro_forest.tres")

	# 3. Sunscorch Ruins Guardian
	var q3 := QuestData.new()
	q3.quest_id = &"quest_ro_ruins"
	q3.title = "Penjaga Reruntuhan Sunscorch"
	q3.description = "Reruntuhan kuno Sunscorch dijaga oleh Kalajengking Api, Mumi Undead, dan Firaun Agung. Taklukkan mereka untuk merebut pusaka Desert Mantle!"
	q3.quest_giver_id = &"npc_kafra_ruins"
	q3.objectives = [
		_make_obj(&"hunt_scorpion", 0, &"ember_scorpion", 3, "Kalahkan 3 Ember Scorpion (lemah Es!)."),
		_make_obj(&"hunt_mummy", 0, &"ruin_mummy", 3, "Kalahkan 3 Ruin Mummy (lemah Api/Holy!)."),
		_make_obj(&"hunt_pharaoh", 0, &"pharaoh_mvp", 1, "Tumbangkan Field MVP: Pharaoh Guardian!"),
	]
	q3.reward_exp = 860
	q3.reward_gold = 440
	q3.reward_guild_points = 180
	q3.required_guild_rank = &"E"
	q3.reward_items = [
		{"item": load("res://resources/equipment/desert_mantle.tres"), "quantity": 1},
		{"item": load("res://resources/items/butterfly_wing.tres"), "quantity": 3},
	]
	_save(q3, "res://resources/quests/quest_ro_ruins.tres")
