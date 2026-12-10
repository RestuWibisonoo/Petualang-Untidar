extends SceneTree

## test_ragnarok_expansion.gd
## Comprehensive anti-bug automated validation suite for Wave 13 (Ragnarok Online Classic Expansion):
## 1. Resource integrity + strict naming policy audit (ZERO "Tidar" in all new RO assets/items/quests)
## 2. Huge 96x64 Field Map Integrity, Row-0 Walkability, BFS Flood-Fill Reachability & Anti-Warp-Loop Audit
##    across Greenwind Plains, Moonshade Forest, Sunscorch Ruins, and Untidar Wilds East Link
## 3. RO Monster AI (Passive vs Aggressive, Timber Wolf Pack-Assist, 1.5x/1.35x Elemental Weakness, Field MVP)
## 4. Monster Card System (all 4 slots, live stat bonuses, non-destructive unsocket, InventoryUI, Save/Load + legacy compat)
## 5. Classic RO QoL: Sit-to-Regen [X], Fly Wing verified walkable teleport, Butterfly Wing & Kafra Service UI
##
## Run via: godot --headless --script tests/test_ragnarok_expansion.gd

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
	print(">>> WAVE 13: RAGNAROK ONLINE CLASSIC EXPANSION TEST SUITE     <<<")
	print("=================================================================")

	test_1_naming_and_resources()
	await test_2_field_maps_bfs_and_anti_warp_loop()
	await test_3_ro_monster_ai_elements_and_mvp()
	await test_4_monster_cards_inventory_ui_and_save_load()
	await test_5_sit_regen_wings_and_kafra()

	print("\n=================================================================")
	print("RESULTS: %d PASSED | %d FAILED" % [_tests_passed, _tests_failed])
	print("=================================================================")
	quit(0 if _tests_failed == 0 else 1)


func _load_world(scene_path: String) -> WorldBase:
	var ps := load(scene_path) as PackedScene
	if not ps:
		return null
	var world := ps.instantiate() as WorldBase
	root.add_child(world)
	await _wait_physics_frames(3)
	return world


func _cleanup_world(world: Node) -> void:
	if world and is_instance_valid(world):
		world.queue_free()
	await _wait_physics_frames(2)


func _is_world_pos_walkable(ground: TileMapLayer, world_pos: Vector2) -> bool:
	if not ground:
		return false
	var cell: Vector2i = ground.local_to_map(ground.to_local(world_pos))
	if ground.get_cell_source_id(cell) == -1:
		return false
	var atlas: Vector2i = ground.get_cell_atlas_coords(cell)
	return atlas.y == 0


func _bfs_reachable_cells(ground: TileMapLayer, start_world_pos: Vector2) -> Dictionary:
	var visited: Dictionary = {}
	if not ground:
		return visited
	var start_cell: Vector2i = ground.local_to_map(ground.to_local(start_world_pos))
	if ground.get_cell_source_id(start_cell) == -1 or ground.get_cell_atlas_coords(start_cell).y != 0:
		return visited

	var queue: Array[Vector2i] = [start_cell]
	visited[start_cell] = true
	var head: int = 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for d in dirs:
			var nxt: Vector2i = cur + d
			if visited.has(nxt):
				continue
			if ground.get_cell_source_id(nxt) == -1:
				continue
			if ground.get_cell_atlas_coords(nxt).y != 0:
				continue
			visited[nxt] = true
			queue.append(nxt)
	return visited


func test_1_naming_and_resources() -> void:
	print("\n--- 1. Testing RO Resources, 12 Monster Cards, Quests & Strict Naming ---")
	var dm := root.get_node_or_null("/root/DataManager")
	_assert_test(dm != null, "DataManager autoload available")
	if not dm:
		return

	var new_item_ids: Array[StringName] = [
		&"fly_wing", &"butterfly_wing", &"clover_leaf", &"spore_cap", &"ancient_bandage",
		&"sunblade_saber", &"desert_mantle",
		&"card_meadow_poring", &"card_fluffy_hopper", &"card_silk_larva", &"card_bard_cricket",
		&"card_king_poring_mvp", &"card_forest_shroom", &"card_timber_wolf", &"card_moss_treant",
		&"card_kitsune_mvp", &"card_ember_scorpion", &"card_ruin_mummy", &"card_pharaoh_mvp",
	]

	var all_resolved: bool = true
	var all_have_icons: bool = true
	var zero_tidar_items: bool = true
	var card_count: int = 0
	for iid in new_item_ids:
		var item: ItemData = dm.resolve_item_resource(iid)
		if item == null:
			printerr("    Missing item resource: %s" % String(iid))
			all_resolved = false
			continue
		if item.icon == null:
			printerr("    Missing icon on item: %s" % String(iid))
			all_have_icons = false
		var blob: String = (String(item.item_id) + " " + item.item_name + " " + item.description).to_lower()
		if blob.contains("tidar"):
			printerr("    Naming violation ('tidar') in item: %s -> %s" % [String(iid), item.item_name])
			zero_tidar_items = false
		if item.item_type == ItemData.ItemType.MONSTER_CARD:
			card_count += 1

	_assert_test(all_resolved, "All 19 RO items, gear & Monster Cards resolve via DataManager")
	_assert_test(all_have_icons, "All 19 RO items & Monster Cards have valid pixel-art icons")
	_assert_test(card_count == 12, "Exactly 12 Monster Cards typed as ItemType.MONSTER_CARD (got %d)" % card_count)
	_assert_test(zero_tidar_items, "Zero 'Tidar' naming leaks in all 19 new RO items & cards")

	var quests_ok: bool = true
	var zero_tidar_quests: bool = true
	for qp in [
		"res://resources/quests/quest_ro_plains.tres",
		"res://resources/quests/quest_ro_forest.tres",
		"res://resources/quests/quest_ro_ruins.tres",
	]:
		var q := load(qp) as QuestData
		if q == null or q.objectives.is_empty():
			quests_ok = false
			continue
		var qblob: String = (String(q.quest_id) + " " + q.title + " " + q.description).to_lower()
		if qblob.contains("tidar"):
			zero_tidar_quests = false
	_assert_test(quests_ok, "All 3 RO field quests load cleanly with objectives")
	_assert_test(zero_tidar_quests, "Zero 'Tidar' naming leaks in all 3 RO field quests")

	var wps_ok: bool = true
	for wp_id in [&"field_greenwind_plains", &"field_moonshade_forest", &"field_sunscorch_ruins"]:
		if dm.get_waypoint_info(wp_id).is_empty():
			wps_ok = false
	_assert_test(wps_ok, "All 3 RO field waypoints registered in DataManager.WAYPOINT_REGISTRY")

	var achs_ok: bool = true
	for aid in [&"field_explorer", &"card_collector", &"mvp_hunter"]:
		if dm.get_achievement_definition(aid).is_empty():
			achs_ok = false
	_assert_test(achs_ok, "All 3 RO achievements (field_explorer, card_collector, mvp_hunter) registered")

	var shop_has_fly: bool = false
	var shop_has_bfly: bool = false
	for entry in ShopUI.SHOP_CATALOG:
		if entry["item_id"] == &"fly_wing" and int(entry["price"]) == 15:
			shop_has_fly = true
		elif entry["item_id"] == &"butterfly_wing" and int(entry["price"]) == 35:
			shop_has_bfly = true
	_assert_test(shop_has_fly and shop_has_bfly, "ShopUI catalog sells Fly Wing (15G) & Butterfly Wing (35G)")


func test_2_field_maps_bfs_and_anti_warp_loop() -> void:
	print("\n--- 2. Testing 96x64 Field Maps, BFS Reachability & Anti-Warp-Loop ---")
	var dm := root.get_node_or_null("/root/DataManager")
	if dm:
		dm.reset_world_flags()

	# A. Verify Untidar Wilds East WarpPortal link & BFS reachability
	var wilds := await _load_world("res://scenes/world/untidar_wilds.tscn")
	_assert_test(wilds != null, "untidar_wilds.tscn loads cleanly with East RO link")
	if wilds:
		var wg := wilds.get_node_or_null("GroundLayer") as TileMapLayer
		var wportal := wilds.get_node_or_null("YSortEntities/Interactables/GreenwindPlainsPortal") as WarpPortal
		var wfrom := wilds.get_node_or_null("SpawnPoints/from_plains") as Marker2D
		var wdef := wilds.get_node_or_null("SpawnPoints/default") as Marker2D
		_assert_test(wportal != null and wportal.target_scene_path == "res://scenes/world/field_greenwind_plains.tscn" and wportal.target_spawn_point == &"from_wilds", "Untidar Wilds GreenwindPlainsPortal points to field_greenwind_plains (from_wilds)")
		_assert_test(wfrom != null and wportal != null and wfrom.global_position.distance_to(wportal.global_position) >= 32.0, "Untidar Wilds from_plains spawn is >= 32px from GreenwindPlainsPortal")
		if wg and wdef and wportal:
			var wreach: Dictionary = _bfs_reachable_cells(wg, wdef.global_position)
			var pcell: Vector2i = wg.local_to_map(wg.to_local(wportal.global_position))
			_assert_test(wreach.has(pcell), "BFS from Untidar Wilds default spawn reaches GreenwindPlainsPortal")
	await _cleanup_world(wilds)

	# B. Verify all 3 huge 96x64 RO Fields!
	var field_specs: Array[Dictionary] = [
		{"path": "res://scenes/world/field_greenwind_plains.tscn", "min_portals": 3, "wp_id": &"field_greenwind_plains"},
		{"path": "res://scenes/world/field_moonshade_forest.tscn", "min_portals": 2, "wp_id": &"field_moonshade_forest"},
		{"path": "res://scenes/world/field_sunscorch_ruins.tscn", "min_portals": 2, "wp_id": &"field_sunscorch_ruins"},
	]

	for spec in field_specs:
		var fpath: String = String(spec["path"])
		var fname: String = fpath.get_file().get_basename()
		var world := await _load_world(fpath)
		_assert_test(world != null and world is RoFieldWorld, "%s loads cleanly as RoFieldWorld" % fname)
		if not world:
			continue

		_assert_test(world.map_bounds == Rect2(0.0, 0.0, 1536.0, 1024.0), "%s map_bounds == 1536x1024 (96x64 tiles)" % fname)
		_assert_test(not String(world.level_name).to_lower().contains("tidar"), "%s level_name contains zero 'Tidar'" % fname)

		var ground := world.get_node_or_null("GroundLayer") as TileMapLayer
		var spawns_node := world.get_node_or_null("SpawnPoints") as Node2D
		var inter_node := world.get_node_or_null("YSortEntities/Interactables") as Node2D
		var enemies_node := world.get_node_or_null("YSortEntities/Enemies") as Node2D
		var default_sp := world.get_node_or_null("SpawnPoints/default") as Marker2D
		_assert_test(ground != null and spawns_node != null and default_sp != null, "%s has GroundLayer & SpawnPoints/default" % fname)

		var reachable: Dictionary = _bfs_reachable_cells(ground, default_sp.global_position)
		_assert_test(reachable.size() >= 1500, "%s has huge walkable open field (%d reachable tiles)" % [fname, reachable.size()])

		# Collect WarpPortals
		var portals: Array[WarpPortal] = []
		if inter_node:
			for ch in inter_node.get_children():
				if ch is WarpPortal:
					portals.append(ch as WarpPortal)
		_assert_test(portals.size() >= int(spec["min_portals"]), "%s has >= %d WarpPortals (got %d)" % [fname, int(spec["min_portals"]), portals.size()])

		# Check all WarpPortals walkable, in bounds, reachable, and arrival grace safety
		var portals_ok: bool = true
		for p in portals:
			var pc: Vector2i = ground.local_to_map(ground.to_local(p.global_position))
			if not world.map_bounds.has_point(p.global_position) or not reachable.has(pc):
				printerr("    Unreachable/OOB portal %s in %s at %s" % [p.name, fname, str(p.global_position)])
				portals_ok = false
		_assert_test(portals_ok, "%s: 100%% of WarpPortals are walkable & BFS-reachable" % fname)

		# Check all SpawnPoints walkable, reachable, and >= 32px from EVERY WarpPortal!
		var spawns_ok: bool = true
		for sp in spawns_node.get_children():
			if not (sp is Marker2D):
				continue
			var spos: Vector2 = (sp as Marker2D).global_position
			var sc: Vector2i = ground.local_to_map(ground.to_local(spos))
			if not reachable.has(sc):
				printerr("    Unreachable spawn %s in %s at %s" % [sp.name, fname, str(spos)])
				spawns_ok = false
			for p in portals:
				if spos.distance_to(p.global_position) < 32.0:
					printerr("    WARP LOOP RISK: spawn %s is only %.1fpx from %s in %s" % [sp.name, spos.distance_to(p.global_position), p.name, fname])
					spawns_ok = false
		_assert_test(spawns_ok, "%s: 100%% of SpawnPoints are reachable & >= 32px from all WarpPortals" % fname)

		# Check Arrival Grace guard
		if not portals.is_empty():
			WarpPortal.arm_arrival_grace(0.65)
			_assert_test(WarpPortal.is_in_arrival_grace() and not portals[0].can_trigger_warp(), "%s: WarpPortal blocks re-trigger during 0.65s arrival grace" % fname)

		# Check KafraNPC, Chests & all Monsters walkable & reachable
		var kafra_ok: bool = false
		var chests_ok: bool = true
		var chest_count: int = 0
		if inter_node:
			for ch in inter_node.get_children():
				if ch is KafraNPC:
					var kc: Vector2i = ground.local_to_map(ground.to_local((ch as Node2D).global_position))
					if reachable.has(kc):
						kafra_ok = true
				elif ch is TreasureChest:
					chest_count += 1
					var cc: Vector2i = ground.local_to_map(ground.to_local((ch as Node2D).global_position))
					if not reachable.has(cc):
						printerr("    Unreachable chest %s in %s" % [ch.name, fname])
						chests_ok = false
		_assert_test(kafra_ok, "%s: Kafra Outpost Attendant is walkable & BFS-reachable" % fname)
		_assert_test(chest_count >= 3 and chests_ok, "%s: all %d TreasureChests are walkable & BFS-reachable" % [fname, chest_count])

		var mob_count: int = 0
		var mvp_count: int = 0
		var mobs_ok: bool = true
		var zero_tidar_mobs: bool = true
		if enemies_node:
			for en in enemies_node.get_children():
				if en is BaseEnemy:
					mob_count += 1
					var be := en as BaseEnemy
					if be.is_mvp_boss:
						mvp_count += 1
					var ec: Vector2i = ground.local_to_map(ground.to_local(be.global_position))
					if not reachable.has(ec):
						printerr("    Unreachable monster %s in %s at %s" % [be.name, fname, str(be.global_position)])
						mobs_ok = false
					if be.enemy_name.to_lower().contains("tidar"):
						zero_tidar_mobs = false
		_assert_test(mob_count >= 16 and mvp_count == 1 and mobs_ok, "%s: %d monsters + %d MVP all walkable & BFS-reachable" % [fname, mob_count, mvp_count])
		_assert_test(zero_tidar_mobs, "%s: zero 'Tidar' in any monster/MVP name" % fname)

		# Waypoint discovery check
		if dm:
			_assert_test(dm.is_waypoint_discovered(spec["wp_id"] as StringName), "%s auto-discovers Fast Travel waypoint on entry" % fname)

		await _cleanup_world(world)

	if dm:
		_assert_test(dm.is_achievement_unlocked(&"field_explorer"), "Visiting all 3 RO Fields unlocks 'field_explorer' achievement")


func _make_test_hitbox(dmg: int, elem: StringName, owner_node: Node) -> HitboxComponent:
	var hb := HitboxComponent.new()
	hb.faction = HitboxComponent.Faction.PLAYER
	hb.damage = dmg
	hb.attack_element = elem
	hb.knockback_force = 0.0
	hb.is_active = true
	owner_node.add_child(hb)
	return hb


func test_3_ro_monster_ai_elements_and_mvp() -> void:
	print("\n--- 3. Testing RO Passive AI, Pack-Assist, 1.5x Elemental Weakness & MVP ---")
	var dm := root.get_node_or_null("/root/DataManager")
	if dm:
		dm.reset_world_flags()

	# A. Passive Mob & Field MVP in Greenwind Plains
	var plains := await _load_world("res://scenes/world/field_greenwind_plains.tscn")
	if plains:
		var enemies_node := plains.get_node_or_null("YSortEntities/Enemies")
		var passive_mob: BaseEnemy = null
		var king_mvp: BaseEnemy = null
		for en in enemies_node.get_children():
			if en is BaseEnemy:
				var be := en as BaseEnemy
				if be.enemy_type_id == &"meadow_poring" and not passive_mob:
					passive_mob = be
				elif be.enemy_type_id == &"king_poring_mvp":
					king_mvp = be
		_assert_test(passive_mob != null and not passive_mob.is_aggressive, "Meadow Blob spawns as Passive mob (is_aggressive=false)")
		if passive_mob:
			_assert_test(not passive_mob.should_aggro_player(), "Passive Meadow Blob does NOT aggro before being attacked")
			var hb_p := _make_test_hitbox(5, &"neutral", plains)
			passive_mob.hurtbox_component.receive_hit(hb_p)
			hb_p.queue_free()
			await _wait_physics_frames(2)
			_assert_test(passive_mob.is_provoked() and passive_mob.should_aggro_player(), "Passive Meadow Blob becomes provoked & aggros after taking damage")

		_assert_test(king_mvp != null and king_mvp.is_mvp_boss, "King Poring spawns as Field MVP (is_mvp_boss=true)")
		if king_mvp:
			_assert_test(is_equal_approx(king_mvp.get_elemental_multiplier(&"holy"), 1.35), "Water MVP King Poring takes 1.35x from Holy/Wind")
			var hb_kill := _make_test_hitbox(9999, &"holy", plains)
			king_mvp.hurtbox_component.receive_hit(hb_kill)
			hb_kill.queue_free()
			await _wait_physics_frames(2)
			_assert_test(king_mvp.is_dead, "Defeating King Poring MVP succeeds cleanly without errors")
			if dm:
				_assert_test(dm.is_achievement_unlocked(&"mvp_hunter"), "Defeating Field MVP unlocks 'mvp_hunter' achievement")
	await _cleanup_world(plains)

	# B. Pack-Assist (Timber Wolf) & Fire vs Earth 1.5x (Moss Treant) in Moonshade Forest
	var forest := await _load_world("res://scenes/world/field_moonshade_forest.tscn")
	if forest:
		var enemies_node := forest.get_node_or_null("YSortEntities/Enemies")
		var wolves: Array[BaseEnemy] = []
		var treant: BaseEnemy = null
		for en in enemies_node.get_children():
			if en is BaseEnemy:
				var be := en as BaseEnemy
				if be.enemy_type_id == &"timber_wolf":
					wolves.append(be)
				elif be.enemy_type_id == &"moss_treant" and not treant:
					treant = be
		_assert_test(wolves.size() >= 2 and wolves[0].is_pack_assist, "Timber Wolves spawn with is_pack_assist=true")
		if wolves.size() >= 2:
			forest.player.global_position = wolves[0].global_position + Vector2(-42.0, 0.0)
			wolves[1].global_position = wolves[0].global_position + Vector2(64.0, 0.0)
			wolves[0].clear_provocation()
			wolves[1].clear_provocation()
			var hb_w := _make_test_hitbox(10, &"neutral", forest)
			wolves[0].hurtbox_component.receive_hit(hb_w)
			hb_w.queue_free()
			await _wait_physics_frames(2)
			_assert_test(wolves[1].is_provoked(), "Attacking Timber Wolf triggers Pack-Assist on nearby ally within 115px")

		_assert_test(treant != null and treant.element_type == &"earth", "Moss Treant has Earth element")
		if treant:
			treant.defense = 0
			treant.hurtbox_component.defense = 0
			var hb_n := _make_test_hitbox(20, &"neutral", forest)
			var hp_before_neutral: int = treant.health_component.current_health
			treant.hurtbox_component.receive_hit(hb_n)
			hb_n.queue_free()
			var neutral_dmg: int = hp_before_neutral - treant.health_component.current_health
			treant.hurtbox_component.is_invulnerable = false
			treant.health_component.is_invulnerable = false
			var hb_f := _make_test_hitbox(20, &"fire", forest)
			var hp_before_fire: int = treant.health_component.current_health
			treant.hurtbox_component.receive_hit(hb_f)
			hb_f.queue_free()
			var fire_dmg: int = hp_before_fire - treant.health_component.current_health
			_assert_test(fire_dmg - neutral_dmg == 10 and fire_dmg > neutral_dmg, "Fire vs Earth Moss Treant adds exact +50%% elemental damage (%d vs %d)" % [fire_dmg, neutral_dmg])
	await _cleanup_world(forest)

	# C. Ice vs Fire 1.5x & Fire/Holy vs Undead in Sunscorch Ruins
	var ruins := await _load_world("res://scenes/world/field_sunscorch_ruins.tscn")
	if ruins:
		var enemies_node := ruins.get_node_or_null("YSortEntities/Enemies")
		var scorp: BaseEnemy = null
		var mummy: BaseEnemy = null
		for en in enemies_node.get_children():
			if en is BaseEnemy:
				var be := en as BaseEnemy
				if be.enemy_type_id == &"ember_scorpion" and not scorp:
					scorp = be
				elif be.enemy_type_id == &"ruin_mummy" and not mummy:
					mummy = be
		_assert_test(scorp != null and is_equal_approx(scorp.get_elemental_multiplier(&"ice"), 1.5), "Ice vs Fire Ember Scorpion = 1.5x weakness")
		_assert_test(mummy != null and is_equal_approx(mummy.get_elemental_multiplier(&"fire"), 1.5) and is_equal_approx(mummy.get_elemental_multiplier(&"holy"), 1.35), "Fire (1.5x) & Holy (1.35x) vs Undead Ruin Mummy verified")
	await _cleanup_world(ruins)


func test_4_monster_cards_inventory_ui_and_save_load() -> void:
	print("\n--- 4. Testing Monster Cards, 4 Slots, InventoryUI & Save/Load ---")
	var dm := root.get_node_or_null("/root/DataManager")
	if dm:
		dm.reset_world_flags()
	var world := await _load_world("res://scenes/world/field_greenwind_plains.tscn")
	if not world or not world.player:
		_assert_test(false, "Loaded field_greenwind_plains for Monster Card tests")
		return

	var pl: Player = world.player
	var inv := pl.inventory_manager
	var eqm := pl.equipment_manager
	var st := pl.character_stats
	inv.clear_inventory()
	eqm.import_save_data({"slots": {}, "cards": {}}, func(_id: StringName) -> ItemData: return null)

	var base_atk: int = st.attack
	var base_hp: int = st.max_health
	var base_def: int = st.defense
	var base_spd: float = st.movement_speed

	# Add 4 cards covering all 4 equipment slots (0=WEAPON, 1=HEAD, 2=BODY, 3=ACCESSORY)
	var test_cards: Array[StringName] = [
		&"card_timber_wolf",      # Weapon (0): +6 ATK, +6% Crit
		&"card_kitsune_mvp",      # Head (1): +14 SPD, +6 Skill Power, -12% Skill CD, +10% Skill DMG
		&"card_king_poring_mvp",  # Body (2): +50 HP, +4 DEF, +15% STA regen
		&"card_fluffy_hopper",    # Accessory (3): +12 SPD, +5% Crit
	]
	for cid in test_cards:
		var c_res: ItemData = dm.resolve_item_resource(cid)
		inv.add_item(c_res, 1)

	# Socket first card via InventoryUI click-through check!
	var inv_ui := world.get_node_or_null("HUD/InventoryUI") as InventoryUI
	_assert_test(inv_ui != null, "InventoryUI mounted in RO field HUD")
	if inv_ui:
		inv_ui.open_ui()
		await _wait_physics_frames(2)
		inv_ui._on_slot_clicked(0)
		await _wait_physics_frames(1)
		_assert_test(inv_ui.equip_button != null and inv_ui.equip_button.text == "Pasang Kartu", "Selecting Monster Card in InventoryUI shows 'Pasang Kartu' button with 0 errors")
		inv_ui.equip_button.pressed.emit() # Sockets card_timber_wolf into WEAPON!
		await _wait_physics_frames(1)
		inv_ui.close_ui()

	# Socket remaining 3 cards
	for _k in range(3):
		for sidx in range(inv.get_slot_count()):
			var sd := inv.get_slot_data(sidx)
			if not sd.is_empty() and not sd.get("is_empty", true):
				var it := sd.get("item_data") as ItemData
				if it and it.item_type == ItemData.ItemType.MONSTER_CARD:
					eqm.socket_card_from_inventory(sidx)
					break

	_assert_test(eqm.get_socketed_card(EquipmentData.EquipmentSlot.WEAPON) != null, "WEAPON card socketed (Timber Wolf Card)")
	_assert_test(eqm.get_socketed_card(EquipmentData.EquipmentSlot.HEAD) != null, "HEAD card socketed (Moonlight Fox MVP Card)")
	_assert_test(eqm.get_socketed_card(EquipmentData.EquipmentSlot.BODY) != null, "BODY card socketed (King Poring MVP Card)")
	_assert_test(eqm.get_socketed_card(EquipmentData.EquipmentSlot.ACCESSORY) != null, "ACCESSORY card socketed (Fluffy Hopper Card)")
	_assert_test(st.attack > base_atk and st.max_health > base_hp and st.defense > base_def and st.movement_speed > base_spd, "Socketed Monster Cards boost live ATK/HP/DEF/SPD in CharacterStats")
	if dm:
		_assert_test(dm.is_achievement_unlocked(&"card_collector"), "Socketing Monster Card unlocks 'card_collector' achievement")

	# Save/Load round-trip & legacy save compatibility
	var saved_eq: Dictionary = eqm.export_save_data()
	_assert_test(saved_eq.has("cards") and (saved_eq["cards"] as Dictionary).size() == 4, "EquipmentManager.export_save_data persists all 4 socketed cards")
	eqm.import_save_data({"slots": {}, "cards": {}}, func(_id: StringName) -> ItemData: return null)
	eqm.import_save_data(saved_eq, func(id: StringName) -> ItemData: return dm.resolve_item_resource(id))
	_assert_test(eqm.get_all_socketed_cards().size() == 4, "EquipmentManager.import_save_data restores all 4 socketed cards cleanly")

	# Legacy save (missing "cards" key) must never crash!
	var legacy_eq: Dictionary = {"slots": {}}
	eqm.import_save_data(legacy_eq, func(id: StringName) -> ItemData: return dm.resolve_item_resource(id))
	_assert_test(eqm.get_all_socketed_cards().is_empty(), "Legacy save without 'cards' key imports safely with 0 errors")

	# Non-destructive unsocket returns card safely to Inventory
	eqm.import_save_data(saved_eq, func(id: StringName) -> ItemData: return dm.resolve_item_resource(id))
	var unsocket_ok: bool = eqm.unsocket_card_to_inventory(EquipmentData.EquipmentSlot.WEAPON)
	_assert_test(unsocket_ok and eqm.get_socketed_card(EquipmentData.EquipmentSlot.WEAPON) == null and inv.get_item_count(&"card_timber_wolf") == 1, "Unsocketing Monster Card returns card cleanly to Inventory without destruction")

	await _cleanup_world(world)


func test_5_sit_regen_wings_and_kafra() -> void:
	print("\n--- 5. Testing Sit-to-Regen [X], Fly Wing, Butterfly Wing & Kafra UI ---")
	var dm := root.get_node_or_null("/root/DataManager")
	var world := await _load_world("res://scenes/world/field_greenwind_plains.tscn")
	if not world or not world.player:
		_assert_test(false, "Loaded field_greenwind_plains for QoL tests")
		return

	var pl: Player = world.player
	var ground := world.get_node_or_null("GroundLayer") as TileMapLayer

	# A. Sit-to-Regen [X]
	pl.health_component.current_health = maxi(1, pl.health_component.max_health - 40)
	pl.current_stamina = 10.0
	pl._last_damage_time_ago = 5.0
	var hp_start: int = pl.health_component.current_health
	var sta_start: float = pl.current_stamina
	pl.start_sitting()
	_assert_test(pl.is_sitting, "Player enters Sit-to-Regen mode cleanly")
	await _wait_physics_frames(25)
	_assert_test(pl.health_component.current_health > hp_start and pl.current_stamina > sta_start, "Sitting regenerates both HP (%d -> %d) and Stamina (%.1f -> %.1f)" % [hp_start, pl.health_component.current_health, sta_start, pl.current_stamina])
	pl.stop_sitting()
	_assert_test(not pl.is_sitting, "Player stands up immediately via stop_sitting()")

	# B. Fly Wing verified walkable teleport (tested through real InventoryUI use path!)
	pl.inventory_manager.clear_inventory()
	pl.inventory_manager.add_item(dm.resolve_item_resource(&"fly_wing"), 2)
	pl.inventory_manager.add_item(dm.resolve_item_resource(&"butterfly_wing"), 2)
	var before_pos: Vector2 = pl.global_position
	var inv_ui := world.get_node_or_null("HUD/InventoryUI") as InventoryUI
	var fly_ok: bool = false
	if inv_ui:
		inv_ui.open_ui()
		await _wait_physics_frames(1)
		inv_ui._on_slot_clicked(0)
		inv_ui.equip_button.pressed.emit()
		await _wait_physics_frames(1)
		fly_ok = true
	var after_pos: Vector2 = pl.global_position
	_assert_test(fly_ok and before_pos.distance_to(after_pos) >= 32.0, "Fly Wing via InventoryUI teleports Player to a new field location (moved %.1fpx)" % before_pos.distance_to(after_pos))
	_assert_test(world.map_bounds.has_point(after_pos) and _is_world_pos_walkable(ground, after_pos), "Fly Wing destination is strictly inside map_bounds & on a Row-0 walkable tile")
	_assert_test(pl.inventory_manager.get_item_count(&"fly_wing") == 1, "Fly Wing consumes exactly 1 unit via InventoryUI")

	# C. Butterfly Wing dry-run check
	var bfly_ok: bool = pl.use_butterfly_wing(false)
	_assert_test(bfly_ok and Player.BUTTERFLY_WING_TARGET_SCENE == "res://scenes/world/campus_tuguran.tscn", "Butterfly Wing executes cleanly targeting campus_tuguran.tscn")

	# D. KafraServiceUI mount, open, Heal/Quest/Bank/Warp/Shop & close modal safety
	var kafra_npc := world.get_node_or_null("YSortEntities/Interactables/KafraAttendant") as KafraNPC
	var kafra_inter := kafra_npc.get_node_or_null("Interactable") as Interactable if kafra_npc else null
	_assert_test(kafra_inter != null and kafra_inter.collision_layer == 128 and not kafra_inter.interaction_text.is_empty(), "KafraNPC Interactable uses Layer 128 & valid interaction_text")
	var kafra_ui := world.get_node_or_null("HUD/KafraServiceUI") as KafraServiceUI
	_assert_test(kafra_ui != null, "KafraServiceUI auto-mounted in HUD")
	if kafra_ui:
		kafra_ui.open_service(pl, "Pos Kafra Greenwind", &"quest_ro_plains")
		await _wait_physics_frames(2)
		_assert_test(KafraServiceUI.is_any_open() and pl.is_gameplay_input_blocked(), "KafraServiceUI opens & locks gameplay input")
		kafra_ui._on_heal_pressed()
		_assert_test(pl.health_component.current_health == pl.health_component.max_health, "Kafra Heal restores Player HP to 100%")
		kafra_ui._on_quest_pressed()
		var qm := QuestManager.get_instance()
		_assert_test(qm != null and qm.is_quest_active(&"quest_ro_plains"), "Kafra Quest button accepts quest_ro_plains cleanly")
		kafra_ui._on_bank_pressed()
		await _wait_physics_frames(1)
		_assert_test(BankStorageUI.is_any_open(), "Kafra Storage button opens BankStorageUI cleanly")
		BankStorageUI.get_default().close_bank()
		await _wait_physics_frames(1)
		kafra_ui.open_service(pl, "Pos Kafra Greenwind", &"quest_ro_plains")
		kafra_ui._on_warp_pressed()
		await _wait_physics_frames(1)
		_assert_test(FastTravelUI.get_default() != null and FastTravelUI.get_default().is_open(), "Kafra Warp button opens FastTravelUI cleanly")
		FastTravelUI.get_default().close_fast_travel()
		await _wait_physics_frames(1)
		kafra_ui.open_service(pl, "Pos Kafra Greenwind", &"quest_ro_plains")
		kafra_ui._on_shop_pressed()
		await _wait_physics_frames(1)
		_assert_test(ShopUI.is_any_open(), "Kafra Shop button opens ShopUI cleanly")
		ShopUI.get_default().close_shop()
		await _wait_physics_frames(1)
		_assert_test(not KafraServiceUI.is_any_open(), "KafraServiceUI closes cleanly")

	await _cleanup_world(world)

	# E. Verify Fly Wing rejects inside interior without consuming!
	var kantin := await _load_world("res://scenes/world/kantin_interior.tscn")
	if kantin and kantin.player:
		var kp: Player = kantin.player
		kp.inventory_manager.clear_inventory()
		kp.inventory_manager.add_item(dm.resolve_item_resource(&"fly_wing"), 1)
		var rejected: bool = not kp.use_fly_wing()
		_assert_test(rejected and kp.inventory_manager.get_item_count(&"fly_wing") == 1, "Fly Wing safely refuses interior teleport without wasting item")
	await _cleanup_world(kantin)
