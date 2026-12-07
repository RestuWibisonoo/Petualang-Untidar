extends SceneTree

## test_class_and_skill_tree.gd
## Comprehensive automated validation suite for the Class (Job), 10 Collectible Skill Books (Grimoire),
## Customizable 3-Tier Skill Tree ([SWAP] Socket Nodes), 13 Active Skills, Status Effects (burn/poison/slow),
## Staff Ranged Basic Attack, SkillTreeUI, and Backwards-Compatible Save/Load.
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
	print("=======================================================")
	print(">>> CLASS, SKILL BOOKS & SKILL TREE AUTOMATED SUITE <<<")
	print("=======================================================")

	test_1_resources_and_naming_standards()
	test_2_class_unlock_switch_and_stats()
	test_3_skill_books_and_compatibility_matrix()
	test_4_skill_tree_unlock_socket_swap_and_respec()
	await test_5_runtime_combat_skills_status_and_ui()
	test_6_save_load_and_legacy_compatibility()

	print("\n=======================================================")
	print("RESULTS: %d PASSED | %d FAILED" % [_tests_passed, _tests_failed])
	print("=======================================================")
	quit(0 if _tests_failed == 0 else 1)


func test_1_resources_and_naming_standards() -> void:
	print("\n--- 1. Testing Class, Skill, Weapon & Book Resources + Naming Policy ---")
	var dm := get_root().get_node_or_null("DataManager")
	_assert_test(dm != null, "DataManager autoload available")

	var csm := ClassSkillManager.new()
	csm._load_registries()

	var all_classes := csm.get_all_classes()
	_assert_test(all_classes.size() == 4, "4 Classes loaded (Novice, Swordsman, Assassin, Mage)")

	for cls in all_classes:
		_assert_test(cls.badge_icon != null, "Class '%s' has pixel-art badge_icon" % cls.display_name)
		_assert_test(not cls.display_name.to_lower().contains("tidar"), "Class '%s' follows classic anime RPG naming (no 'Tidar')" % cls.display_name)
		var swap_count: int = 0
		for nd in cls.tree_nodes:
			if nd.is_customizable_socket:
				swap_count += 1
		if cls.class_id == &"novice":
			_assert_test(cls.tree_nodes.size() == 3, "Starter Novice class has 3 starter tree nodes (%d)" % cls.tree_nodes.size())
		else:
			_assert_test(cls.tree_nodes.size() >= 7, "Advanced class '%s' has 3-tier skill tree (%d nodes)" % [cls.display_name, cls.tree_nodes.size()])
			_assert_test(swap_count >= 3, "Advanced class '%s' has 3 customizable [SWAP] socket nodes (%d)" % [cls.display_name, swap_count])

	# Verify all 10 Skill Books, 3 Emblems & 4 Class Weapons exist in DataManager registry
	var new_item_ids: Array[StringName] = [
		&"emblem_swordsman", &"emblem_assassin", &"emblem_mage",
		&"twin_daggers", &"shadow_fang", &"apprentice_staff", &"astral_grimoire",
		&"book_flame_cleave", &"book_aegis_slam", &"book_venom_kunai", &"book_mirage_strike",
		&"book_meteor_flare", &"book_frost_lance", &"book_second_wind",
		&"book_vampiric_edge", &"book_overcharge", &"book_fortune_seeker",
	]
	for iid in new_item_ids:
		var res: ItemData = dm.resolve_item_resource(iid) as ItemData
		_assert_test(res != null, "Item '%s' resolved via DataManager" % String(iid))
		if res:
			_assert_test(res.icon != null, "Item '%s' has crisp icon texture" % String(iid))
			_assert_test(not res.item_name.to_lower().contains("tidar"), "Item '%s' name ('%s') has no 'Tidar'" % [String(iid), res.item_name])

	# Verify all 10 book skills loaded and none contain "tidar"
	var book_skills := csm.get_all_book_skills()
	_assert_test(book_skills.size() == 10, "All 10 Collectible Skill Book skills registered (%d)" % book_skills.size())
	for sd in book_skills:
		_assert_test(sd.icon != null, "Book skill '%s' has icon" % sd.skill_name)
		_assert_test(not sd.skill_name.to_lower().contains("tidar"), "Skill '%s' follows classic RPG naming" % sd.skill_name)

	csm.free()


func test_2_class_unlock_switch_and_stats() -> void:
	print("\n--- 2. Testing Class Unlock, Switching & Stat Composition ---")
	var stats := CharacterStats.new()
	var csm := ClassSkillManager.new()
	csm._load_registries()
	csm.bind_character_stats(stats)

	# Novice baseline preserves exact Phase 1-8 deterministic combat contract
	_assert_test(csm.active_class_id == &"novice", "Starts as Novice")
	_assert_test(stats.max_health == 100 and stats.attack == 15 and stats.defense == 0, "Novice preserves baseline 100 HP / 15 ATK / 0 DEF")
	_assert_test(is_zero_approx(stats.crit_chance), "Novice preserves deterministic 0% base crit_chance")

	# Locked class cannot be switched to
	_assert_test(not csm.switch_class(&"swordsman"), "Cannot switch to locked class Swordsman")

	# Unlock & switch to Swordsman
	_assert_test(csm.unlock_class(&"swordsman", true), "Unlocked & switched to Swordsman")
	_assert_test(csm.active_class_id == &"swordsman", "Active class is Swordsman")
	_assert_test(stats.max_health == 120 and stats.attack == 18 and stats.defense == 2, "Swordsman grants +20 HP, +3 ATK, +2 DEF")
	_assert_test(csm.get_equipped_active_skill_id(1) == &"sword_wave", "Swordsman default [R] is Sword Wave")
	_assert_test(csm.get_equipped_active_skill_id(2) == &"whirlwind_slash", "Swordsman default [V] is Whirlwind Slash")

	# Unlock & switch to Assassin
	_assert_test(csm.unlock_class(&"assassin", true), "Unlocked & switched to Assassin")
	_assert_test(stats.movement_speed > 130.0, "Assassin increases movement speed (%.1f)" % stats.movement_speed)
	_assert_test(stats.crit_chance >= 0.14, "Assassin grants high crit chance (%.2f)" % stats.crit_chance)
	_assert_test(stats.attack_speed_mult >= 1.17, "Assassin boosts attack speed (%.2f)" % stats.attack_speed_mult)
	_assert_test(csm.get_equipped_active_skill_id(1) == &"shadow_step", "Assassin default [R] is Shadow Step")
	_assert_test(csm.get_equipped_active_skill_id(2) == &"phantom_flurry", "Assassin default [V] is Phantom Flurry")

	# Unlock & switch to Mage
	_assert_test(csm.unlock_class(&"mage", true), "Unlocked & switched to Mage")
	_assert_test(stats.skill_power >= 6, "Mage grants +6 Skill Power (%d)" % stats.skill_power)
	_assert_test(stats.max_stamina_bonus >= 20.0, "Mage grants +20 Max Stamina bonus")
	_assert_test(stats.get_stamina_regen_multiplier() >= 1.39, "Mage grants +40%% stamina/mana regen")
	_assert_test(csm.get_equipped_active_skill_id(1) == &"arcane_bolt", "Mage default [R] is Arcane Bolt")
	_assert_test(csm.get_equipped_active_skill_id(2) == &"arcane_nova", "Mage default [V] is Arcane Nova")

	csm.free()
	stats.free()


func test_3_skill_books_and_compatibility_matrix() -> void:
	print("\n--- 3. Testing 10 Skill Books Learning & Class Compatibility Matrix ---")
	var csm := ClassSkillManager.new()
	csm._load_registries()

	var all_book_ids: Array[StringName] = [
		&"flame_cleave", &"aegis_shockwave", &"venom_kunai", &"mirage_strike",
		&"meteor_flare", &"frost_lance", &"second_wind",
		&"vampiric_edge", &"overcharge_mastery", &"fortune_seeker",
	]
	for sid in all_book_ids:
		_assert_test(csm.learn_skill_from_book(sid), "Learned skill book '%s'" % String(sid))
	_assert_test(csm.learned_book_skills.size() == 10, "All 10 book skills stored in Grimoire library")
	_assert_test(not csm.learn_skill_from_book(&"flame_cleave"), "Duplicate learn of 'flame_cleave' rejected cleanly")

	# Strict compatibility enforcement
	_assert_test(csm.is_skill_compatible_with_class(&"flame_cleave", &"swordsman"), "Flame Cleave compatible with Swordsman")
	_assert_test(not csm.is_skill_compatible_with_class(&"flame_cleave", &"mage"), "Flame Cleave REJECTED on Mage")
	_assert_test(not csm.is_skill_compatible_with_class(&"flame_cleave", &"assassin"), "Flame Cleave REJECTED on Assassin")
	_assert_test(csm.is_skill_compatible_with_class(&"venom_kunai", &"assassin"), "Venom Kunai compatible with Assassin")
	_assert_test(not csm.is_skill_compatible_with_class(&"venom_kunai", &"swordsman"), "Venom Kunai REJECTED on Swordsman")
	_assert_test(csm.is_skill_compatible_with_class(&"mirage_strike", &"assassin"), "Mirage Strike compatible with Assassin")
	_assert_test(csm.is_skill_compatible_with_class(&"mirage_strike", &"swordsman"), "Mirage Strike compatible with Swordsman")
	_assert_test(not csm.is_skill_compatible_with_class(&"mirage_strike", &"mage"), "Mirage Strike REJECTED on Mage")
	_assert_test(csm.is_skill_compatible_with_class(&"frost_lance", &"mage"), "Frost Lance compatible with Mage")
	_assert_test(not csm.is_skill_compatible_with_class(&"frost_lance", &"swordsman"), "Frost Lance REJECTED on Swordsman")
	_assert_test(csm.is_skill_compatible_with_class(&"meteor_flare", &"mage"), "Meteor Flare compatible with Mage")
	_assert_test(not csm.is_skill_compatible_with_class(&"meteor_flare", &"swordsman"), "Meteor Flare REJECTED on Swordsman")
	_assert_test(csm.is_skill_compatible_with_class(&"vampiric_edge", &"swordsman"), "Vampiric Edge compatible with Swordsman")
	_assert_test(csm.is_skill_compatible_with_class(&"vampiric_edge", &"assassin"), "Vampiric Edge compatible with Assassin")
	_assert_test(not csm.is_skill_compatible_with_class(&"vampiric_edge", &"mage"), "Vampiric Edge REJECTED on Mage")

	for uni in [&"second_wind", &"overcharge_mastery", &"fortune_seeker"]:
		for cid in ClassSkillManager.CLASS_ORDER:
			_assert_test(csm.is_skill_compatible_with_class(uni, cid), "Universal skill '%s' compatible with '%s'" % [String(uni), String(cid)])

	csm.free()


func test_4_skill_tree_unlock_socket_swap_and_respec() -> void:
	print("\n--- 4. Testing Skill Tree Prerequisites, [SWAP] Sockets, Loadout & Respec ---")
	var stats := CharacterStats.new()
	stats.add_gold(200)
	var csm := ClassSkillManager.new()
	csm._load_registries()
	csm.bind_character_stats(stats)
	csm.unlock_class(&"swordsman", true)
	csm.grant_skill_points(10)

	# Learn books needed for swap testing
	for sid in [&"flame_cleave", &"meteor_flare", &"vampiric_edge", &"fortune_seeker", &"second_wind"]:
		csm.learn_skill_from_book(sid)

	# Tier-2 node locked until prerequisite Tier-1 node is unlocked
	_assert_test(not csm.can_unlock_tree_node(&"sw_active_socket"), "Tier-2 Active Socket blocked without Tier-1 prerequisite")
	_assert_test(csm.unlock_tree_node(&"sw_iron_guard"), "Unlocked Tier-1 Iron Guard (1 SP)")
	_assert_test(csm.unlock_tree_node(&"sw_blade_edge"), "Unlocked Tier-1 Blade Edge (1 SP)")
	_assert_test(csm.unlock_tree_node(&"sw_active_socket"), "Unlocked Tier-2 Active [SWAP] Socket after prerequisite")
	_assert_test(csm.unlock_tree_node(&"sw_passive_socket_1"), "Unlocked Tier-2 Passive [SWAP] Socket 1")
	_assert_test(csm.unlock_tree_node(&"sw_passive_socket_2"), "Unlocked Tier-3 Passive [SWAP] Socket 2")

	# Active Socket swap validation
	_assert_test(not csm.swap_socket_skill(&"sw_active_socket", &"meteor_flare"), "Incompatible Mage skill rejected in Swordsman Active Socket")
	_assert_test(not csm.swap_socket_skill(&"sw_active_socket", &"fortune_seeker"), "Passive skill rejected in Active Socket")
	_assert_test(csm.swap_socket_skill(&"sw_active_socket", &"flame_cleave"), "Swapped Swordsman Active Socket to Flame Cleave")
	_assert_test(csm.get_node_effective_skill_id(&"sw_active_socket") == &"flame_cleave", "Active Socket effective skill updated to Flame Cleave")
	_assert_test(csm.get_equipped_active_skill_id(1) == &"flame_cleave", "Slot [R] auto-synced to Flame Cleave after replacing Sword Wave socket")

	# Passive Socket swap validation + live stat bonuses
	_assert_test(not csm.swap_socket_skill(&"sw_passive_socket_1", &"flame_cleave"), "Active skill rejected in Passive Socket")
	_assert_test(csm.swap_socket_skill(&"sw_passive_socket_1", &"vampiric_edge"), "Socketed Vampiric Edge into Passive Socket 1")
	_assert_test(not csm.swap_socket_skill(&"sw_passive_socket_2", &"vampiric_edge"), "Duplicate passive Vampiric Edge rejected in Passive Socket 2")
	_assert_test(csm.swap_socket_skill(&"sw_passive_socket_2", &"fortune_seeker"), "Socketed Fortune Seeker into Passive Socket 2")
	_assert_test(stats.get_gold_multiplier() >= 1.29, "Fortune Seeker increased gold multiplier to %.2f" % stats.get_gold_multiplier())
	_assert_test(stats.get_exp_multiplier() >= 1.19, "Fortune Seeker increased EXP multiplier to %.2f" % stats.get_exp_multiplier())

	# Equip active loadout [V] to Second Wind
	_assert_test(csm.equip_active_skill(2, &"second_wind"), "Equipped Universal Second Wind to [V] slot")
	_assert_test(csm.get_equipped_active_skill_id(2) == &"second_wind", "Slot [V] is Second Wind")

	# Respec refunds all spent SP, resets nodes/sockets, preserves learned Skill Books!
	var spent_before: int = csm.get_spent_skill_points()
	var gold_before: int = stats.gold
	_assert_test(spent_before == 5, "SP spent before Respec: %d" % spent_before)
	_assert_test(csm.respec_active_class(50, stats), "Respec succeeded for 50 Gold")
	_assert_test(stats.gold == gold_before - 50, "Respec deducted exactly 50 Gold")
	_assert_test(csm.get_spent_skill_points() == 0, "Respec refunded all spent SP")
	_assert_test(csm.get_available_skill_points() == 10, "All 10 SP available again after Respec")
	_assert_test(csm.learned_book_skills.size() == 5, "Respec preserved all learned Skill Books")
	_assert_test(not csm.is_node_unlocked(&"sw_iron_guard"), "Tree nodes cleared after Respec")

	csm.free()
	stats.free()


func test_5_runtime_combat_skills_status_and_ui() -> void:
	print("\n--- 5. Testing Live Execution of Class Skills, Status Effects, Staff Attack & SkillTreeUI ---")
	var arena_scene: PackedScene = load("res://scenes/world/combat_arena.tscn") as PackedScene
	var arena: CombatArena = arena_scene.instantiate() as CombatArena
	get_root().add_child(arena)
	await _wait_physics_frames(4)

	var pl: Player = arena.player
	var slime: BaseEnemy = arena.get_node_or_null("YSortEntities/DummySlime1") as BaseEnemy
	_assert_test(pl != null and pl.class_skill_manager != null, "Player spawned with ClassSkillManager")
	_assert_test(slime != null, "DummySlime1 present for live skill combat test")

	# Ensure plenty of HP on slime so we can test multiple skills & DoTs
	slime.health_component.max_health = 400
	slime.health_component.current_health = 400
	pl.global_position = Vector2(0.0, 0.0)
	slime.global_position = Vector2(44.0, 0.0)
	pl.last_movement_direction = Vector2.RIGHT

	var csm := pl.class_skill_manager
	for cid in [&"swordsman", &"assassin", &"mage"]:
		csm.unlock_class(cid, false)
	for sid in [&"flame_cleave", &"aegis_shockwave", &"venom_kunai", &"mirage_strike", &"frost_lance", &"meteor_flare", &"second_wind"]:
		csm.learn_skill_from_book(sid)

	# 1. Swordsman: Flame Cleave -> applies BURN + damages slime!
	csm.switch_class(&"swordsman")
	pl.current_stamina = pl.max_stamina
	pl.ranged_cooldown_timer = 0.0
	var hp_pre_flame: int = slime.health_component.current_health
	var res_flame := SkillExecutor.execute_skill(pl, &"flame_cleave", 1)
	await _wait_physics_frames(10)
	_assert_test(bool(res_flame.get("ok", false)), "Swordsman Flame Cleave executed cleanly")
	_assert_test(slime.health_component.current_health < hp_pre_flame, "Flame Cleave projectile damaged slime")
	_assert_test(slime.has_status_effect(&"burn"), "Flame Cleave applied BURN status effect to slime")

	# Verify BURN DoT ticks over ~0.75s (45 physics frames at 60Hz)
	var hp_after_impact: int = slime.health_component.current_health
	await _wait_physics_frames(45)
	_assert_test(slime.health_component.current_health < hp_after_impact, "BURN status ticked DoT damage over time")

	# 2. Swordsman: Aegis Shockwave -> AoE damage + stun!
	pl.current_stamina = pl.max_stamina
	pl.aoe_cooldown_timer = 0.0
	slime.global_position = Vector2(36.0, 0.0)
	var hp_pre_aegis: int = slime.health_component.current_health
	var res_aegis := SkillExecutor.execute_skill(pl, &"aegis_shockwave", 2)
	_assert_test(bool(res_aegis.get("ok", false)), "Swordsman Aegis Shockwave executed cleanly")
	_assert_test(slime.health_component.current_health < hp_pre_aegis, "Aegis Shockwave dealt AoE damage to nearby enemy")
	_assert_test(slime.parry_stun_timer > 0.0, "Aegis Shockwave stunned nearby enemy")

	# 3. Assassin: Shadow Step + Venom Kunai (POISON)
	csm.switch_class(&"assassin")
	pl.current_stamina = pl.max_stamina
	pl.ranged_cooldown_timer = 0.0
	var pos_before_step: Vector2 = pl.global_position
	var res_step := SkillExecutor.execute_skill(pl, &"shadow_step", 1)
	_assert_test(bool(res_step.get("ok", false)), "Assassin Shadow Step executed cleanly")
	_assert_test(pl.global_position.distance_to(pos_before_step) > 20.0, "Shadow Step blinked player forward cleanly")

	pl.global_position = Vector2(0.0, 0.0)
	slime.global_position = Vector2(46.0, 0.0)
	if slime.hurtbox_component:
		slime.hurtbox_component.is_invulnerable = false
	if slime.health_component:
		slime.health_component.is_invulnerable = false
	pl.last_movement_direction = Vector2.RIGHT
	pl.current_stamina = pl.max_stamina
	pl.ranged_cooldown_timer = 0.0
	await _wait_physics_frames(2)
	var res_kunai := SkillExecutor.execute_skill(pl, &"venom_kunai", 1)
	await _wait_physics_frames(12)
	_assert_test(bool(res_kunai.get("ok", false)), "Assassin Venom Kunai executed cleanly")
	_assert_test(slime.has_status_effect(&"poison"), "Venom Kunai applied POISON status effect")

	# 4. Mage: Frost Lance (SLOW) + Meteor Flare (AoE BURN) + Arcane Nova + Staff Ranged Basic Attack!
	csm.switch_class(&"mage")
	pl.global_position = Vector2(0.0, 0.0)
	slime.global_position = Vector2(54.0, 0.0)
	if slime.hurtbox_component:
		slime.hurtbox_component.is_invulnerable = false
	if slime.health_component:
		slime.health_component.is_invulnerable = false
	pl.last_movement_direction = Vector2.RIGHT
	pl.current_stamina = pl.max_stamina
	pl.ranged_cooldown_timer = 0.0
	var base_spd_before_slow: float = slime.velocity_component.max_speed if slime.velocity_component else slime.move_speed
	await _wait_physics_frames(2)
	var res_frost := SkillExecutor.execute_skill(pl, &"frost_lance", 1)
	await _wait_physics_frames(12)
	_assert_test(bool(res_frost.get("ok", false)), "Mage Frost Lance executed cleanly")
	_assert_test(slime.has_status_effect(&"slow"), "Frost Lance applied SLOW status effect")
	var slowed_spd: float = slime.velocity_component.max_speed if slime.velocity_component else slime.move_speed
	_assert_test(slowed_spd < base_spd_before_slow, "SLOW reduced enemy movement speed (%.1f -> %.1f)" % [base_spd_before_slow, slowed_spd])

	pl.current_stamina = pl.max_stamina
	pl.aoe_cooldown_timer = 0.0
	var res_meteor := SkillExecutor.execute_skill(pl, &"meteor_flare", 2)
	await _wait_physics_frames(4)
	_assert_test(bool(res_meteor.get("ok", false)), "Mage Meteor Flare executed cleanly")

	# Test Mage Staff Ranged Basic Attack!
	var staff: EquipmentData = load("res://resources/equipment/apprentice_staff.tres") as EquipmentData
	pl.inventory_manager.add_item(staff, 1)
	var slot_idx: int = -1
	for si in range(pl.inventory_manager.get_slot_count()):
		var sd := pl.inventory_manager.get_slot_data(si)
		if not sd.is_empty() and not sd.get("is_empty", true):
			var it := sd.get("item_data") as ItemData
			if it and it.item_id == &"apprentice_staff":
				slot_idx = si
				break
	_assert_test(slot_idx >= 0 and pl.equipment_manager.equip_from_inventory(slot_idx), "Equipped Apprentice Staff")
	_assert_test(pl.get_equipped_weapon_style() == &"staff", "Player weapon style detected as &'staff'")
	pl.state_machine.transition_to(&"idle")
	pl.trigger_attack()
	await _wait_physics_frames(6)
	var found_staff_bolt: bool = false
	for ch in pl.get_parent().get_children():
		if ch is ArcaneBoltProjectile and ch.name.begins_with("StaffMagicBolt"):
			found_staff_bolt = true
			break
	_assert_test(found_staff_bolt, "Mage basic attack with Staff fired a ranged StaffMagicBolt projectile")

	# 5. Universal Second Wind heal + stamina recovery
	pl.health_component.current_health = 50
	pl.current_stamina = 15.0
	pl.aoe_cooldown_timer = 0.0
	var res_sw := SkillExecutor.execute_skill(pl, &"second_wind", 2)
	_assert_test(bool(res_sw.get("ok", false)), "Universal Second Wind executed cleanly")
	_assert_test(pl.health_component.current_health > 50, "Second Wind healed player HP")
	_assert_test(pl.current_stamina > 30.0, "Second Wind restored player stamina")

	# 6. SkillTreeUI mount, open/close & HUD ClassBadge presence
	var st_ui := arena.get_node_or_null("HUD/SkillTreeUI") as SkillTreeUI
	_assert_test(st_ui != null, "SkillTreeUI auto-mounted in WorldBase HUD")
	if st_ui:
		st_ui.open_ui(pl)
		await _wait_physics_frames(2)
		_assert_test(SkillTreeUI.is_any_open(), "SkillTreeUI opens cleanly")
		_assert_test(pl.is_input_locked, "Player gameplay input locked while SkillTreeUI is open")
		st_ui.close_ui()
		await _wait_physics_frames(2)
		_assert_test(not SkillTreeUI.is_any_open(), "SkillTreeUI closes cleanly")

	arena.queue_free()
	await _wait_physics_frames(4)


func test_6_save_load_and_legacy_compatibility() -> void:
	print("\n--- 6. Testing Save/Load Round-Trip & Legacy Save Backwards-Compatibility ---")
	var stats := CharacterStats.new()
	stats.level = 5
	var csm := ClassSkillManager.new()
	csm._load_registries()
	csm.bind_character_stats(stats)
	csm.unlock_class(&"swordsman", false)
	csm.unlock_class(&"mage", true)
	csm.grant_skill_points(6)
	csm.learn_skill_from_book(&"frost_lance")
	csm.learn_skill_from_book(&"overcharge_mastery")
	csm.unlock_tree_node(&"mg_mana_flow")
	csm.unlock_tree_node(&"mg_spellcraft")
	csm.unlock_tree_node(&"mg_active_socket")
	csm.unlock_tree_node(&"mg_passive_socket_1")
	csm.swap_socket_skill(&"mg_active_socket", &"frost_lance")
	csm.swap_socket_skill(&"mg_passive_socket_1", &"overcharge_mastery")
	csm.equip_active_skill(1, &"frost_lance")

	var saved: Dictionary = csm.export_save_data()
	csm.reset_all()
	_assert_test(csm.active_class_id == &"novice" and csm.learned_book_skills.is_empty(), "Reset cleared ClassSkillManager cleanly")

	csm.import_save_data(saved)
	_assert_test(csm.active_class_id == &"mage", "Save/Load restored active class 'mage'")
	_assert_test(csm.is_class_unlocked(&"swordsman") and csm.is_class_unlocked(&"mage"), "Save/Load restored unlocked classes")
	_assert_test(csm.is_skill_learned(&"frost_lance") and csm.is_skill_learned(&"overcharge_mastery"), "Save/Load restored learned Skill Books")
	_assert_test(csm.is_node_unlocked(&"mg_active_socket", &"mage"), "Save/Load restored unlocked skill tree nodes")
	_assert_test(csm.get_node_effective_skill_id(&"mg_active_socket", &"mage") == &"frost_lance", "Save/Load restored Active Socket override")
	_assert_test(csm.get_node_effective_skill_id(&"mg_passive_socket_1", &"mage") == &"overcharge_mastery", "Save/Load restored Passive Socket override")
	_assert_test(csm.get_equipped_active_skill_id(1, &"mage") == &"frost_lance", "Save/Load restored equipped [R] slot")

	# Legacy save fallback (empty dict — simulates pre-Class-system v1 save!)
	csm.import_save_data({})
	_assert_test(csm.active_class_id == &"novice", "Legacy save cleanly defaults to Novice")
	_assert_test(csm.is_class_unlocked(&"novice") and csm.unlocked_classes.size() == 1, "Legacy save has Novice unlocked")
	_assert_test(csm.get_available_skill_points() == 4, "Legacy Lv.5 save retroactively grants 4 SP (level - 1)")

	csm.free()
	stats.free()
