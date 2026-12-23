class_name OrbitCamera3D
extends Node3D

## OrbitCamera3D.gd
## Classic Ragnarok Online (2002) x Eastward x CrossCode 360-degree Free Orbit Camera3D.
## Supports:
## - Right-Click Drag (> 6px threshold so short clicks still trigger Heavy Attack!) & Middle-Click Drag
## - Keyboard '[' / ']' or PageUp / PageDown rotation + Home / Compass North reset
## - Smooth Mouse Wheel Zoom (7.5m close-up <-> 16.0m tactical overview) with dynamic pitch
## - CrossCode subtle cursor look-ahead + accurate screen_to_world_2d() ground-plane raycast

signal yaw_changed(new_yaw: float)
signal zoom_changed(new_distance: float)

const PIXELS_PER_METER: float = 16.0
const MIN_ZOOM_DISTANCE: float = 14.0
const MAX_ZOOM_DISTANCE: float = 50.0
const DEFAULT_ZOOM_DISTANCE: float = 27.0
const MIN_PITCH_DEG: float = 36.0
const MAX_PITCH_DEG: float = 52.0
const DRAG_THRESHOLD_PX: float = 6.0

var pitch_pivot: Node3D = null
var camera: Camera3D = null

var target_yaw: float = 0.0
var current_yaw: float = 0.0
var target_distance: float = DEFAULT_ZOOM_DISTANCE
var current_distance: float = DEFAULT_ZOOM_DISTANCE
var current_pitch_deg: float = 41.8

var _target_player: Player = null
var _follow_pos_3d: Vector3 = Vector3.ZERO
var _look_ahead_3d: Vector3 = Vector3.ZERO
var _initialized_follow: bool = false

# Mouse drag orbit tracking
var _rmb_down: bool = false
var _mmb_down: bool = false
var _drag_active: bool = false
var _drag_start_pos: Vector2 = Vector2.ZERO
var _last_drag_pos: Vector2 = Vector2.ZERO
var _last_rmb_was_drag: bool = false
var _kb_spin_dir: float = 0.0
var _hud_spin_dir: float = 0.0


static func world_2d_to_3d(pos_2d: Vector2, elev_y: float = 0.0) -> Vector3:
	return Vector3(pos_2d.x / PIXELS_PER_METER, elev_y, pos_2d.y / PIXELS_PER_METER)


static func world_3d_to_2d(pos_3d: Vector3) -> Vector2:
	return Vector2(pos_3d.x * PIXELS_PER_METER, pos_3d.z * PIXELS_PER_METER)


func _ready() -> void:
	_build_rig()
	_apply_rig_transform()


func _build_rig() -> void:
	if pitch_pivot and is_instance_valid(pitch_pivot):
		return
	pitch_pivot = Node3D.new()
	pitch_pivot.name = "PitchPivot"
	add_child(pitch_pivot)

	camera = Camera3D.new()
	camera.name = "Camera3D"
	camera.fov = 30.0
	camera.near = 0.4
	camera.far = 350.0
	camera.current = true
	pitch_pivot.add_child(camera)


func bind_player(player: Player) -> void:
	_target_player = player
	if _target_player and is_instance_valid(_target_player):
		_follow_pos_3d = world_2d_to_3d(_target_player.global_position, 0.45)
		global_position = _follow_pos_3d
		_initialized_follow = true


func get_camera() -> Camera3D:
	return camera


func get_camera_yaw() -> float:
	return fposmod(current_yaw, TAU)


func get_signed_yaw() -> float:
	return wrapf(current_yaw, -PI, PI)


func is_rmb_orbit_dragging() -> bool:
	return _drag_active or _last_rmb_was_drag


func rotate_orbit_yaw(delta_rad: float, instant: bool = false) -> void:
	target_yaw = wrapf(target_yaw + delta_rad, -PI, PI)
	if instant:
		current_yaw = target_yaw
		_apply_rig_transform()
		yaw_changed.emit(get_camera_yaw())


func set_orbit_yaw(yaw_rad: float, instant: bool = false) -> void:
	target_yaw = wrapf(yaw_rad, -PI, PI)
	if instant:
		current_yaw = target_yaw
		_apply_rig_transform()
		yaw_changed.emit(get_camera_yaw())


func reset_north(instant: bool = false) -> void:
	set_orbit_yaw(0.0, instant)


func adjust_zoom(delta_dist: float, instant: bool = false) -> void:
	target_distance = clampf(target_distance + delta_dist, MIN_ZOOM_DISTANCE, MAX_ZOOM_DISTANCE)
	if instant:
		current_distance = target_distance
		_apply_rig_transform()
		zoom_changed.emit(current_distance)


func set_zoom_distance(dist: float, instant: bool = false) -> void:
	target_distance = clampf(dist, MIN_ZOOM_DISTANCE, MAX_ZOOM_DISTANCE)
	if instant:
		current_distance = target_distance
		_apply_rig_transform()
		zoom_changed.emit(current_distance)


func set_hud_spin_direction(dir: float) -> void:
	_hud_spin_dir = clampf(dir, -1.0, 1.0)


func handle_orbit_input(event: InputEvent, input_blocked: bool) -> bool:
	if input_blocked:
		_rmb_down = false
		_mmb_down = false
		_drag_active = false
		return false

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			adjust_zoom(-2.5)
			return true
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			adjust_zoom(2.5)
			return true
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_mmb_down = mb.pressed
			if mb.pressed:
				_drag_active = true
				_last_drag_pos = mb.position
			else:
				_drag_active = _rmb_down and _drag_active
			return true
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				_rmb_down = true
				_drag_active = false
				_last_rmb_was_drag = false
				_drag_start_pos = mb.position
				_last_drag_pos = mb.position
			else:
				var was_drag: bool = _drag_active
				_rmb_down = false
				_drag_active = false
				_last_rmb_was_drag = was_drag
				return was_drag
			return false

	if event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _mmb_down:
			var dx_m: float = mm.position.x - _last_drag_pos.x
			_last_drag_pos = mm.position
			rotate_orbit_yaw(-dx_m * 0.0105)
			return true
		if _rmb_down:
			if not _drag_active and mm.position.distance_to(_drag_start_pos) > DRAG_THRESHOLD_PX:
				_drag_active = true
				_last_drag_pos = mm.position
			if _drag_active:
				var dx_r: float = mm.position.x - _last_drag_pos.x
				_last_drag_pos = mm.position
				rotate_orbit_yaw(-dx_r * 0.0105)
				return true

	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.physical_keycode == KEY_HOME:
				reset_north(false)
				return true
			if ke.physical_keycode == KEY_BRACKETLEFT or ke.physical_keycode == KEY_PAGEUP:
				rotate_orbit_yaw(-PI * 0.125)
				return true
			if ke.physical_keycode == KEY_BRACKETRIGHT or ke.physical_keycode == KEY_PAGEDOWN:
				rotate_orbit_yaw(PI * 0.125)
				return true
			if ke.physical_keycode == KEY_MINUS or ke.physical_keycode == KEY_KP_SUBTRACT:
				adjust_zoom(3.0)
				return true
			if ke.physical_keycode == KEY_EQUAL or ke.physical_keycode == KEY_KP_ADD:
				adjust_zoom(-3.0)
				return true

	return false


func update_camera(delta: float, look_ahead_2d: Vector2 = Vector2.ZERO) -> void:
	# Continuous keyboard / HUD button spin
	var spin_input: float = _hud_spin_dir
	if not (_target_player and _target_player.is_gameplay_input_blocked()):
		if Input.is_physical_key_pressed(KEY_BRACKETLEFT) or Input.is_physical_key_pressed(KEY_PAGEUP):
			spin_input -= 1.0
		if Input.is_physical_key_pressed(KEY_BRACKETRIGHT) or Input.is_physical_key_pressed(KEY_PAGEDOWN):
			spin_input += 1.0
	if absf(spin_input) > 0.01:
		rotate_orbit_yaw(spin_input * 1.9 * delta)

	var prev_yaw: float = current_yaw
	var prev_dist: float = current_distance
	current_yaw = lerp_angle(current_yaw, target_yaw, clampf(delta * 11.0, 0.0, 1.0))
	current_distance = lerpf(current_distance, target_distance, clampf(delta * 9.5, 0.0, 1.0))

	if _target_player and is_instance_valid(_target_player):
		var desired_3d: Vector3 = world_2d_to_3d(_target_player.global_position, 0.45)
		var desired_la := Vector3(look_ahead_2d.x / PIXELS_PER_METER, 0.0, look_ahead_2d.y / PIXELS_PER_METER)
		if desired_la.length() > 0.55:
			desired_la = desired_la.normalized() * 0.55
		_look_ahead_3d = _look_ahead_3d.lerp(desired_la, clampf(delta * 6.5, 0.0, 1.0))
		if not _initialized_follow:
			_follow_pos_3d = desired_3d
			_initialized_follow = true
		else:
			_follow_pos_3d = _follow_pos_3d.lerp(desired_3d + _look_ahead_3d, clampf(delta * 10.5, 0.0, 1.0))
		global_position = _follow_pos_3d

	_apply_rig_transform()

	if absf(angle_difference(prev_yaw, current_yaw)) > 0.0008:
		yaw_changed.emit(get_camera_yaw())
	if absf(prev_dist - current_distance) > 0.005:
		zoom_changed.emit(current_distance)


func _apply_rig_transform() -> void:
	rotation.y = current_yaw
	var zoom_t: float = clampf((current_distance - MIN_ZOOM_DISTANCE) / maxf(0.1, MAX_ZOOM_DISTANCE - MIN_ZOOM_DISTANCE), 0.0, 1.0)
	current_pitch_deg = lerpf(MIN_PITCH_DEG, MAX_PITCH_DEG, zoom_t)
	if pitch_pivot:
		pitch_pivot.rotation.x = deg_to_rad(-current_pitch_deg)
	if camera:
		camera.position = Vector3(0.0, 0.0, current_distance)


## Raycasts a screen pixel coordinate onto the 3D ground plane (y = 0) and converts to 2D gameplay coordinates.
## Works reliably in both full GPU rendering and headless testing!
func screen_to_world_2d(screen_pos: Vector2, viewport_size: Vector2 = Vector2(640.0, 360.0)) -> Vector2:
	if not camera or not is_instance_valid(camera):
		return world_3d_to_2d(global_position)

	var vp_w: float = maxf(1.0, viewport_size.x)
	var vp_h: float = maxf(1.0, viewport_size.y)
	var ray_origin: Vector3 = Vector3.ZERO
	var ray_dir: Vector3 = Vector3.DOWN

	var cam_vp := camera.get_viewport()
	if cam_vp and cam_vp.get_visible_rect().size.x > 4.0 and cam_vp.get_visible_rect().size.y > 4.0:
		var sv_sz: Vector2 = cam_vp.get_visible_rect().size
		var mapped_pos := Vector2(
			(screen_pos.x / vp_w) * sv_sz.x,
			(screen_pos.y / vp_h) * sv_sz.y
		)
		ray_origin = camera.project_ray_origin(mapped_pos)
		ray_dir = camera.project_ray_normal(mapped_pos)
	else:
		# Deterministic analytical projection fallback for headless tests
		var ndc_x: float = (screen_pos.x / vp_w) * 2.0 - 1.0
		var ndc_y: float = 1.0 - (screen_pos.y / vp_h) * 2.0
		var aspect: float = vp_w / vp_h
		var tan_half_fov: float = tan(deg_to_rad(camera.fov * 0.5))
		var local_dir := Vector3(ndc_x * aspect * tan_half_fov, ndc_y * tan_half_fov, -1.0).normalized()
		ray_origin = camera.global_position
		ray_dir = (camera.global_transform.basis * local_dir).normalized()

	if absf(ray_dir.y) < 0.0001:
		return world_3d_to_2d(global_position)
	var t: float = -ray_origin.y / ray_dir.y
	if t <= 0.0 or not is_finite(t):
		return world_3d_to_2d(global_position)
	var hit_3d: Vector3 = ray_origin + ray_dir * t
	if not hit_3d.is_finite():
		return world_3d_to_2d(global_position)
	return world_3d_to_2d(hit_3d)
