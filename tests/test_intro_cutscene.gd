extends SceneTree

## test_intro_cutscene.gd
## Comprehensive automated validation suite for Wave 12:
## 5-Act Cinematic Pixel-Art Intro Cutscene ("Dari Mahasiswa Beban Menjadi Pahlawan Kampus").
## Verifies:
## 1. All 11 pixel-art PNG assets in assets/ui/intro/ exist, load as Texture2D, and match exact dimensions
## 2. WorldBase auto-mounts HUD/IntroCutsceneUI in group &"intro_cutscene_ui" + Replay buttons exist
## 3. Full 5-Act + Title Card playthrough with custom {hero_name} injection ("Budi Abadi") in narration & System Hologram
## 4. Input lock during cutscene & clean unlock after intro_finished(false)
## 5. Instant skip_intro() mid-cutscene cleans all active tweens/particles without leaks and emits intro_finished(true)
## 6. Replay mode (is_replay=true) from gameplay & MainMenuUI preserves save/state and never triggers Pak Budi;
##    updated Pak Budi welcome dialogue connects cleanly to custom hero name & Skill Tree [T].
##
## Run via: godot --headless --script tests/test_intro_cutscene.gd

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
	print(">>> WAVE 12: 5-ACT PIXEL-ART INTRO CUTSCENE AUTOMATED SUITE   <<<")
	print("=================================================================")

	test_1_intro_pixel_art_assets()
	await test_2_world_mount_playthrough_and_name_injection()
	await test_3_skip_cleanup_replay_and_pak_budi()

	print("\n=================================================================")
	print("RESULTS: %d PASSED | %d FAILED" % [_tests_passed, _tests_failed])
	print("=================================================================")
	quit(0 if _tests_failed == 0 else 1)


func test_1_intro_pixel_art_assets() -> void:
	print("\n--- 1. Testing 11 Intro Pixel-Art PNG Assets & Exact Dimensions ---")
	var expected_assets: Dictionary = {
		"res://assets/ui/intro/intro_act1_kos.png": Vector2i(320, 180),
		"res://assets/ui/intro/intro_act2_rift.png": Vector2i(320, 180),
		"res://assets/ui/intro/intro_act3_deadpan.png": Vector2i(320, 180),
		"res://assets/ui/intro/intro_act4_system.png": Vector2i(320, 180),
		"res://assets/ui/intro/intro_act5_campus_dawn.png": Vector2i(320, 180),
		"res://assets/ui/intro/intro_act1_char_sheet.png": Vector2i(384, 96),
		"res://assets/ui/intro/intro_act2_rift_fx_sheet.png": Vector2i(640, 120),
		"res://assets/ui/intro/intro_act3_noodle_sheet.png": Vector2i(512, 96),
		"res://assets/ui/intro/intro_act4_hero_shock_sheet.png": Vector2i(384, 96),
		"res://assets/ui/intro/intro_act5_hero_cape_sheet.png": Vector2i(448, 112),
		"res://assets/ui/intro/intro_system_frame.png": Vector2i(64, 64),
	}
	for path_str in expected_assets.keys():
		var path: String = String(path_str)
		var exp_sz: Vector2i = expected_assets[path_str] as Vector2i
		_assert_test(ResourceLoader.exists(path), "Asset exists: %s" % path.get_file())
		var tex := load(path) as Texture2D
		_assert_test(tex != null, "Asset loaded as valid Texture2D: %s" % path.get_file())
		if tex:
			var got_sz := Vector2i(tex.get_width(), tex.get_height())
			_assert_test(got_sz == exp_sz, "Asset '%s' exact dimensions %dx%d (got %dx%d)" % [path.get_file(), exp_sz.x, exp_sz.y, got_sz.x, got_sz.y])


func test_2_world_mount_playthrough_and_name_injection() -> void:
	print("\n--- 2. Testing WorldBase Auto-Mount, 5-Act Playthrough & Custom {hero_name} Injection ---")
	var dm := get_root().get_node_or_null("DataManager")
	var gm := get_root().get_node_or_null("GameManager")
	_assert_test(dm != null and gm != null, "DataManager & GameManager autoloads available")

	var orig_app: Dictionary = dm.get_character_appearance()
	dm.set_character_appearance({"player_name": "Budi Abadi"}, false)

	var arena_scene: PackedScene = load("res://scenes/world/combat_arena.tscn") as PackedScene
	var arena: CombatArena = arena_scene.instantiate() as CombatArena
	get_root().add_child(arena)
	await _wait_physics_frames(4)
	gm.change_state(2) # GameState.PLAYING

	var pl: Player = arena.player
	var intro_ui := arena.get_node_or_null("HUD/IntroCutsceneUI") as IntroCutsceneUI
	_assert_test(intro_ui != null, "WorldBase auto-mounted HUD/IntroCutsceneUI")
	_assert_test(intro_ui != null and intro_ui.is_in_group(&"intro_cutscene_ui"), "IntroCutsceneUI registered in group &'intro_cutscene_ui'")
	_assert_test(IntroCutsceneUI.get_default() == intro_ui, "IntroCutsceneUI.get_default() points to mounted instance")
	_assert_test(not IntroCutsceneUI.is_any_open(), "IntroCutsceneUI starts closed")
	_assert_test(arena.main_menu_ui != null and arena.main_menu_ui.watch_intro_btn != null, "MainMenuUI has 'Tonton Intro' replay button")
	_assert_test(arena.pause_menu_ui != null and arena.pause_menu_ui.watch_intro_btn != null, "PauseMenuUI has 'Tonton Intro' replay button")

	var started_flag: Array[bool] = [false]
	var visited_acts: Array[int] = []
	var finished_info: Array[Variant] = [false, false] # [emitted, was_skipped]
	intro_ui.intro_started.connect(func() -> void: started_flag[0] = true)
	intro_ui.act_changed.connect(func(a: int) -> void: visited_acts.append(a))
	intro_ui.intro_finished.connect(func(skipped: bool) -> void:
		finished_info[0] = true
		finished_info[1] = skipped
	)

	intro_ui.set_auto_advance(false)
	intro_ui.play_intro(pl, false)
	await _wait_physics_frames(2)

	_assert_test(started_flag[0], "intro_started signal emitted on play_intro()")
	_assert_test(IntroCutsceneUI.is_any_open() and intro_ui.is_open(), "IntroCutsceneUI is open")
	_assert_test(pl.is_gameplay_input_blocked(), "Player gameplay input strictly locked while IntroCutsceneUI is open")
	_assert_test(intro_ui.get_current_act() == 1, "Starts cleanly on Act 1")
	_assert_test(intro_ui.get_current_narration_text().contains("Budi Abadi") and intro_ui.get_current_narration_text().contains("skripsi jilid ke-99"), "Act 1 Beat 1 injects custom hero name 'Budi Abadi'")

	# Walk through every single beat across Acts 1..5 + Title Card using advance_step()!
	# Each beat requires 1 advance_step() to snap typewriter + 1 advance_step() to advance to next beat/act.
	var saw_act2_crisis: bool = false
	var saw_act3_name: bool = false
	var saw_act3_bimbingan: bool = false
	var saw_act4_name: bool = false
	var saw_act4_hologram: bool = false
	var saw_act5_name: bool = false
	var saw_act5_untidar: bool = false

	var guard_steps: int = 0
	while intro_ui.is_open() and guard_steps < 60:
		guard_steps += 1
		var cur_act: int = intro_ui.get_current_act()
		var cur_txt: String = intro_ui.get_current_narration_text()
		if cur_act == 2 and cur_txt.contains("KRISIS BESAR"):
			saw_act2_crisis = true
		elif cur_act == 3:
			if cur_txt.contains("Budi Abadi"):
				saw_act3_name = true
			if cur_txt.contains("bimbingan"):
				saw_act3_bimbingan = true
		elif cur_act == 4:
			if cur_txt.contains("Budi Abadi"):
				saw_act4_name = true
			var holo: String = intro_ui.get_system_hologram_text()
			if holo.contains("TARGET  : Budi Abadi") and holo.contains("8 FREE SKILL TREES UNLOCKED") and holo.contains("ERROR 404"):
				saw_act4_hologram = true
		elif cur_act == 5:
			if cur_txt.contains("Budi Abadi"):
				saw_act5_name = true
			if cur_txt.contains("UNTIDAR"):
				saw_act5_untidar = true

		intro_ui.advance_step()
		await _wait_physics_frames(1)

	_assert_test(visited_acts == [1, 2, 3, 4, 5, 6], "Visited all 5 Acts + Closing Title Card in exact order (%s)" % str(visited_acts))
	_assert_test(saw_act2_crisis, "Act 2 displayed KRISIS BESAR narration")
	_assert_test(saw_act3_name and saw_act3_bimbingan, "Act 3 injected 'Budi Abadi' and deadpan 'bimbingan' punchline")
	_assert_test(saw_act4_name and saw_act4_hologram, "Act 4 injected 'Budi Abadi' into both narration & [SYSTEM] Hologram Box")
	_assert_test(saw_act5_name and saw_act5_untidar, "Act 5 injected 'Budi Abadi' & UNTIDAR heroic oath")
	_assert_test(bool(finished_info[0]) and not bool(finished_info[1]), "Completing cutscene emitted intro_finished(was_skipped=false)")
	_assert_test(not IntroCutsceneUI.is_any_open(), "IntroCutsceneUI closed cleanly after Title Card")
	await _wait_physics_frames(8)
	_assert_test(not pl.is_gameplay_input_blocked(), "Player gameplay input restored after intro finished")

	dm.set_character_appearance(orig_app, false)
	arena.queue_free()
	await _wait_physics_frames(4)


func test_3_skip_cleanup_replay_and_pak_budi() -> void:
	print("\n--- 3. Testing Instant skip_intro(), Tween/Particle Cleanup, Replay Mode & Pak Budi ---")
	var dm := get_root().get_node_or_null("DataManager")
	var gm := get_root().get_node_or_null("GameManager")
	var orig_app: Dictionary = dm.get_character_appearance()
	dm.set_character_appearance({"player_name": "Budi Abadi"}, false)

	var main_scene: PackedScene = load("res://scenes/main/main.tscn") as PackedScene
	var world: MainScene = main_scene.instantiate() as MainScene
	get_root().add_child(world)
	set_current_scene(world)
	await _wait_physics_frames(4)
	gm.change_state(2) # GameState.PLAYING
	await _wait_physics_frames(2)

	var pl: Player = world.player
	var intro_ui: IntroCutsceneUI = IntroCutsceneUI.get_default()
	_assert_test(intro_ui != null, "IntroCutsceneUI mounted in MainScene")

	# 1. Test skip_intro() mid-Act 2 (while camera shake + flash + zoom tweens & particles are active!)
	var skip_flags: Array[Variant] = [false, false]
	var on_skip_fin := func(skipped: bool) -> void:
		skip_flags[0] = true
		skip_flags[1] = skipped
	intro_ui.intro_finished.connect(on_skip_fin, CONNECT_ONE_SHOT)

	intro_ui.play_intro(pl, false)
	# Advance into Act 2 (3 beats in Act 1 -> 6 steps to reach Act 2)
	for _i in range(6):
		intro_ui.advance_step()
	await _wait_physics_frames(2)
	_assert_test(intro_ui.get_current_act() == 2, "Reached Act 2 with active flash/zoom/shake tweens")
	intro_ui.skip_intro()
	await _wait_physics_frames(8)

	_assert_test(bool(skip_flags[0]) and bool(skip_flags[1]), "skip_intro() emitted intro_finished(was_skipped=true)")
	_assert_test(not intro_ui.is_open(), "skip_intro() closed cutscene immediately")
	_assert_test(intro_ui._active_tweens.is_empty() and intro_ui._particles.is_empty(), "skip_intro() killed all tweens & cleared all particles cleanly (zero leaks)")
	_assert_test(not pl.is_gameplay_input_blocked(), "skip_intro() unlocked player gameplay input")

	# 2. Test Replay Mode (is_replay = true) preserves gold/state & never opens Pak Budi dialogue!
	pl.character_stats.add_gold(77)
	var gold_before_replay: int = pl.character_stats.gold
	dm.mark_intro_seen(true, true)
	intro_ui.play_intro(pl, true)
	await _wait_physics_frames(2)
	_assert_test(intro_ui.is_open(), "Replay mode opened IntroCutsceneUI cleanly")
	intro_ui.skip_intro()
	await _wait_physics_frames(4)
	_assert_test(pl.character_stats.gold == gold_before_replay, "Replay mode preserved player gold (%d)" % pl.character_stats.gold)
	_assert_test(dm.is_intro_seen(), "Replay mode preserved DataManager.intro_seen flag")
	var diag_ui := DialogueUI.get_default()
	_assert_test(diag_ui == null or not diag_ui.is_dialogue_open(), "Replay mode did NOT re-trigger Pak Budi onboarding dialogue")

	# 3. Test MainMenuUI 'Tonton Intro' button hides menu during replay & restores it afterward!
	gm.change_state(1) # GameState.MAIN_MENU
	await _wait_physics_frames(2)
	_assert_test(world.main_menu_ui.is_open(), "MainMenuUI opened in MAIN_MENU state")
	world.main_menu_ui._on_watch_intro_pressed()
	await _wait_physics_frames(2)
	_assert_test(not world.main_menu_ui.is_open() and intro_ui.is_open(), "Clicking 'Tonton Intro' temporarily hid MainMenuUI and launched cutscene")
	intro_ui.skip_intro()
	await _wait_physics_frames(2)
	_assert_test(world.main_menu_ui.is_open() and not intro_ui.is_open(), "Finishing replay restored MainMenuUI cleanly")

	# 4. Test PauseMenuUI 'Tonton Intro' button works smoothly even while SceneTree is paused!
	gm.change_state(3) # GameState.PAUSED
	await _wait_physics_frames(2)
	_assert_test(world.pause_menu_ui.is_open() and paused, "PauseMenuUI opened while SceneTree is paused")
	world.pause_menu_ui._on_watch_intro_pressed()
	await _wait_physics_frames(2)
	_assert_test(not world.pause_menu_ui.is_open() and intro_ui.is_open(), "PauseMenuUI 'Tonton Intro' launched cutscene while paused")
	intro_ui.skip_intro()
	await _wait_physics_frames(2)
	_assert_test(world.pause_menu_ui.is_open() and not intro_ui.is_open(), "Finishing Pause replay restored PauseMenuUI cleanly")

	# 5. Test updated Pak Budi welcome dialogue connects directly to custom hero name & Skill Tree [T]!
	gm.change_state(2)
	await _wait_physics_frames(2)
	world.main_menu_ui._open_pak_budi_welcome_dialogue()
	await _wait_physics_frames(2)
	_assert_test(diag_ui != null and diag_ui.is_dialogue_open(), "Updated Pak Budi welcome dialogue opened cleanly")
	if diag_ui and diag_ui._current_dialogue:
		var joined_lines: String = " ".join(diag_ui._current_dialogue.lines)
		_assert_test(joined_lines.contains("Budi Abadi") and joined_lines.contains("semester berapa") and joined_lines.contains("Skill Tree [T]"), "Pak Budi dialogue connects humorously to Intro 5-Act, 'Budi Abadi' & Skill Tree [T]")
		diag_ui.close_dialogue()

	dm.set_character_appearance(orig_app, false)
	world.queue_free()
	set_current_scene(null)
	await _wait_physics_frames(4)
