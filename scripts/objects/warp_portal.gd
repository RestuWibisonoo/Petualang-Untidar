class_name WarpPortal
extends Area2D

## WarpPortal.gd
## Classic Ragnarok Online glowing cyan-blue auto-trigger Warp Portal.
## Walking into the portal smoothly transitions to target_scene_path + target_spawn_point
## with a strict 0.65s arrival grace cooldown to guarantee 0% risk of infinite warp loops!

signal warp_triggered(target_scene: String, spawn_point: StringName)

const ARRIVAL_GRACE_SECONDS: float = 0.65

@export_file("*.tscn") var target_scene_path: String = ""
@export var target_spawn_point: StringName = &"default"
@export var destination_label: String = "→ Area Baru"
@export var portal_radius: float = 16.0
@export var portal_color: Color = Color(0.32, 0.86, 1.0, 1.0)

static var _global_arrival_grace_until_msec: int = 0

var _local_grace_timer: float = ARRIVAL_GRACE_SECONDS
var _is_transitioning: bool = false
var _anim_time: float = 0.0
var _outer_ring: Line2D = null
var _inner_ring: Line2D = null
var _core_poly: Polygon2D = null
var _label_node: Label = null


static func arm_arrival_grace(duration_sec: float = ARRIVAL_GRACE_SECONDS) -> void:
	_global_arrival_grace_until_msec = Time.get_ticks_msec() + int(round(duration_sec * 1000.0))


static func is_in_arrival_grace() -> bool:
	return Time.get_ticks_msec() < _global_arrival_grace_until_msec


func _ready() -> void:
	add_to_group(&"warp_portal")
	collision_layer = 0
	collision_mask = 2 # Player Body only!
	monitoring = true
	monitorable = false
	z_index = 2
	_local_grace_timer = ARRIVAL_GRACE_SECONDS

	_ensure_collision_shape()
	_build_portal_visuals()
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)


func _ensure_collision_shape() -> void:
	if get_node_or_null("CollisionShape2D"):
		return
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var circle := CircleShape2D.new()
	circle.radius = portal_radius
	col.shape = circle
	add_child(col)


func _build_portal_visuals() -> void:
	var vis := Node2D.new()
	vis.name = "PortalVFX"
	add_child(vis)

	var pts_out := PackedVector2Array()
	var pts_in := PackedVector2Array()
	for i in range(20):
		var a: float = TAU * float(i) / 20.0
		pts_out.append(Vector2(cos(a) * portal_radius, sin(a) * portal_radius * 0.62))
		pts_in.append(Vector2(cos(a) * (portal_radius * 0.62), sin(a) * (portal_radius * 0.38)))

	_core_poly = Polygon2D.new()
	_core_poly.polygon = pts_out
	_core_poly.color = Color(portal_color.r, portal_color.g, portal_color.b, 0.36)
	vis.add_child(_core_poly)

	_outer_ring = Line2D.new()
	_outer_ring.points = pts_out
	_outer_ring.closed = true
	_outer_ring.width = 2.0
	_outer_ring.default_color = Color(portal_color.r, portal_color.g, portal_color.b, 0.94)
	vis.add_child(_outer_ring)

	_inner_ring = Line2D.new()
	_inner_ring.points = pts_in
	_inner_ring.closed = true
	_inner_ring.width = 1.6
	_inner_ring.default_color = Color(0.86, 0.98, 1.0, 0.96)
	vis.add_child(_inner_ring)

	# Soft vertical beacon pillar
	var beam := ColorRect.new()
	beam.name = "PortalBeacon"
	beam.position = Vector2(-7.0, -34.0)
	beam.size = Vector2(14.0, 34.0)
	beam.color = Color(portal_color.r, portal_color.g, portal_color.b, 0.24)
	beam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vis.add_child(beam)

	# Destination & Recommended Level Label
	_label_node = Label.new()
	_label_node.name = "DestinationLabel"
	_label_node.text = destination_label
	_label_node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_node.position = Vector2(-84.0, -40.0)
	_label_node.custom_minimum_size = Vector2(168.0, 12.0)
	_label_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fbold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	if fbold:
		_label_node.add_theme_font_override("font", fbold)
	_label_node.add_theme_font_size_override("font_size", 8)
	_label_node.add_theme_color_override("font_color", Color(0.76, 0.96, 1.0))
	_label_node.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.14, 1.0))
	_label_node.add_theme_constant_override("outline_size", 2)
	add_child(_label_node)


func _process(delta: float) -> void:
	if _local_grace_timer > 0.0:
		_local_grace_timer = maxf(0.0, _local_grace_timer - delta)
	_anim_time += delta
	if _outer_ring:
		var pulse: float = 0.92 + 0.10 * sin(_anim_time * 4.5)
		_outer_ring.scale = Vector2(pulse, pulse)
	if _inner_ring:
		var inv_p: float = 0.88 + 0.14 * cos(_anim_time * 6.0)
		_inner_ring.scale = Vector2(inv_p, inv_p)
	if _core_poly:
		_core_poly.color.a = 0.28 + 0.14 * sin(_anim_time * 5.2)


func can_trigger_warp() -> bool:
	if _is_transitioning or target_scene_path.is_empty():
		return false
	if _local_grace_timer > 0.0 or WarpPortal.is_in_arrival_grace():
		return false
	return true


func _on_body_entered(body: Node2D) -> void:
	if not (body is Player):
		return
	var pl := body as Player
	if pl.is_dead or pl.is_gameplay_input_blocked():
		return
	if not can_trigger_warp():
		return
	trigger_warp(pl)


func trigger_warp(pl: Player = null) -> bool:
	if _is_transitioning or target_scene_path.is_empty() or not is_inside_tree():
		return false
	_is_transitioning = true
	WarpPortal.arm_arrival_grace(ARRIVAL_GRACE_SECONDS)
	if pl:
		pl.stop_sitting()

	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"door_open", 0.08)

	var dm := get_node_or_null("/root/DataManager")
	if dm and dm.has_method("capture_session_from_world"):
		var world := _find_parent_world()
		if world:
			dm.capture_session_from_world(world)

	warp_triggered.emit(target_scene_path, target_spawn_point)
	var sm := get_node_or_null("/root/SceneManager")
	if sm and sm.has_method("transition_to_scene"):
		sm.transition_to_scene(target_scene_path, target_spawn_point)
		return true
	return false


func _find_parent_world() -> WorldBase:
	var n: Node = get_parent()
	while n:
		if n is WorldBase:
			return n as WorldBase
		n = n.get_parent()
	return null
