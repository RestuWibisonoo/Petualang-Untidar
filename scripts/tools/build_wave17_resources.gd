extends SceneTree

## build_wave17_resources.gd
## Builds Wave 17 resources (3 Mercenary Contracts, Legendary Valkyrie Sovereign Card #21,
## Legendary Aether Valkyrie Wings, Legendary Aetherblade, and Valkyrie Sovereign MVP LootTable).
## Pure fantasy RPG naming (ZERO "Tidar").

func _init() -> void:
	print("=== Building Wave 17 Endgame Resources ===")
	_build_contracts_and_card()
	_build_legendary_equipment()
	_build_valkyrie_loot_table()
	print("=== Wave 17 Resources built cleanly! ===")
	quit(0)


func _load_tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


func _save(res: Resource, path: String) -> void:
	var err := ResourceSaver.save(res, path)
	if err != OK:
		push_error("Failed to save %s (err %d)" % [path, err])
	else:
		print("  Saved: %s" % path)


func _build_contracts_and_card() -> void:
	var contracts: Array[Array] = [
		[&"contract_vanguard", "Kontrak Sir Aldric", "Rekrut Sir Aldric (Shield Knight) sebagai Rekan AI! Tank melee + Provoke + aura +4 DEF & +25 HP.", 70, "res://assets/items/contract_vanguard.png"],
		[&"contract_archer", "Kontrak Lyra", "Rekrut Lyra (Wind Ranger) sebagai Rekan AI! Menembak Panah Angin jarak jauh + aura +8% Crit & +8 SPD.", 80, "res://assets/items/contract_archer.png"],
		[&"contract_cleric", "Kontrak Sera", "Rekrut Sera (High Acolyte) sebagai Rekan AI! Auto-Heal pemain saat HP <65%, Holy Bolt + aura +15% STA Regen & +6 Skill Power.", 90, "res://assets/items/contract_cleric.png"],
	]
	for c in contracts:
		var it := ItemData.new()
		it.item_id = c[0]
		it.item_name = c[1]
		it.description = c[2]
		it.item_type = ItemData.ItemType.CONSUMABLE
		it.rarity = ItemData.Rarity.RARE
		it.is_stackable = true
		it.max_stack = 5
		it.sell_value = int(c[3])
		it.icon = _load_tex(String(c[4]))
		_save(it, "res://resources/items/%s.tres" % String(c[0]))

	# Monster Card #21 — Legendary Valkyrie Sovereign Card!
	var card := ItemData.new()
	card.item_id = &"card_valkyrie_lord_mvp"
	card.item_name = "Valkyrie Sovereign Card"
	card.description = "Kartu MVP Legendaris penguasa puncak Endless Spire! Pasang di slot Senjata untuk kekuatan surgawi."
	card.item_type = ItemData.ItemType.MONSTER_CARD
	card.rarity = ItemData.Rarity.LEGENDARY
	card.is_stackable = true
	card.max_stack = 10
	card.sell_value = 350
	card.card_target_slot = 0 # WEAPON
	card.is_mvp_card = true
	card.card_bonuses = {
		"atk": 12,
		"crit_chance": 0.12,
		"skill_damage_mult": 0.15,
		"lifesteal_on_crit_or_kill": 6,
	}
	card.icon = _load_tex("res://assets/items/card_valkyrie_lord_mvp.png")
	_save(card, "res://resources/items/card_valkyrie_lord_mvp.tres")


func _build_legendary_equipment() -> void:
	# 1. Legendary Accessory — Aether Valkyrie Wings (First Clear Reward Floor 10!)
	var wings := EquipmentData.new()
	wings.item_id = &"aether_valkyrie_wings"
	wings.item_name = "Aether Valkyrie Wings"
	wings.description = "Sayap serafim bercahaya anugerah penakluk puncak Endless Spire (+10 ATK, +6 DEF, +50 HP, +18 SPD, +10% Crit, +10 Skill Power)."
	wings.equipment_slot = EquipmentData.EquipmentSlot.ACCESSORY
	wings.item_type = ItemData.ItemType.ARMOR
	wings.rarity = ItemData.Rarity.LEGENDARY
	wings.is_stackable = false
	wings.max_stack = 1
	wings.sell_value = 400
	wings.attack_bonus = 10
	wings.defense_bonus = 6
	wings.health_bonus = 50
	wings.movement_speed_bonus = 18.0
	wings.bonus_crit_chance = 0.10
	wings.bonus_skill_power = 10
	wings.icon = _load_tex("res://assets/items/aether_valkyrie_wings.png")
	wings.visual_layer = &"AccessoryBack"
	wings.visual_texture = _load_tex("res://assets/characters/equipment/aether_valkyrie_wings_sheet.png")
	_save(wings, "res://resources/equipment/aether_valkyrie_wings.tres")

	# 2. Legendary Weapon — Aetherblade (Forge Craftable Endgame Blade!)
	var blade := EquipmentData.new()
	blade.item_id = &"aetherblade"
	blade.item_name = "Aetherblade"
	blade.description = "Pedang kristal angkasa tempaan tertinggi (+30 ATK, +15% Crit, +15% ASPD, +10 SPD)."
	blade.equipment_slot = EquipmentData.EquipmentSlot.WEAPON
	blade.item_type = ItemData.ItemType.WEAPON
	blade.rarity = ItemData.Rarity.LEGENDARY
	blade.is_stackable = false
	blade.max_stack = 1
	blade.sell_value = 420
	blade.attack_bonus = 30
	blade.movement_speed_bonus = 10.0
	blade.bonus_crit_chance = 0.15
	blade.attack_speed_bonus = 0.15
	blade.weapon_style = &"sword"
	blade.archetype_tag = &"melee"
	blade.icon = _load_tex("res://assets/items/aetherblade.png")
	blade.visual_layer = &"Weapon"
	blade.visual_texture = _load_tex("res://assets/characters/equipment/aetherblade_sheet.png")
	_save(blade, "res://resources/equipment/aetherblade.tres")


func _make_drop(path: String, chance: float, mn: int, mx: int) -> LootDropEntry:
	var e := LootDropEntry.new()
	e.item_data = load(path) as ItemData
	e.drop_chance = chance
	e.min_quantity = mn
	e.max_quantity = mx
	return e


func _build_valkyrie_loot_table() -> void:
	var lt := LootTable.new()
	lt.table_id = &"ro_valkyrie_lord_mvp"
	var entries: Array[LootDropEntry] = [
		_make_drop("res://resources/items/oridecon_shard.tres", 1.0, 2, 2),
		_make_drop("res://resources/items/elunium_shard.tres", 1.0, 2, 2),
		_make_drop("res://resources/items/card_valkyrie_lord_mvp.tres", 0.45, 1, 1),
		_make_drop("res://resources/items/egg_golden_scarab.tres", 0.35, 1, 1),
	]
	lt.entries = entries
	_save(lt, "res://resources/enemies/ro_valkyrie_lord_mvp_loot.tres")
