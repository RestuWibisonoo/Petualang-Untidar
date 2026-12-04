extends SceneTree

## test_phase_7.gd
## Comprehensive automated unit & component test suite for Phase 7: UI & Persistence.
## Validates DataManager (JSON save/load, SHA-256 checksum, Web Base64 backup, settings),
## serialization roundtrips, AudioManager volumes, Player stamina/quickslot/death,
## GameplayHUD, MinimapWidget, PauseMenuUI, SettingsMenuUI, GameOverUI, and MainMenuUI.

const TEST_SAVE_PATH: String = "user://test_phase_7_unit_save.json"
const TEST_CORRUPT_PATH: String = "user://test_phase_7_corrupt_save.json"
const TEST_SETTINGS_PATH: String = "user://test_phase_7_unit_settings.json"

var _tests_passed: int = 0
var _tests_failed: int = 0


func _init() -> void:
	process_frame.connect(_run_all_tests, CONNECT_ONE_SHOT)


func _run_all_tests() -> void:
	print("=======================================================")
	print(">>> STARTING PHASE 7 AUTOMATED VALIDATION SUITE <<<")
	print("=======================================================")

	test_data_manager_registry_and_world_flags()
	test_checksum_and_schema_validation()
	test_file_save_load_and_corruption_handling()
	test_web_base64_backup_export_import()
	test_audio_and_settings_persistence()
	test_player_stamina_and_quickslot_potion()
	test_phase_7_ui_scenes_and_minimap()

	_cleanup_test_files()
	_print_summary()


func _assert_test(condition: bool, test_name: String) -> void:
	if condition:
		print("  [PASS] %s" % test_name)
		_tests_passed += 1
	else:
		printerr("  [FAIL] %s" % test_name)
		_tests_failed += 1


func _cleanup_test_files() -> void:
	var dm := get_root().get_node_or_null("DataManager")
	if dm:
		dm.delete_save_file(TEST_SAVE_PATH)
		dm.delete_save_file(TEST_CORRUPT_PATH)
		dm.delete_save_file(TEST_SETTINGS_PATH)
		dm.start_new_game_session()


func test_data_manager_registry_and_world_flags() -> void:
	print("\n--- 1. Testing DataManager Autoload, Registry & World Flags ---")

	var dm := get_root().get_node_or_null("DataManager")
	_assert_test(dm != null, "DataManager autoload is mounted on SceneTree root")
	_assert_test(dm.process_mode == Node.PROCESS_MODE_ALWAYS, "DataManager runs in PROCESS_MODE_ALWAYS")

	var potion: ItemData = dm.resolve_item_resource(&"health_potion")
	var sword: ItemData = dm.resolve_item_resource(&"iron_sword")
	var key: ItemData = dm.resolve_item_resource(&"dungeon_key")
	var missing: ItemData = dm.resolve_item_resource(&"nonexistent_item_xyz")

	_assert_test(potion != null and potion.item_id == &"health_potion", "Registry resolves health_potion resource")
	_assert_test(sword != null and sword is EquipmentData, "Registry resolves iron_sword as EquipmentData")
	_assert_test(key != null and key.item_id == &"dungeon_key", "Registry resolves dungeon_key resource")
	_assert_test(missing == null, "Registry returns null for unknown item_id")

	dm.reset_world_flags()
	dm.mark_chest_opened(&"chest_01")
	dm.mark_door_unlocked(&"outdoor_dungeon_door")
	dm.mark_boss_defeated(&"boss_gorgon")

	_assert_test(dm.is_chest_opened(&"chest_01"), "Chest opened flag persisted in DataManager")
	_assert_test(dm.is_door_unlocked(&"outdoor_dungeon_door"), "Door unlocked flag persisted in DataManager")
	_assert_test(dm.is_boss_defeated(&"boss_gorgon"), "Boss defeated flag persisted in DataManager")

	var exported_ws: Dictionary = dm.export_world_state()
	dm.reset_world_flags()
	_assert_test(not dm.is_chest_opened(&"chest_01"), "reset_world_flags clears chest flag")

	dm.import_world_state(exported_ws)
	_assert_test(dm.is_chest_opened(&"chest_01"), "import_world_state restores chest_01")
	_assert_test(dm.is_door_unlocked(&"outdoor_dungeon_door"), "import_world_state restores door flag")
	_assert_test(dm.is_boss_defeated(&"boss_gorgon"), "import_world_state restores boss flag")
	dm.reset_world_flags()


func test_checksum_and_schema_validation() -> void:
	print("\n--- 2. Testing SHA-256 Checksum & Schema Validation ---")

	var dm := get_root().get_node_or_null("DataManager")
	var payload: Dictionary = {
		"version": 1,
		"scene_path": "res://scenes/world/outdoor_test.tscn",
		"player": {"position": [10.0, 20.0], "current_health": 90}
	}

	var envelope: Dictionary = dm.wrap_with_checksum(payload)
	_assert_test(envelope.has("payload") and envelope.has("checksum"), "Envelope contains payload and checksum")
	_assert_test(str(envelope["checksum"]).length() == 64, "Checksum is a 64-char SHA-256 hex digest")

	var verified: Dictionary = dm.unwrap_and_verify_envelope(envelope)
	_assert_test(not verified.is_empty(), "Valid checksummed envelope passes verification")

	# Tamper with payload without updating checksum
	var tampered: Dictionary = envelope.duplicate(true)
	tampered["payload"]["player"]["current_health"] = 9999
	var tampered_res: Dictionary = dm.unwrap_and_verify_envelope(tampered)
	_assert_test(tampered_res.is_empty(), "Tampered payload rejected by checksum verification")

	# Invalid future schema version
	var bad_ver: Dictionary = payload.duplicate(true)
	bad_ver["version"] = 999
	var bad_ver_env: Dictionary = dm.wrap_with_checksum(bad_ver)
	_assert_test(dm.unwrap_and_verify_envelope(bad_ver_env).is_empty(), "Unsupported future schema version rejected")


func test_file_save_load_and_corruption_handling() -> void:
	print("\n--- 3. Testing Full Save/Load Roundtrip & Corruption Handling ---")

	var dm := get_root().get_node_or_null("DataManager")
	dm.start_new_game_session()

	var outdoor_scene: PackedScene = load("res://scenes/world/outdoor_test.tscn")
	var world: WorldBase = outdoor_scene.instantiate() as WorldBase
	get_root().add_child(world)

	var p: Player = world.player
	p.global_position = Vector2(88.0, -32.0)
	p.last_movement_direction = Vector2.LEFT
	p.character_stats.add_experience(150) # Level 2, 50 EXP, 3 stat pts
	p.character_stats.allocate_stat_point(&"attack", 2)
	p.character_stats.allocate_stat_point(&"defense", 1)

	var iron_sword: EquipmentData = load("res://resources/equipment/iron_sword.tres") as EquipmentData
	var potion: ItemData = load("res://resources/items/health_potion.tres") as ItemData
	var jelly: ItemData = load("res://resources/items/slime_jelly.tres") as ItemData
	p.equipment_manager.equip_item_direct(iron_sword)
	p.inventory_manager.add_item(potion, 3)
	p.inventory_manager.add_item(jelly, 2)
	p.health_component.take_damage(35) # 100 -> 65 HP
	p.current_stamina = 62.5

	var qm := p.quest_manager
	qm.accept_quest(&"quest_first_steps")
	qm.set_objective_progress(&"quest_first_steps", &"kill_slimes", 1)
	dm.mark_chest_opened(&"chest_01")

	var saved_ok: bool = dm.save_game(world, TEST_SAVE_PATH)
	_assert_test(saved_ok, "save_game() writes save file successfully")
	_assert_test(dm.has_save_file(TEST_SAVE_PATH), "has_save_file() returns true after saving")

	# Instantiate a brand-new fresh world and load the save into it
	world.queue_free()
	var fresh_world: WorldBase = outdoor_scene.instantiate() as WorldBase
	dm.reset_world_flags()
	get_root().add_child(fresh_world)

	var loaded_ok: bool = dm.load_game_into_world(fresh_world, TEST_SAVE_PATH)
	_assert_test(loaded_ok, "load_game_into_world() succeeded on fresh world")

	var fp: Player = fresh_world.player
	_assert_test(fp.global_position.is_equal_approx(Vector2(88.0, -32.0)), "Saved player position restored accurately (88, -32)")
	_assert_test(fp.health_component.current_health == 65, "Saved HP restored accurately (65)")
	_assert_test(fp.character_stats.current_health == 65, "CharacterStats HP synced with restored HealthComponent")
	_assert_test(is_equal_approx(fp.current_stamina, 62.5), "Saved stamina restored accurately (62.5)")
	_assert_test(fp.character_stats.level == 2 and fp.character_stats.current_exp == 50, "Saved level (2) & EXP (50) restored")
	_assert_test(fp.character_stats.allocated_attack_points == 2 and fp.character_stats.allocated_defense_points == 1, "Saved allocated stat points restored")
	_assert_test(fp.equipment_manager.get_equipped_item(EquipmentData.EquipmentSlot.WEAPON) != null and fp.equipment_manager.get_equipped_item(EquipmentData.EquipmentSlot.WEAPON).item_id == &"iron_sword", "Equipped iron_sword restored")
	_assert_test(fp.inventory_manager.get_item_count(&"health_potion") == 3, "Saved inventory health_potion x3 restored")
	_assert_test(fp.inventory_manager.get_item_count(&"slime_jelly") == 2, "Saved inventory slime_jelly x2 restored")
	_assert_test(fp.quest_manager.is_quest_active(&"quest_first_steps") and fp.quest_manager.get_objective_progress(&"quest_first_steps", &"kill_slimes") == 1, "Saved quest state & objective progress restored")
	_assert_test(dm.is_chest_opened(&"chest_01"), "Saved world chest_01 opened flag restored")

	# Corrupt JSON save file test
	var c_file := FileAccess.open(TEST_CORRUPT_PATH, FileAccess.WRITE)
	c_file.store_string("{ invalid json !!!")
	c_file.close()
	_assert_test(dm.read_save_file(TEST_CORRUPT_PATH).is_empty(), "Corrupted JSON save file rejected safely")

	fresh_world.queue_free()


func test_web_base64_backup_export_import() -> void:
	print("\n--- 4. Testing Web Browser Base64 Save Backup ---")

	var dm := get_root().get_node_or_null("DataManager")
	var outdoor_scene: PackedScene = load("res://scenes/world/outdoor_test.tscn")
	var world: WorldBase = outdoor_scene.instantiate() as WorldBase
	get_root().add_child(world)

	world.player.character_stats.add_experience(120) # Level 2, 20 EXP
	var potion: ItemData = load("res://resources/items/health_potion.tres") as ItemData
	world.player.inventory_manager.add_item(potion, 5)

	var b64: String = dm.export_save_base64(world)
	_assert_test(not b64.is_empty(), "export_save_base64() produced non-empty Base64 string")

	var decoded: Dictionary = dm.decode_save_base64(b64)
	_assert_test(not decoded.is_empty(), "decode_save_base64() verified checksum and decoded payload")

	# Import into clean world
	world.queue_free()
	var w2: WorldBase = outdoor_scene.instantiate() as WorldBase
	get_root().add_child(w2)

	var imp_ok: bool = dm.import_save_base64(b64, w2, false)
	_assert_test(imp_ok, "import_save_base64() applied state to clean world")
	_assert_test(w2.player.character_stats.level == 2 and w2.player.character_stats.current_exp == 20, "Base64 import restored Level 2 & 20 EXP")
	_assert_test(w2.player.inventory_manager.get_item_count(&"health_potion") == 5, "Base64 import restored health_potion x5")

	# Reject garbage & tampered Base64
	_assert_test(not dm.import_save_base64("", w2, false), "Empty Base64 rejected safely")
	_assert_test(not dm.import_save_base64("!!!not_valid_base64!!!", w2, false), "Garbage Base64 rejected safely")
	var tampered_b64: String = b64.substr(0, b64.length() - 4) + "AAAA"
	_assert_test(not dm.import_save_base64(tampered_b64, w2, false), "Tampered Base64 rejected safely without corrupting state")
	_assert_test(w2.player.inventory_manager.get_item_count(&"health_potion") == 5, "World state untouched after rejected Base64 import")

	w2.queue_free()


func test_audio_and_settings_persistence() -> void:
	print("\n--- 5. Testing AudioManager Volumes & Settings Persistence ---")

	var dm := get_root().get_node_or_null("DataManager")
	var audio := get_root().get_node_or_null("AudioManager")
	_assert_test(audio != null, "AudioManager autoload is available")

	var prev_settings: Dictionary = audio.get_audio_settings()

	audio.set_master_volume(0.8)
	audio.set_bgm_volume(0.45)
	audio.set_sfx_volume(0.65)
	_assert_test(is_equal_approx(audio.master_volume, 0.8), "AudioManager master volume set to 0.8")
	_assert_test(is_equal_approx(audio.bgm_volume, 0.45), "AudioManager bgm volume set to 0.45")
	_assert_test(is_equal_approx(audio.sfx_volume, 0.65), "AudioManager sfx volume set to 0.65")

	var saved: bool = dm.save_settings(TEST_SETTINGS_PATH)
	_assert_test(saved, "DataManager.save_settings() persisted audio preferences")

	# Reset audio and reload from settings file
	audio.apply_audio_settings({"master": 1.0, "bgm": 1.0, "sfx": 1.0})
	var loaded: Dictionary = dm.load_settings(TEST_SETTINGS_PATH)
	_assert_test(is_equal_approx(float(loaded["master"]), 0.8), "Loaded master volume equals 0.8")
	_assert_test(is_equal_approx(float(loaded["bgm"]), 0.45), "Loaded bgm volume equals 0.45")
	_assert_test(is_equal_approx(float(loaded["sfx"]), 0.65), "Loaded sfx volume equals 0.65")
	_assert_test(is_equal_approx(audio.bgm_volume, 0.45) and is_equal_approx(audio.sfx_volume, 0.65), "AudioManager applied loaded settings")

	# Restore original audio settings
	audio.apply_audio_settings(prev_settings)


func test_player_stamina_and_quickslot_potion() -> void:
	print("\n--- 6. Testing Player Stamina & Quickslot Potion Rules ---")

	var player_scene: PackedScene = load("res://scenes/player/player.tscn")
	var p: Player = player_scene.instantiate() as Player
	get_root().add_child(p)

	_assert_test(is_equal_approx(p.current_stamina, 100.0), "Player starts with 100 stamina")
	_assert_test(p.consume_stamina(30.0), "consume_stamina(30) succeeds")
	_assert_test(is_equal_approx(p.current_stamina, 70.0), "Player stamina reduced to 70")
	_assert_test(not p.consume_stamina(80.0), "consume_stamina(80) rejected when only 70 available")
	_assert_test(is_equal_approx(p.current_stamina, 70.0), "Stamina unchanged after rejected consumption")

	# Quickslot potion at full HP must NOT waste potion
	var potion: ItemData = load("res://resources/items/health_potion.tres") as ItemData
	p.inventory_manager.add_item(potion, 2)
	var wasted: bool = p.use_quickslot_potion()
	_assert_test(not wasted, "Quickslot potion rejected when player HP is full")
	_assert_test(p.inventory_manager.get_item_count(&"health_potion") == 2, "No potion consumed when HP is full")

	# Damage player to 60 HP -> quickslot potion heals to 90 HP and consumes 1
	p.health_component.take_damage(40)
	_assert_test(p.health_component.current_health == 60, "Player HP reduced to 60")
	var used: bool = p.use_quickslot_potion()
	_assert_test(used, "Quickslot potion succeeds when damaged")
	_assert_test(p.health_component.current_health == 90, "HealthComponent healed to 90 HP (+30)")
	_assert_test(p.character_stats.current_health == 90, "CharacterStats synced to 90 HP")
	_assert_test(p.inventory_manager.get_item_count(&"health_potion") == 1, "Exactly 1 health_potion consumed (2 -> 1)")

	p.queue_free()


func test_phase_7_ui_scenes_and_minimap() -> void:
	print("\n--- 7. Testing Phase 7 UI Scenes, Layers & Minimap Projection ---")

	var hud_scene: PackedScene = load("res://scenes/ui/gameplay_hud.tscn")
	var hud: GameplayHUD = hud_scene.instantiate() as GameplayHUD
	get_root().add_child(hud)
	_assert_test(hud.layer == 12, "GameplayHUD resides on CanvasLayer 12")
	_assert_test(hud.is_minimap_visible(), "Minimap starts visible")
	hud.toggle_minimap()
	_assert_test(not hud.is_minimap_visible(), "toggle_minimap() hides minimap")
	hud.toggle_minimap()
	_assert_test(hud.is_minimap_visible(), "toggle_minimap() restores minimap")

	var mm: MinimapWidget = hud.minimap_widget
	mm.size = Vector2(84, 64)
	var center_pt: Vector2 = mm.world_to_minimap(Vector2.ZERO)
	_assert_test(center_pt.x > 30.0 and center_pt.x < 54.0 and center_pt.y > 20.0 and center_pt.y < 44.0, "Minimap world_to_minimap maps origin (0,0) near center")
	hud.queue_free()

	var pause_ui: PauseMenuUI = (load("res://scenes/ui/pause_menu_ui.tscn") as PackedScene).instantiate() as PauseMenuUI
	var set_ui: SettingsMenuUI = (load("res://scenes/ui/settings_menu_ui.tscn") as PackedScene).instantiate() as SettingsMenuUI
	var go_ui: GameOverUI = (load("res://scenes/ui/game_over_ui.tscn") as PackedScene).instantiate() as GameOverUI
	var mm_ui: MainMenuUI = (load("res://scenes/ui/main_menu_ui.tscn") as PackedScene).instantiate() as MainMenuUI

	get_root().add_child(pause_ui)
	get_root().add_child(set_ui)
	get_root().add_child(go_ui)
	get_root().add_child(mm_ui)

	_assert_test(pause_ui.layer == 28 and pause_ui.process_mode == Node.PROCESS_MODE_ALWAYS, "PauseMenuUI on Layer 28 with PROCESS_MODE_ALWAYS")
	_assert_test(set_ui.layer == 29 and set_ui.process_mode == Node.PROCESS_MODE_ALWAYS, "SettingsMenuUI on Layer 29 with PROCESS_MODE_ALWAYS")
	_assert_test(go_ui.layer == 30 and go_ui.process_mode == Node.PROCESS_MODE_ALWAYS, "GameOverUI on Layer 30 with PROCESS_MODE_ALWAYS")
	_assert_test(mm_ui.layer == 31 and mm_ui.process_mode == Node.PROCESS_MODE_ALWAYS, "MainMenuUI on Layer 31 with PROCESS_MODE_ALWAYS")

	set_ui.open_menu()
	_assert_test(set_ui.is_open(), "SettingsMenuUI opens via open_menu()")
	set_ui.close_menu()
	_assert_test(not set_ui.is_open(), "SettingsMenuUI closes via close_menu()")

	pause_ui.queue_free()
	set_ui.queue_free()
	go_ui.queue_free()
	mm_ui.queue_free()


func _print_summary() -> void:
	print("\n=======================================================")
	print(">>> PHASE 7 VALIDATION SUMMARY <<<")
	print("Passed: %d" % _tests_passed)
	print("Failed: %d" % _tests_failed)
	print("=======================================================\n")

	if _tests_failed == 0:
		print("[SUCCESS] All Phase 7 UI & persistence systems validated with 0 errors!\n")
		quit(0)
	else:
		printerr("[ERROR] Phase 7 validation failed with %d errors!\n" % _tests_failed)
		quit(1)
