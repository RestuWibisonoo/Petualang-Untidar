extends Node

## GameManager.gd
## Manages global game lifecycle states and pause state.
## Runs in PROCESS_MODE_ALWAYS to receive input even when game tree is paused.

signal platform_lifecycle_paused(reason: String)

const MOBILE_MAX_FPS: int = 60

enum GameState {
	BOOT,
	MAIN_MENU,
	PLAYING,
	PAUSED,
	DIALOGUE,
	GAME_OVER
}

var current_state: GameState = GameState.BOOT
var previous_state: GameState = GameState.BOOT
var is_game_active: bool = false
var auto_pause_on_focus_loss: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	auto_pause_on_focus_loss = OS.has_feature("mobile") or OS.has_feature("web")
	configure_platform_performance()
	print("[GameManager] Initialized in state: %s" % get_state_name(current_state))


## Configures target frame-rate cap on mobile/Android devices to prevent thermal throttling.
func configure_platform_performance(force_mobile: bool = false) -> int:
	if force_mobile or OS.has_feature("mobile"):
		Engine.max_fps = MOBILE_MAX_FPS
		return Engine.max_fps
	return Engine.max_fps


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED:
			_handle_platform_background("application_paused")
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if auto_pause_on_focus_loss:
				_handle_platform_background("application_focus_out")
		NOTIFICATION_WM_GO_BACK_REQUEST:
			if current_state == GameState.PLAYING:
				_handle_platform_background("android_back_button")


func _handle_platform_background(reason: String) -> void:
	if current_state == GameState.PLAYING:
		pause_game()
		platform_lifecycle_paused.emit(reason)
	var data_mgr := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if data_mgr and data_mgr.has_method("save_settings"):
		data_mgr.save_settings()


func change_state(new_state: GameState) -> void:
	if current_state == new_state:
		return

	previous_state = current_state
	current_state = new_state

	print("[GameManager] State transition: %s -> %s" % [
		get_state_name(previous_state),
		get_state_name(current_state)
	])

	# Handle tree pause state
	if current_state == GameState.PAUSED:
		get_tree().paused = true
	elif previous_state == GameState.PAUSED and current_state != GameState.PAUSED:
		get_tree().paused = false

	# Update active flag
	is_game_active = (current_state == GameState.PLAYING or current_state == GameState.DIALOGUE)

	EventBus.game_state_changed.emit(previous_state, current_state)


func toggle_pause() -> void:
	if current_state == GameState.PLAYING:
		change_state(GameState.PAUSED)
	elif current_state == GameState.PAUSED:
		change_state(previous_state if previous_state != GameState.PAUSED else GameState.PLAYING)


func pause_game() -> void:
	if current_state == GameState.PLAYING:
		change_state(GameState.PAUSED)


func resume_game() -> void:
	if current_state == GameState.PAUSED:
		change_state(previous_state if previous_state != GameState.PAUSED else GameState.PLAYING)


func is_paused() -> bool:
	return current_state == GameState.PAUSED


func get_state_name(state: GameState) -> String:
	match state:
		GameState.BOOT:
			return "BOOT"
		GameState.MAIN_MENU:
			return "MAIN_MENU"
		GameState.PLAYING:
			return "PLAYING"
		GameState.PAUSED:
			return "PAUSED"
		GameState.DIALOGUE:
			return "DIALOGUE"
		GameState.GAME_OVER:
			return "GAME_OVER"
		_:
			return "UNKNOWN"

