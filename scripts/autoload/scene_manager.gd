extends Node

## SceneManager.gd
## Manages scene transitions, reload, PackedScene validation, transactional callbacks, and visual fades.
## Runs in PROCESS_MODE_ALWAYS so transitions function even during pause.

signal transition_succeeded(scene_path: String)
signal transition_failed(scene_path: String, reason: String)

var _is_transitioning: bool = false
var _overlay_layer: CanvasLayer
var _fade_rect: ColorRect
var target_spawn_point_id: StringName = &""
var _simulated_change_error: Error = OK


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_fade_overlay()
	EventBus.scene_change_requested.connect(_on_scene_change_requested)
	print("[SceneManager] Initialized.")


func _setup_fade_overlay() -> void:
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.name = "SceneTransitionOverlay"
	_overlay_layer.layer = 100 # High layer to render on top of UI
	add_child(_overlay_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeRect"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0, 0, 0, 0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay_layer.add_child(_fade_rect)


## Loads and validates that scene_path resolves to an instantiable PackedScene.
func validate_scene_path(scene_path: String) -> PackedScene:
	if scene_path.is_empty():
		return null
	if not ResourceLoader.exists(scene_path):
		return null
	var loaded_res: Resource = ResourceLoader.load(scene_path)
	if not (loaded_res is PackedScene):
		return null
	var packed := loaded_res as PackedScene
	if not packed.can_instantiate():
		return null
	return packed


func change_scene_with_spawn(
	scene_path: String,
	spawn_id: StringName = &"",
	with_fade: bool = true,
	duration: float = 0.3,
	on_committed: Callable = Callable(),
	on_failed: Callable = Callable()
) -> bool:
	if _is_transitioning:
		push_warning("[SceneManager] Scene change already in progress.")
		transition_failed.emit(scene_path, "transition_in_progress")
		if on_failed.is_valid():
			on_failed.call("transition_in_progress")
		return false

	var packed := validate_scene_path(scene_path)
	if packed == null:
		push_error("[SceneManager] Invalid or non-instantiable scene: %s" % scene_path)
		transition_failed.emit(scene_path, "invalid_scene")
		if on_failed.is_valid():
			on_failed.call("invalid_scene")
		return false

	var previous_spawn_id: StringName = target_spawn_point_id
	target_spawn_point_id = spawn_id
	return _execute_scene_change_to_packed(
		packed,
		scene_path,
		with_fade,
		duration,
		previous_spawn_id,
		on_committed,
		on_failed
	)


func get_and_clear_spawn_point() -> StringName:
	var spawn_id := target_spawn_point_id
	target_spawn_point_id = &""
	return spawn_id


func change_scene_to_file(
	scene_path: String,
	with_fade: bool = true,
	duration: float = 0.3,
	on_committed: Callable = Callable(),
	on_failed: Callable = Callable()
) -> bool:
	return change_scene_with_spawn(scene_path, &"", with_fade, duration, on_committed, on_failed)


func change_scene_to_packed(
	packed_scene: PackedScene,
	with_fade: bool = true,
	duration: float = 0.3,
	on_committed: Callable = Callable(),
	on_failed: Callable = Callable()
) -> bool:
	var path_label: String = packed_scene.resource_path if packed_scene else ""
	if _is_transitioning:
		push_warning("[SceneManager] Scene change already in progress.")
		transition_failed.emit(path_label, "transition_in_progress")
		if on_failed.is_valid():
			on_failed.call("transition_in_progress")
		return false

	if not packed_scene or not packed_scene.can_instantiate():
		push_error("[SceneManager] PackedScene is null or cannot be instantiated.")
		transition_failed.emit(path_label, "invalid_packed_scene")
		if on_failed.is_valid():
			on_failed.call("invalid_packed_scene")
		return false

	var previous_spawn_id: StringName = target_spawn_point_id
	target_spawn_point_id = &""
	return _execute_scene_change_to_packed(
		packed_scene,
		path_label,
		with_fade,
		duration,
		previous_spawn_id,
		on_committed,
		on_failed
	)


func _execute_scene_change_to_packed(
	packed_scene: PackedScene,
	scene_path: String,
	with_fade: bool,
	duration: float,
	previous_spawn_id: StringName,
	on_committed: Callable,
	on_failed: Callable
) -> bool:
	_is_transitioning = true

	var perform_switch := func() -> bool:
		var err: Error = _simulated_change_error
		if err == OK:
			err = get_tree().change_scene_to_packed(packed_scene)

		if err != OK:
			target_spawn_point_id = previous_spawn_id
			push_error("[SceneManager] Scene switch failed for '%s' (Error %d)." % [scene_path, err])
			if _fade_rect:
				_fade_rect.color.a = 0.0
				_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_is_transitioning = false
			var reason := "scene_change_error_%d" % err
			transition_failed.emit(scene_path, reason)
			if on_failed.is_valid():
				on_failed.call(reason)
			return false

		if on_committed.is_valid():
			on_committed.call()
		transition_succeeded.emit(scene_path)
		return true

	if with_fade and duration > 0.0 and _fade_rect:
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
		var tween := create_tween()
		tween.tween_property(_fade_rect, "color:a", 1.0, duration)
		tween.tween_callback(func() -> void:
			var switched: bool = perform_switch.call()
			if switched:
				var fade_in := create_tween()
				fade_in.tween_property(_fade_rect, "color:a", 0.0, duration)
				fade_in.tween_callback(func() -> void:
					_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
					_is_transitioning = false
				)
		)
		return true
	else:
		var switched: bool = perform_switch.call()
		_is_transitioning = false
		return switched


func reload_current_scene(with_fade: bool = true) -> void:
	var current_scene := get_tree().current_scene
	if current_scene and current_scene.scene_file_path != "":
		change_scene_to_file(current_scene.scene_file_path, with_fade)
	else:
		get_tree().reload_current_scene()


func is_transitioning() -> bool:
	return _is_transitioning


func _on_scene_change_requested(scene_path: String) -> void:
	change_scene_to_file(scene_path)

