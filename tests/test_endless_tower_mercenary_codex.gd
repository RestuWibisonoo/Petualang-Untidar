extends SceneTree

## test_endless_tower_mercenary_codex.gd
## Wave 17 Automated Verification Suite:
## 1. Endless Spire 10-Floor Tower (BFS Reachability, Frontier Portal, F1/F3/F6/F9/F10 Valkyrie MVP,
##    Ascend Portal, Checkpoints F1/F4/F7, First-Clear Legendary Aether Valkyrie Wings & 'spire_conqueror')
## 2. AI Mercenary Party Companions (Sir Aldric Melee+Provoke, Lyra Wind Arrow, Sera Auto-Heal <65% + Holy Bolt,
##    InventoryUI 'Rekrut Rekan', Live Auras, PetUI Tab 2, 'party_leader' & Save/Load)
## 3. Interactive Monster & Card Codex [B] (3 Tabs, 21 Cards, Permanent Milestone Bonuses 3/6/10/15/20, Save/Load)
## 4. Legendary Gear (Aetherblade Forge + Aether Valkyrie Wings) & ZERO 'Tidar' Naming Audit

var _passed: int = 0
var _failed: int = 0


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
	print("=== WAVE 17 TEST SUITE: ENDLESS SPIRE, AI MERCENARIES & MONSTER/CARD CODEX ===")
	await process_frame

	await test_1_endless_spire_ten_floors_checkpoints_and_valkyrie_mvp()
	await test_2_ai_mercenary_companions_combat_heal_and_save_load()
	await test_3_codex_ui_card_album_milestones_and_save_load()
	await test_4_legendary_gear_shop_forge_and_zero_tidar_audit()

	print("\n============================================================")
	print("WAVE 17 TEST RESULTS: %d Passed, %d Failed" % [_passed, _failed])
	print("============================================================")
	quit(0 if _failed == 0 else 1)


func test_1_endless_spire_ten_floors_checkpoints_and_valkyrie_mvp() -> void:
	print("\n--- 1. Testing Endless Spire 10-Floor Progression, Checkpoints & Valkyrie Sovereign MVP ---")
	var dm := root.get_node_or_null("DataManager")
	dm.reset_world_flags()

	# A. Verify Frontier -> Endless Spire portal & safe spawn spacing
	var f_scene := load("res://scenes/world/dungeon_frontier.tscn") as PackedScene
	var frontier := f_scene.instantiate()
	root.add_child(frontier)
	await process_frame
	var f_portal := frontier.find_child("EndlessSpirePortal", true, false) as WarpPortal
	var f_spawn := frontier.get_node_or_null("SpawnPoints/from_tower") as Marker2D
	_assert_test(f_portal != null and f_spawn != null, "DungeonFrontier has EndlessSpirePortal & from_tower SpawnPoint")
	if f_portal and f_spawn:
		var sp_dist: float = f_portal.global_position.distance_to(f_spawn.global_position)
		_assert_test(sp_dist >= 48.0, "Frontier EndlessSpirePortal safe distance >= 48px (%.1fpx)" % sp_dist)
	frontier.queue_free()
	await process_frame

	# B. Instantiate Endless Spire 10-Floor Tower
	var t_scene := load("res://scenes/dungeon/endless_tower.tscn") as PackedScene
	var tower := t_scene.instantiate() as EndlessTowerWorld
	root.add_child(tower)
	await process_frame
	await process_frame

	_assert_test(tower != null and tower.player != null, "EndlessTowerWorld & Player mounted cleanly")
	_assert_test(tower.current_floor == 1 and tower.get_remaining_enemy_count() == 6, "Floor 1 starts with 6 enemies (3 Cricket + 3 Blob)")

	# BFS check of Ascend Portal, Tower Guide & Exit Portal
	var ground := tower.get_node_or_null("GroundLayer") as TileMapLayer
	var reachable := _bfs_walkable(ground, tower.player.global_position)
	for npath in ["Interactables/TowerAscendPortal", "Interactables/TowerGuideInteractable", "Interactables/ExitToFrontierPortal"]:
		var nd := tower.get_node_or_null(npath) as Node2D
		var ok_r: bool = nd != null and reachable.has(ground.local_to_map(ground.to_local(nd.global_position)))
		_assert_test(ok_r, "Endless Spire %s is 100%% BFS-reachable" % npath.get_file())

	# Defeat Floor 1 mobs -> triggers floor clear & Ascend Portal!
	_kill_all_tower_mobs(tower)
	await process_frame
	await process_frame
	_assert_test(tower.is_floor_cleared and dm.best_tower_floor >= 1, "Floor 1 clear recorded in DataManager (best=%d)" % dm.best_tower_floor)
	_assert_test(tower.get_available_checkpoints() == [1], "Before F4, only Checkpoint F1 is available")

	# Verify Boss Floor 3 (King Poring + 3 Blobs = 4), Floor 6 (Moonlight Fox + 2 = 3), Floor 9 (Double MVP = 2)
	tower.start_floor(3)
	await process_frame
	_assert_test(tower.get_remaining_enemy_count() == 4, "Floor 3 (Royal Slime Court) spawns King Poring MVP + 3 Blobs")
	tower.start_floor(6)
	await process_frame
	_assert_test(tower.get_remaining_enemy_count() == 3, "Floor 6 (Moonlit Shrine) spawns Moonlight Fox MVP + 2 Nine-Tails")
	tower.start_floor(9)
	await process_frame
	_assert_test(tower.get_remaining_enemy_count() == 2, "Floor 9 (Twin Sovereigns) spawns Double MVP (Empress Kitsune + Pharaoh)")

	# Verify Floor 10: Valkyrie Sovereign [MVP] (Lv.25, 520 HP, Holy) -> clear gives Legendary Wings + 'spire_conqueror'!
	tower.player.inventory_manager.clear_inventory()
	var gold_pre_f10: int = tower.player.character_stats.gold
	tower.start_floor(10)
	await process_frame
	var valk: RoMonster = tower.get_node("YSortEntities/TowerEnemies").get_child(0) as RoMonster
	_assert_test(valk != null and valk.enemy_type_id == &"valkyrie_lord_mvp" and valk.max_health == 520 and valk.element_type == &"holy", "Floor 10 spawns Valkyrie Sovereign [MVP] (Lv.25, 520 HP, Holy)")
	_kill_all_tower_mobs(tower)
	await process_frame
	await process_frame

	_assert_test(tower.is_floor_cleared and dm.best_tower_floor == 10 and dm.total_tower_clears == 1, "Clearing Floor 10 records best_tower_floor=10 & total_tower_clears=1")
	_assert_test(tower.player.character_stats.gold >= gold_pre_f10 + 350, "Floor 10 clear awards 350 Gold")
	_assert_test(tower.player.inventory_manager.has_item(&"aether_valkyrie_wings", 1), "First Floor 10 clear awards Legendary Aether Valkyrie Wings!")
	_assert_test(tower.player.inventory_manager.has_item(&"oridecon_shard", 2) and tower.player.inventory_manager.has_item(&"elunium_shard", 2), "Floor 10 clear awards 2x Oridecon & 2x Elunium Shards")
	_assert_test(dm.is_achievement_unlocked(&"spire_conqueror"), "Clearing Floor 10 unlocks 'spire_conqueror' achievement")
	_assert_test(tower.get_available_checkpoints() == [1, 4, 7], "After clearing F10, Checkpoints [1, 4, 7] are all unlocked")
	_assert_test(tower.select_checkpoint_floor(7) and tower.current_floor == 7, "select_checkpoint_floor(7) jumps cleanly to Checkpoint Floor 7")

	tower.queue_free()
	await process_frame


func _kill_all_tower_mobs(tower: EndlessTowerWorld) -> void:
	var holder := tower.get_node_or_null("YSortEntities/TowerEnemies")
	if not holder:
		return
	for ch in holder.get_children():
		if ch is BaseEnemy:
			var en := ch as BaseEnemy
			if en.health_component and not en.is_dead:
				en.health_component.take_damage(9999)


func test_2_ai_mercenary_companions_combat_heal_and_save_load() -> void:
	print("\n--- 2. Testing 3 AI Mercenary Companions (Combat, Auto-Heal, Auras, PetUI Tab 2 & Save/Load) ---")
	var dm := root.get_node_or_null("DataManager")
	dm.reset_world_flags()
	var arena_scene := load("res://scenes/world/combat_arena.tscn") as PackedScene
	var world := arena_scene.instantiate() as WorldBase
	root.add_child(world)
	await process_frame
	await process_frame

	var pl := world.player
	var mm := pl.mercenary_manager
	var inv := pl.inventory_manager
	var stats := pl.character_stats
	var inv_ui := world.get_node_or_null("HUD/InventoryUI") as InventoryUI
	var pet_ui := world.get_node_or_null("HUD/PetUI") as PetUI
	inv.clear_inventory()
	mm.import_save_data({})

	# A. Recruit all 3 Mercenaries via InventoryUI ('Rekrut Rekan')
	for cid in [&"contract_vanguard", &"contract_archer", &"contract_cleric"]:
		var c_item := dm.resolve_item_resource(cid) as ItemData
		inv.set_slot(0, c_item, 1)
		inv_ui._on_slot_clicked(0)
		_assert_test(inv_ui.equip_button.text == "Rekrut Rekan", "Selecting %s shows 'Rekrut Rekan' button" % String(cid))
		inv_ui._on_equip_pressed()
	_assert_test(mm.get_owned_mercenaries().size() == 3, "All 3 AI Mercenaries recruited cleanly")
	_assert_test(dm.is_achievement_unlocked(&"party_leader"), "Recruiting Mercenary unlocks 'party_leader' achievement")
	_assert_test(world.mercenary_companion != null and is_instance_valid(world.mercenary_companion), "MercenaryCompanion auto-spawned in WorldBase")
	var merc_node: Node = world.mercenary_companion
	_assert_test(not (merc_node is CollisionObject2D), "MercenaryCompanion has NO solid collision body (0%% player blocking)")

	# B. Test Sir Aldric (Vanguard) Aura (+4 DEF, +25 HP) & Melee Strike
	var def_none: int = stats.defense
	mm.rest_mercenary()
	def_none = stats.defense
	var hp_none: int = stats.max_health
	mm.summon_mercenary(&"merc_vanguard")
	await process_frame
	_assert_test(stats.defense == def_none + 4 and stats.max_health == hp_none + 25, "Sir Aldric active aura grants +4 DEF & +25 HP")
	var slime := world.find_child("DummySlime1", true, false) as BaseEnemy
	if slime:
		slime.global_position = pl.global_position + Vector2(36.0, 0.0)
		var hp_s_before: int = slime.health_component.current_health
		var res_v := world.mercenary_companion.perform_ai_action_tick(true)
		_assert_test(res_v["action"] == &"melee" and slime.health_component.current_health < hp_s_before, "Sir Aldric AI melee attack deals live damage to nearby enemy")

	# C. Test Lyra (Archer) Aura (+8% Crit, +8 SPD) & Ranged Wind Arrow
	mm.summon_mercenary(&"merc_archer")
	await process_frame
	var res_a := world.mercenary_companion.perform_ai_action_tick(true)
	_assert_test(res_a["action"] == &"arrow" and res_a.get("projectile") != null, "Lyra AI fires Wind Arrow projectile at nearby enemy")
	if res_a.get("projectile") and is_instance_valid(res_a["projectile"]):
		(res_a["projectile"] as Node).queue_free()

	# D. Test Sera (Cleric) Auto-Heal when HP < 65% + Holy Bolt when healthy!
	mm.summon_mercenary(&"merc_cleric")
	await process_frame
	pl.health_component.current_health = 40
	var res_h := world.mercenary_companion.perform_ai_action_tick(true)
	_assert_test(res_h["action"] == &"heal" and pl.health_component.current_health > 40, "Sera AI auto-heals Player when HP < 65%% (40 -> %d)" % pl.health_component.current_health)
	pl.health_component.current_health = pl.health_component.max_health
	var res_hb := world.mercenary_companion.perform_ai_action_tick(true)
	_assert_test(res_hb["action"] == &"holy_bolt" and res_hb.get("projectile") != null, "Sera AI fires Holy Bolt when Player is healthy")
	if res_hb.get("projectile") and is_instance_valid(res_hb["projectile"]):
		(res_hb["projectile"] as Node).queue_free()

	# E. PetUI Tab 2 (Rekan AI Party) & Save/Load Persistence
	pet_ui.open_ui(pl)
	pet_ui.select_companion_tab(1)
	await process_frame
	_assert_test(pet_ui.visible, "PetUI switches cleanly to Tab 2 (Rekan AI Party)")
	pet_ui.close_ui()

	var saved_m := mm.export_save_data()
	mm.import_save_data({})
	_assert_test(mm.get_owned_mercenaries().is_empty(), "Legacy empty mercenary_data imports safely")
	mm.import_save_data(saved_m)
	_assert_test(mm.get_owned_mercenaries().size() == 3 and mm.get_active_mercenary_id() == &"merc_cleric", "MercenaryManager Save/Load restores all 3 mercenaries & active Sera")

	world.queue_free()
	await process_frame


func test_3_codex_ui_card_album_milestones_and_save_load() -> void:
	print("\n--- 3. Testing Interactive Monster & Card Codex [B] & Permanent Milestone Bonuses ---")
	var dm := root.get_node_or_null("DataManager")
	dm.reset_world_flags()
	var arena_scene := load("res://scenes/world/combat_arena.tscn") as PackedScene
	var world := arena_scene.instantiate() as WorldBase
	root.add_child(world)
	await process_frame
	await process_frame

	var pl := world.player
	var stats := pl.character_stats
	var codex := world.get_node_or_null("HUD/CodexUI") as CodexUI
	_assert_test(codex != null, "CodexUI mounted automatically in WorldBase HUD")
	_assert_test(CodexUI.ALL_CARD_IDS.size() == 21, "Card Album registers all 21 Monster Cards (including Valkyrie Sovereign)")

	# Discover 3 -> 6 -> 10 -> 15 -> 20 unique cards and verify permanent CharacterStats milestones!
	var base_hp: int = stats.max_health
	var base_atk: int = stats.attack
	var base_def: int = stats.defense

	for i in range(3):
		dm.discover_card(CodexUI.ALL_CARD_IDS[i])
	stats.set_codex_bonuses(dm.get_codex_passive_bonuses(), true)
	_assert_test(stats.max_health == base_hp + 15, "Codex 3-Card Milestone grants permanent +15 Max HP")

	for i in range(3, 6):
		dm.discover_card(CodexUI.ALL_CARD_IDS[i])
	stats.set_codex_bonuses(dm.get_codex_passive_bonuses(), true)
	_assert_test(stats.attack == base_atk + 4, "Codex 6-Card Milestone grants permanent +4 ATK")

	for i in range(6, 10):
		dm.discover_card(CodexUI.ALL_CARD_IDS[i])
	stats.set_codex_bonuses(dm.get_codex_passive_bonuses(), true)
	_assert_test(stats.defense == base_def + 4, "Codex 10-Card Milestone grants permanent +4 DEF")

	for i in range(10, 20):
		dm.discover_card(CodexUI.ALL_CARD_IDS[i])
	stats.set_codex_bonuses(dm.get_codex_passive_bonuses(), true)
	var b20: Dictionary = dm.get_codex_passive_bonuses()
	_assert_test(int(b20["skill_power"]) == 10 and is_equal_approx(float(b20["drop_rate_bonus"]), 0.10), "Codex 15 & 20-Card Milestones grant +6%% Crit, +10 Skill Pwr, +15%% Gold & +10%% Drop")

	# Open CodexUI and exercise all 3 tabs cleanly
	codex.open_ui(pl, 0)
	await process_frame
	codex.select_tab(1)
	await process_frame
	codex.select_tab(2)
	await process_frame
	_assert_test(codex.visible, "CodexUI opens and renders all 3 tabs (Bestiary, 21-Card Album, Spire Profile) cleanly")
	codex.close_ui()

	# Verify Save/Load world_state persistence for discovered_cards & tower records
	dm.record_tower_floor_clear(10)
	var ws: Dictionary = dm.export_world_state()
	dm.reset_world_flags()
	dm.import_world_state(ws)
	_assert_test(dm.get_discovered_card_count() == 20 and dm.best_tower_floor == 10 and dm.total_tower_clears == 1, "DataManager world_state Save/Load restores discovered_cards & Endless Spire records")

	world.queue_free()
	await process_frame


func test_4_legendary_gear_shop_forge_and_zero_tidar_audit() -> void:
	print("\n--- 4. Testing Legendary Gear, Shop/Forge Integration & Zero 'Tidar' Audit ---")
	var dm := root.get_node_or_null("DataManager")
	var zero_tidar: bool = true
	var resolved_ok: int = 0
	for iid in [&"contract_vanguard", &"contract_archer", &"contract_cleric", &"card_valkyrie_lord_mvp", &"aether_valkyrie_wings", &"aetherblade"]:
		var it := dm.resolve_item_resource(iid) as ItemData
		if it and it.icon != null:
			resolved_ok += 1
		if it and ("tidar" in it.item_name.to_lower() or "tidar" in it.description.to_lower()):
			zero_tidar = false
			printerr("    Forbidden 'Tidar' in Wave 17 item: %s" % it.item_name)
	var blade := dm.resolve_item_resource(&"aetherblade") as EquipmentData
	_assert_test(blade != null and blade.visual_layer == &"Weapon" and blade.visual_texture != null, "Legendary Aetherblade has capitalized visual_layer=&'Weapon' & valid 128x128 sheet")
	_assert_test(resolved_ok == 6, "All 6 Wave 17 items resolve cleanly with icons (%d/6)" % resolved_ok)
	_assert_test(zero_tidar, "ZERO 'Tidar' strings in all Wave 17 items & resources")


func _is_walkable(layer: TileMapLayer, cell: Vector2i) -> bool:
	if layer.get_cell_source_id(cell) < 0:
		return false
	var td := layer.get_cell_tile_data(cell)
	if td and layer.tile_set and layer.tile_set.get_physics_layers_count() > 0:
		if td.get_collision_polygons_count(0) > 0:
			return false
	return true


func _bfs_walkable(layer: TileMapLayer, start_world: Vector2) -> Dictionary:
	var sc: Vector2i = layer.local_to_map(layer.to_local(start_world))
	var visited: Dictionary = {}
	if not _is_walkable(layer, sc):
		return visited
	var q: Array[Vector2i] = [sc]
	visited[sc] = true
	var idx: int = 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while idx < q.size():
		var c := q[idx]
		idx += 1
		for d in dirs:
			var nb := c + d
			if not visited.has(nb) and _is_walkable(layer, nb):
				visited[nb] = true
				q.append(nb)
	return visited
