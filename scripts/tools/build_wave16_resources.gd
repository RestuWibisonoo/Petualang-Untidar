extends SceneTree

## build_wave16_resources.gd
## Builds all 13 Wave 16 ItemData .tres resources (5 Pet Eggs, Pet Food, Sweet Taming Apple,
## 5 Fishing Catches, Iron Ore) and wires rare Pet Egg drops onto existing MVP LootTables.
## Pure fantasy RPG naming (ZERO "Tidar").

func _init() -> void:
	print("=== Building Wave 16 Pet & Life-Skill Resources ===")
	_build_items()
	_patch_mvp_loot_tables()
	print("=== Wave 16 Resources built cleanly! ===")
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


func _make_item(id: StringName, name_str: String, desc: String, itype: ItemData.ItemType, rarity: ItemData.Rarity, max_st: int, sell: int, icon_path: String) -> ItemData:
	var it := ItemData.new()
	it.item_id = id
	it.item_name = name_str
	it.description = desc
	it.item_type = itype
	it.rarity = rarity
	it.is_stackable = max_st > 1
	it.max_stack = max_st
	it.sell_value = sell
	it.icon = _load_tex(icon_path)
	return it


func _build_items() -> void:
	var items: Array[Array] = [
		[&"egg_poring", "Pink Poring Egg", "Telur pet lucu Pink Poring! Tetaskan dari Tas [I] untuk mendapat Auto-Loot 72px & +15% Drop/Koin.", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.RARE, 5, 70, "res://assets/items/egg_poring.png"],
		[&"egg_hopper", "Fluffy Hopper Egg", "Telur kelinci padang rumput! Tetaskan untuk mendapat Auto-Loot 68px, +12 SPD & +8% Crit.", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.RARE, 5, 80, "res://assets/items/egg_hopper.png"],
		[&"egg_wolf_pup", "Timber Wolf Egg", "Telur serigala muda pemberani! Tetaskan untuk mendapat +8 ATK & Combat Assist gigitan cepat.", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.EPIC, 5, 110, "res://assets/items/egg_wolf_pup.png"],
		[&"egg_fox_spirit", "Moonlight Fox Egg", "Telur rubah roh bulan! Tetaskan untuk mendapat +10 Skill Power & +20% Stamina Regen.", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.EPIC, 5, 120, "res://assets/items/egg_fox_spirit.png"],
		[&"egg_golden_scarab", "Golden Scarab Egg", "Telur kumbang emas gurun! Tetaskan untuk +6 DEF, +40 HP & bonus gali +5G saat Auto-Loot.", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.EPIC, 5, 130, "res://assets/items/egg_golden_scarab.png"],
		[&"pet_food", "Pet Food", "Makanan lezat kesukaan semua Pet Companion (+15 Loyalty).", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.COMMON, 30, 7, "res://assets/items/pet_food.png"],
		[&"taming_treat", "Sweet Taming Apple", "Apel manis penjinak monster! Gunakan dekat monster jinak (<=120px) untuk merekrutnya jadi Pet.", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.UNCOMMON, 20, 16, "res://assets/items/taming_treat.png"],
		[&"river_carp", "River Carp", "Ikan mas sungai segar. Bisa dimakan (+35 HP) atau diberikan ke Pet di [P] (+25 Loyalty!).", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.COMMON, 20, 18, "res://assets/items/river_carp.png"],
		[&"crystal_trout", "Crystal Trout", "Ikan trout bening berkilau. Dimakan pulihkan +80 HP & +40 STA, atau makanan Pet (+25 Loyalty!).", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.UNCOMMON, 20, 32, "res://assets/items/crystal_trout.png"],
		[&"golden_koi", "Golden Koi", "Ikan koi emas langka yang sangat diminati kolektor. Bernilai jual tinggi di Toko!", ItemData.ItemType.MATERIAL, ItemData.Rarity.RARE, 20, 75, "res://assets/items/golden_koi.png"],
		[&"sunken_pouch", "Sunken Treasure Pouch", "Kantung harta karun dari dasar air! Buka dari Tas [I] untuk Koin melimpah & peluang Ore/Fly Wing.", ItemData.ItemType.CONSUMABLE, ItemData.Rarity.RARE, 10, 40, "res://assets/items/sunken_pouch.png"],
		[&"old_boot", "Soggy Old Boot", "Sepatu bot basah tua yang tersangkut kail. Masih laku dijual murah di Toko.", ItemData.ItemType.MATERIAL, ItemData.Rarity.COMMON, 20, 5, "res://assets/items/old_boot.png"],
		[&"iron_ore", "Iron Ore", "Bongkahan bijih besi hasil tambang. Bisa dipakai menempa Pedang Besi di Bengkel atau dijual.", ItemData.ItemType.MATERIAL, ItemData.Rarity.COMMON, 50, 20, "res://assets/items/iron_ore.png"],
	]
	for spec in items:
		var it := _make_item(spec[0], spec[1], spec[2], spec[3], spec[4], spec[5], spec[6], spec[7])
		_save(it, "res://resources/items/%s.tres" % String(spec[0]))


func _patch_mvp_loot_tables() -> void:
	var patches: Array[Array] = [
		["res://resources/enemies/ro_king_poring_mvp_loot.tres", "res://resources/items/egg_poring.tres", 0.35],
		["res://resources/enemies/ro_kitsune_mvp_loot.tres", "res://resources/items/egg_wolf_pup.tres", 0.30],
		["res://resources/enemies/ro_empress_kitsune_mvp_loot.tres", "res://resources/items/egg_fox_spirit.tres", 0.35],
		["res://resources/enemies/ro_pharaoh_mvp_loot.tres", "res://resources/items/egg_golden_scarab.tres", 0.32],
		["res://resources/enemies/ro_sovereign_osiris_mvp_loot.tres", "res://resources/items/egg_golden_scarab.tres", 0.40],
	]
	for p in patches:
		var lt_path: String = String(p[0])
		var egg_path: String = String(p[1])
		var chance: float = float(p[2])
		if not ResourceLoader.exists(lt_path) or not ResourceLoader.exists(egg_path):
			continue
		var lt := load(lt_path) as LootTable
		var egg := load(egg_path) as ItemData
		if not lt or not egg:
			continue
		var exists_already: bool = false
		for entry in lt.entries:
			if entry and entry.item_data and entry.item_data.item_id == egg.item_id:
				exists_already = true
				break
		if not exists_already:
			var le := LootDropEntry.new()
			le.item_data = egg
			le.drop_chance = chance
			le.min_quantity = 1
			le.max_quantity = 1
			lt.entries.append(le)
			_save(lt, lt_path)
