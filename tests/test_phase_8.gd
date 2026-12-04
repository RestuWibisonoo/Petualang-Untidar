extends SceneTree

## test_phase_8.gd
## Automated validation suite for Phase 8: Deployment & Optimization.
## Validates export_presets.cfg (Web, Android APK, Android AAB), .gitignore hygiene,
## VRAM compression settings, mobile 60 FPS cap, OS background pause lifecycle,
## Web/mobile audio auto-unlock on first input, and RuntimeProfiler budget API.

var _tests_passed: int = 0
var _tests_failed: int = 0


func _init() -> void:
	process_frame.connect(_run_all_tests, CONNECT_ONE_SHOT)


func _run_all_tests() -> void:
	print("=======================================================")
	print(">>> STARTING PHASE 8 AUTOMATED VALIDATION SUITE <<<")
	print("=======================================================")

	test_export_presets_configuration()
	test_deployment_files_and_project_settings()
	test_mobile_fps_and_lifecycle_notifications()
	test_audio_auto_unlock_on_first_input()
	test_runtime_profiler_telemetry_and_budget()

	_print_summary()


func _assert_test(condition: bool, test_name: String) -> void:
	if condition:
		print("  [PASS] %s" % test_name)
		_tests_passed += 1
	else:
		printerr("  [FAIL] %s" % test_name)
		_tests_failed += 1


func test_export_presets_configuration() -> void:
	print("\n--- 1. Testing export_presets.cfg (Web, Android APK, Android AAB) ---")

	var cfg := ConfigFile.new()
	var err := cfg.load("res://export_presets.cfg")
	_assert_test(err == OK, "export_presets.cfg loads cleanly via ConfigFile")

	# Preset 0: Web
	_assert_test(cfg.get_value("preset.0", "name", "") == "Web", "Preset 0 is named 'Web'")
	_assert_test(cfg.get_value("preset.0", "platform", "") == "Web", "Preset 0 platform is 'Web'")
	_assert_test(cfg.get_value("preset.0", "export_path", "") == "builds/web/index.html", "Web export path targets builds/web/index.html")
	var web_excl: String = str(cfg.get_value("preset.0", "exclude_filter", ""))
	_assert_test("tests/*" in web_excl and "docs/*" in web_excl, "Web preset excludes tests/* and docs/*")
	_assert_test(cfg.get_value("preset.0.options", "variant/thread_support", true) == false, "Web preset uses single-threaded mode (no COOP/COEP required)")
	_assert_test(cfg.get_value("preset.0.options", "html/canvas_resize_policy", 0) == 2, "Web preset uses adaptive canvas resize policy (2)")
	_assert_test(cfg.get_value("preset.0.options", "progressive_web_app/enabled", false) == true, "Web preset enables PWA support")

	# Preset 1: Android (APK)
	_assert_test(cfg.get_value("preset.1", "name", "") == "Android (APK)", "Preset 1 is named 'Android (APK)'")
	_assert_test(cfg.get_value("preset.1", "platform", "") == "Android", "Preset 1 platform is 'Android'")
	_assert_test(cfg.get_value("preset.1.options", "gradle_build/export_format", -1) == 0, "Preset 1 export format is APK (0)")
	_assert_test(cfg.get_value("preset.1.options", "architectures/arm64-v8a", false) == true, "Android APK includes arm64-v8a")
	_assert_test(cfg.get_value("preset.1.options", "architectures/armeabi-v7a", false) == true, "Android APK includes armeabi-v7a")
	_assert_test(cfg.get_value("preset.1.options", "package/unique_name", "") == "com.untidar.petualanguntidar", "Android package ID is com.untidar.petualanguntidar")
	_assert_test(str(cfg.get_value("preset.1.options", "gradle_build/min_sdk", "")) == "24", "Android min_sdk is 24")
	_assert_test(str(cfg.get_value("preset.1.options", "gradle_build/target_sdk", "")) == "35", "Android target_sdk is 35")
	_assert_test(cfg.get_value("preset.1.options", "screen/immersive_mode", false) == true, "Android immersive mode enabled")
	_assert_test(str(cfg.get_value("preset.1.options", "keystore/release_password", "nonempty")) == "", "Android APK preset has no hardcoded keystore secret")

	# Preset 2: Android (AAB)
	_assert_test(cfg.get_value("preset.2", "name", "") == "Android (AAB)", "Preset 2 is named 'Android (AAB)'")
	_assert_test(cfg.get_value("preset.2.options", "gradle_build/export_format", -1) == 1, "Preset 2 export format is AAB (1)")
	_assert_test(cfg.get_value("preset.2.options", "gradle_build/use_gradle_build", false) == true, "Preset 2 enables Gradle build for AAB")
	_assert_test(str(cfg.get_value("preset.2.options", "keystore/release_password", "nonempty")) == "", "Android AAB preset has no hardcoded keystore secret")


func test_deployment_files_and_project_settings() -> void:
	print("\n--- 2. Testing Build Tooling, Guides, VRAM Compression & .gitignore ---")

	_assert_test(FileAccess.file_exists("res://scripts/tools/build_release.sh"), "Release build script exists")
	_assert_test(FileAccess.file_exists("res://docs/deployment/export-and-release-guide.md"), "Deployment & export guide exists")
	_assert_test(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc") == true, "ETC2/ASTC VRAM compression enabled for Android/Web")

	var gi_file := FileAccess.open("res://.gitignore", FileAccess.READ)
	var gi_text: String = gi_file.get_as_text() if gi_file else ""
	if gi_file:
		gi_file.close()
	_assert_test("builds/" in gi_text, ".gitignore excludes builds/")
	_assert_test("*.keystore" in gi_text and "*.jks" in gi_text, ".gitignore excludes signing keystores")
	_assert_test("*.apk" in gi_text and "*.aab" in gi_text, ".gitignore excludes Android binaries")


func test_mobile_fps_and_lifecycle_notifications() -> void:
	print("\n--- 3. Testing Mobile 60 FPS Cap & OS Background Pause Lifecycle ---")

	var gm := get_root().get_node_or_null("GameManager")
	_assert_test(gm != null, "GameManager autoload available")

	var prev_fps: int = Engine.max_fps
	var configured_fps: int = gm.configure_platform_performance(true)
	_assert_test(configured_fps == 60 and Engine.max_fps == 60, "Mobile performance config caps Engine.max_fps to 60")
	Engine.max_fps = prev_fps

	var lifecycle_state := {"reason": "", "count": 0}
	var cb := func(reason: String):
		lifecycle_state["reason"] = reason
		lifecycle_state["count"] += 1
	gm.platform_lifecycle_paused.connect(cb)

	# Active PLAYING -> NOTIFICATION_APPLICATION_PAUSED -> must auto-pause
	gm.change_state(gm.GameState.PLAYING)
	gm.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_assert_test(gm.is_paused(), "NOTIFICATION_APPLICATION_PAUSED auto-pauses active gameplay")
	_assert_test(lifecycle_state["reason"] == "application_paused", "platform_lifecycle_paused emitted 'application_paused'")

	# Resume -> NOTIFICATION_WM_GO_BACK_REQUEST -> must auto-pause
	gm.resume_game()
	gm.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	_assert_test(gm.is_paused(), "NOTIFICATION_WM_GO_BACK_REQUEST pauses active gameplay")
	_assert_test(lifecycle_state["reason"] == "android_back_button", "platform_lifecycle_paused emitted 'android_back_button'")

	# MAIN_MENU -> NOTIFICATION_APPLICATION_PAUSED must NOT switch to PAUSED
	gm.change_state(gm.GameState.MAIN_MENU)
	var prev_count: int = lifecycle_state["count"]
	gm.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_assert_test(gm.current_state == gm.GameState.MAIN_MENU, "Background pause does not corrupt MAIN_MENU state")
	_assert_test(lifecycle_state["count"] == prev_count, "No pause signal emitted when not in PLAYING state")

	# Focus loss auto-pause when enabled (Web/Mobile mode)
	var prev_focus_flag: bool = gm.auto_pause_on_focus_loss
	gm.auto_pause_on_focus_loss = true
	gm.change_state(gm.GameState.PLAYING)
	gm.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_assert_test(gm.is_paused() and lifecycle_state["reason"] == "application_focus_out", "Focus loss pauses gameplay when auto_pause_on_focus_loss is enabled")

	gm.auto_pause_on_focus_loss = prev_focus_flag
	gm.platform_lifecycle_paused.disconnect(cb)
	gm.change_state(gm.GameState.PLAYING)
	paused = false


func test_audio_auto_unlock_on_first_input() -> void:
	print("\n--- 4. Testing Web/Mobile Audio Auto-Unlock on First User Input ---")

	var audio := get_root().get_node_or_null("AudioManager")
	_assert_test(audio != null, "AudioManager autoload available")

	audio._audio_unlocked = false
	var flag := {"unlocked": false}
	var cb := func(): flag["unlocked"] = true
	audio.audio_unlocked.connect(cb)

	var key_ev := InputEventKey.new()
	key_ev.keycode = KEY_SPACE
	key_ev.pressed = true
	audio._input(key_ev)

	_assert_test(audio.is_audio_unlocked(), "AudioManager automatically unlocks on first user input press")
	_assert_test(flag["unlocked"], "AudioManager emitted audio_unlocked signal")

	audio.audio_unlocked.disconnect(cb)


func test_runtime_profiler_telemetry_and_budget() -> void:
	print("\n--- 5. Testing RuntimeProfiler Telemetry & Budget Evaluation ---")

	var snap: Dictionary = RuntimeProfiler.capture_snapshot()
	_assert_test(snap.has("fps") and snap.has("static_memory_mb") and snap.has("draw_calls") and snap.has("orphan_node_count"), "RuntimeProfiler snapshot contains core performance metrics")
	_assert_test(float(snap["static_memory_mb"]) > 0.0, "Static memory telemetry reports positive value (%.2f MB)" % float(snap["static_memory_mb"]))

	var eval: Dictionary = RuntimeProfiler.evaluate_budget(snap)
	_assert_test(bool(eval["within_budget"]), "Current headless footprint is within Phase 8 memory & draw-call budget")

	var over_budget: Dictionary = RuntimeProfiler.evaluate_budget({"static_memory_mb": 512.0, "draw_calls": 500})
	_assert_test(not bool(over_budget["within_budget"]), "evaluate_budget() flags excessive memory and draw calls")


func _print_summary() -> void:
	print("\n=======================================================")
	print(">>> PHASE 8 VALIDATION SUMMARY <<<")
	print("Passed: %d" % _tests_passed)
	print("Failed: %d" % _tests_failed)
	print("=======================================================\n")

	if _tests_failed == 0:
		print("[SUCCESS] All Phase 8 deployment & optimization checks validated with 0 errors!\n")
		quit(0)
	else:
		printerr("[ERROR] Phase 8 validation failed with %d errors!\n" % _tests_failed)
		quit(1)
