extends SceneTree

## runtime_validation_phase_7.gd
## Multi-frame runtime simulation suite for Phase 7: UI & Persistence.
## Verifies live GameplayHUD updates (HP, Stamina roll/regen, EXP, Quickslot Potion),
## PauseMenu + SettingsMenu flow, Player Death -> GameOverUI, full Save -> Scene Load
## roundtrip via DataManager.load_and_transition(), cross-scene Door persistence,
## and MainMenuUI input locking.

const RT_SAVE_PATH: String = "user://test_phase_7_runtime_save.json"

var _tests_passed: int = 0
var _tests_failed: int = 0


func _init() -> void:
	process_frame.connect(_run_runtime_suite, CONNECT_ONE_SHOT)


func _run_runtime_suite() -> void:
	print("=======================================================")
	print(">>> STARTING PHASE 7 RUNTIME SIMULATION SUITE <<<")
	print("=======================================================")

	await test_runtime_gameplay_hud_and_stamina()
	await test_runtime_pause_and_settings_flow()
	await test_runtime_player_death_and_game_over()
	await test_runtime_full_save_load_scene_transition()
	await test_runtime_cross_scene_door_persistence()
	await test_runtime_main_menu_input_lock()

	_cleanup()
	_print_summary()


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


func _cleanup() -> void:
	var dm := get_root().get_node_or_null("DataManager")
	if dm:
		dm.delete_save_file(RT_SAVE_PATH)
		dm.start_new_game_session()
	var gm := get_root().get_node_or_null("GameManager")
	if gm:
		gm.change_state(2) # GameState.PLAYING
	paused = false


func test_runtime_gameplay_hud_and_stamina() -> void:
	print("\n--- 1. Testing Runtime GameplayHUD Sync, Stamina Regen & Quickslot Potion ---")

	var dm := get_root().get_node_or_null("DataManager")
	dm.start_new_game_session()

	var outdoor_scene: PackedScene = load("res://scenes/world/outdoor_test.tscn")
	var world: WorldBase = outdoor_scene.instantiate() as WorldBase
	get_root().add_child(world)
	set_current_scene(world)
	await _wait_physics_frames(3)

	var hud: GameplayHUD = world.gameplay_hud
	var player: Player = world.player

	_assert_test(hud != null, "WorldBase mounted GameplayHUD automatically")
	_assert_test(hud.hp_bar.value == 100.0, "HUD HP bar starts at 100")
	_assert_test(hud.stamina_bar.value == 100.0, "HUD Stamina bar starts at 100")

	# Damage player -> HUD updates live
	player.health_component.take_damage(35)
	await _wait_physics_frames(2)
	_assert_test(hud.hp_bar.value == 65.0, "HUD HP bar updated to 65 after damage")
	_assert_test(hud.hp_value_label.text == "HP 65/100", "HUD HP label displays 'HP 65/100'")

	# Trigger roll -> stamina drains by roll_stamina_cost (20), then regenerates after roll
	player.trigger_dodge()
	await _wait_physics_frames(2)
	_assert_test(player.current_stamina <= 80.01, "Roll consumed stamina (100 -> %.1f)" % player.current_stamina)
	_assert_test(hud.stamina_bar.value <= 80.5, "HUD stamina bar reflected stamina drain")

	await _wait_physics_frames(35) # Roll finishes (0.25s) + regen
	_assert_test(player.current_stamina > 82.0, "Player stamina regenerated over physics frames (%.1f)" % player.current_stamina)

	# EXP & Level Up -> HUD updates live
	player.character_stats.add_experience(150)
	await _wait_physics_frames(2)
	_assert_test(hud.level_badge.text == "Lv.2", "HUD Level badge updated to 'Lv.2'")
	_assert_test(hud.exp_bar.value == 50.0, "HUD EXP bar updated to 50 carryover EXP")

	# Quickslot potion button sync & usage
	var potion: ItemData = load("res://resources/items/health_potion.tres") as ItemData
	player.inventory_manager.add_item(potion, 2)
	await _wait_physics_frames(2)
	_assert_test(hud.potion_count_label.text == "x2", "HUD quickslot counter displays 'x2'")
	_assert_test(not hud.quick_potion_btn.disabled, "HUD quickslot button enabled when potions > 0")

	hud._on_quick_potion_pressed()
	await _wait_physics_frames(2)
	_assert_test(player.health_component.current_health == 95, "Quickslot button healed player 65 -> 95 HP")
	_assert_test(hud.hp_bar.value == 95.0, "HUD HP bar updated to 95 after quickslot potion")
	_assert_test(hud.potion_count_label.text == "x1", "HUD quickslot counter decremented to 'x1'")

	world.queue_free()
	set_current_scene(null)
	await _wait_physics_frames(3)


func test_runtime_pause_and_settings_flow() -> void:
	print("\n--- 2. Testing Runtime PauseMenu, SettingsMenu & Tree Pause Flow ---")

	var gm := get_root().get_node_or_null("GameManager")
	var audio := get_root().get_node_or_null("AudioManager")
	var prev_audio: Dictionary = audio.get_audio_settings()
	gm.change_state(2) # GameState.PLAYING

	var outdoor_scene: PackedScene = load("res://scenes/world/outdoor_test.tscn")
	var world: WorldBase = outdoor_scene.instantiate() as WorldBase
	get_root().add_child(world)
	set_current_scene(world)
	await _wait_physics_frames(2)

	var pause_ui: PauseMenuUI = world.pause_menu_ui
	var settings_ui: SettingsMenuUI = world.settings_menu_ui
	_assert_test(pause_ui != null and settings_ui != null, "PauseMenuUI and SettingsMenuUI mounted in WorldBase")
	_assert_test(not pause_ui.is_open(), "PauseMenuUI starts hidden")

	# Pause game -> PauseMenu opens and SceneTree pauses
	gm.toggle_pause()
	await _wait_physics_frames(2)
	_assert_test(paused, "SceneTree.paused is true during PAUSED state")
	_assert_test(pause_ui.is_open(), "PauseMenuUI opened automatically on PAUSED state")

	# Open settings & adjust sliders
	pause_ui._on_settings_pressed()
	_assert_test(settings_ui.is_open(), "SettingsMenuUI opened from PauseMenuUI")
	settings_ui._on_bgm_changed(40.0)
	settings_ui._on_sfx_changed(55.0)
	_assert_test(is_equal_approx(audio.bgm_volume, 0.4), "Settings slider updated AudioManager BGM to 40%")
	_assert_test(is_equal_approx(audio.sfx_volume, 0.55), "Settings slider updated AudioManager SFX to 55%")
	settings_ui.close_menu()
	_assert_test(not settings_ui.is_open(), "SettingsMenuUI closed cleanly")

	# Resume game -> PauseMenu closes and SceneTree unpauses
	pause_ui._on_resume_pressed()
	await _wait_physics_frames(2)
	_assert_test(not paused, "SceneTree.paused is false after Resume")
	_assert_test(not pause_ui.is_open(), "PauseMenuUI closed automatically on Resume")

	audio.apply_audio_settings(prev_audio)
	world.queue_free()
	set_current_scene(null)
	await _wait_physics_frames(3)


func test_runtime_player_death_and_game_over() -> void:
	print("\n--- 3. Testing Runtime Player Death -> GameOverUI Flow ---")

	var gm := get_root().get_node_or_null("GameManager")
	var eb := get_root().get_node_or_null("EventBus")
	gm.change_state(2) # GameState.PLAYING

	var outdoor_scene: PackedScene = load("res://scenes/world/outdoor_test.tscn")
	var world: WorldBase = outdoor_scene.instantiate() as WorldBase
	get_root().add_child(world)
	set_current_scene(world)
	await _wait_physics_frames(2)

	var death_flag := {"died_emitted": false}
	var death_cb := func(): death_flag["died_emitted"] = true
	eb.player_died.connect(death_cb)

	world.player.health_component.take_damage(999)
	await _wait_physics_frames(2)

	_assert_test(world.player.is_dead, "Player marked is_dead upon lethal damage")
	_assert_test(world.player.is_input_locked, "Player input locked on death")
	_assert_test(death_flag["died_emitted"], "EventBus.player_died emitted on player death")
	_assert_test(gm.current_state == 5, "GameManager transitioned to GameState.GAME_OVER (5)")
	_assert_test(world.game_over_ui != null and world.game_over_ui.is_open(), "GameOverUI opened automatically on GAME_OVER")

	eb.player_died.disconnect(death_cb)
	gm.change_state(2)
	world.queue_free()
	set_current_scene(null)
	await _wait_physics_frames(3)


func test_runtime_full_save_load_scene_transition() -> void:
	print("\n--- 4. Testing Runtime Save -> Scene Switch -> Load & Full Restoration ---")

	var dm := get_root().get_node_or_null("DataManager")
	var sm := get_root().get_node_or_null("SceneManager")
	dm.start_new_game_session()

	var outdoor_scene: PackedScene = load("res://scenes/world/outdoor_test.tscn")
	var world: WorldBase = outdoor_scene.instantiate() as WorldBase
	get_root().add_child(world)
	set_current_scene(world)
	await _wait_physics_frames(3)

	# Mutate player, equipment, inventory, quest, chest
	var p: Player = world.player
	p.global_position = Vector2(115.0, -45.0)
	p.health_component.take_damage(30) # 70 HP
	var iron_sword: EquipmentData = load("res://resources/equipment/iron_sword.tres") as EquipmentData
	var potion: ItemData = load("res://resources/items/health_potion.tres") as ItemData
	p.equipment_manager.equip_item_direct(iron_sword)
	p.inventory_manager.add_item(potion, 3)
	p.quest_manager.accept_quest(&"quest_first_steps")
	p.quest_manager.set_objective_progress(&"quest_first_steps", &"kill_slimes", 1)

	var chest: TreasureChest = world.get_node_or_null("YSortEntities/Interactables/TreasureChest") as TreasureChest
	chest.open_chest(p)
	await _wait_physics_frames(2)

	var saved: bool = dm.save_game(world, RT_SAVE_PATH)
	_assert_test(saved, "Runtime state saved to RT_SAVE_PATH")

	# Clear state and switch to BuildingTest
	dm.start_new_game_session()
	sm.change_scene_to_file("res://scenes/world/building_test.tscn", false)
	await _wait_physics_frames(4)
	_assert_test(get_current_scene() != null and get_current_scene().scene_file_path.ends_with("building_test.tscn"), "Switched away to BuildingTest before loading")

	# Load save via load_and_transition() -> transitions back to OutdoorTest & restores everything
	var load_ok: bool = dm.load_and_transition(RT_SAVE_PATH, true, 0.05)
	_assert_test(load_ok, "DataManager.load_and_transition() accepted")

	for _i in range(30):
		await _wait_physics_frames(1)
		var cur := get_current_scene()
		if cur and cur.scene_file_path.ends_with("outdoor_test.tscn") and not sm.is_transitioning():
			break

	var restored_world := get_current_scene() as WorldBase
	_assert_test(restored_world != null and restored_world.scene_file_path.ends_with("outdoor_test.tscn"), "Loaded back into saved scene OutdoorTest")
	if restored_world:
		var rp: Player = restored_world.player
		_assert_test(rp.global_position.distance_to(Vector2(115.0, -45.0)) < 1.5, "Restored exact saved coordinates (115, -45) instead of default spawn")
		_assert_test(rp.health_component.current_health == 70, "Restored exact HP (70)")
		_assert_test(rp.equipment_manager.get_equipped_item(EquipmentData.EquipmentSlot.WEAPON) != null and rp.equipment_manager.get_equipped_item(EquipmentData.EquipmentSlot.WEAPON).item_id == &"iron_sword", "Restored equipped iron_sword after scene load")
		_assert_test(rp.inventory_manager.get_item_count(&"health_potion") == 3, "Restored health_potion x3 after scene load")
		_assert_test(rp.quest_manager.is_quest_active(&"quest_first_steps") and rp.quest_manager.get_objective_progress(&"quest_first_steps", &"kill_slimes") == 1, "Restored active quest progress (1/2) after scene load")
		var r_chest: TreasureChest = restored_world.get_node_or_null("YSortEntities/Interactables/TreasureChest") as TreasureChest
		_assert_test(r_chest != null and r_chest.is_opened, "Restored opened TreasureChest state after scene load")
		restored_world.queue_free()
		set_current_scene(null)
	await _wait_physics_frames(4)


func test_runtime_cross_scene_door_persistence() -> void:
	print("\n--- 5. Testing Cross-Scene Door Session Persistence (Outdoor -> Building) ---")

	var dm := get_root().get_node_or_null("DataManager")
	var sm := get_root().get_node_or_null("SceneManager")
	dm.start_new_game_session()

	var outdoor_scene: PackedScene = load("res://scenes/world/outdoor_test.tscn")
	var world: WorldBase = outdoor_scene.instantiate() as WorldBase
	get_root().add_child(world)
	set_current_scene(world)
	await _wait_physics_frames(3)

	var p: Player = world.player
	p.character_stats.add_experience(120) # Level 2, 20 EXP
	p.health_component.take_damage(20) # 80 HP
	var wooden_sword: EquipmentData = load("res://resources/equipment/wooden_sword.tres") as EquipmentData
	var jelly: ItemData = load("res://resources/items/slime_jelly.tres") as ItemData
	p.equipment_manager.equip_item_direct(wooden_sword)
	p.inventory_manager.add_item(jelly, 4)

	var door: Door = world.get_node_or_null("YSortEntities/Interactables/CampusDoor") as Door
	_assert_test(door != null, "CampusDoor found in OutdoorTest")
	door._on_interacted(p)

	for _i in range(45):
		await _wait_physics_frames(1)
		var cur := get_current_scene()
		if cur and cur.scene_file_path.ends_with("building_test.tscn") and not sm.is_transitioning():
			break

	var building := get_current_scene() as WorldBase
	_assert_test(building != null and building.scene_file_path.ends_with("building_test.tscn"), "Transitioned via CampusDoor to BuildingTest")
	if building:
		var bp: Player = building.player
		var spawn_m := building.get_node_or_null("SpawnPoints/from_outdoor") as Marker2D
		_assert_test(spawn_m != null and bp.global_position.distance_to(spawn_m.global_position) < 2.0, "Player spawned at 'from_outdoor' marker in BuildingTest")
		_assert_test(bp.character_stats.level == 2 and bp.character_stats.current_exp == 20, "Cross-scene door preserved Level 2 & 20 EXP")
		_assert_test(bp.health_component.current_health == 80, "Cross-scene door preserved 80 HP")
		_assert_test(bp.equipment_manager.get_equipped_item(EquipmentData.EquipmentSlot.WEAPON) != null and bp.equipment_manager.get_equipped_item(EquipmentData.EquipmentSlot.WEAPON).item_id == &"wooden_sword", "Cross-scene door preserved equipped wooden_sword")
		_assert_test(bp.inventory_manager.get_item_count(&"slime_jelly") == 4, "Cross-scene door preserved slime_jelly x4")
		building.queue_free()
		set_current_scene(null)
	await _wait_physics_frames(4)


func test_runtime_main_menu_input_lock() -> void:
	print("\n--- 6. Testing Runtime MainMenuUI Input Lock & New Game Start ---")

	var gm := get_root().get_node_or_null("GameManager")
	var main_scene: PackedScene = load("res://scenes/main/main.tscn")
	var main_world: MainScene = main_scene.instantiate() as MainScene
	get_root().add_child(main_world)
	set_current_scene(main_world)
	await _wait_physics_frames(3)

	gm.change_state(1) # GameState.MAIN_MENU
	await _wait_physics_frames(2)

	_assert_test(main_world.main_menu_ui != null and main_world.main_menu_ui.is_open(), "MainMenuUI opened on GameState.MAIN_MENU")
	_assert_test(main_world.player.is_input_locked, "Player input locked while MainMenuUI is open")

	main_world.player.set_touch_input(Vector2.RIGHT)
	await _wait_physics_frames(3)
	_assert_test(main_world.player.velocity == Vector2.ZERO, "Player cannot move while MainMenuUI is open")

	main_world.main_menu_ui._on_new_game_pressed()
	await _wait_physics_frames(2)
	_assert_test(not main_world.main_menu_ui.is_open(), "MainMenuUI closed on New Game")
	_assert_test(gm.current_state == 2, "GameManager transitioned to PLAYING on New Game")
	_assert_test(not main_world.player.is_input_locked, "Player input unlocked after starting New Game")

	main_world.queue_free()
	set_current_scene(null)
	await _wait_physics_frames(3)


func _print_summary() -> void:
	print("\n=======================================================")
	print(">>> PHASE 7 RUNTIME SIMULATION SUMMARY <<<")
	print("Passed: %d" % _tests_passed)
	print("Failed: %d" % _tests_failed)
	print("=======================================================\n")

	if _tests_failed == 0:
		print("[SUCCESS] All Phase 7 runtime simulations passed with 0 errors!\n")
		quit(0)
	else:
		printerr("[ERROR] Phase 7 runtime simulations failed with %d errors!\n" % _tests_failed)
		quit(1)
