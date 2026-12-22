class_name WeatherOverlay
extends CanvasLayer

## WeatherOverlay.gd
## Ultra-lightweight dynamic weather overlay for outdoor zones (640x360 pixel-crisp, <= 34 particles).
## Auto-mounted by WorldBase exclusively on outdoor maps (never interiors or indoor dungeons).
## Supports: &"clear", &"rain", &"petal_mist", &"sand_breeze".

const OUTDOOR_ZONES: Array[StringName] = [
	&"campus_tuguran",
	&"untidar_wilds",
	&"dungeon_frontier",
	&"field_greenwind_plains",
	&"field_moonshade_forest",
	&"field_sunscorch_ruins",
]

var _zone_id: StringName = &""
var _active_weather: StringName = &"clear"
var _tint_rect: ColorRect = null
var _particles: CPUParticles2D = null


static func is_outdoor_zone(zone_id: StringName) -> bool:
	return zone_id in OUTDOOR_ZONES


static func get_biome_weather_for_zone(zone_id: StringName) -> StringName:
	match zone_id:
		&"field_moonshade_forest":
			return &"petal_mist"
		&"field_sunscorch_ruins":
			return &"sand_breeze"
		_:
			return &"rain"


static func get_weather_badge_info(weather_id: StringName) -> Dictionary:
	match weather_id:
		&"rain":
			return {"icon": "🌧", "short": "Hujan", "color": Color(0.56, 0.84, 1.0, 1.0)}
		&"petal_mist":
			return {"icon": "🍃", "short": "Kabut", "color": Color(0.58, 0.98, 0.78, 1.0)}
		&"sand_breeze":
			return {"icon": "🏜", "short": "Pasir", "color": Color(1.0, 0.82, 0.44, 1.0)}
		_:
			return {"icon": "☀", "short": "Cerah", "color": Color(1.0, 0.94, 0.56, 1.0)}


func _ready() -> void:
	layer = 6
	_build_nodes()
	if is_inside_tree():
		var dm := get_node_or_null("/root/DataManager")
		if dm and dm.has_signal("weather_changed") and not dm.weather_changed.is_connected(_on_dm_weather_changed):
			dm.weather_changed.connect(_on_dm_weather_changed)
	sync_from_data_manager()


func _exit_tree() -> void:
	if is_inside_tree():
		var dm := get_node_or_null("/root/DataManager")
		if dm and dm.has_signal("weather_changed") and dm.weather_changed.is_connected(_on_dm_weather_changed):
			dm.weather_changed.disconnect(_on_dm_weather_changed)


func _build_nodes() -> void:
	if _tint_rect and is_instance_valid(_tint_rect):
		return
	var root_ctrl := Control.new()
	root_ctrl.name = "WeatherRoot"
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctrl)

	_tint_rect = ColorRect.new()
	_tint_rect.name = "WeatherTint"
	_tint_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	root_ctrl.add_child(_tint_rect)

	_particles = CPUParticles2D.new()
	_particles.name = "WeatherParticles"
	_particles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_particles.position = Vector2(350.0, -8.0)
	_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_particles.emission_rect_extents = Vector2(380.0, 12.0)
	_particles.amount = 30
	_particles.lifetime = 2.0
	_particles.preprocess = 0.6
	_particles.emitting = false
	add_child(_particles)


func bind_zone(zone_id: StringName) -> void:
	_zone_id = zone_id
	sync_from_data_manager()


func _on_dm_weather_changed(_new_weather: StringName) -> void:
	sync_from_data_manager()


func sync_from_data_manager() -> void:
	var target: StringName = &"clear"
	if is_inside_tree():
		var dm := get_node_or_null("/root/DataManager")
		if dm and dm.has_method("get_effective_weather_for_zone"):
			target = dm.get_effective_weather_for_zone(_zone_id)
	apply_weather(target)


func apply_weather(weather_id: StringName) -> void:
	_active_weather = weather_id
	if not _tint_rect or not _particles:
		_build_nodes()

	match weather_id:
		&"rain":
			_tint_rect.color = Color(0.28, 0.42, 0.68, 0.11)
			_particles.position = Vector2(360.0, -10.0)
			_particles.emission_rect_extents = Vector2(380.0, 10.0)
			_particles.amount = 34
			_particles.lifetime = 1.65
			_particles.direction = Vector2(-0.32, 1.0).normalized()
			_particles.spread = 6.0
			_particles.gravity = Vector2(-24.0, 110.0)
			_particles.initial_velocity_min = 210.0
			_particles.initial_velocity_max = 275.0
			_particles.scale_amount_min = 1.5
			_particles.scale_amount_max = 2.2
			_particles.color = Color(0.72, 0.88, 1.0, 0.78)
			_particles.emitting = true
		&"petal_mist":
			_tint_rect.color = Color(0.32, 0.68, 0.58, 0.09)
			_particles.position = Vector2(360.0, -8.0)
			_particles.emission_rect_extents = Vector2(380.0, 16.0)
			_particles.amount = 24
			_particles.lifetime = 4.2
			_particles.direction = Vector2(-0.82, 0.48).normalized()
			_particles.spread = 24.0
			_particles.gravity = Vector2(-8.0, 10.0)
			_particles.initial_velocity_min = 26.0
			_particles.initial_velocity_max = 48.0
			_particles.scale_amount_min = 2.0
			_particles.scale_amount_max = 3.0
			_particles.color = Color(0.78, 1.0, 0.84, 0.82)
			_particles.emitting = true
		&"sand_breeze":
			_tint_rect.color = Color(0.92, 0.72, 0.34, 0.11)
			_particles.position = Vector2(656.0, 180.0)
			_particles.emission_rect_extents = Vector2(12.0, 190.0)
			_particles.amount = 30
			_particles.lifetime = 3.4
			_particles.direction = Vector2(-1.0, 0.16).normalized()
			_particles.spread = 14.0
			_particles.gravity = Vector2(-36.0, 12.0)
			_particles.initial_velocity_min = 125.0
			_particles.initial_velocity_max = 185.0
			_particles.scale_amount_min = 1.5
			_particles.scale_amount_max = 2.4
			_particles.color = Color(0.98, 0.84, 0.48, 0.74)
			_particles.emitting = true
		_:
			_active_weather = &"clear"
			_tint_rect.color = Color(0.0, 0.0, 0.0, 0.0)
			_particles.emitting = false


func get_active_weather() -> StringName:
	return _active_weather
