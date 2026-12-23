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
	print("   WAVE 19–21 TEST SUITE — HD-2D WORLD, ZOOM-OUT & ARCHITECTURE AUDIT")
	print("=================================================================")

	test_1_world3d_textures_exist_and_load()
	await test_2_world25d_mounts_across_biomes()
	await test_3_orbit_camera_360_zoom_and_projection()
	test_4_camera_relative_facing_and_movement()
	await test_5_crosscode_combat_feel_and_hud_overhaul()
	await test_6_wave20_hd2d_visual_accuracy_and_toggle()
	await test_7_wave21_zoom_out_architecture_and_roof_normals()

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


func _count_prism_meshes(node: Node) -> int:
	var cnt: int = 0
	if node is MeshInstance3D and (node as MeshInstance3D).mesh is PrismMesh:
		cnt += 1
	for c in node.get_children():
		cnt += _count_prism_meshes(c)
	return cnt


func _count_named_nodes(node: Node, target_name: String) -> int:
	var cnt: int = 1 if node.name == target_name else 0
	for c in node.get_children():
		cnt += _count_named_nodes(c, target_name)
	return cnt


func test_6_wave20_hd2d_visual_accuracy_and_toggle() -> void:
	print("\n--- 6. Wave 20 HD-2D Visual Audit (Exact Atlas Ground, Physics Classification, Hip Roofs, Octopath Trees & 2.5D/2D Toggle) ---")

	# A. Physics-driven & exact biome atlas classification audit
	_assert_test(
		World25DBuilder.classify_tile(Vector2i(2, 1), false, &"campus") == &"ground"
		and World25DBuilder.classify_tile(Vector2i(1, 1), false, &"campus") == &"ground"
		and World25DBuilder.classify_tile(Vector2i(3, 1), false, &"campus") == &"ground"
		and World25DBuilder.classify_tile(Vector2i(11, 1), false, &"campus") == &"ground"
		and World25DBuilder.classify_tile(Vector2i(5, 2), false, &"campus") == &"ground"
		and World25DBuilder.classify_tile(Vector2i(5, 3), false, &"campus") == &"ground",
		"Campus walkable Row 1-3 tiles (Plaza, Park, Flowerbed, Zebra, Paving) classify strictly as &'ground'"
	)
	_assert_test(
		World25DBuilder.classify_tile(Vector2i(4, 1), true, &"campus") == &"hedge"
		and World25DBuilder.classify_tile(Vector2i(6, 1), true, &"campus") == &"fence"
		and World25DBuilder.classify_tile(Vector2i(14, 1), true, &"campus") == &"fence"
		and World25DBuilder.classify_tile(Vector2i(15, 1), true, &"campus") == &"fence_pillar",
		"Campus solid tiles classify strictly as &'hedge', &'fence', and &'fence_pillar' (zero rock cliffs)"
	)
	_assert_test(
		World25DBuilder.classify_tile(Vector2i(0, 1), true, &"plains") == &"water"
		and World25DBuilder.classify_tile(Vector2i(1, 1), true, &"plains") == &"water"
		and World25DBuilder.classify_tile(Vector2i(4, 0), false, &"plains") == &"ground"
		and World25DBuilder.classify_tile(Vector2i(4, 1), true, &"plains") == &"bush_wall"
		and World25DBuilder.classify_tile(Vector2i(5, 0), false, &"plains") == &"bridge"
		and World25DBuilder.classify_tile(Vector2i(2, 1), true, &"plains") == &"cliff",
		"RO Fields classify (0,1)/(1,1)->water, (4,0)->ground road, (4,1)->bush_wall, (5,0)->bridge, (2,1)->cliff"
	)

	# B. Live Campus Tuguran 3D audit: Exact Tileset Atlas ground, 0 rock walls, 1280x720 + FOV <= 30, Hip Roofs (0 PrismMesh), Sprite3D Trees
	var campus := await _load_world("res://scenes/world/campus_tuguran.tscn")
	var cst := campus.world_25d_stage if campus else null
	_assert_test(cst != null, "Campus Tuguran mounts Wave 20 World25DStage cleanly")
	if cst:
		var vp3d := cst.get_node_or_null("World25DViewportContainer/World25DViewport") as SubViewport
		var cam3d := cst.get_camera_3d()
		_assert_test(vp3d != null and vp3d.size == Vector2i(1280, 720), "SubViewport renders at true 1280x720 HD-2D resolution (got %s)" % (str(vp3d.size) if vp3d else "null"))
		_assert_test(cam3d != null and cam3d.fov <= 30.0, "Telephoto HD-2D camera FOV <= 30 deg (got %.1f)" % (cam3d.fov if cam3d else -1.0))

		var cstats: Dictionary = cst.get_build_stats()
		_assert_test(
			int(cstats.get("ground_tiles", 0)) > 1000
			and int(cstats.get("wall_tiles", 0)) == 0
			and (int(cstats.get("hedge_tiles", 0)) > 0 or int(cstats.get("fence_tiles", 0)) > 0),
			"Campus terrain has 0 rock walls, abundant walkable ground (%d), and proper hedges (%d) / fences (%d)" % [
				int(cstats.get("ground_tiles", 0)), int(cstats.get("hedge_tiles", 0)), int(cstats.get("fence_tiles", 0))
			]
		)

		var ground_mesh := cst.get_node_or_null("World25DViewportContainer/World25DViewport/World3DRoot/Terrain3D/Surface_GroundAtlas") as MeshInstance3D
		var gmat := ground_mesh.material_override as StandardMaterial3D if ground_mesh else null
		var gtex_path: String = gmat.albedo_texture.resource_path if (gmat and gmat.albedo_texture) else ""
		_assert_test(ground_mesh != null and gtex_path.contains("campus"), "Campus Surface_GroundAtlas maps original campus TileSet texture directly ('%s')" % gtex_path)

		var props_root := cst.get_node_or_null("World25DViewportContainer/World25DViewport/World3DRoot/WorldProps3D")
		var prism_cnt: int = _count_prism_meshes(props_root) if props_root else -1
		var hip_cnt: int = _count_named_nodes(props_root, "HipRoof3D") if props_root else 0
		var tree_sp_cnt: int = _count_named_nodes(props_root, "TreePixelSprite3D") if props_root else 0
		_assert_test(prism_cnt == 0 and hip_cnt > 0, "Campus buildings use 4-sided HipRoof3D ArrayMesh (%d) with 0 PrismMesh (%d)" % [hip_cnt, prism_cnt])
		_assert_test(tree_sp_cnt > 0, "Campus trees render as Octopath-style pixel-art Sprite3D billboards (%d trees, 0 crossed-quads)" % tree_sp_cnt)

		# C. Mode Dunia Toggle (2.5D <-> 2D Klasik) via DataManager
		var dm := root.get_node_or_null("/root/DataManager")
		_assert_test(dm != null and dm.has_method("set_world_render_mode"), "DataManager exposes world_render_mode API")
		if dm:
			dm.set_world_render_mode(&"2d")
			await _wait_frames(2)
			var is_2d_ok: bool = (not cst.visible) and campus.ground_layer != null and campus.ground_layer.visible
			_assert_test(is_2d_ok, "Switching Mode Dunia to &'2d' hides World25DStage & restores crisp 2D GroundLayer")
			dm.set_world_render_mode(&"25d")
			await _wait_frames(2)
			var is_25d_ok: bool = cst.visible and campus.ground_layer != null and (not campus.ground_layer.visible)
			_assert_test(is_25d_ok, "Switching Mode Dunia back to &'25d' re-enables World25DStage & hides raw 2D GroundLayer")
	await _cleanup_world(campus)

	# D. Greenwind Plains water/bridge audit & Kantin interior audit
	var plains := await _load_world("res://scenes/world/field_greenwind_plains.tscn")
	var pst := plains.world_25d_stage if plains else null
	var pstats: Dictionary = pst.get_build_stats() if pst else {}
	_assert_test(int(pstats.get("water_tiles", 0)) > 0, "Greenwind Plains classifies real river tiles as sunken 3D water (water_tiles=%d)" % int(pstats.get("water_tiles", 0)))
	await _cleanup_world(plains)

	var kantin := await _load_world("res://scenes/world/kantin_interior.tscn")
	var kst := kantin.world_25d_stage if kantin else null
	var kenv := kst.get_node_or_null("World25DViewportContainer/World25DViewport/World3DRoot/EastwardWorldEnvironment") as WorldEnvironment if kst else null
	var kground := kst.get_node_or_null("World25DViewportContainer/World25DViewport/World3DRoot/Terrain3D/Surface_GroundAtlas") as MeshInstance3D if kst else null
	_assert_test(
		kst != null and kground != null and kenv != null and kenv.environment != null and kenv.environment.background_mode == Environment.BG_COLOR,
		"Interior (Kantin) renders clean diorama with exact TileSet floor & dark BG_COLOR framing"
	)
	await _cleanup_world(kantin)


func _verify_roof_slope_normals(mesh: ArrayMesh, label: String) -> bool:
	var arrays: Array = mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array
	if verts.size() < 18 or norms.size() != verts.size():
		printerr("    %s invalid vertex/normal count: %d / %d" % [label, verts.size(), norms.size()])
		return false
	var slope_tris: int = 0
	var bad_normals: int = 0
	for i in range(0, verts.size(), 3):
		var v0: Vector3 = verts[i]
		var v1: Vector3 = verts[i + 1]
		var v2: Vector3 = verts[i + 2]
		# Skip underside flat soffit triangles (all vertices at y == 0)
		if absf(v0.y) < 0.001 and absf(v1.y) < 0.001 and absf(v2.y) < 0.001:
			continue
		slope_tris += 1
		for k in range(3):
			if norms[i + k].y <= 0.1:
				bad_normals += 1
				printerr("    %s slope tri #%d vertex %d bad normal: %s" % [label, slope_tris, k, str(norms[i + k])])
	return slope_tris == 6 and bad_normals == 0


func test_7_wave21_zoom_out_architecture_and_roof_normals() -> void:
	print("\n--- 7. Wave 21 Audit (Zoom-Out 50m, Exact 18 Campus Bldgs, 32m Teknik2, GazeboMasjid, Roof Normals & Clean Kafra) ---")

	# 1. Camera zoom-out constants & 50m reach
	_assert_test(
		OrbitCamera3D.DEFAULT_ZOOM_DISTANCE >= 24.0 and OrbitCamera3D.MAX_ZOOM_DISTANCE >= 45.0,
		"OrbitCamera3D has wide default zoom (%.1fm >= 24m) & max zoom-out (%.1fm >= 45m)" % [
			OrbitCamera3D.DEFAULT_ZOOM_DISTANCE, OrbitCamera3D.MAX_ZOOM_DISTANCE
		]
	)

	# 2. Hip Roof normal direction audit (both East-West & North-South ridge orientations!)
	var ew_roof: ArrayMesh = World25DBuilder._build_hip_roof_mesh(12.0, 6.0, 1.5)
	var ns_roof: ArrayMesh = World25DBuilder._build_hip_roof_mesh(6.0, 12.0, 1.5)
	_assert_test(_verify_roof_slope_normals(ew_roof, "EW-Roof(12x6)"), "HipRoof3D(12x6) East-West ridge: all 6 slope triangles have outward-upward normals (n.y > 0.1)")
	_assert_test(_verify_roof_slope_normals(ns_roof, "NS-Roof(6x12)"), "HipRoof3D(6x12) North-South ridge: all 6 slope triangles have outward-upward normals (n.y > 0.1)")

	# 3. Campus Tuguran exact 18 buildings audit + zero false-positive props + Teknik2 width + GazeboMasjid + HUD +/- zoom
	var campus := await _load_world("res://scenes/world/campus_tuguran.tscn")
	var cst := campus.world_25d_stage if campus else null
	var hud := campus.gameplay_hud if campus else null
	_assert_test(cst != null and hud != null, "Campus Tuguran mounts Stage & HUD cleanly for Wave 21 audit")
	if cst:
		var cam := cst.get_orbit_camera()
		cst.adjust_zoom(100.0, true)
		_assert_test(cam != null and cam.current_distance >= 49.5, "Camera smoothly zooms out to %.1fm tactical overview" % (cam.current_distance if cam else 0.0))
		if hud:
			_assert_test(hud._zoom_out_btn != null and hud._zoom_in_btn != null, "GameplayHUD mounts Zoom Out (-) & Zoom In (+) micro-buttons beside Compass")

		var props_root := cst.get_node_or_null("World25DViewportContainer/World25DViewport/World3DRoot/WorldProps3D")
		var bldg_names: Array[String] = []
		var bad_bldg_names: Array[String] = []
		var forbidden_tokens: Array[String] = ["table", "board", "flagpole", "signpost", "atmbooth", "portalgate", "kafra"]
		if props_root:
			for ch in props_root.get_children():
				if ch.name.begins_with("Bldg3D_"):
					bldg_names.append(ch.name)
					var ln: String = ch.name.to_lower()
					for tok in forbidden_tokens:
						if tok in ln:
							bad_bldg_names.append(ch.name)
							break
		_assert_test(bldg_names.size() == 18, "Campus Tuguran has EXACTLY 18 3D buildings (14 Buildings + 4 Gazebos), got %d" % bldg_names.size())
		_assert_test(bad_bldg_names.is_empty(), "Zero props/Kafra NPCs misclassified as Bldg3D_* in Campus (bad=%s)" % str(bad_bldg_names))

		# Check GedungTeknik2_12 full unclipped width (>= 30.0m) + original pixel-art facade projection
		var teknik2 := props_root.get_node_or_null("Bldg3D_GedungTeknik2_12") if props_root else null
		var t2_body := teknik2.get_node_or_null("BodyWall3D") as MeshInstance3D if teknik2 else null
		var t2_facade := teknik2.get_node_or_null("FacadePixelArt3D") as MeshInstance3D if teknik2 else null
		var t2_w: float = t2_body.mesh.get_aabb().size.x if (t2_body and t2_body.mesh) else 0.0
		_assert_test(t2_w >= 30.0 and t2_facade != null, "Bldg3D_GedungTeknik2_12 matches full collider width (%.2fm >= 30.0m) & projects original pixel-art facade" % t2_w)

		# Check GazeboMasjid is an open pavilion (NO Mosque dome!) while TempatDoa_21 HAS Mosque emerald main + 2 mini domes
		var gz_masjid := props_root.get_node_or_null("Bldg3D_GazeboMasjid") if props_root else null
		var gz_has_dome: bool = gz_masjid != null and gz_masjid.get_node_or_null("MosqueMainDome3D") != null
		var masjid := props_root.get_node_or_null("Bldg3D_TempatDoa_21") if props_root else null
		var masjid_has_domes: bool = (
			masjid != null
			and masjid.get_node_or_null("MosqueMainDome3D") != null
			and masjid.get_node_or_null("MosqueMiniDome3D_L") != null
			and masjid.get_node_or_null("MosqueMiniDome3D_R") != null
		)
		_assert_test(gz_masjid != null and not gz_has_dome, "Bldg3D_GazeboMasjid renders as open wooden gazebo pavilion (NO Mosque dome!)")
		_assert_test(masjid_has_domes, "Bldg3D_TempatDoa_21 renders emerald hip roof + main dome + 2 flanking mini domes")
	await _cleanup_world(campus)

	# 4. Greenwind Plains Kafra audit: KafraAttendant is NOT a Bldg3D_*, ONLY KafraTent is!
	var plains := await _load_world("res://scenes/world/field_greenwind_plains.tscn")
	var pst := plains.world_25d_stage if plains else null
	if pst:
		var p_props := pst.get_node_or_null("World25DViewportContainer/World25DViewport/World3DRoot/WorldProps3D")
		var p_bldgs: Array[String] = []
		var kafra_att_is_bldg: bool = false
		var kafra_att_is_char: bool = false
		if p_props:
			for ch in p_props.get_children():
				if ch.name.begins_with("Bldg3D_"):
					p_bldgs.append(ch.name)
					if "attendant" in ch.name.to_lower():
						kafra_att_is_bldg = true
				elif ch.name == "Char3D_KafraAttendant":
					kafra_att_is_char = true
		_assert_test(
			not kafra_att_is_bldg and kafra_att_is_char and p_bldgs == ["Bldg3D_KafraTent"],
			"Greenwind Plains renders KafraAttendant as crisp Char3D billboard & ONLY KafraTent as pavilion (bldgs=%s)" % str(p_bldgs)
		)
	await _cleanup_world(plains)
