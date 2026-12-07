extends SceneTree

## test_class_and_skill_tree.gd
## Comprehensive automated validation suite for Wave 11:
## 1. Critical Mage Staff InventoryUI freeze bugfix + 5x Staff ranged basic attack stability
## 2. 8 Open Base Skill Trees + 4 Alternate Secret Tree Tomes + 15 Collectible Skill Books + 18 Active Skills + Zero-"Tidar" Naming Policy
## 3. Toram Classless Free-Build: Shared SP Pool (2 + 2/lv), Point-Threshold Unlocks (0/3/6 SP), Lv.0..5 Scaling & Dynamic Build Titles
## 4. [SWAP] Socket Customization (preserving Lv.1..5!), Alternate Tome Slot Replacement (100% Auto SP Refund!) & Global Respec (50G)
## 5. 4 Active Skill Slots ([R][V][1][2]), Live Execution of all 18 Active Skills (incl. Brave/Swift/Barrier Aura, Lucky Strike, Execution Slash),
##    Status Effects (burn/poison/slow/stun), Luck Drop Bonus (LootSpawner), Toram SkillTreeUI & 4-Slot Bottom-Center HUD
## 6. Native toram_v2 Save/Load Round-Trip + Wave 9 & Wave 10 Backwards-Compatible Save Migrations
##
## Run via: godot --headless --script tests/test_class_and_skill_tree.gd

var _tests_passed: int = 0
var _tests_failed: int = 0


func _init() -> void:
	process_frame.connect(_run_all_tests, CONNECT_ONE_SHOT)


func _assert_test(condition: bool, test_name: String) -> void:
	if condition:
		print("  [PASS] %s" % test_name)
		_tests_passed += 1
	else:
		printerr("  [FAIL] %s" % test_name)
		_tests_failed += 1


func _wait_physics_frames(frames: int) -> void:
	for _i in range(frames):
		await physics_frame


func _run_all_tests() -> void:
	print("=================================================================")
	print(">>> WAVE 11: STAFF BUGFIX, TORAM 8-TREE & 4-SLOT SKILL SUITE  <<<")
	print("=================================================================")

	await test_1_staff_bugfix_and_inventory_ui_clickthrough()
	test_2_resources_and_naming_policy()
	test_3_toram_trees_thresholds_scaling_and_titles()
	test_4_socket_swap_tome_swap_and_respec()
	await test_5_four_slots_all_18_skills_luck_drop_and_ui()
	test_6_save_load_and_legacy_migrations()

	print("\n=================================================================")
	print("RESULTS: %d PASSED | %d FAILED" % [_tests_passed, _tests_failed])
	print("=================================================================")
	quit(0 if _tests_failed == 0 else 1)


func _find_item_slot(inv: InventoryManager, item_id: StringName) -> int:
	for si in range(inv.get_slot_count()):
		var sd := inv.get_slot_data(si)
		if not sd.is_empty() and not sd.get("is_empty", true):
			var it := sd.get("item_data") as ItemData
			if it and it.item_id == item_id:
				return si
	return -1


func test_1_staff_bugfix_and_inventory_ui_clickthrough() -> void:
	print("\n--- 1. Testing Mage Staff Freeze Bugfix, InventoryUI Click-Through & 5x Staff Attacks ---")
	var arena_scene: PackedScene = load("res://scenes/world/combat_arena.tscn") as PackedScene
	var arena: CombatArena = arena_scene.instantiate() as CombatArena
	get_root().add_child(arena)
	await _wait_physics_frames(4)

	var pl: Player = arena.player
	var inv_ui: InventoryUI = arena.get_node_or_null("HUD/InventoryUI") as InventoryUI
	if inv_ui == null:
		inv_ui = InventoryUI.instance
	_assert_test(pl != null and pl.inventory_manager != null and pl.equipment_manager != null, "CombatArena Player, Inventory & Equipment ready")
	_assert_test(inv_ui != null, "InventoryUI mounted in CombatArena HUD")

	var dm := get_root().get_node_or_null("DataManager")
	var test_equips: Array[Dictionary] = [
		{"id": &"apprentice_staff", "tag": "[Tongkat]"},
		{"id": &"astral_grimoire", "tag": "[Tongkat]"},
		{"id": &"twin_daggers", "tag": "[Belati]"},
		{"id": &"wooden_sword", "tag": "[Pedang]"},
		{"id": &"cloth_armor", "tag": ""},
	]
	for entry in test_equips:
		var res := dm.resolve_item_resource(entry["id"]) as ItemData
		_assert_test(res != null, "Resolved equipment '%s'" % String(entry["id"]))
		if res:
			pl.inventory_manager.add_item(res, 1)

	# Also add a Secret Tree Tome & a Skill Book to test learning directly via InventoryUI!
	var cryo_tome_item := dm.resolve_item_resource(&"tome_cryomancer") as ItemData
	var brave_book_item := dm.resolve_item_resource(&"book_brave_aura") as ItemData
	if cryo_tome_item:
		pl.inventory_manager.add_item(cryo_tome_item, 1)
	if brave_book_item:
		pl.inventory_manager.add_item(brave_book_item, 1)

	if inv_ui:
		inv_ui.open_ui()
		await _wait_physics_frames(2)
		for entry in test_equips:
			var iid: StringName = entry["id"] as StringName
			var tag: String = String(entry["tag"])
			var s_idx: int = _find_item_slot(pl.inventory_manager, iid)
			_assert_test(s_idx >= 0, "Item '%s' present in Inventory slot %d" % [String(iid), s_idx])
			if s_idx >= 0:
				inv_ui._on_slot_clicked(s_idx)
				_assert_test(inv_ui.equip_button != null and inv_ui.equip_button.visible and not inv_ui.equip_button.disabled, "Selecting '%s' shows active 'Pasang' button without freeze/crash" % String(iid))
				if not tag.is_empty():
					_assert_test(inv_ui.item_stats_label != null and inv_ui.item_stats_label.text.contains(tag), "Stats label for '%s' displays weapon style tag '%s'" % [String(iid), tag])

		# Equip Apprentice Staff directly via InventoryUI button handler!
		var staff_idx: int = _find_item_slot(pl.inventory_manager, &"apprentice_staff")
		inv_ui._on_slot_clicked(staff_idx)
		inv_ui._on_equip_pressed()
		_assert_test(pl.get_equipped_weapon_style() == &"staff", "Equipping Apprentice Staff via InventoryUI switches player weapon style to &'staff'")

		# Learn Cryomancer Tome (+1 SP) & Brave Aura Book directly via InventoryUI!
		var sp_before_tome: int = pl.class_skill_manager.get_available_skill_points()
		var tome_idx: int = _find_item_slot(pl.inventory_manager, &"tome_cryomancer")
		inv_ui._on_slot_clicked(tome_idx)
		_assert_test(inv_ui.equip_button.text == "Pelajari Tome", "Tree Tome shows 'Pelajari Tome' action button")
		inv_ui._on_equip_pressed()
		_assert_test(pl.class_skill_manager.is_tome_unlocked(&"tome_cryomancer"), "Clicking 'Pelajari Tome' unlocked Cryomancer Tome")
		_assert_test(pl.class_skill_manager.get_available_skill_points() == sp_before_tome + 1, "Learning Tree Tome granted +1 bonus SP")

		var book_idx: int = _find_item_slot(pl.inventory_manager, &"book_brave_aura")
		inv_ui._on_slot_clicked(book_idx)
		_assert_test(inv_ui.equip_button.text == "Pelajari Buku", "Skill Book shows 'Pelajari Buku' action button")
		inv_ui._on_equip_pressed()
		_assert_test(pl.class_skill_manager.is_skill_learned(&"brave_aura"), "Clicking 'Pelajari Buku' learned Brave Aura")

		inv_ui.close_ui()
		await _wait_physics_frames(10)

	# Fire 5x consecutive Staff ranged basic attacks to verify cached texture & zero double-hit / freeze!
	var slime: BaseEnemy = arena.get_node_or_null("YSortEntities/DummySlime1") as BaseEnemy
	pl.global_position = Vector2(0.0, 0.0)
	pl.last_movement_direction = Vector2.RIGHT
	if pl.hurtbox_component:
		pl.hurtbox_component.is_invulnerable = true
	if slime:
		slime.global_position = Vector2(68.0, 0.0)
		slime.health_component.max_health = 500
		slime.health_component.current_health = 500
	var bolt_counter: Array[int] = [0]
	var host_parent: Node = pl.get_parent()
	var on_child_added := func(child: Node) -> void:
		if child is ArcaneBoltProjectile and (child as ArcaneBoltProjectile).hit_label == "MAGIC BOLT":
			bolt_counter[0] += 1
	host_parent.child_entered_tree.connect(on_child_added)
	for swing_i in range(5):
		pl.state_machine.transition_to(&"idle")
		pl.trigger_attack()
		await _wait_physics_frames(9)
	if host_parent.child_entered_tree.is_connected(on_child_added):
		host_parent.child_entered_tree.disconnect(on_child_added)
	_assert_test(bolt_counter[0] >= 5, "5x consecutive Mage Staff basic attacks fired StaffMagicBolt smoothly (%d/5)" % bolt_counter[0])

	arena.queue_free()
	await _wait_physics_frames(4)


func test_2_resources_and_naming_policy() -> void:
	print("\n--- 2. Testing 8 Base Trees, 4 Alternate Tomes, 15 Books, 18 Active Skills & Zero-'Tidar' Policy ---")
	var dm := get_root().get_node_or_null("DataManager")
	_assert_test(dm != null, "DataManager autoload available")

	var csm := ClassSkillManager.new()
	csm._load_registries()

	var base_trees := csm.get_all_base_trees()
	var alt_tomes := csm.get_all_alternate_tomes()
	_assert_test(base_trees.size() == 8, "All 8 Open Base Skill Trees loaded (%d)" % base_trees.size())
	_assert_test(alt_tomes.size() == 4, "All 4 Alternate Secret Tree Tomes loaded (%d)" % alt_tomes.size())

	var all_trees: Array[ClassData] = []
	all_trees.append_array(base_trees)
	all_trees.append_array(alt_tomes)
	for td in all_trees:
		_assert_test(td.badge_icon != null, "Tree '%s' has crisp pixel-art badge_icon" % td.display_name)
		_assert_test(not td.display_name.to_lower().contains("tidar") and not td.single_build_title.to_lower().contains("tidar"), "Tree '%s' / title '%s' has zero 'Tidar'" % [td.display_name, td.single_build_title])
		_assert_test(td.tree_nodes.size() == 6, "Tree '%s' has 6 nodes across 3 tiers (%d)" % [td.display_name, td.tree_nodes.size()])
		var swap_cnt: int = 0
		for nd in td.tree_nodes:
			if nd.is_customizable_socket:
				swap_cnt += 1
			_assert_test(nd.max_level == 5, "Node '%s' supports Lv.1..5 scaling (max=%d)" % [String(nd.node_id), nd.max_level])
		_assert_test(swap_cnt == 2, "Tree '%s' has 2 customizable [SWAP] sockets (%d)" % [td.display_name, swap_cnt])

	# Verify all 18 Active Skills exist, have icons, and contain zero 'Tidar'
	var active_skill_ids: Array[StringName] = [
		&"arcane_bolt", &"whirlwind_slash", &"sword_wave", &"shadow_step", &"phantom_flurry",
		&"arcane_nova", &"flame_cleave", &"aegis_shockwave", &"venom_kunai", &"mirage_strike",
		&"meteor_flare", &"frost_lance", &"second_wind", &"brave_aura", &"swift_aura",
		&"barrier_aura", &"lucky_strike", &"execution_slash",
	]
	for sid in active_skill_ids:
		var sd := csm.get_skill_data(sid)
		_assert_test(sd != null and sd.is_active_skill() and sd.icon != null, "Active skill '%s' loaded with icon" % String(sid))
		if sd:
			_assert_test(not sd.skill_name.to_lower().contains("tidar"), "Active skill '%s' has zero 'Tidar'" % sd.skill_name)

	# Verify all 15 Collectible Skill Books, 4 Tree Tome Items & 4 Class Weapons in DataManager
	var all_book_skills := csm.get_all_book_skills()
	_assert_test(all_book_skills.size() == 15, "All 15 Collectible Skill Book skills registered (%d)" % all_book_skills.size())

	var required_items: Array[StringName] = [
		&"emblem_swordsman", &"emblem_assassin", &"emblem_mage", &"tome_cryomancer",
		&"twin_daggers", &"shadow_fang", &"apprentice_staff", &"astral_grimoire",
		&"book_flame_cleave", &"book_aegis_slam", &"book_venom_kunai", &"book_mirage_strike",
		&"book_meteor_flare", &"book_frost_lance", &"book_second_wind",
		&"book_brave_aura", &"book_swift_aura", &"book_barrier_aura",
		&"book_lucky_strike", &"book_execution_slash",
		&"book_vampiric_edge", &"book_overcharge", &"book_fortune_seeker",
	]
	for iid in required_items:
		var item_res := dm.resolve_item_resource(iid) as ItemData
		_assert_test(item_res != null and item_res.icon != null, "Item '%s' resolved via DataManager with icon" % String(iid))
		if item_res:
			_assert_test(not item_res.item_name.to_lower().contains("tidar"), "Item '%s' ('%s') has zero 'Tidar'" % [String(iid), item_res.item_name])

	# Verify zero 'Tidar' in Hybrid Build Titles
	var hybrid_clean: bool = true
	for htitle in ClassSkillManager.HYBRID_BUILD_TITLES.values():
		if str(htitle).to_lower().contains("tidar"):
			hybrid_clean = false
			break
	_assert_test(hybrid_clean, "All Hybrid Build Titles use pure fantasy/anime RPG names (zero 'Tidar')")

	csm.free()


func test_3_toram_trees_thresholds_scaling_and_titles() -> void:
	print("\n--- 3. Testing Toram 8-Tree Shared SP, 0/3/6 SP Thresholds, Lv.1..5 Scaling & Dynamic Titles ---")
	var stats := CharacterStats.new()
	var csm := ClassSkillManager.new()
	csm._load_registries()
	csm.bind_character_stats(stats)

	# Baseline Phase 1-8 deterministic combat contract preserved!
	_assert_test(csm.get_available_skill_points() == 2, "Lv.1 starts with 2 unspent shared SP")
	_assert_test(stats.max_health == 100 and stats.attack == 15 and stats.defense == 0, "Unspent SP preserves exact Phase 1-8 baseline (100 HP / 15 ATK / 0 DEF)")
	_assert_test(is_zero_approx(stats.crit_chance) and is_zero_approx(stats.get_drop_rate_bonus()), "Unspent SP preserves deterministic 0% crit & 0% drop bonus")
	_assert_test(csm.get_dynamic_build_title() == "Adventurer", "0 SP invested title is 'Adventurer'")

	# Leveling up grants +2 SP per level
	stats.add_experience(stats.exp_to_next_level)
	_assert_test(stats.level == 2 and csm.get_available_skill_points() == 4, "Leveling Lv.1 -> Lv.2 grants +2 SP (total 4 SP)")

	csm.grant_skill_points(20)

	# Point-Threshold Verification on Attack Tree (Tier 1 = 0 SP, Tier 2 = 3 SP, Tier 3 = 6 SP)
	_assert_test(not csm.can_invest_node(&"attack", &"atk_sword_wave"), "Tier-2 Sword Wave blocked at 0 SP in Attack tree")
	_assert_test(not csm.can_invest_node(&"attack", &"atk_whirlwind"), "Tier-3 Whirlwind blocked at 0 SP in Attack tree")

	_assert_test(csm.invest_node(&"attack", &"atk_power_strike"), "Invested Lv.1 Power Strike (1 SP in Attack)")
	var atk_lv1: int = stats.attack
	_assert_test(atk_lv1 > 15, "Power Strike Lv.1 increased ATK (15 -> %d)" % atk_lv1)
	_assert_test(not csm.can_invest_node(&"attack", &"atk_sword_wave"), "Tier-2 still blocked at 1 SP")

	_assert_test(csm.invest_node(&"attack", &"atk_power_strike"), "Invested Lv.2 Power Strike (2 SP in Attack)")
	_assert_test(not csm.can_invest_node(&"attack", &"atk_sword_wave"), "Tier-2 still blocked at 2 SP")

	_assert_test(csm.invest_node(&"attack", &"atk_power_strike"), "Invested Lv.3 Power Strike (3 SP in Attack)")
	_assert_test(csm.can_invest_node(&"attack", &"atk_sword_wave"), "Tier-2 Sword Wave UNLOCKED immediately at 3 SP!")
	_assert_test(not csm.can_invest_node(&"attack", &"atk_whirlwind"), "Tier-3 Whirlwind still blocked at 3 SP")

	# Raise Power Strike to Lv.5 -> verify linear passive scaling + cap at Lv.5
	_assert_test(csm.invest_node(&"attack", &"atk_power_strike"), "Invested Lv.4 Power Strike")
	_assert_test(csm.invest_node(&"attack", &"atk_power_strike"), "Invested Lv.5 Power Strike (MAX)")
	_assert_test(not csm.can_invest_node(&"attack", &"atk_power_strike"), "Lv.5 MAX node rejects Lv.6 investment")
	_assert_test(stats.attack > atk_lv1, "Lv.5 Power Strike scaled ATK higher than Lv.1 (%d -> %d)" % [atk_lv1, stats.attack])

	# 1 more SP into Tier-2 reaches 6 SP -> unlocks Tier-3!
	_assert_test(csm.invest_node(&"attack", &"atk_sword_wave"), "Invested Lv.1 Sword Wave (total 6 SP in Attack)")
	_assert_test(csm.can_invest_node(&"attack", &"atk_whirlwind"), "Tier-3 Whirlwind UNLOCKED immediately at 6 SP!")
	_assert_test(csm.get_dynamic_build_title() == "Blade Master", "Pure Attack build title is 'Blade Master'")

	# Active skill cooldown scales down with node level (Lv.1 vs Lv.5)
	var sw_data := csm.get_skill_data(&"sword_wave")
	var fake_pl := Player.new()
	fake_pl.character_stats = stats
	fake_pl.class_skill_manager = csm
	var cd_lv1: float = SkillExecutor.get_effective_cooldown(fake_pl, sw_data)
	for _lv in range(4):
		csm.invest_node(&"attack", &"atk_sword_wave")
	var cd_lv5: float = SkillExecutor.get_effective_cooldown(fake_pl, sw_data)
	_assert_test(csm.get_skill_effective_level(&"sword_wave") == 5, "Sword Wave effective level reached Lv.5")
	_assert_test(cd_lv5 < cd_lv1, "Lv.5 active skill cooldown reduced vs Lv.1 (%.2fs -> %.2fs)" % [cd_lv1, cd_lv5])
	fake_pl.free()

	# Dynamic Hybrid Build Titles across free cross-tree investment!
	for _i in range(5):
		csm.invest_node(&"magic", &"mag_spellcraft")
	_assert_test(csm.get_dynamic_build_title() == "Spellblade", "Attack + Magic hybrid auto-detects 'Spellblade'")

	# Test Iron Paladin (Defense + Vitality) & Grand Freelancer (3+ balanced trees)
	csm.reset_all()
	csm.grant_skill_points(15)
	for _i in range(3):
		csm.invest_node(&"defense", &"def_iron_guard")
		csm.invest_node(&"vitality", &"vit_vitality_up")
	_assert_test(csm.get_dynamic_build_title() == "Iron Paladin", "Defense + Vitality hybrid auto-detects 'Iron Paladin'")

	for _i in range(3):
		csm.invest_node(&"support", &"sup_quick_cast")
	_assert_test(csm.get_dynamic_build_title() == "Grand Freelancer", "3 balanced trees (>=3 SP each) auto-detects 'Grand Freelancer'")

	csm.free()
	stats.free()


func test_4_socket_swap_tome_swap_and_respec() -> void:
	print("\n--- 4. Testing [SWAP] Socket Level Preservation, Alternate Tome Auto-Refund & Respec ---")
	var stats := CharacterStats.new()
	stats.add_gold(200)
	var csm := ClassSkillManager.new()
	csm._load_registries()
	csm.bind_character_stats(stats)
	csm.grant_skill_points(20)

	for sid in [&"flame_cleave", &"frost_lance", &"vampiric_edge", &"fortune_seeker"]:
		_assert_test(csm.learn_skill_from_book(sid), "Learned Collectible Skill Book '%s'" % String(sid))

	# Unlock Attack Tier 2 Active Socket & raise to Lv.3!
	for _i in range(3):
		csm.invest_node(&"attack", &"atk_power_strike")
	for _i in range(3):
		csm.invest_node(&"attack", &"atk_active_socket")
	_assert_test(csm.get_node_level(&"attack", &"atk_active_socket") == 3, "Attack Active [SWAP] Socket raised to Lv.3")

	# Reject Passive in Active Socket; allow cross-tree Active Books while preserving Lv.3!
	_assert_test(not csm.swap_socket_skill(&"attack", &"atk_active_socket", &"fortune_seeker"), "Passive skill rejected in Active [SWAP] Socket")
	_assert_test(csm.swap_socket_skill(&"attack", &"atk_active_socket", &"flame_cleave"), "Swapped Flame Cleave into Attack Active Socket")
	_assert_test(csm.get_node_level(&"attack", &"atk_active_socket") == 3 and csm.get_skill_effective_level(&"flame_cleave") == 3, "Node Lv.3 preserved after swapping to Flame Cleave!")
	_assert_test(csm.swap_socket_skill(&"attack", &"atk_active_socket", &"frost_lance"), "Freely swapped Mage-themed Frost Lance into Attack Active Socket (Classless!)")
	_assert_test(csm.get_node_level(&"attack", &"atk_active_socket") == 3 and csm.get_skill_effective_level(&"frost_lance") == 3, "Node Lv.3 still preserved after swapping to Frost Lance!")

	# Passive Socket validation + cross-tree duplicate passive guard!
	_assert_test(csm.invest_node(&"attack", &"atk_passive_socket"), "Unlocked Attack Tier-3 Passive [SWAP] Socket (at 6 SP)")
	_assert_test(not csm.swap_socket_skill(&"attack", &"atk_passive_socket", &"flame_cleave"), "Active skill rejected in Passive [SWAP] Socket")
	_assert_test(csm.swap_socket_skill(&"attack", &"atk_passive_socket", &"fortune_seeker"), "Installed Fortune Seeker into Attack Passive Socket")
	_assert_test(stats.get_gold_multiplier() > 1.0 and stats.get_exp_multiplier() > 1.0, "Socketed Fortune Seeker boosted Gold & EXP multipliers")

	# Unlock Magic Passive Socket too and confirm duplicate passive rejected across different trees!
	for _i in range(5):
		csm.invest_node(&"magic", &"mag_spellcraft")
	csm.invest_node(&"magic", &"mag_mana_flow")
	_assert_test(csm.invest_node(&"magic", &"mag_passive_socket"), "Unlocked Magic Tier-3 Passive [SWAP] Socket")
	_assert_test(not csm.swap_socket_skill(&"magic", &"mag_passive_socket", &"fortune_seeker"), "Duplicate passive Fortune Seeker rejected across two different trees")
	_assert_test(csm.swap_socket_skill(&"magic", &"mag_passive_socket", &"vampiric_edge"), "Installed distinct passive Vampiric Edge into Magic Passive Socket")

	# Alternate Secret Tree Tome replacement -> 100% Automatic SP Refund!
	_assert_test(not csm.replace_slot_tree(&"magic", &"tome_pyromancer"), "Locked Tome Pyromancer cannot replace Magic slot")
	var sp_pre_unlock: int = csm.get_available_skill_points()
	_assert_test(csm.unlock_tome(&"tome_pyromancer", true), "Unlocked Alternate Secret Tome: Pyromancer Arts")
	_assert_test(csm.get_available_skill_points() == sp_pre_unlock + 1, "Unlocking Tome granted +1 bonus SP")
	_assert_test(not csm.replace_slot_tree(&"defense", &"tome_pyromancer"), "Incompatible slot 'defense' rejected for Pyromancer Arts")

	var magic_spent: int = csm.get_tree_invested_sp(&"magic")
	var sp_before_swap: int = csm.get_available_skill_points()
	_assert_test(magic_spent == 7, "Magic slot currently has 7 SP invested (%d)" % magic_spent)
	_assert_test(csm.replace_slot_tree(&"magic", &"tome_pyromancer"), "Replaced Magic slot with Pyromancer Arts Tome")
	_assert_test(csm.get_active_tree_id_for_slot(&"magic") == &"tome_pyromancer", "Active tree in Magic slot is now &'tome_pyromancer'")
	_assert_test(csm.get_tree_invested_sp(&"magic") == 0, "Replaced slot starts clean at 0 SP invested")
	_assert_test(csm.get_available_skill_points() == sp_before_swap + magic_spent, "100%% of spent SP (%d) automatically refunded to shared pool!" % magic_spent)
	_assert_test(not csm.replace_slot_tree(&"attack", &"tome_pyromancer"), "Same Tome cannot occupy two slots simultaneously")
	_assert_test(csm.replace_slot_tree(&"magic", &"magic"), "Restored Magic slot cleanly back to default Magic Arts")

	# Global Respec All 8 Trees (50 Gold)
	var gold_pre: int = stats.gold
	var total_sp_cap: int = csm.skill_points_total
	_assert_test(csm.respec_all_trees(50, stats), "Global Respec All Trees succeeded for 50 Gold")
	_assert_test(stats.gold == gold_pre - 50, "Respec deducted exactly 50 Gold")
	_assert_test(csm.get_total_spent_sp() == 0 and csm.get_available_skill_points() == total_sp_cap, "Respec refunded 100%% SP across all 8 trees")
	_assert_test(csm.learned_book_skills.size() == 4 and csm.is_tome_unlocked(&"tome_pyromancer"), "Respec preserved all learned Skill Books & unlocked Tomes")

	csm.free()
	stats.free()


func test_5_four_slots_all_18_skills_luck_drop_and_ui() -> void:
	print("\n--- 5. Testing 4 Active Slots [R][V][1][2], All 18 Skills, Luck Drop Bonus, SkillTreeUI & HUD ---")
	var arena_scene: PackedScene = load("res://scenes/world/combat_arena.tscn") as PackedScene
	var arena: CombatArena = arena_scene.instantiate() as CombatArena
	get_root().add_child(arena)
	await _wait_physics_frames(4)

	var pl: Player = arena.player
	var slime: BaseEnemy = arena.get_node_or_null("YSortEntities/DummySlime1") as BaseEnemy
	var csm: ClassSkillManager = pl.class_skill_manager
	_assert_test(pl != null and csm != null and slime != null, "CombatArena live entities ready")

	slime.health_component.max_health = 1500
	slime.health_component.current_health = 1500
	pl.global_position = Vector2(0.0, 0.0)
	slime.global_position = Vector2(40.0, 0.0)
	pl.last_movement_direction = Vector2.RIGHT

	# Learn all 15 Skill Books & unlock skills so all 18 active skills are available!
	for sd in csm.get_all_book_skills():
		csm.learn_skill_from_book(sd.skill_id)

	# Assign 4 Active Skills across [R] (1), [V] (2), [1] (3), [2] (4)
	_assert_test(csm.equip_active_skill(1, &"flame_cleave"), "Equipped Flame Cleave to Slot 1 [R]")
	_assert_test(csm.equip_active_skill(2, &"aegis_shockwave"), "Equipped Aegis Shockwave to Slot 2 [V]")
	_assert_test(csm.equip_active_skill(3, &"brave_aura"), "Equipped Brave Aura to Slot 3 [1]")
	_assert_test(csm.equip_active_skill(4, &"lucky_strike"), "Equipped Lucky Strike to Slot 4 [2]")

	# Verify independent 4-slot triggers & cooldown timers!
	pl.current_stamina = pl.max_stamina
	pl.ranged_cooldown_timer = 0.0
	pl.aoe_cooldown_timer = 0.0
	pl.skill_slot_3_cooldown_timer = 0.0
	pl.skill_slot_4_cooldown_timer = 0.0
	_assert_test(pl.can_active_skill_slot(3) and pl.can_active_skill_slot(4), "Player slots [1] & [2] report ready via can_active_skill_slot")

	var atk_pre_brave: int = pl.character_stats.attack
	_assert_test(pl.trigger_active_skill_slot(3), "Triggered Slot 3 [1] (Brave Aura) cleanly")
	_assert_test(pl.skill_slot_3_cooldown_timer > 0.0 and is_zero_approx(pl.skill_slot_4_cooldown_timer), "Slot 3 cooldown isolated from Slot 4")
	_assert_test(pl.character_stats.attack > atk_pre_brave, "Brave Aura applied live +ATK buff (%d -> %d)" % [atk_pre_brave, pl.character_stats.attack])

	var gold_pre_lucky: int = pl.character_stats.gold
	pl.current_stamina = pl.max_stamina
	_assert_test(pl.trigger_active_skill_slot(4), "Triggered Slot 4 [2] (Lucky Strike) cleanly")
	_assert_test(pl.skill_slot_4_cooldown_timer > 0.0, "Slot 4 cooldown activated cleanly")
	_assert_test(pl.character_stats.gold > gold_pre_lucky, "Lucky Strike awarded instant JACKPOT Gold (%d -> %d)" % [gold_pre_lucky, pl.character_stats.gold])

	# Swift Aura (+SPD buff)
	var spd_pre_swift: float = pl.character_stats.movement_speed
	pl.current_stamina = pl.max_stamina
	var res_swift := SkillExecutor.execute_skill(pl, &"swift_aura", 3)
	_assert_test(bool(res_swift.get("ok", false)) and pl.character_stats.movement_speed > spd_pre_swift, "Swift Aura applied live +SPD buff (%.1f -> %.1f)" % [spd_pre_swift, pl.character_stats.movement_speed])

	# Barrier Aura (+HP heal & +DEF buff)
	pl.health_component.current_health = 55
	var def_pre_barrier: int = pl.character_stats.defense
	pl.current_stamina = pl.max_stamina
	var res_barrier := SkillExecutor.execute_skill(pl, &"barrier_aura", 3)
	_assert_test(bool(res_barrier.get("ok", false)) and pl.health_component.current_health > 55 and pl.character_stats.defense > def_pre_barrier, "Barrier Aura healed HP & applied +DEF buff (%d -> %d)" % [def_pre_barrier, pl.character_stats.defense])

	# Execution Slash on low-HP target (<= 50% HP) -> execute bonus + heal!
	slime.global_position = Vector2(36.0, 0.0)
	slime.health_component.current_health = 600 # 40% of 1500 max HP!
	if slime.hurtbox_component:
		slime.hurtbox_component.is_invulnerable = false
	if slime.health_component:
		slime.health_component.is_invulnerable = false
	pl.health_component.current_health = 65
	pl.current_stamina = pl.max_stamina
	var hp_pre_exec: int = slime.health_component.current_health
	var res_exec := SkillExecutor.execute_skill(pl, &"execution_slash", 4)
	_assert_test(bool(res_exec.get("ok", false)) and bool(res_exec.get("executed", false)), "Execution Slash detected low-HP target and triggered EXECUTE!")
	_assert_test(slime.health_component.current_health < hp_pre_exec and pl.health_component.current_health > 65, "Execution Slash dealt execute damage & healed player")

	# Flame Cleave (BURN DoT), Aegis Shockwave (STUN), Venom Kunai (POISON), Frost Lance (SLOW), Second Wind (HEAL+STA)
	pl.global_position = Vector2(0.0, 0.0)
	slime.global_position = Vector2(44.0, 0.0)
	slime.health_component.current_health = 1000
	pl.last_movement_direction = Vector2.RIGHT
	if slime.hurtbox_component:
		slime.hurtbox_component.is_invulnerable = false
	if slime.health_component:
		slime.health_component.is_invulnerable = false
	pl.current_stamina = pl.max_stamina
	var res_flame := SkillExecutor.execute_skill(pl, &"flame_cleave", 1)
	await _wait_physics_frames(10)
	_assert_test(bool(res_flame.get("ok", false)) and slime.has_status_effect(&"burn"), "Flame Cleave applied BURN status")
	var hp_post_burn_hit: int = slime.health_component.current_health
	await _wait_physics_frames(45)
	_assert_test(slime.health_component.current_health < hp_post_burn_hit, "BURN DoT ticked damage over time")

	slime.global_position = Vector2(36.0, 0.0)
	pl.current_stamina = pl.max_stamina
	var res_aegis := SkillExecutor.execute_skill(pl, &"aegis_shockwave", 2)
	_assert_test(bool(res_aegis.get("ok", false)) and slime.parry_stun_timer > 0.0, "Aegis Shockwave dealt AoE + stunned enemy")

	pl.global_position = Vector2(0.0, 0.0)
	slime.global_position = Vector2(46.0, 0.0)
	if slime.hurtbox_component:
		slime.hurtbox_component.is_invulnerable = false
	if slime.health_component:
		slime.health_component.is_invulnerable = false
	await _wait_physics_frames(2)
	pl.current_stamina = pl.max_stamina
	var res_kunai := SkillExecutor.execute_skill(pl, &"venom_kunai", 1)
	await _wait_physics_frames(12)
	_assert_test(bool(res_kunai.get("ok", false)) and slime.has_status_effect(&"poison"), "Venom Kunai applied POISON status")

	slime.global_position = Vector2(52.0, 0.0)
	if slime.hurtbox_component:
		slime.hurtbox_component.is_invulnerable = false
	if slime.health_component:
		slime.health_component.is_invulnerable = false
	var base_spd: float = slime.velocity_component.max_speed if slime.velocity_component else slime.move_speed
	await _wait_physics_frames(2)
	pl.current_stamina = pl.max_stamina
	var res_frost := SkillExecutor.execute_skill(pl, &"frost_lance", 1)
	await _wait_physics_frames(12)
	var slowed_spd: float = slime.velocity_component.max_speed if slime.velocity_component else slime.move_speed
	_assert_test(bool(res_frost.get("ok", false)) and slime.has_status_effect(&"slow") and slowed_spd < base_spd, "Frost Lance applied SLOW & reduced enemy speed")

	pl.health_component.current_health = 50
	pl.current_stamina = 15.0
	var res_sw := SkillExecutor.execute_skill(pl, &"second_wind", 2)
	_assert_test(bool(res_sw.get("ok", false)) and pl.health_component.current_health > 50 and pl.current_stamina > 30.0, "Second Wind restored HP & Stamina")

	# Smoke-verify the remaining 8 active skills execute cleanly!
	for rem_sid in [&"arcane_bolt", &"whirlwind_slash", &"sword_wave", &"shadow_step", &"phantom_flurry", &"arcane_nova", &"mirage_strike", &"meteor_flare"]:
		pl.global_position = Vector2(0.0, 0.0)
		pl.last_movement_direction = Vector2.RIGHT
		pl.current_stamina = pl.max_stamina
		var r_rem := SkillExecutor.execute_skill(pl, rem_sid, 1)
		_assert_test(bool(r_rem.get("ok", false)), "Active skill '%s' executed cleanly" % String(rem_sid))
	await _wait_physics_frames(4)

	# Test Luck Tree drop_rate_bonus -> deterministic LUCKY DROP bonus roll in LootSpawner!
	csm.grant_skill_points(6)
	for _i in range(5):
		csm.invest_node(&"luck", &"luk_treasure_sense")
	_assert_test(pl.character_stats.get_drop_rate_bonus() >= 0.29, "Luck tree Treasure Sense Lv.5 grants +30%% drop_rate_bonus (%.2f)" % pl.character_stats.get_drop_rate_bonus())

	var spawner := LootSpawner.new()
	var rng_det := RandomNumberGenerator.new()
	rng_det.seed = 42
	spawner.set_rng(rng_det)
	arena.add_child(spawner)
	var test_table := LootTable.new()
	var entry_drop := LootDropEntry.new()
	entry_drop.item_data = load("res://resources/items/slime_jelly.tres") as ItemData
	entry_drop.drop_chance = 1.0
	entry_drop.min_quantity = 1
	entry_drop.max_quantity = 1
	test_table.entries = [entry_drop]
	# Force 100% drop bonus to verify bonus roll deterministically!
	pl.character_stats.set_class_skill_bonuses({"drop_rate_bonus": 1.0})
	var spawned_items := spawner.spawn_loot_from_table(&"luck_test", Vector2(20.0, 20.0), test_table)
	_assert_test(spawned_items.size() == 2, "Luck drop_rate_bonus=100%% triggered extra LUCKY DROP roll (%d items)" % spawned_items.size())
	await _wait_physics_frames(2)
	spawner.queue_free()

	# Test redesigned Toram SkillTreeUI & 4-Slot Bottom-Center GameplayHUD!
	var st_ui := arena.get_node_or_null("HUD/SkillTreeUI") as SkillTreeUI
	_assert_test(st_ui != null, "Toram SkillTreeUI auto-mounted in HUD")
	if st_ui:
		st_ui.open_ui(pl)
		await _wait_physics_frames(2)
		_assert_test(SkillTreeUI.is_any_open() and pl.is_input_locked, "Toram SkillTreeUI opens & locks player input")
		st_ui._on_tree_slot_selected(&"magic")
		st_ui._on_toggle_tome_swap_mode()
		_assert_test(st_ui._tome_swap_mode, "Tome Swap mode toggles cleanly inside SkillTreeUI")
		st_ui.close_ui()
		await _wait_physics_frames(2)
		_assert_test(not SkillTreeUI.is_any_open() and not pl.is_input_locked, "Toram SkillTreeUI closes & restores player input")

	var hud := arena.get_node_or_null("HUD/GameplayHUD") as GameplayHUD
	if hud == null:
		hud = arena.get_node_or_null("HUD") as GameplayHUD
	var bar_4slot := arena.find_child("BottomActiveSkillBar", true, false)
	var badge_panel := arena.find_child("ClassBadgePanel", true, false)
	_assert_test(bar_4slot != null, "GameplayHUD renders BottomActiveSkillBar")
	if bar_4slot:
		var has_all_4: bool = (
			bar_4slot.get_node_or_null("SkillSlot_ranged") != null
			and bar_4slot.get_node_or_null("SkillSlot_aoe") != null
			and bar_4slot.get_node_or_null("SkillSlot_slot3") != null
			and bar_4slot.get_node_or_null("SkillSlot_slot4") != null
		)
		_assert_test(has_all_4, "BottomActiveSkillBar contains all 4 active skill slots ([R][V][1][2])")
	_assert_test(badge_panel != null, "GameplayHUD renders Dynamic Build Title ClassBadgePanel")

	arena.queue_free()
	await _wait_physics_frames(4)


func test_6_save_load_and_legacy_migrations() -> void:
	print("\n--- 6. Testing toram_v2 Save/Load Round-Trip + Wave 9 & Wave 10 Migrations ---")
	var stats := CharacterStats.new()
	stats.level = 5
	var csm := ClassSkillManager.new()
	csm._load_registries()
	csm.bind_character_stats(stats)

	csm.unlock_tome(&"tome_pyromancer", true)
	csm.unlock_tome(&"tome_cryomancer", true)
	csm.replace_slot_tree(&"magic", &"tome_pyromancer")
	csm.learn_skill_from_book(&"frost_lance")
	csm.learn_skill_from_book(&"brave_aura")
	csm.learn_skill_from_book(&"fortune_seeker")
	csm.grant_skill_points(12)

	for _i in range(3):
		csm.invest_node(&"attack", &"atk_power_strike")
	for _i in range(2):
		csm.invest_node(&"attack", &"atk_active_socket")
	csm.swap_socket_skill(&"attack", &"atk_active_socket", &"frost_lance")
	csm.invest_node(&"magic", &"pyro_ember")
	csm.equip_active_skill(1, &"frost_lance")
	csm.equip_active_skill(3, &"brave_aura")

	var saved: Dictionary = csm.export_save_data()
	_assert_test(str(saved.get("format", "")) == "toram_v2", "Export uses 'toram_v2' format")
	csm.reset_all()
	_assert_test(csm.unlocked_tomes.is_empty() and csm.learned_book_skills.is_empty(), "reset_all cleared all Tome & Book state")

	csm.import_save_data(saved)
	_assert_test(csm.is_tome_unlocked(&"tome_pyromancer") and csm.is_tome_unlocked(&"tome_cryomancer"), "Save/Load restored unlocked Alternate Tomes")
	_assert_test(csm.get_active_tree_id_for_slot(&"magic") == &"tome_pyromancer", "Save/Load restored active Tome in Magic slot")
	_assert_test(csm.is_skill_learned(&"frost_lance") and csm.is_skill_learned(&"brave_aura") and csm.is_skill_learned(&"fortune_seeker"), "Save/Load restored learned Skill Books")
	_assert_test(csm.get_node_level(&"attack", &"atk_power_strike") == 3, "Save/Load restored Attack Power Strike Lv.3")
	_assert_test(csm.get_node_level(&"attack", &"atk_active_socket") == 2, "Save/Load restored Attack Active Socket Lv.2")
	_assert_test(csm.get_node_effective_skill_id(&"attack", &"atk_active_socket") == &"frost_lance", "Save/Load restored [SWAP] socket skill override")
	_assert_test(csm.get_node_level(&"magic", &"pyro_ember") == 1, "Save/Load restored Pyromancer Tome node level")
	_assert_test(csm.get_equipped_active_skill_id(1) == &"frost_lance" and csm.get_equipped_active_skill_id(3) == &"brave_aura", "Save/Load restored 4-slot active loadout [R] & [1]")

	# Wave 9 Legacy Save Migration (empty dict at Lv.5 -> 8 default trees + 10 SP = 2 + 4*2)
	csm.import_save_data({})
	_assert_test(csm.get_active_tree_id_for_slot(&"magic") == &"magic", "Wave 9 legacy save restores 8 default base trees")
	_assert_test(csm.get_available_skill_points() == 10, "Wave 9 Lv.5 legacy save retroactively grants 10 SP (2 + 4*2)")

	# Wave 10 Legacy Class Save Migration
	var wave10_legacy: Dictionary = {
		"active_class_id": "mage",
		"unlocked_classes": ["novice", "swordsman", "mage"],
		"learned_book_skills": ["flame_cleave", "fortune_seeker"],
		"skill_points_total": 4,
	}
	csm.import_save_data(wave10_legacy)
	_assert_test(csm.is_tome_unlocked(&"tome_vanguard") and csm.is_tome_unlocked(&"tome_pyromancer"), "Wave 10 legacy Swordsman/Mage auto-migrated to Vanguard & Pyromancer Tomes")
	_assert_test(csm.is_skill_learned(&"flame_cleave") and csm.is_skill_learned(&"fortune_seeker"), "Wave 10 legacy learned Skill Books 100%% preserved")
	_assert_test(csm.get_available_skill_points() >= 10, "Wave 10 migration grants full SP pool (%d SP)" % csm.get_available_skill_points())

	csm.free()
	stats.free()
