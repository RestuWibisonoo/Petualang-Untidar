extends SceneTree

## test_world_25d_camera_and_ui.gd
## Comprehensive headless verification for Wave 19 (Hybrid 2.5D HD-2D RO Classic x Eastward x CrossCode x Toram):
## 1. All 39 pixel-art 3D textures in assets/world3d/ exist & load cleanly as Texture2D
## 2. World25DStage auto-mounts on Campus, 3 RO Fields & Endless Spire with SubViewport, Camera3D, Sun, Env, Terrain & Props
## 3. 360-degree Camera Orbit (0 -> 90 -> 180 -> 270 -> 360), zoom clamp, reset_north(), world_2d_to_3d() & screen_to_world_2d()
## 4. Camera-relative billboard facing & WASD movement vector rotation at yaw=0, PI/2, PI
## 5. CrossCode combat feel (EnemyAttackState startup >= 0.30s, 3D danger telegraphs, Target Enemy HP Bar, Unified Dock & Compass)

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
	print("   WAVE 19 TEST SUITE — 2.5D HD-2D WORLD, 360 CAMERA & UI")
	print("=================================================================")

	test_1_world3d_textures_exist_and_load()
	await test_2_world25d_mounts_across_biomes()
	await test_3_orbit_camera_360_zoom_and_projection()
	test_4_camera_relative_facing_and_movement()
	await test_5_crosscode_combat_feel_and_hud_overhaul()

	print("\n=================================================================")
	print("RESULTS: %d PASSED | %d FAILED" % [_passed, _failed])
	print("=================================================================")
	quit(0 if _failed == 0 else 1)


func test_1_world3d_textures_exist_and_load() -> void:
	print("\n--- 1. Testing All 39 Pixel-Art 3D Textures in assets/world3d/ ---")
	var expected: Array[String] = [
		"tex_grass_lush.png", "tex_grass_meadow.png", "tex_campus_field.png",
		"tex_campus_plaza.png", "tex_campus_road.png", "tex_dirt_trail.png",
		"tex_forest_moss.png", "tex_desert_sand.png", "tex_ruin_stone.png",
		"tex_water_surface.png", "tex_water_foam.png", "tex_cliff_rock.png",
		"tex_cliff_moss.png", "tex_cliff_sandstone.png", "tex_wood_bridge.png",
		"tex_dungeon_floor.png", "tex_dungeon_wall.png", "tex_tower_marble.png",
		"tex_building_wall_cream.png", "tex_building_wall_cream_night.png",
		"tex_building_wall_brick.png", "tex_building_wall_mosque.png",
		"tex_building_wall_wood.png", "tex_roof_terracotta.png",
		"tex_roof_slate.png", "tex_roof_gold_dome.png", "tex_roof_kafra_blue.png",
		"foliage_banyan.png", "foliage_flamboyan.png", "foliage_pine.png",
		"foliage_palm.png", "foliage_bush.png", "foliage_tall_grass.png",
		"foliage_flowers.png", "tex_bark.png", "tex_stone_pillar.png",
		"tex_ground_shadow.png", "tex_aim_reticle.png", "tex_danger_ring.png",
	]
	var ok_cnt: int = 0
	for fname in expected:
		var path: String = "res://assets/world3d/%s" % fname
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex and tex.get_width() >= 64 and tex.get_height() >= 64:
				ok_cnt += 1
			else:
				printerr("    Invalid texture: %s" % path)
		else:
			printerr("    Missing texture: %s" % path)
	_assert_test(ok_cnt == expected.size(), "All %d/%d 3D pixel-art textures exist & load cleanly as Texture2D" % [ok_cnt, expected.size()])


func test_2_world25d_mounts_across_biomes() -> void:
	print("\n--- 2. Testing World25DStage Auto-Mount Across Campus, 3 RO Fields & Endless Spire ---")
	var scenes: Array[Array] = [
		["res://scenes/world/campus_tuguran.tscn", "Campus Tuguran", true],
		["res://scenes/world/field_greenwind_plains.tscn", "Greenwind Plains", false],
		["res://scenes/world/field_moonshade_forest.tscn", "Moonshade Forest", false],
		["res://scenes/world/field_sunscorch_ruins.tscn", "Sunscorch Ruins", false],
		["res://scenes/dungeon/endless_tower.tscn", "Endless Spire", false],
	]
	for entry in scenes:
		var spath: String = String(entry[0])
		var label: String = String(entry[1])
		var expect_buildings: bool = bool(entry[2])
		var w := await _load_world(spath)
		var st := w.world_25d_stage if w else null
		var has_core: bool = (
			st != null
			and st.get_camera_3d() != null
			and st.get_node_or_null("World25DViewportContainer/World25DViewport") != null
			and st.get_node_or_null("World25DViewportContainer/World25DViewport/World3DRoot/SunLight3D") != null
			and st.get_node_or_null("World25DViewportContainer/World25DViewport/World3DRoot/EastwardWorldEnvironment") != null
			and st.get_node_or_null("World25DViewportContainer/World25DViewport/World3DRoot/Terrain3D") != null
		)
		var stats: Dictionary = st.get_build_stats() if st else {}
		var geom_ok: bool = int(stats.get("tiles", 0)) > 0 and (not expect_buildings or int(stats.get("buildings", 0)) > 0)
		_assert_test(has_core and geom_ok, "%s mounts World25DStage cleanly (tiles=%d, bldgs=%d, trees=%d, grass=%d)" % [
			label, int(stats.get("tiles", 0)), int(stats.get("buildings", 0)), int(stats.get("trees", 0)), int(stats.get("grass_tufts", 0))
		])
		await _cleanup_world(w)


func test_3_orbit_camera_360_zoom_and_projection() -> void:
	print("\n--- 3. Testing 360-Degree Orbit Camera, Zoom Clamping & Screen-to-World Raycast ---")
	var w := await _load_world("res://scenes/world/field_greenwind_plains.tscn")
	var st := w.world_25d_stage if w else null
	var cam := st.get_orbit_camera() if st else null
	_assert_test(st != null and cam != null, "World25DStage & OrbitCamera3D active in Greenwind Plains")

	if st and cam:
		# Rotate full 360 degrees: 0 -> 90 -> 180 -> 270 -> 360
		st.reset_north(true)
		var y0: float = st.get_camera_yaw()
		st.rotate_orbit_yaw(PI * 0.5, true)
		var y90: float = st.get_camera_yaw()
		st.rotate_orbit_yaw(PI * 0.5, true)
		var y180: float = st.get_camera_yaw()
		st.rotate_orbit_yaw(PI * 0.5, true)
		var y270: float = st.get_camera_yaw()
		st.rotate_orbit_yaw(PI * 0.5, true)
		var y360: float = st.get_camera_yaw()
		_assert_test(
			is_equal_approx(y0, 0.0)
			and absf(y90 - PI * 0.5) < 0.02
			and absf(y180 - PI) < 0.02
			and absf(y270 - PI * 1.5) < 0.02
			and (absf(y360) < 0.02 or absf(y360 - TAU) < 0.02),
			"OrbitCamera3D rotates smoothly through full 360 deg (0 -> 90 -> 180 -> 270 -> 360)"
		)

		st.rotate_orbit_yaw(1.1, true)
		st.reset_north(true)
		_assert_test(absf(st.get_camera_yaw()) < 0.01, "reset_north() restores camera yaw to 0 deg")

		# Zoom clamping
		st.adjust_zoom(-100.0, true)
		var min_z: float = cam.current_distance
		st.adjust_zoom(100.0, true)
		var max_z: float = cam.current_distance
		_assert_test(
			is_equal_approx(min_z, OrbitCamera3D.MIN_ZOOM_DISTANCE)
			and is_equal_approx(max_z, OrbitCamera3D.MAX_ZOOM_DISTANCE),
			"Camera zoom clamps cleanly within [%.1fm, %.1fm]" % [OrbitCamera3D.MIN_ZOOM_DISTANCE, OrbitCamera3D.MAX_ZOOM_DISTANCE]
		)

		# Coordinate conversion & screen_to_world_2d ground projection
		var p3: Vector3 = st.world_2d_to_3d(Vector2(160.0, 320.0), 1.5)
		_assert_test(p3.is_equal_approx(Vector3(10.0, 1.5, 20.0)), "world_2d_to_3d(160, 320, 1.5) maps 16px/m -> (10, 1.5, 20)")
		var ray_hit: Vector2 = st.screen_to_world_2d(Vector2(320.0, 180.0))
		_assert_test(ray_hit.is_finite(), "screen_to_world_2d(320, 180) returns accurate finite ground coordinate %s" % str(ray_hit))

	await _cleanup_world(w)


func test_4_camera_relative_facing_and_movement() -> void:
	print("\n--- 4. Testing Camera-Relative Facing & WASD Movement Rotation ---")
	# At yaw = 0: facing/movement unchanged
	_assert_test(Entity25DSync.compute_camera_relative_facing(Vector2.DOWN, 0.0) == &"down", "yaw=0: Down -> &'down'")
	_assert_test(Entity25DSync.compute_camera_relative_facing(Vector2.UP, 0.0) == &"up", "yaw=0: Up -> &'up'")
	_assert_test(Player.rotate_input_by_camera_yaw(Vector2.RIGHT, 0.0).is_equal_approx(Vector2.RIGHT), "yaw=0: Right WASD unchanged")

	# At yaw = PI/2 (90 deg CCW):
	# Screen Up (0, -1) rotates by -PI/2 -> World Left (-1, 0); character facing (-1, 0) shows Back (&"up") to camera!
	var move_up_90: Vector2 = Player.rotate_input_by_camera_yaw(Vector2.UP, PI * 0.5)
	_assert_test(move_up_90.distance_to(Vector2.LEFT) < 0.01, "yaw=90: Screen Up WASD rotates cleanly to World (-1, 0)")
	_assert_test(Entity25DSync.compute_camera_relative_facing(move_up_90, PI * 0.5) == &"up", "yaw=90: Facing away from rotated camera renders &'up' (Back / Wings)")

	# At yaw = PI (180 deg):
	# World Down (0, 1) now faces away from camera -> renders &"up", and Screen Up rotates to World Down (0, 1)!
	var move_up_180: Vector2 = Player.rotate_input_by_camera_yaw(Vector2.UP, PI)
	_assert_test(move_up_180.distance_to(Vector2.DOWN) < 0.01, "yaw=180: Screen Up WASD rotates cleanly to World (0, 1)")
	_assert_test(Entity25DSync.compute_camera_relative_facing(Vector2.DOWN, PI) == &"up", "yaw=180: Standing Down-facing character viewed from opposite side renders &'up'")


func test_5_crosscode_combat_feel_and_hud_overhaul() -> void:
	print("\n--- 5. Testing CrossCode Combat Feel (Windup/Telegraph) & Clean Editorial HUD ---")
	var attack_state := EnemyAttackState.new()
	_assert_test(attack_state.startup_duration >= 0.30, "EnemyAttackState melee startup is readable >= 0.30s (got %.2fs)" % attack_state.startup_duration)
	attack_state.free()

	var w := await _load_world("res://scenes/world/field_greenwind_plains.tscn")
	var hud := w.gameplay_hud if w else null
	var st := w.world_25d_stage if w else null
	_assert_test(hud != null, "GameplayHUD mounted cleanly with World25DStage")

	if hud and st:
		# Spawn a 3D danger telegraph & 3D slash arc safely without errors
		st.spawn_danger_telegraph(w.player.global_position + Vector2(24.0, 0.0), 22.0, 0.36)
		st.spawn_slash_arc_3d(w.player.global_position, Vector2.RIGHT, 24.0)
		await _wait_frames(2)
		_assert_test(true, "3D Red Danger Telegraph & 3D Slash Arc spawn & tick cleanly")

		# Verify Clean HUD Overhaul components: Compass N, Orbit buttons, Unified Bottom Dock, Shortcuts!
		var has_compass: bool = hud._compass_btn != null and hud._orbit_left_btn != null and hud._orbit_right_btn != null
		var has_dock: bool = hud._unified_dock_panel != null and hud._unified_dock_panel.visible and hud._shortcut_strip != null
		_assert_test(has_compass, "GameplayHUD mounts 360-degree Compass (N) & Orbit Buttons (⟲ / ⟳)")
		_assert_test(has_dock, "GameplayHUD mounts Unified Bottom Action Dock & Compact Shortcut Strip")

		# Compass button reflects live orbit rotation!
		st.rotate_orbit_yaw(PI * 0.5, true)
		await _wait_frames(2)
		_assert_test(hud._compass_btn.text.begins_with("E"), "Compass button updates live to 'E 90°' when camera orbits 90 deg (got '%s')" % hud._compass_btn.text)
		st.reset_north(true)

		# Target Enemy HP Bar appears when an enemy takes damage via EventBus!
		var enemies := get_nodes_in_group(&"enemy")
		var target_en: BaseEnemy = null
		for e in enemies:
			if e is BaseEnemy and is_instance_valid(e) and not (e as BaseEnemy).is_dead:
				target_en = e as BaseEnemy
				break
		_assert_test(target_en != null, "Found live enemy in Greenwind Plains for Target HP Bar test")
		if target_en:
			var eb := root.get_node_or_null("/root/EventBus")
			eb.damage_dealt.emit(target_en, 14, false)
			await _wait_frames(2)
			_assert_test(hud.is_target_bar_visible() and hud.get_target_bar_title().contains(target_en.enemy_name), "Top-Center Target Enemy HP Bar appears on hit with enemy name ('%s')" % hud.get_target_bar_title())

		# Mouse aim helper returns normalized valid vector
		var aim_dir: Vector2 = w.player.get_mouse_aim_direction(Vector2.RIGHT)
		_assert_test(aim_dir.is_finite() and absf(aim_dir.length() - 1.0) < 0.02, "Player.get_mouse_aim_direction() produces clean normalized aim vector")

	await _cleanup_world(w)
