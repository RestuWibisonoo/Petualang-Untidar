extends SceneTree

## test_growtopia_inventory_and_archetypes.gd
## Wave 15 Automated Verification Suite:
## 1. InventoryManager 40->60 Backpack Expansion, Favorite Lock (★), Auto-Sort (0% loss) & Legacy 20-slot Migration
## 2. Growtopia Bottom Drawer InventoryUI (Expand/Collapse, 6 Filter Tabs, Backpack Upgrade, 0 Signal Leaks) & Bank Quick-Stack
## 3. All 15 New Gear Items (Icons, 128x128 Modular Sheets, Capitalized Visual Layers, ZERO 'Tidar' Policy)
## 4. Quick Weapon Swap [Tab] (0 Holstered Stats), 3 Terraria Accessories & 4x 2-Piece Armor Set Bonuses + Dynamic Titles
## 5. Bow Arrow / 3-Arrow Piercing Volley + Greatsword Cleave Combat Verification + Shop/Forge & Save/Load Persistence

var _passed: int = 0
var _failed: int = 0

const WAVE15_ITEMS: Array[StringName] = [
	&"hunter_shortbow", &"windrunner_longbow", &"titan_greatsword", &"dragonbone_halberd",
	&"arcane_hood", &"arcane_robe", &"ranger_hood", &"ranger_cloak",
	&"shadow_mask", &"shadow_garb", &"vanguard_helm", &"vanguard_plate",
	&"mana_crystal_charm", &"feather_boots_charm", &"berserker_fang_ring",
]


func _init() -> void:
	call_deferred("_run_all")


func _assert_test(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] %s" % msg)
	else:
		_failed += 1
		printerr("  [FAIL] %s" % msg)


func _run_all() -> void:
	print("=== WAVE 15 TEST SUITE: GROWTOPIA INVENTORY & GEAR-DRIVEN ARCHETYPES ===")
	await process_frame

	await test_1_inventory_40_to_60_favorite_sort_and_migration()
	await test_2_growtopia_drawer_filters_bank_quickstack_and_signals()
	await test_3_fifteen_gear_assets_and_zero_tidar_policy()
	await test_4_weapon_swap_three_accessories_four_sets_and_titles()
	await test_5_bow_and_greatsword_combat_and_shop_forge_save_load()

	print("\n============================================================")
	print("WAVE 15 TEST RESULTS: %d Passed, %d Failed" % [_passed, _failed])
	print("============================================================")
	quit(0 if _failed == 0 else 1)


func test_1_inventory_40_to_60_favorite_sort_and_migration() -> void:
	print("\n--- 1. Testing InventoryManager 40->60, Favorite ★, Auto-Sort & Legacy 20-Slot Migration ---")
	var dm := root.get_node_or_null("DataManager")
	_assert_test(dm != null, "DataManager autoload present")

	var inv := InventoryManager.new()
	root.add_child(inv)
	await process_frame

	_assert_test(inv.slot_capacity == 40 and inv.get_slot_count() == 40, "InventoryManager defaults to 40 slots")
	_assert_test(inv.expand_capacity(10) and inv.slot_capacity == 50 and inv.get_slot_count() == 50, "expand_capacity(10) grows 40 -> 50")
	_assert_test(inv.expand_capacity(10) and inv.slot_capacity == 60 and inv.get_slot_count() == 60, "expand_capacity(10) grows 50 -> 60")
	_assert_test(not inv.expand_capacity(10) and inv.slot_capacity == 60, "expand_capacity caps cleanly at 60 slots")

	var potion: ItemData = dm.resolve_item_resource(&"health_potion") as ItemData
	var jelly: ItemData = dm.resolve_item_resource(&"slime_jelly") as ItemData
	var bow: EquipmentData = dm.resolve_item_resource(&"hunter_shortbow") as EquipmentData
	var robe: EquipmentData = dm.resolve_item_resource(&"arcane_robe") as EquipmentData
	var card: ItemData = dm.resolve_item_resource(&"card_meadow_poring") as ItemData

	# Place items scattered across high slots, including split stacks & favorited bow
	inv.set_slot(18, jelly, 3)
	inv.set_slot(25, potion, 2)
	inv.set_slot(31, jelly, 4)
	inv.set_slot(42, bow, 1)
	inv.set_slot(55, robe, 1)
	inv.set_slot(12, card, 1)
	inv.set_slot_favorite(42, true)
	_assert_test(inv.is_slot_favorite(42), "Favorite lock ★ set on slot 42 (Hunter Shortbow)")

	var before_jelly: int = inv.get_item_count(&"slime_jelly")
	var before_pot: int = inv.get_item_count(&"health_potion")
	inv.sort_inventory()
	_assert_test(inv.get_item_count(&"slime_jelly") == before_jelly and before_jelly == 7, "Auto-Sort merges split Slime Jelly stacks with 0% loss (total 7)")
	_assert_test(inv.get_item_count(&"health_potion") == before_pot, "Auto-Sort keeps Health Potion count intact")

	# Verify sorted category order: Weapon (0) -> Armor (1) -> Card (2) -> Consumable (3) -> Material (4)
	var s0 := inv.get_slot_data(0).get("item_data") as ItemData
	var s1 := inv.get_slot_data(1).get("item_data") as ItemData
	var s2 := inv.get_slot_data(2).get("item_data") as ItemData
	var s3 := inv.get_slot_data(3).get("item_data") as ItemData
	var s4 := inv.get_slot_data(4).get("item_data") as ItemData
	_assert_test(s0 != null and s0.item_id == &"hunter_shortbow", "Auto-Sort places Weapon first (slot 0)")
	_assert_test(inv.is_slot_favorite(0), "Auto-Sort preserves Favorite lock ★ on Hunter Shortbow at new slot 0")
	_assert_test(s1 != null and s1.item_id == &"arcane_robe", "Auto-Sort places Armor second (slot 1)")
	_assert_test(s2 != null and s2.item_id == &"card_meadow_poring", "Auto-Sort places Monster Card third (slot 2)")
	_assert_test(s3 != null and s3.item_id == &"health_potion", "Auto-Sort places Consumable fourth (slot 3)")
	_assert_test(s4 != null and s4.item_id == &"slime_jelly" and int(inv.get_slot_data(4).get("quantity", 0)) == 7, "Auto-Sort places merged Material fifth (slot 4, qty=7)")

	# Save / Load persistence for 60 slots & favorite_slots
	var saved_inv: Dictionary = inv.export_save_data()
	inv.clear_inventory()
	inv.import_save_data(saved_inv, func(id: StringName) -> ItemData: return dm.resolve_item_resource(id))
	_assert_test(inv.slot_capacity == 60 and inv.is_slot_favorite(0), "InventoryManager Save/Load restores 60-slot capacity and ★ favorite flag")

	# Legacy 20-slot save auto-migration -> 40 slots
	var legacy_save := {
		"slot_capacity": 20,
		"slots": [{"slot_index": 2, "item_id": "health_potion", "quantity": 5}]
	}
	inv.import_save_data(legacy_save, func(id: StringName) -> ItemData: return dm.resolve_item_resource(id))
	_assert_test(inv.slot_capacity == 40 and inv.get_slot_count() == 40, "Legacy 20-slot save auto-migrates cleanly to 40 slots")
	_assert_test(inv.get_item_count(&"health_potion") == 5, "Legacy 20-slot save items preserved 100%")

	inv.queue_free()
	await process_frame


func test_2_growtopia_drawer_filters_bank_quickstack_and_signals() -> void:
	print("\n--- 2. Testing Growtopia Bottom Drawer UI, Filters, ★ Protection, Bank Quick-Stack & Signal Leak ---")
	var dm := root.get_node_or_null("DataManager")
	var arena_scene := load("res://scenes/world/combat_arena.tscn") as PackedScene
	var world := arena_scene.instantiate()
	root.add_child(world)
	await process_frame
	await process_frame

	var pl := world.find_child("Player", true, false) as Player
	var inv_ui := world.get_node_or_null("HUD/InventoryUI") as InventoryUI
	var shop_ui := world.get_node_or_null("HUD/ShopUI") as ShopUI
	_assert_test(pl != null and inv_ui != null, "Player & Growtopia InventoryUI mounted")

	if pl and inv_ui:
		var inv := pl.inventory_manager
		var stats := pl.character_stats
		inv.clear_inventory()
		stats.gold = 500

		var bow: EquipmentData = dm.resolve_item_resource(&"hunter_shortbow") as EquipmentData
		var card: ItemData = dm.resolve_item_resource(&"card_meadow_poring") as ItemData
		var jelly: ItemData = dm.resolve_item_resource(&"slime_jelly") as ItemData
		inv.set_slot(0, bow, 1)
		inv.set_slot(5, card, 1)
		inv.set_slot(10, jelly, 6)
		inv.set_slot_favorite(0, true)

		# Drawer geometry (Growtopia bottom drawer leaving top open, expandable to full)
		inv_ui.open_ui()
		await process_frame
		_assert_test(not inv_ui.is_drawer_expanded(), "InventoryUI opens in Growtopia Bottom Drawer mode")
		_assert_test(inv_ui.drawer_panel != null and absf(inv_ui.drawer_panel.offset_top - (-208.0)) <= 4.0, "Drawer leaves ~152px live character window open at top")
		inv_ui.toggle_drawer_expanded()
		_assert_test(inv_ui.is_drawer_expanded(), "toggle_drawer_expanded() expands Growtopia drawer to full mode")
		inv_ui.toggle_drawer_expanded()
		_assert_test(not inv_ui.is_drawer_expanded(), "toggle_drawer_expanded() collapses back to bottom drawer mode")

		# Filter tabs map accurately to real slot indices!
		inv_ui.set_filter_category(&"card")
		var disp_cards := inv_ui.get_displayed_slot_indices()
		_assert_test(disp_cards.size() == 1 and disp_cards[0] == 5, "Filter 'Kartu' maps directly to real InventoryManager slot index 5")
		inv_ui.set_filter_category(&"gear")
		var disp_gear := inv_ui.get_displayed_slot_indices()
		_assert_test(disp_gear.size() == 1 and disp_gear[0] == 0, "Filter 'Gear' maps directly to real InventoryManager slot index 0")
		inv_ui.set_filter_category(&"all")

		# Favorite ★ anti-drop protection in InventoryUI
		inv_ui._on_slot_clicked(0)
		inv_ui._on_drop_pressed()
		_assert_test(inv.get_item_count(&"hunter_shortbow") == 1, "Favorite ★ item cannot be dropped via InventoryUI._on_drop_pressed()")

		# Favorite ★ anti-sell protection in ShopUI
		if shop_ui:
			var sold_fav: bool = shop_ui.sell_slot(0, 1)
			_assert_test(not sold_fav and inv.get_item_count(&"hunter_shortbow") == 1, "Favorite ★ item cannot be sold via ShopUI.sell_slot()")

		# Backpack Upgrade 40 -> 50 -> 60 via InventoryUI
		var up1: bool = inv_ui.upgrade_backpack()
		_assert_test(up1 and inv.slot_capacity == 50 and stats.gold == 350, "Backpack Upgrade 40->50 costs 150G and expands to 50 slots")
		var up2: bool = inv_ui.upgrade_backpack()
		_assert_test(up2 and inv.slot_capacity == 60 and stats.gold == 50, "Backpack Upgrade 50->60 costs 300G and expands to 60 slots")
		var up3: bool = inv_ui.upgrade_backpack()
		_assert_test(not up3 and inv.slot_capacity == 60, "Backpack Upgrade stops cleanly at 60 MAX")

		# Zero duplicate signal leaks across 10x open/close cycles
		for _i in range(10):
			inv_ui.open_ui()
			inv_ui.close_ui()
		var eq_conns: int = 0
		for c in pl.equipment_manager.equipment_changed.get_connections():
			if c["callable"].get_object() == inv_ui:
				eq_conns += 1
		var inv_conns: int = 0
		for c in inv.inventory_changed.get_connections():
			if c["callable"].get_object() == inv_ui:
				inv_conns += 1
		_assert_test(eq_conns == 1 and inv_conns == 1, "Zero duplicate signal leaks on InventoryUI after 10 open/close cycles (eq=%d, inv=%d)" % [eq_conns, inv_conns])

		# BankStorageUI Quick-Stack (stacks non-★ matching items, protects ★ items!)
		dm.clear_bank_storage()
		var bank_ui := BankStorageUI.new()
		world.add_child(bank_ui)
		await process_frame
		# Seed 1 slime_jelly into bank manually via deposit from a temporary slot
		inv.set_slot(11, jelly, 2)
		inv.set_slot_favorite(10, true) # Slot 10 (6 jelly) is ★ locked; Slot 11 (2 jelly) is unlocked
		dm.deposit_to_bank(inv, 11, 1) # Bank now has 1 slime_jelly; Slot 11 still has 1 unlocked slime_jelly
		bank_ui.open_bank(pl)
		var moved_qs: int = bank_ui.quick_stack_to_bank()
		_assert_test(moved_qs == 1, "BankStorageUI Quick-Stack deposits matching non-★ stack (1) while skipping ★-locked stack")
		_assert_test(inv.get_item_count(&"slime_jelly") == 6 and inv.is_slot_favorite(10), "★-locked Slime Jelly remains untouched in player bag after Quick-Stack")
		bank_ui.close_bank()
		dm.clear_bank_storage()

	world.queue_free()
	await process_frame


func test_3_fifteen_gear_assets_and_zero_tidar_policy() -> void:
	print("\n--- 3. Testing All 15 Wave 15 Gear Resources, Modular Sheets & Zero 'Tidar' Policy ---")
	var dm := root.get_node_or_null("DataManager")
	var valid_count: int = 0
	var zero_tidar: bool = true

	for gid in WAVE15_ITEMS:
		var eq := dm.resolve_item_resource(gid) as EquipmentData
		if eq == null:
			printerr("    Missing gear resource: %s" % String(gid))
			continue
		var has_icon: bool = (eq.icon != null)
		var visual_ok: bool = true
		if eq.equipment_slot != EquipmentData.EquipmentSlot.ACCESSORY:
			visual_ok = (eq.visual_texture != null and eq.visual_layer in [&"Weapon", &"Headgear", &"Armor"])
		if has_icon and visual_ok:
			valid_count += 1
		else:
			printerr("    Asset/layer mismatch on %s (icon=%s, vlayer=%s, vtex=%s)" % [String(gid), str(has_icon), String(eq.visual_layer), str(eq.visual_texture != null)])
		if "tidar" in eq.item_name.to_lower() or "tidar" in eq.description.to_lower():
			zero_tidar = false
			printerr("    Found forbidden 'Tidar' string in Wave 15 gear: %s" % eq.item_name)

	_assert_test(valid_count == 15, "All 15 Wave 15 gear items resolve cleanly with icons & capitalized ModularVisuals sheets (%d/15)" % valid_count)
	_assert_test(zero_tidar, "ZERO 'Tidar' strings in all 15 Wave 15 gear names & descriptions")


func test_4_weapon_swap_three_accessories_four_sets_and_titles() -> void:
	print("\n--- 4. Testing Quick Weapon Swap [Tab], 3 Accessories, 4 Armor Set Bonuses & Dynamic Archetype Titles ---")
	var dm := root.get_node_or_null("DataManager")
	var arena_scene := load("res://scenes/world/combat_arena.tscn") as PackedScene
	var world := arena_scene.instantiate()
	root.add_child(world)
	await process_frame
	await process_frame

	var pl := world.find_child("Player", true, false) as Player
	var eqm := pl.equipment_manager
	var stats := pl.character_stats
	var csm := pl.class_skill_manager
	eqm.import_save_data({}, func(_id: StringName) -> ItemData: return null)
	pl.inventory_manager.clear_inventory()

	# A. Quick Weapon Swap [Tab] — secondary weapon gives 0 stats while holstered!
	var bow := dm.resolve_item_resource(&"hunter_shortbow") as EquipmentData
	var gs := dm.resolve_item_resource(&"titan_greatsword") as EquipmentData
	eqm.equip_item_direct(bow)
	var atk_bow_only: int = stats.attack
	eqm.equip_secondary_weapon_direct(gs)
	_assert_test(stats.attack == atk_bow_only, "Holstered Secondary Weapon grants 0 stats until swapped (ATK=%d)" % stats.attack)
	_assert_test(pl.get_equipped_weapon_style() == &"bow", "Active weapon style is &'bow'")
	_assert_test(csm.get_dynamic_build_title() == "Ranger", "Equipping Bow dynamically sets Build Title to 'Ranger'")

	var swapped: bool = pl.trigger_weapon_swap()
	_assert_test(swapped and pl.get_equipped_weapon_style() == &"greatsword", "trigger_weapon_swap() [Tab] swaps active weapon to &'greatsword'")
	_assert_test(stats.attack == atk_bow_only + (gs.attack_bonus - bow.attack_bonus), "Swapping to Titan Greatsword live-updates ATK (%d -> %d)" % [atk_bow_only, stats.attack])
	_assert_test(csm.get_dynamic_build_title() == "Greatsword Knight", "Swapping to Greatsword dynamically updates Build Title to 'Greatsword Knight'")

	# B. 3 Terraria-style Accessory Slots (auto-fill & full stat summation)
	var acc1 := dm.resolve_item_resource(&"mana_crystal_charm") as EquipmentData
	var acc2 := dm.resolve_item_resource(&"feather_boots_charm") as EquipmentData
	var acc3 := dm.resolve_item_resource(&"berserker_fang_ring") as EquipmentData
	var spd_before: float = stats.movement_speed
	var spow_before: int = stats.skill_power
	var atk_before_acc: int = stats.attack
	eqm.equip_item_direct(acc1)
	eqm.equip_item_direct(acc2)
	eqm.equip_item_direct(acc3)
	_assert_test(eqm.get_equipped_item(EquipmentData.EquipmentSlot.ACCESSORY) == acc1, "Accessory #1 holds Mana Crystal Charm")
	_assert_test(eqm.get_extra_accessory(0) == acc2, "Accessory #2 auto-filled with Feather Boots Charm")
	_assert_test(eqm.get_extra_accessory(1) == acc3, "Accessory #3 auto-filled with Berserker Fang Ring")
	_assert_test(stats.skill_power == spow_before + 10, "Accessory #1 grants +10 Skill Power")
	_assert_test(stats.movement_speed >= spd_before + 19.5, "Accessory #2 grants +20 Movement Speed")
	_assert_test(stats.attack == atk_before_acc + 8, "Accessory #3 grants +8 ATK")

	# C. All 4x 2-Piece Armor Sets & Synergy Archetype Titles
	var staff := dm.resolve_item_resource(&"apprentice_staff") as EquipmentData
	var dagger := dm.resolve_item_resource(&"twin_daggers") as EquipmentData

	# 1. Arcane Set + Staff -> Archmage (+12 Set Skill Power + 14 piece Skill Power = +26!)
	var spow_pre_arcane: int = stats.skill_power
	eqm.equip_item_direct(staff)
	eqm.equip_item_direct(dm.resolve_item_resource(&"arcane_hood") as EquipmentData)
	eqm.equip_item_direct(dm.resolve_item_resource(&"arcane_robe") as EquipmentData)
	_assert_test(eqm.get_active_armor_set_id() == &"arcane", "Arcane Hood + Arcane Robe activates &'arcane' 2/2 set")
	_assert_test(stats.skill_power == spow_pre_arcane + 26, "Arcane 2/2 Set grants piece (+14) + set bonus (+12) Skill Power")
	_assert_test(csm.get_dynamic_build_title() == "Archmage", "Staff + Arcane 2/2 Set -> 'Archmage'")

	# Bow + Arcane 2/2 -> Arcane Archer!
	eqm.equip_item_direct(bow)
	_assert_test(csm.get_dynamic_build_title() == "Arcane Archer", "Bow + Arcane 2/2 Set -> 'Arcane Archer'")

	# 2. Ranger Set + Bow -> Wind Ranger
	eqm.equip_item_direct(dm.resolve_item_resource(&"ranger_hood") as EquipmentData)
	eqm.equip_item_direct(dm.resolve_item_resource(&"ranger_cloak") as EquipmentData)
	_assert_test(eqm.get_active_armor_set_id() == &"ranger", "Ranger Hood + Ranger Cloak activates &'ranger' 2/2 set")
	_assert_test(csm.get_dynamic_build_title() == "Wind Ranger", "Bow + Ranger 2/2 Set -> 'Wind Ranger'")

	# 3. Shadow Set + Dagger -> Shadow Assassin
	eqm.equip_item_direct(dagger)
	eqm.equip_item_direct(dm.resolve_item_resource(&"shadow_mask") as EquipmentData)
	eqm.equip_item_direct(dm.resolve_item_resource(&"shadow_garb") as EquipmentData)
	_assert_test(eqm.get_active_armor_set_id() == &"shadow", "Shadow Mask + Shadow Garb activates &'shadow' 2/2 set")
	_assert_test(csm.get_dynamic_build_title() == "Shadow Assassin", "Dagger + Shadow 2/2 Set -> 'Shadow Assassin'")

	# 4. Vanguard Set + Greatsword -> Iron Juggernaut (+75 HP & +10 DEF set bonus)
	eqm.equip_item_direct(gs)
	var hp_pre_van: int = stats.max_health
	eqm.equip_item_direct(dm.resolve_item_resource(&"vanguard_helm") as EquipmentData)
	eqm.equip_item_direct(dm.resolve_item_resource(&"vanguard_plate") as EquipmentData)
	_assert_test(eqm.get_active_armor_set_id() == &"vanguard", "Vanguard Helm + Vanguard Plate activates &'vanguard' 2/2 set")
	_assert_test(stats.max_health > hp_pre_van + 100, "Vanguard 2/2 Set grants massive Max HP boost (pieces + 75 Set bonus)")
	_assert_test(csm.get_dynamic_build_title() == "Iron Juggernaut", "Greatsword + Vanguard 2/2 Set -> 'Iron Juggernaut'")

	# Save / Load persistence for Secondary Weapon + 3 Accessories + Armor Set
	var saved_eq: Dictionary = eqm.export_save_data()
	eqm.import_save_data({}, func(_id: StringName) -> ItemData: return null)
	eqm.import_save_data(saved_eq, func(id: StringName) -> ItemData: return dm.resolve_item_resource(id))
	_assert_test(eqm.get_secondary_weapon() != null and eqm.get_secondary_weapon().item_id == &"hunter_shortbow", "Save/Load restores Secondary Weapon cleanly")
	_assert_test(eqm.get_extra_accessory(0) != null and eqm.get_extra_accessory(1) != null, "Save/Load restores Extra Accessories #2 & #3 cleanly")
	_assert_test(eqm.get_active_armor_set_id() == &"vanguard", "Save/Load restores active 2/2 Armor Set bonus cleanly")

	world.queue_free()
	await process_frame


func test_5_bow_and_greatsword_combat_and_shop_forge_save_load() -> void:
	print("\n--- 5. Testing Bow Arrow/Volley, Greatsword Cleave & Shop/Forge Catalogs ---")
	var dm := root.get_node_or_null("DataManager")
	var arena_scene := load("res://scenes/world/combat_arena.tscn") as PackedScene
	var world := arena_scene.instantiate()
	root.add_child(world)
	await process_frame
	await process_frame

	var pl := world.find_child("Player", true, false) as Player
	var eqm := pl.equipment_manager
	eqm.import_save_data({}, func(_id: StringName) -> ItemData: return null)

	# Bow Basic Arrow + Elemental Endow inheritance + 3-Arrow Piercing Volley
	eqm.equip_item_direct(dm.resolve_item_resource(&"hunter_shortbow") as EquipmentData)
	pl.apply_elemental_converter(&"fire", 90.0)
	var arrow := pl.fire_bow_arrow(Vector2.RIGHT, 24, false, false)
	_assert_test(arrow != null and is_equal_approx(arrow.speed, 360.0) and arrow.attack_element == &"fire", "Bow fires HunterArrow (speed=360) inheriting Fire Endow")
	var volley := pl.fire_bow_volley(Vector2.RIGHT, 30, true)
	_assert_test(volley.size() == 3 and volley[0].piercing and volley[1].piercing and volley[2].piercing, "Bow Heavy fires 3-Arrow Piercing Power Volley (-12°/0°/+12°)")
	for v in volley:
		if is_instance_valid(v):
			v.queue_free()
	if is_instance_valid(arrow):
		arrow.queue_free()

	# Greatsword enlarged cleave reach & damage
	eqm.equip_item_direct(dm.resolve_item_resource(&"wooden_sword") as EquipmentData)
	var atk_state := pl.state_machine.get_node_or_null("Attack") as PlayerAttackState
	atk_state.enter({"combo_stage": 1, "is_heavy": false})
	var sword_dmg: int = pl.hitbox_component.damage
	var sword_reach: float = pl.hitbox_component.position.length()
	atk_state.exit()

	eqm.equip_item_direct(dm.resolve_item_resource(&"titan_greatsword") as EquipmentData)
	atk_state.enter({"combo_stage": 1, "is_heavy": false})
	var gs_dmg: int = pl.hitbox_component.damage
	var gs_reach: float = pl.hitbox_component.position.length()
	atk_state.exit()
	_assert_test(gs_reach >= sword_reach + 7.5, "Greatsword increases attack reach by +8px (%.1f -> %.1f)" % [sword_reach, gs_reach])
	_assert_test(gs_dmg > sword_dmg + 12, "Greatsword deals dramatically heavier cleave damage (%d -> %d)" % [sword_dmg, gs_dmg])

	# Shop & Forge catalog coverage check
	var shop_ids: Dictionary = {}
	for e in ShopUI.SHOP_CATALOG:
		shop_ids[e["item_id"]] = true
	var shop_ok: bool = true
	for sid in [&"hunter_shortbow", &"titan_greatsword", &"arcane_hood", &"arcane_robe", &"ranger_hood", &"ranger_cloak", &"mana_crystal_charm", &"feather_boots_charm"]:
		if not shop_ids.has(sid):
			shop_ok = false
	_assert_test(shop_ok, "All 8 Wave 15 Shop items present in ShopUI.SHOP_CATALOG")

	var forge_ids: Dictionary = {}
	for r in ForgeUI.CRAFT_RECIPES:
		forge_ids[r["result_id"]] = true
	var forge_ok: bool = true
	for fid in [&"windrunner_longbow", &"dragonbone_halberd", &"shadow_mask", &"shadow_garb", &"vanguard_helm", &"vanguard_plate", &"berserker_fang_ring"]:
		if not forge_ids.has(fid):
			forge_ok = false
	_assert_test(forge_ok, "All 7 Wave 15 Forge recipes present in ForgeUI.CRAFT_RECIPES")

	world.queue_free()
	await process_frame
