extends SceneTree

## runtime_validation_phase_8.gd
## Runtime performance, memory leak hygiene, signal deduplication, and mobile background
## lifecycle simulation suite for Phase 8: Deployment & Optimization.

var _tests_passed: int = 0
var _tests_failed: int = 0


func _init() -> void:
	process_frame.connect(_run_runtime_suite, CONNECT_ONE_SHOT)


func _run_runtime_suite() -> void:
	print("=======================================================")
	print(">>> STARTING PHASE 8 RUNTIME BENCHMARK & LIFECYCLE <<<")
	print("=======================================================")

	await test_runtime_scene_cycle_memory_and_node_hygiene()
	await test_runtime_inventory_ui_zero_duplicate_signal_leak()
	await test_runtime_android_background_pause_and_resume()
	await test_runtime_dungeon_boss_telemetry_budget()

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


func test_runtime_scene_cycle_memory_and_node_hygiene() -> void:
	print("\n--- 1. Testing Multi-Cycle Scene Load/Unload Memory & Node Hygiene ---")

	var scene_paths: Array[String] = [
		"res://scenes/world/outdoor_test.tscn",
		"res://scenes/world/combat_arena.tscn",
		"res://scenes/dungeon/dungeon_room.tscn"
	]

	await _wait_physics_frames(2)
	var baseline: Dictionary = RuntimeProfiler.capture_snapshot()
	var baseline_nodes: int = int(baseline["node_count"])

	for cycle in range(2):
		for path in scene_paths:
			var packed: PackedScene = load(path) as PackedScene
			var inst: Node = packed.instantiate()
			get_root().add_child(inst)
			await _wait_physics_frames(3)
			inst.queue_free()
			await _wait_physics_frames(3)

	var after: Dictionary = RuntimeProfiler.capture_snapshot()
	var after_nodes: int = int(after["node_count"])
	var eval: Dictionary = RuntimeProfiler.evaluate_budget(after)

	_assert_test(after_nodes <= baseline_nodes + 2, "Scene tree node count returned to baseline after 6 scene lifecycles (%d -> %d)" % [baseline_nodes, after_nodes])
	_assert_test(bool(eval["within_budget"]), "Static memory remains within 256 MB budget (%.2f MB)" % float(after["static_memory_mb"]))


func test_runtime_inventory_ui_zero_duplicate_signal_leak() -> void:
	print("\n--- 2. Testing InventoryUI Repeated Open/Close Zero Duplicate Signal Leak ---")

	var outdoor_scene: PackedScene = load("res://scenes/world/outdoor_test.tscn")
	var world: WorldBase = outdoor_scene.instantiate() as WorldBase
	get_root().add_child(world)
	await _wait_physics_frames(2)

	var inv_ui: InventoryUI = world.get_node_or_null("HUD/InventoryUI") as InventoryUI
	var equip: EquipmentManager = world.player.equipment_manager
	var stats: CharacterStats = world.player.character_stats

	_assert_test(inv_ui != null and equip != null and stats != null, "InventoryUI, EquipmentManager, and CharacterStats located")

	for _i in range(10):
		inv_ui.open_ui()
		inv_ui.close_ui()

	var equip_conns: int = 0
	for c in equip.equipment_changed.get_connections():
		if c["callable"].get_object() == inv_ui:
			equip_conns += 1

	var hp_conns: int = 0
	for c in stats.health_changed.get_connections():
		if c["callable"].get_object() == inv_ui:
			hp_conns += 1

	var exp_conns: int = 0
	for c in stats.exp_changed.get_connections():
		if c["callable"].get_object() == inv_ui:
			exp_conns += 1

	_assert_test(equip_conns == 1, "InventoryUI holds exactly 1 equipment_changed connection after 10 open/close cycles (got %d)" % equip_conns)
	_assert_test(hp_conns == 1, "InventoryUI holds exactly 1 health_changed connection after 10 open/close cycles (got %d)" % hp_conns)
	_assert_test(exp_conns == 1, "InventoryUI holds exactly 1 exp_changed connection after 10 open/close cycles (got %d)" % exp_conns)

	world.queue_free()
	await _wait_physics_frames(3)


func test_runtime_android_background_pause_and_resume() -> void:
	print("\n--- 3. Testing Runtime Android Background Pause & Resume Flow ---")

	var gm := get_root().get_node_or_null("GameManager")
	gm.change_state(gm.GameState.PLAYING)

	var outdoor_scene: PackedScene = load("res://scenes/world/outdoor_test.tscn")
	var world: WorldBase = outdoor_scene.instantiate() as WorldBase
	get_root().add_child(world)
	set_current_scene(world)
	await _wait_physics_frames(2)

	# Simulate incoming Android phone call / app switch
	gm.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	await _wait_physics_frames(2)

	_assert_test(paused, "SceneTree paused automatically on NOTIFICATION_APPLICATION_PAUSED")
	_assert_test(world.pause_menu_ui != null and world.pause_menu_ui.is_open(), "PauseMenuUI opened automatically on background pause")

	# Resume from PauseMenuUI
	world.pause_menu_ui._on_resume_pressed()
	await _wait_physics_frames(2)

	_assert_test(not paused, "SceneTree resumed cleanly after returning from background pause")
	_assert_test(not world.pause_menu_ui.is_open(), "PauseMenuUI closed cleanly on resume")

	world.queue_free()
	set_current_scene(null)
	await _wait_physics_frames(3)


func test_runtime_dungeon_boss_telemetry_budget() -> void:
	print("\n--- 4. Testing Active DungeonRoom + BossEnemy Telemetry Budget ---")

	var dungeon_scene: PackedScene = load("res://scenes/dungeon/dungeon_room.tscn")
	var dungeon: DungeonRoom = dungeon_scene.instantiate() as DungeonRoom
	get_root().add_child(dungeon)
	await _wait_physics_frames(15)

	var snap: Dictionary = RuntimeProfiler.capture_snapshot()
	var eval: Dictionary = RuntimeProfiler.evaluate_budget(snap)

	_assert_test(bool(eval["memory_ok"]), "Active DungeonRoom + Boss memory within 256 MB budget (%.2f MB)" % float(snap["static_memory_mb"]))
	_assert_test(bool(eval["draw_calls_ok"]), "Active DungeonRoom + Boss draw calls within 200 budget (%d)" % int(snap["draw_calls"]))
	_assert_test(int(snap["node_count"]) > 0, "Active DungeonRoom reports live node count (%d)" % int(snap["node_count"]))

	dungeon.queue_free()
	await _wait_physics_frames(4)


func _print_summary() -> void:
	print("\n=======================================================")
	print(">>> PHASE 8 RUNTIME BENCHMARK SUMMARY <<<")
	print("Passed: %d" % _tests_passed)
	print("Failed: %d" % _tests_failed)
	print("=======================================================\n")

	if _tests_failed == 0:
		print("[SUCCESS] All Phase 8 runtime benchmarks & lifecycle checks passed with 0 errors!\n")
		quit(0)
	else:
		printerr("[ERROR] Phase 8 runtime benchmarks failed with %d errors!\n" % _tests_failed)
		quit(1)
