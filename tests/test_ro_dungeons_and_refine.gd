extends SceneTree

## test_ro_dungeons_and_refine.gd
## Comprehensive anti-bug automated validation suite for Wave 14 (Ragnarok Online Classic Part 2):
## 1. Wave 13 Audit Fix: Sunblade Saber & Desert Mantle + Oridecon Claymore & Valkyrie Circlet 128x128 ModularVisuals
## 2. 2 RO Field Dungeons (Moonshade Crypt & Sunscorch Pyramid) + Field Portals: BFS Reachability, Walkability,
##    Anti-Warp-Loop (>= 32px + grace), Quick Fly Wing [3] safe landing, Waypoint Discovery & Zero 'Tidar'
## 3. Elemental Converters (Fire / Frost / Holy Endow): 1.5x/1.35x live combat multipliers, Staff Bolt Endow,
##    InventoryUI 'Lapisi Senjata', Save/Load persistence & Sovereign Osiris MVP -> 'osiris_vanquisher' achievement
## 4. RO Refine +1..+7 (Safe +1..+4, Non-Destructive Over-Refine +5..+7 with Oridecon/Elunium, 'over_refiner'
##    achievement, Save/Load persistence) + 5 new ForgeUI Craft recipes
## 5. All 20 Monster Cards (12 Wave 13 + 8 Wave 14) + Interactive 10-Zone World Atlas [M] in FullMapOverlay
##
## Run via: godot --headless --script tests/test_ro_dungeons_and_refine.gd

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
	return ground.get_cell_atlas_coords(cell).y == 0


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
			if ground.get_cell_source_id(nxt) == -1 or ground.get_cell_atlas_coords(nxt).y != 0:
				continue
			visited[nxt] = true
			queue.append(nxt)
	return visited


func _make_test_hitbox(dmg: int, elem: StringName, owner_node: Node) -> HitboxComponent:
	var hb := HitboxComponent.new()
	hb.faction = HitboxComponent.Faction.PLAYER
	hb.damage = dmg
	hb.attack_element = elem
	hb.knockback_force = 0.0
	hb.is_active = true
	owner_node.add_child(hb)
	return hb


func _run_all_tests() -> void:
	print("=================================================================")
	print(">>> WAVE 14: RO DUNGEONS, ENDOW, REFINE +7 & ATLAS TEST SUITE <<<")
	print("=================================================================")

	await test_1_wave13_gear_audit_and_modular_visuals()
	await test_2_ro_dungeons_bfs_anti_warp_loop_and_fly_wing()
	await test_3_elemental_converters_combat_and_save_load()
	await test_4_ro_refine_plus_7_and_forge_crafting()
	await test_5_twenty_monster_cards_and_world_atlas()

	print("\n=================================================================")
	print("RESULTS: %d PASSED | %d FAILED" % [_tests_passed, _tests_failed])
	print("=================================================================")
	quit(0 if _tests_failed == 0 else 1)


func test_1_wave13_gear_audit_and_modular_visuals() -> void:
	print("\n--- 1. Testing Wave 13 Audit Fixes & 128x128 Modular Equipment Visuals ---")
	var dm := root.get_node_or_null("/root/DataManager")
	var saber := dm.resolve_item_resource(&"sunblade_saber") as EquipmentData
	var mantle := dm.resolve_item_resource(&"desert_mantle") as EquipmentData
	var claymore := dm.resolve_item_resource(&"oridecon_claymore") as EquipmentData
	var circlet := dm.resolve_item_resource(&"valkyrie_circlet") as EquipmentData

	_assert_test(saber != null and saber.visual_layer == &"Weapon" and saber.visual_texture != null and saber.visual_texture.get_size() == Vector2(128, 128), "Sunblade Saber fixed: visual_layer == &'Weapon' & 128x128 spritesheet")
	_assert_test(mantle != null and mantle.visual_layer == &"Armor" and mantle.visual_texture != null and mantle.visual_texture.get_size() == Vector2(128, 128), "Desert Mantle fixed: visual_layer == &'Armor' & 128x128 spritesheet")
	_assert_test(claymore != null and claymore.visual_layer == &"Weapon" and claymore.visual_texture != null and claymore.visual_texture.get_size() == Vector2(128, 128), "Oridecon Claymore valid: visual_layer == &'Weapon' & 128x128 spritesheet")
	_assert_test(circlet != null and circlet.visual_layer == &"Headgear" and circlet.visual_texture != null and circlet.visual_texture.get_size() == Vector2(128, 128), "Valkyrie Circlet valid: visual_layer == &'Headgear' & 128x128 spritesheet")

	var world := await _load_world("res://scenes/dungeon/ro_dungeon_payon_crypt.tscn")
	if world and world.player:
		var pl: Player = world.player
		pl.equipment_manager.equip_item_direct(saber)
		pl.equipment_manager.equip_item_direct(mantle)
		pl.equipment_manager.equip_item_direct(circlet)
		var wep_sp := pl.modular_visuals.get_node_or_null("Weapon") as Sprite2D
		var arm_sp := pl.modular_visuals.get_node_or_null("Armor") as Sprite2D
		var head_sp := pl.modular_visuals.get_node_or_null("Headgear") as Sprite2D
		_assert_test(wep_sp != null and wep_sp.texture == saber.visual_texture, "Equipping Sunblade Saber live-updates ModularVisuals/Weapon")
		_assert_test(arm_sp != null and arm_sp.texture == mantle.visual_texture, "Equipping Desert Mantle live-updates ModularVisuals/Armor")
		_assert_test(head_sp != null and head_sp.texture == circlet.visual_texture, "Equipping Valkyrie Circlet live-updates ModularVisuals/Headgear")
	await _cleanup_world(world)


func test_2_ro_dungeons_bfs_anti_warp_loop_and_fly_wing() -> void:
	print("\n--- 2. Testing 2 RO Field Dungeons, Field Portals, BFS & Quick Fly Wing [3] ---")
	var dm := root.get_node_or_null("/root/DataManager")
	if dm:
		dm.reset_world_flags()

	# A. Verify new Dungeon Portals inside Moonshade Forest & Sunscorch Ruins
	for link_spec in [
		{"scene": "res://scenes/world/field_moonshade_forest.tscn", "portal": "PortalToCrypt", "spawn": "from_crypt", "target": "res://scenes/dungeon/ro_dungeon_payon_crypt.tscn"},
		{"scene": "res://scenes/world/field_sunscorch_ruins.tscn", "portal": "PortalToPyramid", "spawn": "from_pyramid", "target": "res://scenes/dungeon/ro_dungeon_pyramid_vault.tscn"},
	]:
		var fw := await _load_world(String(link_spec["scene"]))
		if fw:
			var g := fw.get_node_or_null("GroundLayer") as TileMapLayer
			var def_sp := fw.get_node_or_null("SpawnPoints/default") as Marker2D
			var ret_sp := fw.get_node_or_null("SpawnPoints/%s" % String(link_spec["spawn"])) as Marker2D
			var port := fw.get_node_or_null("YSortEntities/Interactables/%s" % String(link_spec["portal"])) as WarpPortal
			_assert_test(port != null and port.target_scene_path == String(link_spec["target"]), "%s has %s pointing to %s" % [fw.name, String(link_spec["portal"]), String(link_spec["target"]).get_file()])
			_assert_test(ret_sp != null and port != null and ret_sp.global_position.distance_to(port.global_position) >= 32.0, "%s: %s spawn is >= 32px from %s" % [fw.name, String(link_spec["spawn"]), String(link_spec["portal"])])
			var reach := _bfs_reachable_cells(g, def_sp.global_position)
			var pcell := g.local_to_map(g.to_local(port.global_position))
			_assert_test(reach.has(pcell), "%s: BFS reaches %s cleanly" % [fw.name, String(link_spec["portal"])])
		await _cleanup_world(fw)

	# B. Full BFS, Walkability, Anti-Warp-Loop & Quick Fly Wing [3] Audit on BOTH RO Field Dungeons
	for dspec in [
		{"path": "res://scenes/dungeon/ro_dungeon_payon_crypt.tscn", "wp": &"ro_dungeon_payon_crypt"},
		{"path": "res://scenes/dungeon/ro_dungeon_pyramid_vault.tscn", "wp": &"ro_dungeon_pyramid_vault"},
	]:
		var dpath: String = String(dspec["path"])
		var dname: String = dpath.get_file().get_basename()
		var world := await _load_world(dpath)
		_assert_test(world != null and world is RoFieldWorld, "%s loads cleanly as RoFieldWorld" % dname)
		if not world:
			continue

		_assert_test(world.map_bounds == Rect2(0.0, 0.0, 1152.0, 832.0), "%s map_bounds == 1152x832 (72x52 tiles)" % dname)
		_assert_test(not String(world.level_name).to_lower().contains("tidar"), "%s level_name contains zero 'Tidar'" % dname)

		var ground := world.get_node_or_null("GroundLayer") as TileMapLayer
		var spawns_node := world.get_node_or_null("SpawnPoints") as Node2D
		var inter_node := world.get_node_or_null("YSortEntities/Interactables") as Node2D
		var enemies_node := world.get_node_or_null("YSortEntities/Enemies") as Node2D
		var def_sp := world.get_node_or_null("SpawnPoints/default") as Marker2D
		var reach := _bfs_reachable_cells(ground, def_sp.global_position)
		_assert_test(reach.size() >= 1400, "%s has spacious walkable corridors & halls (%d tiles)" % [dname, reach.size()])

		var portals: Array[WarpPortal] = []
		var kafra_ok: bool = false
		var chests_ok: bool = true
		var chest_cnt: int = 0
		for ch in inter_node.get_children():
			if ch is WarpPortal:
				portals.append(ch as WarpPortal)
			elif ch is KafraNPC:
				if reach.has(ground.local_to_map(ground.to_local((ch as Node2D).global_position))):
					kafra_ok = true
			elif ch is TreasureChest:
				chest_cnt += 1
				if not reach.has(ground.local_to_map(ground.to_local((ch as Node2D).global_position))):
					chests_ok = false
		_assert_test(portals.size() >= 1 and reach.has(ground.local_to_map(ground.to_local(portals[0].global_position))), "%s: Exit WarpPortal walkable & BFS-reachable" % dname)
		_assert_test(kafra_ok, "%s: Kafra Outpost Attendant walkable & BFS-reachable" % dname)
		_assert_test(chest_cnt >= 3 and chests_ok, "%s: all %d TreasureChests walkable & BFS-reachable" % [dname, chest_cnt])

		var spawns_ok: bool = true
		for sp in spawns_node.get_children():
			if sp is Marker2D:
				var spos: Vector2 = (sp as Marker2D).global_position
				if not reach.has(ground.local_to_map(ground.to_local(spos))):
					spawns_ok = false
				for p in portals:
					if spos.distance_to(p.global_position) < 32.0:
						spawns_ok = false
		_assert_test(spawns_ok, "%s: 100%% of SpawnPoints reachable & >= 32px from WarpPortals" % dname)

		var mob_cnt: int = 0
		var mvp_cnt: int = 0
		var mobs_ok: bool = true
		var zero_tidar: bool = true
		for en in enemies_node.get_children():
			if en is BaseEnemy:
				mob_cnt += 1
				var be := en as BaseEnemy
				if be.is_mvp_boss:
					mvp_cnt += 1
				if not reach.has(ground.local_to_map(ground.to_local(be.global_position))):
					printerr("    Unreachable dungeon mob %s in %s at %s" % [be.name, dname, str(be.global_position)])
					mobs_ok = false
				if be.enemy_name.to_lower().contains("tidar"):
					zero_tidar = false
		_assert_test(mob_cnt == 15 and mvp_cnt == 1 and mobs_ok, "%s: all 14 monsters + 1 Dungeon MVP walkable & BFS-reachable" % dname)
		_assert_test(zero_tidar, "%s: zero 'Tidar' in any monster/MVP name" % dname)

		# Quick Fly Wing [3] safe landing inside RO Dungeon!
		var pl: Player = world.player
		pl.inventory_manager.clear_inventory()
		pl.inventory_manager.add_item(dm.resolve_item_resource(&"fly_wing"), 2)
		var pos_before: Vector2 = pl.global_position
		var q_ok: bool = pl.use_quickslot_fly_wing()
		var pos_after: Vector2 = pl.global_position
		_assert_test(q_ok and pos_before.distance_to(pos_after) >= 32.0 and _is_world_pos_walkable(ground, pos_after) and pl.inventory_manager.get_item_count(&"fly_wing") == 1, "%s: Quick Fly Wing [3] lands safely on Row-0 walkable tile & consumes 1" % dname)

		if dm:
			_assert_test(dm.is_waypoint_discovered(dspec["wp"] as StringName), "%s auto-discovers Fast Travel waypoint on entry" % dname)

		await _cleanup_world(world)


func test_3_elemental_converters_combat_and_save_load() -> void:
	print("\n--- 3. Testing Elemental Converters (Endow), Combat Multipliers & Save/Load ---")
	var dm := root.get_node_or_null("/root/DataManager")
	if dm:
		dm.reset_world_flags()

	# A. Fire Converter vs Crypt Zombie (Undead 1.5x) + InventoryUI + Staff Bolt Endow + Save/Load
	var crypt := await _load_world("res://scenes/dungeon/ro_dungeon_payon_crypt.tscn")
	if crypt and crypt.player:
		var pl: Player = crypt.player
		pl.inventory_manager.clear_inventory()
		pl.inventory_manager.add_item(dm.resolve_item_resource(&"converter_fire"), 2)
		var inv_ui := crypt.get_node_or_null("HUD/InventoryUI") as InventoryUI
		inv_ui.open_ui()
		await _wait_physics_frames(1)
		inv_ui._on_slot_clicked(0)
		_assert_test(inv_ui.equip_button != null and inv_ui.equip_button.text == "Lapisi Senjata", "Clicking Converter in InventoryUI shows 'Lapisi Senjata'")
		inv_ui.equip_button.pressed.emit()
		await _wait_physics_frames(1)
		inv_ui.close_ui()

		_assert_test(pl.get_active_weapon_element() == &"fire" and pl.character_stats.get_weapon_element_time_left() > 85.0, "Fire Converter endows Player with &'fire' for 90s")
		_assert_test(pl.inventory_manager.get_item_count(&"converter_fire") == 1, "Fire Converter consumes exactly 1 scroll")

		# Verify melee endowed attack deals 1.5x to Undead Crypt Zombie
		var zombie: BaseEnemy = null
		for en in crypt.get_node_or_null("YSortEntities/Enemies").get_children():
			if en is BaseEnemy and (en as BaseEnemy).enemy_type_id == &"crypt_zombie":
				zombie = en as BaseEnemy
				break
		if zombie:
			zombie.defense = 0
			zombie.hurtbox_component.defense = 0
			var hb_n := _make_test_hitbox(20, &"neutral", crypt)
			var hp0: int = zombie.health_component.current_health
			zombie.hurtbox_component.receive_hit(hb_n)
			hb_n.queue_free()
			var d_neutral: int = hp0 - zombie.health_component.current_health

			zombie.hurtbox_component.is_invulnerable = false
			zombie.health_component.is_invulnerable = false
			var hb_e := _make_test_hitbox(20, pl.get_active_weapon_element(), crypt)
			var hp1: int = zombie.health_component.current_health
			zombie.hurtbox_component.receive_hit(hb_e)
			hb_e.queue_free()
			var d_fire: int = hp1 - zombie.health_component.current_health
			_assert_test(d_neutral == 20 and d_fire == 30, "Fire Endow vs Undead Crypt Zombie deals exact 1.5x damage (%d vs %d)" % [d_fire, d_neutral])

		# Verify Staff Basic Bolt inherits weapon endow!
		pl.fire_staff_basic_bolt(Vector2.RIGHT, 20, false)
		await _wait_physics_frames(1)
		var found_endowed_bolt: bool = false
		for ch in pl.get_parent().get_children():
			if ch is ArcaneBoltProjectile and (ch as ArcaneBoltProjectile).attack_element == &"fire":
				found_endowed_bolt = true
				ch.queue_free()
		_assert_test(found_endowed_bolt, "Staff Basic Bolt automatically inherits active Fire Endow element")

		# Save/Load round-trip of weapon element!
		var saved_st: Dictionary = pl.character_stats.export_save_data()
		_assert_test(saved_st.get("weapon_element", "") == "fire" and float(saved_st.get("weapon_element_timer", 0.0)) > 80.0, "CharacterStats.export_save_data persists active weapon_element & timer")
		pl.character_stats.clear_weapon_element()
		pl.character_stats.import_save_data(saved_st)
		_assert_test(pl.get_active_weapon_element() == &"fire", "CharacterStats.import_save_data restores active weapon_element cleanly")
		pl.character_stats.import_save_data({"level": 1, "gold": 0})
		_assert_test(pl.get_active_weapon_element() == &"neutral", "Legacy save without weapon_element imports safely as &'neutral'")
	await _cleanup_world(crypt)

	# B. Frost Converter vs Obsidian Minotaur (Fire 1.5x) & Holy Scroll vs Sovereign Osiris (Undead 1.35x) + Achievement!
	var pyr := await _load_world("res://scenes/dungeon/ro_dungeon_pyramid_vault.tscn")
	if pyr and pyr.player:
		var pl: Player = pyr.player
		var mino: BaseEnemy = null
		var osiris: BaseEnemy = null
		for en in pyr.get_node_or_null("YSortEntities/Enemies").get_children():
			if en is BaseEnemy:
				var be := en as BaseEnemy
				if be.enemy_type_id == &"obsidian_minotaur" and not mino:
					mino = be
				elif be.enemy_type_id == &"sovereign_osiris_mvp":
					osiris = be

		pl.apply_elemental_converter(&"ice", 90.0)
		if mino:
			mino.defense = 0
			mino.hurtbox_component.defense = 0
			var hb_i := _make_test_hitbox(20, pl.get_active_weapon_element(), pyr)
			var hp_m0: int = mino.health_component.current_health
			mino.hurtbox_component.receive_hit(hb_i)
			hb_i.queue_free()
			var d_ice: int = hp_m0 - mino.health_component.current_health
			_assert_test(d_ice == 30, "Frost Converter vs Fire Obsidian Minotaur deals exact 1.5x damage (%d)" % d_ice)

		pl.apply_elemental_converter(&"holy", 90.0)
		if osiris:
			osiris.defense = 0
			osiris.hurtbox_component.defense = 0
			var hb_h := _make_test_hitbox(20, pl.get_active_weapon_element(), pyr)
			var hp_o0: int = osiris.health_component.current_health
			osiris.hurtbox_component.receive_hit(hb_h)
			hb_h.queue_free()
			var d_holy: int = hp_o0 - osiris.health_component.current_health
			_assert_test(d_holy == 27, "Holy Scroll vs Undead Sovereign Osiris deals exact 1.35x damage (%d)" % d_holy)

			osiris.hurtbox_component.is_invulnerable = false
			osiris.health_component.is_invulnerable = false
			var hb_kill := _make_test_hitbox(9999, &"holy", pyr)
			osiris.hurtbox_component.receive_hit(hb_kill)
			hb_kill.queue_free()
			await _wait_physics_frames(2)
			_assert_test(osiris.is_dead and dm.is_achievement_unlocked(&"osiris_vanquisher"), "Defeating Sovereign Osiris unlocks 'osiris_vanquisher' achievement")
	await _cleanup_world(pyr)


func test_4_ro_refine_plus_7_and_forge_crafting() -> void:
	print("\n--- 4. Testing RO Refine +1..+7 (Oridecon/Elunium) & 5 Forge Recipes ---")
	var dm := root.get_node_or_null("/root/DataManager")
	if dm:
		dm.reset_world_flags()
	var world := await _load_world("res://scenes/dungeon/ro_dungeon_payon_crypt.tscn")
	if not world or not world.player:
		_assert_test(false, "Loaded dungeon for Forge Refine tests")
		return

	var pl: Player = world.player
	var stats := pl.character_stats
	var inv := pl.inventory_manager
	var eqm := pl.equipment_manager
	var forge := world.get_node_or_null("HUD/ForgeUI") as ForgeUI
	_assert_test(forge != null, "ForgeUI mounted in HUD")

	inv.clear_inventory()
	eqm.import_save_data({"slots": {}, "cards": {}}, func(_id: StringName) -> ItemData: return null)
	var saber := dm.resolve_item_resource(&"sunblade_saber") as EquipmentData
	var mantle := dm.resolve_item_resource(&"desert_mantle") as EquipmentData
	eqm.equip_item_direct(saber)
	eqm.equip_item_direct(mantle)
	stats.gold = 9999

	# Stock materials for +1..+7
	inv.add_item(dm.resolve_item_resource(&"slime_jelly"), 10)
	inv.add_item(dm.resolve_item_resource(&"wild_fang"), 10)
	inv.add_item(dm.resolve_item_resource(&"crystal_core"), 10)
	inv.add_item(dm.resolve_item_resource(&"clover_leaf"), 10)
	inv.add_item(dm.resolve_item_resource(&"spore_cap"), 10)
	inv.add_item(dm.resolve_item_resource(&"ancient_bandage"), 10)
	inv.add_item(dm.resolve_item_resource(&"oridecon_shard"), 20)
	inv.add_item(dm.resolve_item_resource(&"elunium_shard"), 20)

	# Safe refine +0 -> +4 (100% guaranteed)
	var safe_ok: bool = true
	for _lv in range(4):
		if not forge.try_upgrade_slot(EquipmentData.EquipmentSlot.WEAPON):
			safe_ok = false
	_assert_test(safe_ok and eqm.get_item_upgrade_level(&"sunblade_saber") == 4, "Safe Refine +0 -> +4 succeeds 100%%")
	_assert_test(eqm.get_formatted_item_name(saber) == "+4 Sunblade Saber", "EquipmentManager.get_formatted_item_name formats '+4 Sunblade Saber'")

	# Non-destructive failure at +4 MUST NOT break item & MUST NOT drop below +4!
	var fail_at_4: bool = forge.try_upgrade_slot(EquipmentData.EquipmentSlot.WEAPON, 0.99)
	_assert_test(not fail_at_4 and eqm.get_equipped_item(EquipmentData.EquipmentSlot.WEAPON) == saber and eqm.get_item_upgrade_level(&"sunblade_saber") == 4, "Over-Refine fail at +4 is non-destructive and never drops below Safe Limit +4")

	# Over-Refine success +4 -> +5 -> +6 -> +7 with Oridecon Shard!
	var over_5: bool = forge.try_upgrade_slot(EquipmentData.EquipmentSlot.WEAPON, 0.01)
	_assert_test(over_5 and eqm.get_item_upgrade_level(&"sunblade_saber") == 5 and dm.is_achievement_unlocked(&"over_refiner"), "Over-Refine +5 with Oridecon succeeds & unlocks 'over_refiner' achievement")
	var over_6: bool = forge.try_upgrade_slot(EquipmentData.EquipmentSlot.WEAPON, 0.01)
	# Fail at +6 -> drops 1 level cleanly to +5 (never destroys item!)
	var fail_at_6: bool = forge.try_upgrade_slot(EquipmentData.EquipmentSlot.WEAPON, 0.99)
	_assert_test(over_6 and not fail_at_6 and eqm.get_equipped_item(EquipmentData.EquipmentSlot.WEAPON) == saber and eqm.get_item_upgrade_level(&"sunblade_saber") == 5, "Over-Refine fail at +6 safely drops only 1 level to +5 without destroying weapon")
	# Finish to +7!
	forge.try_upgrade_slot(EquipmentData.EquipmentSlot.WEAPON, 0.01) # -> +6
	var over_7: bool = forge.try_upgrade_slot(EquipmentData.EquipmentSlot.WEAPON, 0.01) # -> +7
	_assert_test(over_7 and eqm.get_item_upgrade_level(&"sunblade_saber") == 7, "Weapon reaches MAX Over-Refine +7 cleanly")

	# Armor Over-Refine +5 using Elunium Shard!
	for _k in range(5):
		forge.try_upgrade_slot(EquipmentData.EquipmentSlot.BODY, 0.01)
	_assert_test(eqm.get_item_upgrade_level(&"desert_mantle") == 5, "Armor refines cleanly to +5 using Elunium Shard")

	# Save/Load persistence of +7 upgrade!
	var saved_eq: Dictionary = eqm.export_save_data()
	eqm.import_save_data({"slots": {}, "cards": {}}, func(_id: StringName) -> ItemData: return null)
	eqm.import_save_data(saved_eq, func(id: StringName) -> ItemData: return dm.resolve_item_resource(id))
	_assert_test(eqm.get_item_upgrade_level(&"sunblade_saber") == 7 and eqm.get_item_upgrade_level(&"desert_mantle") == 5, "Save/Load preserves +7 Weapon & +5 Armor refine levels")

	# Test all 5 new Craft recipes!
	var craft_all: bool = true
	for rid in [&"craft_oridecon_claymore", &"craft_valkyrie_circlet", &"craft_fire_converter", &"craft_frost_converter", &"craft_holy_scroll"]:
		if not forge.try_craft_recipe(rid):
			printerr("    Failed crafting recipe: %s" % String(rid))
			craft_all = false
	_assert_test(craft_all and inv.has_item(&"oridecon_claymore", 1) and inv.has_item(&"valkyrie_circlet", 1) and inv.get_item_count(&"converter_fire") == 2 and inv.get_item_count(&"converter_frost") == 2 and inv.get_item_count(&"converter_holy") == 2, "All 5 new Wave 14 ForgeUI Craft recipes succeed atomically")

	await _cleanup_world(world)


func test_5_twenty_monster_cards_and_world_atlas() -> void:
	print("\n--- 5. Testing All 20 Monster Cards & Interactive 10-Zone World Atlas [M] ---")
	var dm := root.get_node_or_null("/root/DataManager")
	var all_20_cards: Array[StringName] = [
		&"card_meadow_poring", &"card_fluffy_hopper", &"card_silk_larva", &"card_bard_cricket",
		&"card_king_poring_mvp", &"card_forest_shroom", &"card_timber_wolf", &"card_moss_treant",
		&"card_kitsune_mvp", &"card_ember_scorpion", &"card_ruin_mummy", &"card_pharaoh_mvp",
		&"card_crypt_zombie", &"card_bone_archer", &"card_phantom_wisp", &"card_ember_ninetail",
		&"card_empress_kitsune_mvp", &"card_tomb_hound", &"card_obsidian_minotaur", &"card_sovereign_osiris_mvp",
	]
	var cards_ok: bool = true
	var zero_tidar_cards: bool = true
	for cid in all_20_cards:
		var c: ItemData = dm.resolve_item_resource(cid)
		if c == null or c.icon == null or c.item_type != ItemData.ItemType.MONSTER_CARD:
			cards_ok = false
		elif (String(c.item_id) + " " + c.item_name + " " + c.description).to_lower().contains("tidar"):
			zero_tidar_cards = false
	_assert_test(cards_ok and all_20_cards.size() == 20, "All 20 Monster Cards resolve cleanly with icons & MONSTER_CARD type")
	_assert_test(zero_tidar_cards, "Zero 'Tidar' naming leaks across all 20 Monster Cards")

	var world := await _load_world("res://scenes/dungeon/ro_dungeon_pyramid_vault.tscn")
	if world and world.player:
		var pl: Player = world.player
		# Socket 4 new Wave 14 cards across all 4 slots!
		pl.inventory_manager.clear_inventory()
		pl.equipment_manager.import_save_data({"slots": {}, "cards": {}}, func(_id: StringName) -> ItemData: return null)
		for cid in [&"card_obsidian_minotaur", &"card_empress_kitsune_mvp", &"card_sovereign_osiris_mvp", &"card_tomb_hound"]:
			pl.inventory_manager.add_item(dm.resolve_item_resource(cid), 1)
		for sidx in range(4):
			pl.equipment_manager.socket_card_from_inventory(sidx)
		_assert_test(pl.equipment_manager.get_all_socketed_cards().size() == 4, "4 new Wave 14 Dungeon/MVP Cards socket cleanly into all 4 slots")

		# Interactive World Atlas [M] Tab Switching & 10-Zone Verification!
		var fmo := world.full_map_overlay
		_assert_test(fmo != null, "FullMapOverlay mounted in RO Dungeon")
		if fmo:
			fmo.open_map()
			await _wait_physics_frames(1)
			_assert_test(fmo.get_active_tab() == 0, "FullMapOverlay opens on Tab 0 (Peta Zona)")
			fmo.switch_tab(1)
			await _wait_physics_frames(1)
			_assert_test(fmo.get_active_tab() == 1 and fmo.get_atlas_zone_count() >= 10, "World Atlas Tab switches cleanly & displays all 10+ interconnected zones")
			fmo.select_atlas_zone(&"campus_tuguran")
			await _wait_physics_frames(1)
			var warp_btn := fmo.get_node_or_null("Backdrop/MapFrame") # check via direct property
			_assert_test(warp_btn != null and fmo._atlas_warp_btn != null and not fmo._atlas_warp_btn.disabled and fmo._atlas_warp_btn.text == "Warp ke Sini", "Selecting discovered zone in World Atlas enables 'Warp ke Sini' button")
			fmo.switch_tab(0)
			_assert_test(fmo.get_active_tab() == 0, "Switching back from Atlas Dunia to Peta Zona works cleanly")
			fmo.close_map()
	await _cleanup_world(world)
