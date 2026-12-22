extends SceneTree

## test_pets_and_life_skills.gd
## Wave 16 Automated Verification Suite:
## 1. Visual Audit Fix for 4 Wave 10 Weapons + Defensive EquipmentManager._normalize_visual_layer()
## 2. Classic RO Pet Companion System (5 Pets, Hatching via InventoryUI, Loyalty -> Loyal ★ + 'best_friend',
##    Live CharacterStats Bonuses, Auto-Loot + Bag-Full Safety, Taming Treat, Custom Nickname & Save/Load)
## 3. Fishing Mini-Game (Miss, Normal Catch, Perfect Catch, Sunken Pouch) & Ore Mining (3x Strike, Drop, Respawn, 'master_angler')
## 4. BFS Reachability Audit for All 4 FishingSpots & 14 MiningNodes across 6 Maps + ZERO 'Tidar' Policy

var _passed: int = 0
var _failed: int = 0

const WAVE16_ITEMS: Array[StringName] = [
	&"egg_poring", &"egg_hopper", &"egg_wolf_pup", &"egg_fox_spirit", &"egg_golden_scarab",
	&"pet_food", &"taming_treat",
	&"river_carp", &"crystal_trout", &"golden_koi", &"sunken_pouch", &"old_boot", &"iron_ore",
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
	print("=== WAVE 16 TEST SUITE: VISUAL FIX, RO PET COMPANIONS & LIFE SKILLS ===")
	await process_frame

	await test_1_wave10_weapon_visual_fix_and_normalization()
	await test_2_ro_pet_companion_hatching_loyalty_autoloot_taming_and_save()
	await test_3_fishing_minigame_and_ore_mining_lifecycle()
	await test_4_bfs_reachability_and_zero_tidar_policy()

	print("\n============================================================")
	print("WAVE 16 TEST RESULTS: %d Passed, %d Failed" % [_passed, _failed])
	print("============================================================")
	quit(0 if _failed == 0 else 1)


func test_1_wave10_weapon_visual_fix_and_normalization() -> void:
	print("\n--- 1. Testing Wave 10 4-Weapon visual_layer Fix & Defensive Normalization ---")
	var dm := root.get_node_or_null("DataManager")
	var arena_scene := load("res://scenes/world/combat_arena.tscn") as PackedScene
	var world := arena_scene.instantiate()
	root.add_child(world)
	await process_frame
	await process_frame

	var pl := world.find_child("Player", true, false) as Player
	var eqm := pl.equipment_manager
	var vis := pl.modular_visuals
	_assert_test(pl != null and eqm != null and vis != null, "Player, EquipmentManager & ModularVisuals ready")

	for wid in [&"apprentice_staff", &"astral_grimoire", &"twin_daggers", &"shadow_fang"]:
		var eq := dm.resolve_item_resource(wid) as EquipmentData
		_assert_test(eq != null and eq.visual_layer == &"Weapon" and eq.visual_texture != null, "%s has capitalized visual_layer=&'Weapon' and valid texture" % String(wid))
		if eq:
			eqm.equip_item_direct(eq)
			var w_sprite: Sprite2D = vis.get_node_or_null("Weapon") as Sprite2D
			_assert_test(w_sprite != null and w_sprite.visible and w_sprite.texture == eq.visual_texture, "Equipping %s live-applies texture onto ModularVisuals/Weapon" % String(wid))

	# Test defensive lowercase normalization (&"weapon" -> &"Weapon")
	var synth := EquipmentData.new()
	synth.item_id = &"test_lowercase_wep"
	synth.item_name = "Test Lowercase Blade"
	synth.equipment_slot = EquipmentData.EquipmentSlot.WEAPON
	synth.visual_layer = &"weapon" # intentionally lowercase!
	synth.visual_texture = load("res://assets/characters/equipment/iron_sword_sheet.png") as Texture2D
	eqm.equip_item_direct(synth)
	var w_sp2: Sprite2D = vis.get_node_or_null("Weapon") as Sprite2D
	_assert_test(w_sp2 != null and w_sp2.visible and w_sp2.texture == synth.visual_texture, "Defensive _normalize_visual_layer() maps lowercase &'weapon' -> &'Weapon'")

	world.queue_free()
	await process_frame


func test_2_ro_pet_companion_hatching_loyalty_autoloot_taming_and_save() -> void:
	print("\n--- 2. Testing RO Pet Companion System (5 Pets, Feeding, Loyalty, Auto-Loot, Taming & Save/Load) ---")
	var dm := root.get_node_or_null("DataManager")
	dm.reset_world_flags()
	var arena_scene := load("res://scenes/world/combat_arena.tscn") as PackedScene
	var world := arena_scene.instantiate() as WorldBase
	root.add_child(world)
	await process_frame
	await process_frame

	var pl := world.player
	var pm := pl.pet_manager
	var inv := pl.inventory_manager
	var stats := pl.character_stats
	var inv_ui := world.get_node_or_null("HUD/InventoryUI") as InventoryUI
	var pet_ui := world.get_node_or_null("HUD/PetUI") as PetUI
	_assert_test(pm != null and inv_ui != null and pet_ui != null, "PetManager, InventoryUI & PetUI mounted cleanly")

	inv.clear_inventory()
	pm.import_save_data({})

	# A. Hatch all 5 Pet Eggs via InventoryUI ('Tetaskan' button)
	for egg_id in [&"egg_poring", &"egg_hopper", &"egg_wolf_pup", &"egg_fox_spirit", &"egg_golden_scarab"]:
		var egg := dm.resolve_item_resource(egg_id) as ItemData
		inv.set_slot(0, egg, 1)
		inv_ui._on_slot_clicked(0)
		_assert_test(inv_ui.equip_button.text == "Tetaskan", "Selecting %s shows 'Tetaskan' button" % String(egg_id))
		inv_ui._on_equip_pressed()
	_assert_test(pm.get_owned_pets().size() == 5, "All 5 RO Pets hatched cleanly via InventoryUI")
	_assert_test(world.pet_companion != null and is_instance_valid(world.pet_companion), "PetCompanion entity auto-spawned in WorldBase")
	var pet_node: Node = world.pet_companion
	_assert_test(not (pet_node is CollisionObject2D), "PetCompanion has NO solid collision body (never blocks player/doors)")

	# B. Summon Pink Poring, feed Pet Food (+15) & River Carp (+25) until Loyal ★ (>=90) -> 'best_friend' achievement!
	pm.summon_pet(&"pet_poring")
	var drop_before: float = stats.drop_rate_bonus
	_assert_test(drop_before >= 0.149, "Active Pink Poring grants +15%% Drop Rate bonus (got %.2f)" % drop_before)

	var pfood := dm.resolve_item_resource(&"pet_food") as ItemData
	var carp := dm.resolve_item_resource(&"river_carp") as ItemData
	inv.add_item(pfood, 2)
	inv.add_item(carp, 2)
	var f1 := pm.feed_pet(&"pet_poring", &"pet_food", inv)
	_assert_test(bool(f1["ok"]) and int(f1["loyalty"]) == 45, "Feeding Pet Food adds +15 Loyalty (30 -> 45)")
	pm.feed_pet(&"pet_poring", &"river_carp", inv) # 45 -> 70 (Cordial)
	var f3 := pm.feed_pet(&"pet_poring", &"river_carp", inv) # 70 -> 95 (Loyal ★!)
	_assert_test(int(f3["loyalty"]) == 95 and String(f3["tier"]) == "Loyal ★", "Feeding Fish elevates Pet to Loyal ★ (95/100)")
	_assert_test(stats.drop_rate_bonus >= 0.22, "Loyal ★ 1.5x aura scales Pink Poring Drop Bonus to >= 22%% (got %.3f)" % stats.drop_rate_bonus)
	_assert_test(dm.is_achievement_unlocked(&"best_friend"), "Reaching Loyal ★ (>=90) unlocks 'best_friend' achievement")

	# C. Custom Nickname + Switch to Golden Scarab & Wolf Pup + Rest Pet
	pm.set_pet_nickname(&"pet_poring", "MochiPink")
	_assert_test(pm.get_pet_nickname(&"pet_poring") == "MochiPink", "Custom Pet nickname saved cleanly")
	var base_atk_no_wolf: int = stats.attack
	pm.summon_pet(&"pet_wolf_pup")
	_assert_test(stats.attack == base_atk_no_wolf + 8, "Summoning Timber Wolf Pup grants +8 ATK live")
	pm.rest_pet()
	_assert_test(pm.get_active_pet_id() == &"" and world.pet_companion == null, "rest_pet() despawns PetCompanion and clears active bonus")
	_assert_test(stats.attack == base_atk_no_wolf, "Resting Timber Wolf Pup removes ATK bonus cleanly")

	# D. Auto-Loot Magnet + Bag-Full Safety (NEVER loses items!)
	pm.summon_pet(&"pet_poring")
	await process_frame
	inv.clear_inventory()
	var wi_scene := load("res://scenes/objects/world_item.tscn") as PackedScene
	var wi := wi_scene.instantiate() as WorldItem
	wi.item_data = dm.resolve_item_resource(&"slime_jelly") as ItemData
	wi.quantity = 2
	wi.pickup_cooldown = 0.0
	wi.global_position = pl.global_position + Vector2(36.0, 0.0)
	world.y_sort_entities.add_child(wi)
	await process_frame
	var looted: int = world.pet_companion.perform_auto_loot_tick()
	_assert_test(looted == 1 and inv.get_item_count(&"slime_jelly") == 2, "PetCompanion Auto-Loot safely collects nearby WorldItem")

	# Fill bag 100% full -> Auto-Loot MUST NOT touch or destroy ground item!
	var sw := dm.resolve_item_resource(&"wooden_sword") as EquipmentData
	inv.clear_inventory()
	for _i in range(inv.get_slot_count()):
		inv.add_item(sw, 1)
	_assert_test(inv.is_full(), "Bag filled 100% for Auto-Loot safety check")
	var wi_full := wi_scene.instantiate() as WorldItem
	wi_full.item_data = dm.resolve_item_resource(&"iron_ore") as ItemData
	wi_full.quantity = 1
	wi_full.pickup_cooldown = 0.0
	wi_full.global_position = pl.global_position + Vector2(30.0, 0.0)
	world.y_sort_entities.add_child(wi_full)
	await process_frame
	var looted_full: int = world.pet_companion.perform_auto_loot_tick()
	_assert_test(looted_full == 0 and is_instance_valid(wi_full) and not wi_full._is_picked_up, "Auto-Loot stops cleanly when bag is full (0 item loss!)")

	# E. RO Classic Taming Treat (far -> NOT consumed; close -> tames!)
	inv.clear_inventory()
	var treat := dm.resolve_item_resource(&"taming_treat") as ItemData
	inv.add_item(treat, 2)
	# Move enemies far away first
	for en_n in get_nodes_in_group(&"enemy"):
		if en_n is Node2D:
			(en_n as Node2D).global_position = pl.global_position + Vector2(500.0, 500.0)
	var far_res := pm.attempt_tame_nearby(pl, inv, -1, true)
	_assert_test(not bool(far_res["consumed"]) and inv.get_item_count(&"taming_treat") == 2, "Taming Treat is NOT consumed when no tameable monster is within 120px")

	# Move DummySlime1 close (<=120px)
	var slime1 := world.find_child("DummySlime1", true, false) as BaseEnemy
	if slime1:
		slime1.global_position = pl.global_position + Vector2(48.0, 0.0)
		var near_res := pm.attempt_tame_nearby(pl, inv, -1, true)
		_assert_test(bool(near_res["ok"]) and bool(near_res["consumed"]) and inv.get_item_count(&"taming_treat") == 1, "Taming Treat succeeds near tameable enemy and consumes exactly 1 treat")

	# F. Save / Load Round-Trip + Legacy Save Safety
	var saved_pet := pm.export_save_data()
	pm.import_save_data({})
	_assert_test(pm.get_owned_pets().is_empty() and pm.get_active_pet_id() == &"", "Legacy empty pet_data imports safely with 0 errors")
	pm.import_save_data(saved_pet)
	_assert_test(pm.get_owned_pets().size() == 5 and pm.get_active_pet_id() == &"pet_poring" and pm.get_pet_nickname(&"pet_poring") == "MochiPink", "PetManager Save/Load restores all 5 pets, active pet, loyalty & nickname")

	# G. PetUI Open/Close Smoke Check
	pet_ui.open_ui(pl)
	await process_frame
	_assert_test(pet_ui.visible, "PetUI opens cleanly")
	pet_ui.close_ui()
	_assert_test(not pet_ui.visible, "PetUI closes cleanly")

	world.queue_free()
	await process_frame


func test_3_fishing_minigame_and_ore_mining_lifecycle() -> void:
	print("\n--- 3. Testing Fishing Mini-Game (Miss/Catch/Perfect/Pouch) & Ore Mining (3x Strike/Drop/Respawn) ---")
	var dm := root.get_node_or_null("DataManager")
	dm.reset_world_flags()
	var arena_scene := load("res://scenes/world/combat_arena.tscn") as PackedScene
	var world := arena_scene.instantiate() as WorldBase
	root.add_child(world)
	await process_frame
	await process_frame

	var pl := world.player
	var inv := pl.inventory_manager
	var stats := pl.character_stats
	var fish_ui := world.get_node_or_null("HUD/FishingMiniGameUI") as FishingMiniGameUI
	var inv_ui := world.get_node_or_null("HUD/InventoryUI") as InventoryUI
	inv.clear_inventory()

	# A. Fishing Miss, Normal Catch, Perfect Catch
	fish_ui.start_fishing(pl, &"river", "Sungai Uji")
	var r_miss := fish_ui.attempt_reel(0.05)
	_assert_test(r_miss["result"] == &"miss" and r_miss["item_id"] == &"", "Fishing cursor outside green zone produces clean Miss")

	fish_ui.start_fishing(pl, &"river", "Sungai Uji")
	var r_catch := fish_ui.attempt_reel(0.35)
	_assert_test(r_catch["result"] == &"catch" and r_catch["item_id"] != &"", "Fishing cursor in green zone produces Catch (%s)" % String(r_catch["item_id"]))

	fish_ui.start_fishing(pl, &"oasis", "Oasis Uji")
	var r_perf := fish_ui.attempt_reel(0.50)
	_assert_test(r_perf["result"] == &"perfect" and r_perf["item_id"] != &"", "Fishing cursor in center gold zone produces Perfect Catch (%s)" % String(r_perf["item_id"]))

	# B. Opening Sunken Treasure Pouch via InventoryUI
	var pouch := dm.resolve_item_resource(&"sunken_pouch") as ItemData
	inv.set_slot(0, pouch, 1)
	var gold_before: int = stats.gold
	inv_ui._on_slot_clicked(0)
	_assert_test(inv_ui.equip_button.text == "Buka Kantung", "Selecting Sunken Treasure Pouch shows 'Buka Kantung'")
	inv_ui._on_equip_pressed()
	_assert_test(stats.gold >= gold_before + 50 and stats.gold <= gold_before + 120, "Opening Sunken Treasure Pouch grants 50..120 Gold (+%dG)" % (stats.gold - gold_before))

	# C. MiningNode 3x Strike -> Drop Ore -> Deplete -> Respawn + 'master_angler' Achievement
	var mnode := MiningNode.new()
	mnode.ore_tier = &"oridecon"
	mnode.global_position = pl.global_position + Vector2(40.0, 0.0)
	world.y_sort_entities.add_child(mnode)
	await process_frame
	var h1 := mnode.mine_strike()
	var h2 := mnode.mine_strike()
	var h3 := mnode.mine_strike()
	_assert_test(not bool(h1["depleted"]) and not bool(h2["depleted"]) and bool(h3["depleted"]), "MiningNode depletes cleanly on 3rd strike")
	_assert_test(h3["dropped"] in [&"oridecon_shard", &"crystal_core"], "Oridecon MiningNode drops valid ore (%s)" % String(h3["dropped"]))
	mnode.respawn_ore()
	_assert_test(not mnode.is_depleted and mnode.current_hits == 0, "MiningNode.respawn_ore() restores full mineable state")

	# Mine 2 more times -> total_ores_mined == 3 -> unlocks 'master_angler'
	for _k in range(2):
		mnode.mine_strike()
		mnode.mine_strike()
		mnode.mine_strike()
		mnode.respawn_ore()
	_assert_test(dm.is_achievement_unlocked(&"master_angler"), "Mining 3 ores unlocks 'master_angler' achievement")

	world.queue_free()
	await process_frame


func test_4_bfs_reachability_and_zero_tidar_policy() -> void:
	print("\n--- 4. Testing BFS Reachability of 4 FishingSpots & 14 MiningNodes + Zero 'Tidar' Policy ---")
	var dm := root.get_node_or_null("DataManager")
	var zero_tidar: bool = true
	var item_ok: int = 0
	for iid in WAVE16_ITEMS:
		var it := dm.resolve_item_resource(iid) as ItemData
		if it and it.icon != null:
			item_ok += 1
		if it and ("tidar" in it.item_name.to_lower() or "tidar" in it.description.to_lower()):
			zero_tidar = false
			printerr("    Forbidden 'Tidar' found in item: %s" % it.item_name)
	for pid in PetManager.PET_ORDER:
		var pdef := PetManager.get_pet_definition(pid)
		if "tidar" in String(pdef.get("name", "")).to_lower() or "tidar" in String(pdef.get("aura_desc", "")).to_lower():
			zero_tidar = false
	_assert_test(item_ok == 13, "All 13 Wave 16 items resolve with valid icons (%d/13)" % item_ok)
	_assert_test(zero_tidar, "ZERO 'Tidar' strings in all 13 Wave 16 items & 5 Pet definitions")

	var expected_maps: Array[Dictionary] = [
		{"path": "res://scenes/world/untidar_wilds.tscn", "fish": 1, "mine": 3},
		{"path": "res://scenes/world/field_greenwind_plains.tscn", "fish": 1, "mine": 3},
		{"path": "res://scenes/world/field_moonshade_forest.tscn", "fish": 1, "mine": 0},
		{"path": "res://scenes/world/field_sunscorch_ruins.tscn", "fish": 1, "mine": 0},
		{"path": "res://scenes/dungeon/ro_dungeon_payon_crypt.tscn", "fish": 0, "mine": 4},
		{"path": "res://scenes/dungeon/ro_dungeon_pyramid_vault.tscn", "fish": 0, "mine": 4},
	]
	for spec in expected_maps:
		var spath: String = String(spec["path"])
		var sc := load(spath) as PackedScene
		var inst := sc.instantiate()
		root.add_child(inst)
		await process_frame
		var ground := inst.get_node_or_null("GroundLayer") as TileMapLayer
		var spawns := inst.get_node_or_null("SpawnPoints")
		var start_pos := (spawns.get_child(0) as Node2D).global_position if (spawns and spawns.get_child_count() > 0) else Vector2(128.0, 128.0)
		var reachable := _bfs_walkable(ground, start_pos)

		var f_nodes: Array[Node] = []
		var m_nodes: Array[Node] = []
		var holder := inst.get_node_or_null("YSortEntities/Wave16LifeSkills")
		if holder:
			for ch in holder.get_children():
				if ch is FishingSpot:
					f_nodes.append(ch)
				elif ch is MiningNode:
					m_nodes.append(ch)
		var all_reach: bool = true
		for n in f_nodes + m_nodes:
			var cell: Vector2i = ground.local_to_map(ground.to_local((n as Node2D).global_position))
			if not reachable.has(cell):
				all_reach = false
				printerr("    Unreachable node %s in %s at cell %s" % [n.name, spath.get_file(), str(cell)])
		_assert_test(f_nodes.size() == int(spec["fish"]) and m_nodes.size() == int(spec["mine"]) and all_reach, "%s: %d FishingSpot & %d MiningNode all 100%% BFS-reachable" % [spath.get_file(), f_nodes.size(), m_nodes.size()])
		inst.queue_free()
		await process_frame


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
