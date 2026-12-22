extends SceneTree

## test_wave18_polish_weather_bounty.gd
## Comprehensive headless verification for Wave 18:
## 1. 4 Classic RO Biome BGM (.ogg) + 3 Iconic SFX (.wav) & RoFieldWorld/EndlessTowerWorld routing
## 2. Aether Valkyrie Wings 128x128 sheet on AccessoryBack (Slot #1 & Extra Slot #2) + RO Player Aura FX (+5/+6/+7 & Lv.10) + Settings toggle
## 3. Dynamic WeatherOverlay (outdoor-only auto-mount, clear/rain/petal_mist/sand_breeze, <=36 particles, Settings persistence)
## 4. Repeating Eden-Group Bounty Hunting Board (BountyBoardUI, EventBus kill tracking, atomic claim, repeatability, reroll, bounty_veteran, Save/Load + Legacy safety)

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


func _wait_frames(n: int = 2) -> void:
	for _i in range(n):
		await process_frame


func _load_world(scene_path: String) -> WorldBase:
	var packed := load(scene_path) as PackedScene
	if not packed:
		return null
	var inst := packed.instantiate() as WorldBase
	if not inst:
		return null
	root.add_child(inst)
	await _wait_frames(3)
	return inst


func _cleanup_world(world: Node) -> void:
	if world and is_instance_valid(world):
		world.queue_free()
		await _wait_frames(3)


func _run_all() -> void:
	print("=================================================================")
	print("   WAVE 18 TEST SUITE — AUDIO, WINGS/AURA, WEATHER & BOUNTY")
	print("=================================================================")

	await test_1_audio_bgm_sfx_and_routing()
	await test_2_valkyrie_wings_and_player_aura()
	await test_3_dynamic_weather_overlay()
	await test_4_repeating_bounty_board_and_persistence()

	print("\n=================================================================")
	print("RESULTS: %d PASSED | %d FAILED" % [_passed, _failed])
	print("=================================================================")
	quit(0 if _failed == 0 else 1)


func test_1_audio_bgm_sfx_and_routing() -> void:
	print("\n--- 1. Testing 4 RO Biome BGM, 3 SFX & World Audio Routing ---")
	var am := root.get_node_or_null("/root/AudioManager")
	var gm := root.get_node_or_null("/root/GameManager")
	if gm and gm.has_method("change_state"):
		gm.change_state(2) # GameState.PLAYING

	var new_bgms: Array[StringName] = [&"ro_plains", &"ro_forest", &"ro_desert", &"endless_spire"]
	var all_bgm_ok: bool = true
	for bid in new_bgms:
		var path: String = String(am.BGM_REGISTRY.get(bid, ""))
		var exists_ok: bool = not path.is_empty() and FileAccess.file_exists(path)
		var stream: AudioStream = am.get_bgm_stream(bid)
		if not exists_ok or stream == null:
			all_bgm_ok = false
			printerr("    Missing/invalid BGM: %s (%s)" % [String(bid), path])
	_assert_test(all_bgm_ok, "All 4 new RO Biome BGM (.ogg) exist on disk, registered & load cleanly")

	var new_sfxs: Array[StringName] = [&"card_drop", &"pet_happy", &"fishing_splash"]
	var all_sfx_ok: bool = true
	for sid in new_sfxs:
		var path: String = String(am.SFX_REGISTRY.get(sid, ""))
		var exists_ok: bool = not path.is_empty() and FileAccess.file_exists(path)
		var stream: AudioStream = am.get_sfx_stream(sid)
		if not exists_ok or stream == null:
			all_sfx_ok = false
			printerr("    Missing/invalid SFX: %s (%s)" % [String(sid), path])
	_assert_test(all_sfx_ok, "All 3 new Iconic SFX (.wav) exist on disk, registered & load cleanly")

	# Verify RoFieldWorld biome -> BGM routing across Plains, Forest & Desert
	var plains := await _load_world("res://scenes/world/field_greenwind_plains.tscn")
	_assert_test(plains != null and plains.bgm_track_id == &"ro_plains" and am.get_current_bgm_id() == &"ro_plains", "Greenwind Plains routes BGM to &'ro_plains'")
	await _cleanup_world(plains)

	var forest := await _load_world("res://scenes/world/field_moonshade_forest.tscn")
	_assert_test(forest != null and forest.bgm_track_id == &"ro_forest" and am.get_current_bgm_id() == &"ro_forest", "Moonshade Forest routes BGM to &'ro_forest'")
	await _cleanup_world(forest)

	var desert := await _load_world("res://scenes/world/field_sunscorch_ruins.tscn")
	_assert_test(desert != null and desert.bgm_track_id == &"ro_desert" and am.get_current_bgm_id() == &"ro_desert", "Sunscorch Ruins routes BGM to &'ro_desert'")
	await _cleanup_world(desert)

	# Verify Endless Spire uses &'endless_spire' on Floors 1..9 and &'dungeon_boss' on Floor 10!
	var tower := await _load_world("res://scenes/dungeon/endless_tower.tscn") as EndlessTowerWorld
	_assert_test(tower != null and am.get_current_bgm_id() == &"endless_spire", "Endless Spire Floor 1 plays &'endless_spire' BGM")
	if tower:
		tower.start_floor(10)
		await _wait_frames(2)
		_assert_test(am.get_current_bgm_id() == &"dungeon_boss", "Endless Spire Floor 10 (Valkyrie Sovereign) switches BGM to &'dungeon_boss'")
	await _cleanup_world(tower)


func test_2_valkyrie_wings_and_player_aura() -> void:
	print("\n--- 2. Testing Aether Valkyrie Wings Visuals & RO Player Aura FX ---")
	var dm := root.get_node_or_null("/root/DataManager")
	var wings := dm.resolve_item_resource(&"aether_valkyrie_wings") as EquipmentData
	var ring := dm.resolve_item_resource(&"hunter_ring") as EquipmentData
	var blade := dm.resolve_item_resource(&"aetherblade") as EquipmentData

	_assert_test(wings != null and wings.visual_layer == &"AccessoryBack" and wings.visual_texture != null, "Aether Valkyrie Wings uses visual_layer &'AccessoryBack' with valid texture")
	_assert_test(wings != null and wings.visual_texture != null and wings.visual_texture.get_width() == 128 and wings.visual_texture.get_height() == 128, "aether_valkyrie_wings_sheet.png is crisp 128x128 (4x4 frames)")

	var world := await _load_world("res://scenes/world/campus_tuguran.tscn")
	_assert_test(world != null and world.player != null, "Campus world & Player loaded for visual/aura test")
	if world and world.player:
		var pl: Player = world.player
		var eqm: EquipmentManager = pl.equipment_manager
		var vis: ModularVisuals = pl.modular_visuals
		var back_sprite := vis.get_layer_node(ModularVisuals.LAYER_ACCESSORY_BACK)
		var default_back_tex: Texture2D = back_sprite.texture if back_sprite else null

		# Clean equipment state
		eqm.import_save_data({}, func(_id: StringName) -> ItemData: return null)

		# Test A: Equip Valkyrie Wings in Accessory Slot #1
		eqm.equip_item_direct(wings)
		_assert_test(back_sprite != null and back_sprite.texture == wings.visual_texture and back_sprite.visible, "Equipping Aether Valkyrie Wings in Accessory Slot #1 renders wings on AccessoryBack")
		eqm.unequip_to_inventory(EquipmentData.EquipmentSlot.ACCESSORY)
		_assert_test(back_sprite != null and back_sprite.texture == default_back_tex, "Unequipping Aether Valkyrie Wings from Slot #1 restores default backpack")

		# Test B: Equip Ring in Slot #1, then Valkyrie Wings in Extra Accessory Slot #2!
		eqm.equip_item_direct(ring)
		eqm.equip_extra_accessory_direct(wings, 0)
		_assert_test(back_sprite != null and back_sprite.texture == wings.visual_texture and back_sprite.visible, "Equipping Aether Valkyrie Wings in Extra Accessory Slot #2 renders wings on AccessoryBack")
		eqm.unequip_extra_accessory_to_inventory(0)
		_assert_test(back_sprite != null and back_sprite.texture == default_back_tex, "Unequipping Aether Valkyrie Wings from Slot #2 restores default backpack cleanly")

		# Test C: Over-Refine +5 / +6 / +7 & Lv.10 Floor Aura + Settings toggle
		dm.set_aura_enabled(true)
		pl.character_stats.level = 1
		eqm.equip_item_direct(blade)
		eqm.set_item_upgrade_level(blade.item_id, 4)
		pl.refresh_player_aura()
		var st4 := pl.get_player_aura_state()
		_assert_test(int(st4["refine_tier"]) == 0 and not bool(st4["floor_aura_active"]), "Lv.1 with +4 weapon has no Over-Refine or Lv.10 aura")

		eqm.set_item_upgrade_level(blade.item_id, 5)
		var st5 := pl.get_player_aura_state()
		_assert_test(int(st5["refine_tier"]) == 5 and bool(st5["visible"]), "+5 weapon activates Sapphire Over-Refine Aura")

		eqm.set_item_upgrade_level(blade.item_id, 6)
		var st6 := pl.get_player_aura_state()
		_assert_test(int(st6["refine_tier"]) == 6 and bool(st6["visible"]), "+6 weapon activates Violet-Cyan Over-Refine Aura")

		eqm.set_item_upgrade_level(blade.item_id, 7)
		var st7 := pl.get_player_aura_state()
		_assert_test(int(st7["refine_tier"]) == 7 and bool(st7["visible"]), "+7 weapon activates Radiant Gold Over-Refine Aura")

		pl.character_stats.level = 10
		pl.refresh_player_aura()
		var st10 := pl.get_player_aura_state()
		_assert_test(bool(st10["floor_aura_active"]) and bool(st10["visible"]), "Lv.10 activates Classic RO rotating Floor Halo Aura")

		dm.set_aura_enabled(false)
		var st_off := pl.get_player_aura_state()
		_assert_test(not bool(st_off["enabled"]) and not bool(st_off["visible"]) and not bool(st_off["floor_aura_active"]) and int(st_off["refine_tier"]) == 0, "Setting Aura Visual OFF disables all PlayerAuraFX cleanly")
		dm.set_aura_enabled(true)

		# Verify SettingsMenuUI controls exist & settings persist
		var sm := world.settings_menu_ui
		_assert_test(sm != null and sm._weather_mode_btn != null and sm._aura_toggle_btn != null, "SettingsMenuUI mounts WeatherModeButton & AuraToggleButton")
		var tmp_settings := "user://test_wave18_settings.json"
		dm.set_weather_mode(&"active")
		dm.set_aura_enabled(false)
		var saved_ok: bool = dm.save_settings(tmp_settings)
		dm.set_weather_mode(&"clear")
		dm.set_aura_enabled(true)
		dm.load_settings(tmp_settings)
		_assert_test(saved_ok and dm.weather_mode == &"active" and not dm.aura_enabled, "DataManager save_settings/load_settings persists weather_mode & aura_enabled")
		if FileAccess.file_exists(tmp_settings):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_settings))
		dm.set_weather_mode(&"auto")
		dm.set_aura_enabled(true)

	await _cleanup_world(world)


func test_3_dynamic_weather_overlay() -> void:
	print("\n--- 3. Testing Dynamic WeatherOverlay (Outdoor vs Interior, 4 States) ---")
	var dm := root.get_node_or_null("/root/DataManager")
	dm.set_weather_mode(&"active")

	# Outdoor Forest -> mounts WeatherOverlay & activates petal_mist
	var forest := await _load_world("res://scenes/world/field_moonshade_forest.tscn")
	_assert_test(forest != null and forest.weather_overlay != null, "Outdoor Moonshade Forest auto-mounts WeatherOverlay")
	if forest and forest.weather_overlay:
		_assert_test(forest.weather_overlay.get_active_weather() == &"petal_mist", "Moonshade Forest activates &'petal_mist' weather when mode='active'")
		dm.set_weather_mode(&"clear")
		_assert_test(forest.weather_overlay.get_active_weather() == &"clear", "Switching weather_mode to &'clear' immediately clears WeatherOverlay")
		for w_id in [&"rain", &"petal_mist", &"sand_breeze", &"clear"]:
			forest.weather_overlay.apply_weather(w_id)
		var p_node := forest.weather_overlay.get_node_or_null("WeatherParticles") as CPUParticles2D
		_assert_test(p_node != null and p_node.amount <= 36, "WeatherOverlay cycles all 4 weather modes cleanly with <= 36 particles (60 FPS safe)")
	await _cleanup_world(forest)

	# Outdoor Desert -> activates sand_breeze
	dm.set_weather_mode(&"active")
	var desert := await _load_world("res://scenes/world/field_sunscorch_ruins.tscn")
	_assert_test(desert != null and desert.weather_overlay != null and desert.weather_overlay.get_active_weather() == &"sand_breeze", "Outdoor Sunscorch Ruins activates &'sand_breeze' weather")
	await _cleanup_world(desert)

	# Interior -> NEVER mounts WeatherOverlay!
	var interior := await _load_world("res://scenes/world/kantin_interior.tscn")
	_assert_test(interior != null and interior.weather_overlay == null, "Interior Kantin does NOT mount WeatherOverlay")
	await _cleanup_world(interior)

	dm.set_weather_mode(&"auto")


func test_4_repeating_bounty_board_and_persistence() -> void:
	print("\n--- 4. Testing Repeating Eden-Group Bounty Board & Persistence ---")
	var dm := root.get_node_or_null("/root/DataManager")
	var eb := root.get_node_or_null("/root/EventBus")
	dm.reset_world_flags()

	# Zero-Tidar naming audit across all 9 Bounties & bounty_veteran achievement!
	var zero_tidar: bool = true
	for b in dm.BOUNTY_CATALOG:
		var blob: String = (String(b["id"]) + " " + String(b["title"]) + " " + String(b["desc"]) + " " + String(b["zone_hint"])).to_lower()
		if blob.contains("tidar"):
			zero_tidar = false
	_assert_test(dm.BOUNTY_CATALOG.size() == 9 and zero_tidar, "All 9 Bounty contracts exist across 3 tiers with ZERO 'Tidar' naming")

	var world := await _load_world("res://scenes/world/field_greenwind_plains.tscn")
	_assert_test(world != null and world.bounty_board_ui != null, "BountyBoardUI auto-mounted in WorldBase HUD")
	if world and world.player and world.bounty_board_ui:
		var pl: Player = world.player
		var bb: BountyBoardUI = world.bounty_board_ui
		pl.inventory_manager.clear_inventory()
		pl.character_stats.gold = 100

		# Open/close modal input safety
		bb.open_board(pl)
		_assert_test(BountyBoardUI.is_any_open() and pl.is_gameplay_input_blocked(), "BountyBoardUI opens cleanly & blocks player gameplay input")
		bb.close_board()
		_assert_test(not BountyBoardUI.is_any_open(), "BountyBoardUI closes cleanly")

		# Accept up to 2 contracts; 3rd rejected
		var a1: bool = dm.accept_bounty(&"bounty_plains_sweep")
		var a2: bool = dm.accept_bounty(&"bounty_mvp_slayer")
		var a3: bool = dm.accept_bounty(&"bounty_wolf_pack")
		_assert_test(a1 and a2 and not a3 and dm.get_active_bounty_count() == 2, "Can accept up to 2 active bounties; 3rd is cleanly rejected")

		# Real-time kill tracking via EventBus.enemy_defeated_at
		for _k in range(5):
			eb.enemy_defeated_at.emit(&"meadow_poring", pl.global_position, 15, null, 0)
		_assert_test(dm.get_bounty_progress(&"bounty_plains_sweep") == 5 and dm.is_bounty_ready_to_claim(&"bounty_plains_sweep"), "EventBus enemy_defeated_at tracks bounty kill progress in real time")

		# Atomic Claim -> grants Gold + EXP + Items & allows immediate repeat!
		var gold_before: int = pl.character_stats.gold
		var exp_before: int = pl.character_stats.current_exp
		var claim1: Dictionary = dm.claim_bounty_reward(&"bounty_plains_sweep", pl)
		var repeat_ok: bool = dm.accept_bounty(&"bounty_plains_sweep")
		_assert_test(
			bool(claim1["ok"])
			and pl.character_stats.gold == gold_before + 75
			and pl.character_stats.current_exp >= exp_before + 60
			and pl.inventory_manager.get_item_count(&"fly_wing") == 2
			and pl.inventory_manager.get_item_count(&"pet_food") == 2
			and repeat_ok,
			"Claiming bounty grants Gold+EXP+Items atomically & contract is immediately repeatable!"
		)

		# Complete 2 more bounties (total 3) -> unlocks bounty_veteran achievement!
		eb.enemy_defeated_at.emit(&"king_poring_mvp", pl.global_position, 120, null, 0)
		var claim2: Dictionary = dm.claim_bounty_reward(&"bounty_mvp_slayer", pl)
		for _k in range(5):
			eb.enemy_defeated_at.emit(&"fluffy_hopper", pl.global_position, 18, null, 0)
		var claim3: Dictionary = dm.claim_bounty_reward(&"bounty_plains_sweep", pl)
		_assert_test(
			bool(claim2["ok"]) and bool(claim3["ok"]) and dm.total_bounties_completed == 3 and dm.is_achievement_unlocked(&"bounty_veteran"),
			"Completing 3 bounties unlocks 'bounty_veteran' achievement"
		)

		# Reroll costs 20G and keeps 6 board offers
		var g_pre_reroll: int = pl.character_stats.gold
		var reroll_ok: bool = dm.reroll_bounty_board(pl, 20)
		_assert_test(reroll_ok and pl.character_stats.gold == g_pre_reroll - 20 and dm.get_board_bounty_ids().size() == 6, "Bounty board reroll deducts 20G & refreshes 6 contracts across 3 tiers")

		# Save/Load round-trip + Legacy Save backward compatibility
		dm.accept_bounty(&"bounty_wolf_pack")
		eb.enemy_defeated_at.emit(&"timber_wolf", pl.global_position, 34, null, 0)
		eb.enemy_defeated_at.emit(&"forest_shroom", pl.global_position, 28, null, 0)
		var exported: Dictionary = dm.export_world_state()
		dm.reset_world_flags()
		dm.import_world_state(exported)
		_assert_test(dm.get_bounty_progress(&"bounty_wolf_pack") == 2 and dm.total_bounties_completed == 3, "Save/Load round-trip preserves active bounty progress & total completed count")

		# Legacy save without bounty keys imports safely!
		dm.import_world_state({"opened_chests": [], "intro_seen": true})
		_assert_test(dm.get_active_bounty_count() == 0 and dm.total_bounties_completed == 0, "Legacy save without bounty keys imports cleanly with 0 errors")

	await _cleanup_world(world)
