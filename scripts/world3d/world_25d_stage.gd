class_name World25DStage
extends CanvasLayer

## World25DStage.gd
## Hybrid 2.5D HD-2D Live Projection Stage (RO Classic 2002 x Eastward x CrossCode).
## Mounts at CanvasLayer layer = 1 (below WeatherOverlay layer = 6 & GameplayHUD layer = 12).
## Renders the entire 3D world inside a 640x360 SubViewport (own_world_3d = true) while
## the battle-tested 2D physics/AI/hitbox/loot simulation runs accurately on the ground plane!

signal stage_ready

static var instance: World25DStage = null

var _world_2d: WorldBase = null
var _svc: SubViewportContainer = null
var _viewport_3d: SubViewport = null
var _world_3d_root: Node3D = null
var _world_env: WorldEnvironment = null
var _sky_mat: ProceduralSkyMaterial = null
var _sun_light: DirectionalLight3D = null
var _orbit_cam: OrbitCamera3D = null
var _entity_sync: Entity25DSync = null
var _popup_overlay: Control = null

var _build_meta: Dictionary = {}
var _occludable_buildings: Array[Dictionary] = []
var _night_lights: Array[OmniLight3D] = []
var _portal_rings: Array[Node3D] = []
var _floating_popups: Array[Dictionary] = []
var _is_outdoor_3d: bool = true
var _is_night_windows: bool = false
var _last_aim_world_2d: Vector2 = Vector2.ZERO
var _mouse_aim_valid: bool = false
var _font_bold: Font = null


static func get_active() -> World25DStage:
	if instance and is_instance_valid(instance) and instance.visible:
		return instance
	return null


func _enter_tree() -> void:
	instance = self
	add_to_group(&"world_25d_stage")


func _exit_tree() -> void:
	if instance == self:
		instance = null
	if is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		if eb:
			if eb.has_signal("show_floating_text") and eb.show_floating_text.is_connected(_on_floating_text_3d):
				eb.show_floating_text.disconnect(_on_floating_text_3d)
			if eb.has_signal("damage_dealt") and eb.damage_dealt.is_connected(_on_damage_popup_3d):
				eb.damage_dealt.disconnect(_on_damage_popup_3d)


func _ready() -> void:
	layer = 1
	_font_bold = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	_build_stage_nodes()


func _build_stage_nodes() -> void:
	if _svc and is_instance_valid(_svc):
		return

	_svc = SubViewportContainer.new()
	_svc.name = "World25DViewportContainer"
	_svc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_svc.stretch = true
	_svc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_svc)

	_viewport_3d = SubViewport.new()
	_viewport_3d.name = "World25DViewport"
	_viewport_3d.size = Vector2i(640, 360)
	_viewport_3d.own_world_3d = true
	_viewport_3d.transparent_bg = false
	_viewport_3d.msaa_3d = Viewport.MSAA_DISABLED
	_viewport_3d.handle_input_locally = false
	_viewport_3d.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_svc.add_child(_viewport_3d)

	_world_3d_root = Node3D.new()
	_world_3d_root.name = "World3DRoot"
	_viewport_3d.add_child(_world_3d_root)

	# Eastward Warm Golden-Hour Sky & Atmosphere
	_world_env = WorldEnvironment.new()
	_world_env.name = "EastwardWorldEnvironment"
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color(0.28, 0.56, 0.88)
	_sky_mat.sky_horizon_color = Color(0.86, 0.88, 0.82)
	_sky_mat.ground_bottom_color = Color(0.24, 0.34, 0.28)
	_sky_mat.ground_horizon_color = Color(0.74, 0.80, 0.74)
	sky.sky_material = _sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.88, 0.86, 0.82)
	env.ambient_light_energy = 0.72
	env.fog_enabled = true
	env.fog_light_color = Color(0.84, 0.88, 0.84)
	env.fog_density = 0.0085
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_world_env.environment = env
	_world_3d_root.add_child(_world_env)

	# Sun DirectionalLight3D with soft shadows (disabled only in headless dummy driver for speed)
	_sun_light = DirectionalLight3D.new()
	_sun_light.name = "SunLight3D"
	_sun_light.light_color = Color(1.0, 0.95, 0.84)
	_sun_light.light_energy = 1.18
	_sun_light.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	_sun_light.shadow_enabled = (DisplayServer.get_name() != "headless")
	_sun_light.shadow_opacity = 0.42
	_sun_light.shadow_blur = 1.6
	_world_3d_root.add_child(_sun_light)

	_orbit_cam = OrbitCamera3D.new()
	_orbit_cam.name = "OrbitCamera3D"
	_world_3d_root.add_child(_orbit_cam)

	_entity_sync = Entity25DSync.new()
	_entity_sync.name = "Entity25DSync"
	_world_3d_root.add_child(_entity_sync)

	# Crisp screen-projected floating combat damage & toast popups above the 3D SubViewport!
	_popup_overlay = Control.new()
	_popup_overlay.name = "ProjectedPopupsOverlay"
	_popup_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_popup_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_popup_overlay)


func bind_world(world: WorldBase) -> void:
	_world_2d = world
	_build_stage_nodes()

	_build_meta = World25DBuilder.build_world_3d(world, _world_3d_root)
	var prof: Dictionary = _build_meta.get("profile", {}) as Dictionary
	_is_outdoor_3d = bool(prof.get("outdoor", true))
	_occludable_buildings = _build_meta.get("occludable_buildings", []) as Array[Dictionary]
	_night_lights = _build_meta.get("night_lights", []) as Array[OmniLight3D]
	_portal_rings = _build_meta.get("portal_rings", []) as Array[Node3D]

	if _orbit_cam and world.player:
		_orbit_cam.bind_player(world.player)
	if _entity_sync:
		_entity_sync.setup(world, _orbit_cam)

	_apply_atmosphere_lighting(1.0)
	_connect_popup_signals()
	stage_ready.emit()


func _connect_popup_signals() -> void:
	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if not eb:
		return
	if eb.has_signal("show_floating_text") and not eb.show_floating_text.is_connected(_on_floating_text_3d):
		eb.show_floating_text.connect(_on_floating_text_3d)
	if eb.has_signal("damage_dealt") and not eb.damage_dealt.is_connected(_on_damage_popup_3d):
		eb.damage_dealt.connect(_on_damage_popup_3d)


func _on_floating_text_3d(text_val: String, world_pos_2d: Vector2, col: Color) -> void:
	_spawn_projected_popup(text_val, world_pos_2d, col, 9, 1.15)


func _on_damage_popup_3d(target: Node2D, amount: int, is_critical: bool) -> void:
	if not target or not is_instance_valid(target):
		return
	var txt: String = "%d!" % amount if is_critical else str(amount)
	var col: Color = Color(1.0, 0.88, 0.24) if is_critical else (Color(1.0, 0.44, 0.40) if target is Player else Color(1.0, 0.98, 0.92))
	_spawn_projected_popup(txt, target.global_position + Vector2(randf_range(-8.0, 8.0), -10.0), col, 11 if is_critical else 9, 0.72)


func _spawn_projected_popup(text_val: String, world_pos_2d: Vector2, col: Color, font_sz: int, dur: float) -> void:
	if not _popup_overlay or not visible:
		return
	var lbl := Label.new()
	lbl.text = text_val
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		lbl.add_theme_font_override("font", _font_bold)
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.12, 0.96))
	lbl.add_theme_constant_override("outline_size", 3)
	_popup_overlay.add_child(lbl)
	_floating_popups.append({
		"lbl": lbl,
		"pos_3d": OrbitCamera3D.world_2d_to_3d(world_pos_2d, 1.45),
		"elapsed": 0.0,
		"dur": dur,
	})


func _input(event: InputEvent) -> void:
	if not visible or not _orbit_cam:
		return
	var blocked: bool = _world_2d != null and _world_2d.player != null and _world_2d.player.is_gameplay_input_blocked()
	if _orbit_cam.handle_orbit_input(event, blocked):
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return

	# Track mouse cursor on 3D ground plane for CrossCode aiming & subtle look-ahead
	var look_ahead_2d := Vector2.ZERO
	var show_reticle: bool = false
	if _orbit_cam and _world_2d and _world_2d.player and not _world_2d.player.is_gameplay_input_blocked():
		var vp := get_viewport()
		if vp and DisplayServer.get_name() != "headless":
			var mpos: Vector2 = vp.get_mouse_position()
			var vsz: Vector2 = vp.get_visible_rect().size
			if vsz.x > 4.0 and vsz.y > 4.0:
				_last_aim_world_2d = _orbit_cam.screen_to_world_2d(mpos, vsz)
				_mouse_aim_valid = true
				var diff: Vector2 = _last_aim_world_2d - _world_2d.player.global_position
				if diff.length() > 16.0:
					look_ahead_2d = diff.limit_length(80.0) * 0.12
				show_reticle = true

	if _orbit_cam:
		_orbit_cam.update_camera(delta, look_ahead_2d)
	if _entity_sync:
		_entity_sync.update_aim_reticle(_last_aim_world_2d, show_reticle)
		_entity_sync.sync_frame(delta)

	_update_portal_rings(delta)
	_update_building_occlusion(delta)
	_apply_atmosphere_lighting(clampf(delta * 3.0, 0.0, 1.0))
	_update_projected_popups(delta)


func _update_portal_rings(delta: float) -> void:
	for r in _portal_rings:
		if is_instance_valid(r):
			r.rotation.y = fposmod(r.rotation.y + delta * 1.8, TAU)


func _update_building_occlusion(delta: float) -> void:
	if _occludable_buildings.is_empty() or not _orbit_cam or not _entity_sync:
		return
	var cam := _orbit_cam.get_camera()
	if not cam:
		return
	var cam_pos: Vector3 = cam.global_position
	var player_pos: Vector3 = _entity_sync.get_player_3d_position() + Vector3(0.0, 0.9, 0.0)
	var seg: Vector3 = player_pos - cam_pos
	var seg_len_sq: float = maxf(0.001, seg.length_squared())

	for b in _occludable_buildings:
		var center: Vector3 = b["center"] as Vector3
		var he: Vector3 = b["half_extents"] as Vector3
		# Fast segment-to-AABB closest point check (0 physics raycast overhead!)
		var t: float = clampf((center - cam_pos).dot(seg) / seg_len_sq, 0.05, 0.95)
		var closest: Vector3 = cam_pos + seg * t
		var d: Vector3 = (closest - center).abs()
		var occluded: bool = d.x <= he.x and d.y <= he.y and d.z <= he.z
		var target_a: float = 0.34 if occluded else 1.0
		var cur_a: float = lerpf(float(b["alpha"]), target_a, clampf(delta * 10.0, 0.0, 1.0))
		b["alpha"] = cur_a
		for m_v in (b["materials"] as Array):
			var mat := m_v as StandardMaterial3D
			if not mat:
				continue
			if cur_a < 0.98:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.albedo_color.a = cur_a
			else:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
				mat.albedo_color.a = 1.0


func _apply_atmosphere_lighting(blend: float) -> void:
	if not _world_env or not _world_env.environment or not _sun_light:
		return
	var env := _world_env.environment
	if not _is_outdoor_3d:
		# Cozy interior / atmospheric dungeon lighting
		var kind: StringName = (_build_meta.get("profile", {}) as Dictionary).get("kind", &"dungeon") as StringName
		if kind == &"interior":
			env.ambient_light_color = Color(0.95, 0.90, 0.82)
			env.ambient_light_energy = 0.86
			env.fog_enabled = false
			_sun_light.light_color = Color(1.0, 0.94, 0.80)
			_sun_light.light_energy = 0.72
		elif kind == &"tower":
			env.ambient_light_color = Color(0.76, 0.82, 0.96)
			env.ambient_light_energy = 0.78
			env.fog_light_color = Color(0.20, 0.24, 0.42)
			_sun_light.light_color = Color(1.0, 0.96, 0.86)
			_sun_light.light_energy = 1.05
		else:
			env.ambient_light_color = Color(0.58, 0.64, 0.80)
			env.ambient_light_energy = 0.68
			env.fog_light_color = Color(0.14, 0.16, 0.24)
			_sun_light.light_color = Color(0.88, 0.86, 1.0)
			_sun_light.light_energy = 0.82
		return

	# Sync outdoor sky, sun & night lamps with DataManager Time-of-Day!
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var period: StringName = &"morning"
	var night_factor: float = 0.0
	if dm and dm.has_method("get_outdoor_lighting_state"):
		var st: Dictionary = dm.get_outdoor_lighting_state()
		var lbl_s: String = String(st.get("label", "Pagi")).to_lower()
		if "malam" in lbl_s:
			period = &"night"
			night_factor = 1.0
		elif "senja" in lbl_s or "sore" in lbl_s:
			period = &"sunset"
			night_factor = 0.52

	var sky_top := Color(0.28, 0.56, 0.88)
	var sky_hor := Color(0.88, 0.90, 0.84)
	var sun_col := Color(1.0, 0.96, 0.84)
	var sun_e: float = 1.22
	var amb_col := Color(0.88, 0.88, 0.84)
	var amb_e: float = 0.74
	var sun_pitch: float = -48.0

	if period == &"sunset":
		sky_top = Color(0.32, 0.34, 0.62)
		sky_hor = Color(0.98, 0.66, 0.44)
		sun_col = Color(1.0, 0.72, 0.42)
		sun_e = 1.12
		amb_col = Color(0.92, 0.72, 0.58)
		amb_e = 0.66
		sun_pitch = -28.0
	elif period == &"night":
		sky_top = Color(0.06, 0.10, 0.24)
		sky_hor = Color(0.16, 0.24, 0.44)
		sun_col = Color(0.62, 0.74, 1.0)
		sun_e = 0.68
		amb_col = Color(0.46, 0.56, 0.80)
		amb_e = 0.64
		sun_pitch = -58.0

	if _sky_mat:
		_sky_mat.sky_top_color = _sky_mat.sky_top_color.lerp(sky_top, blend)
		_sky_mat.sky_horizon_color = _sky_mat.sky_horizon_color.lerp(sky_hor, blend)
	env.ambient_light_color = env.ambient_light_color.lerp(amb_col, blend)
	env.ambient_light_energy = lerpf(env.ambient_light_energy, amb_e, blend)
	env.fog_light_color = env.fog_light_color.lerp(sky_hor, blend)
	_sun_light.light_color = _sun_light.light_color.lerp(sun_col, blend)
	_sun_light.light_energy = lerpf(_sun_light.light_energy, sun_e, blend)
	_sun_light.rotation_degrees.x = lerpf(_sun_light.rotation_degrees.x, sun_pitch, blend)

	for l in _night_lights:
		if is_instance_valid(l):
			l.light_energy = lerpf(0.25, 1.85, night_factor)

	# Switch cream building walls to warm glowing windows at night!
	var want_night_win: bool = night_factor > 0.45
	if want_night_win != _is_night_windows:
		_is_night_windows = want_night_win
		var tex_path: String = "res://assets/world3d/tex_building_wall_cream_night.png" if want_night_win else "res://assets/world3d/tex_building_wall_cream.png"
		var wtex := load(tex_path) as Texture2D if ResourceLoader.exists(tex_path) else null
		if wtex:
			for b in _occludable_buildings:
				if bool(b.get("is_cream", false)):
					var wm := b.get("wall_mat") as StandardMaterial3D
					if wm:
						wm.albedo_texture = wtex


func _update_projected_popups(delta: float) -> void:
	if _floating_popups.is_empty() or not _orbit_cam:
		return
	var cam := _orbit_cam.get_camera()
	var vp_sz: Vector2 = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(640.0, 360.0)
	var sv_sz: Vector2 = Vector2(_viewport_3d.size) if _viewport_3d else Vector2(640.0, 360.0)
	for i in range(_floating_popups.size() - 1, -1, -1):
		var p: Dictionary = _floating_popups[i]
		p["elapsed"] = float(p["elapsed"]) + delta
		var t: float = clampf(float(p["elapsed"]) / maxf(0.05, float(p["dur"])), 0.0, 1.0)
		var lbl := p["lbl"] as Label
		if not is_instance_valid(lbl):
			_floating_popups.remove_at(i)
			continue
		var p3: Vector3 = (p["pos_3d"] as Vector3) + Vector3(0.0, t * 1.15, 0.0)
		if cam and not cam.is_position_behind(p3):
			var sp: Vector2 = cam.unproject_position(p3)
			var mapped := Vector2((sp.x / maxf(1.0, sv_sz.x)) * vp_sz.x, (sp.y / maxf(1.0, sv_sz.y)) * vp_sz.y)
			lbl.position = mapped - lbl.size * 0.5
			lbl.visible = true
		else:
			lbl.visible = false
		lbl.modulate.a = 1.0 if t < 0.65 else lerpf(1.0, 0.0, (t - 0.65) / 0.35)
		if t >= 1.0:
			lbl.queue_free()
			_floating_popups.remove_at(i)


# --- Public API used by Player, Combat States, HUD & Tests ---

func get_orbit_camera() -> OrbitCamera3D:
	return _orbit_cam


func get_camera_3d() -> Camera3D:
	return _orbit_cam.get_camera() if _orbit_cam else null


func get_camera_yaw() -> float:
	return _orbit_cam.get_camera_yaw() if _orbit_cam else 0.0


func rotate_orbit_yaw(delta_rad: float, instant: bool = false) -> void:
	if _orbit_cam:
		_orbit_cam.rotate_orbit_yaw(delta_rad, instant)


func reset_north(instant: bool = false) -> void:
	if _orbit_cam:
		_orbit_cam.reset_north(instant)


func adjust_zoom(delta_dist: float, instant: bool = false) -> void:
	if _orbit_cam:
		_orbit_cam.adjust_zoom(delta_dist, instant)


func set_hud_spin_direction(dir: float) -> void:
	if _orbit_cam:
		_orbit_cam.set_hud_spin_direction(dir)


func is_rmb_orbit_dragging() -> bool:
	return _orbit_cam.is_rmb_orbit_dragging() if _orbit_cam else false


func screen_to_world_2d(screen_pos: Vector2) -> Vector2:
	if not _orbit_cam:
		return Vector2.ZERO
	var vsz: Vector2 = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(640.0, 360.0)
	if vsz.x < 4.0 or vsz.y < 4.0:
		vsz = Vector2(640.0, 360.0)
	return _orbit_cam.screen_to_world_2d(screen_pos, vsz)


func get_mouse_aim_world_2d() -> Vector2:
	if _mouse_aim_valid:
		return _last_aim_world_2d
	if is_inside_tree():
		var vp := get_viewport()
		if vp:
			return screen_to_world_2d(vp.get_mouse_position())
	return Vector2.ZERO


func has_valid_mouse_aim() -> bool:
	return _mouse_aim_valid


func world_2d_to_3d(pos_2d: Vector2, elev_y: float = 0.0) -> Vector3:
	return OrbitCamera3D.world_2d_to_3d(pos_2d, elev_y)


func spawn_danger_telegraph(world_pos_2d: Vector2, radius_px: float, duration_sec: float = 0.36) -> void:
	if _entity_sync:
		_entity_sync.spawn_danger_telegraph(world_pos_2d, radius_px, duration_sec)


func spawn_slash_arc_3d(origin_2d: Vector2, dir_2d: Vector2, radius_px: float = 22.0, col: Color = Color(1.0, 0.92, 0.56, 0.88)) -> void:
	if _entity_sync:
		_entity_sync.spawn_slash_arc_3d(origin_2d, dir_2d, radius_px, col)


func trigger_player_squash(sx: float = 1.18, sy: float = 0.84) -> void:
	if _entity_sync:
		_entity_sync.trigger_player_squash(sx, sy)


func get_build_stats() -> Dictionary:
	return (_build_meta.get("stats", {}) as Dictionary).duplicate()
