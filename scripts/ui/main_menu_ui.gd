class_name MainMenuUI
extends CanvasLayer

## MainMenuUI.gd
## Title screen overlay supporting New Game, Continue from Save,
## Web Base64 Import, and Audio Settings. Locks player input while visible.

signal new_game_started
signal continue_requested
signal settings_requested

@onready var continue_btn: Button = %ContinueButton
@onready var new_game_btn: Button = %NewGameButton
@onready var settings_btn: Button = %MainSettingsButton
@onready var status_label: Label = %MainMenuStatusLabel

var target_player: Player = null


func _ready() -> void:
	layer = 31
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	if continue_btn:
		continue_btn.pressed.connect(_on_continue_pressed)
	if new_game_btn:
		new_game_btn.pressed.connect(_on_new_game_pressed)
	if settings_btn:
		settings_btn.pressed.connect(_on_settings_pressed)

	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb and eb.has_signal("game_state_changed") and not eb.game_state_changed.is_connected(_on_game_state_changed):
		eb.game_state_changed.connect(_on_game_state_changed)


func is_open() -> bool:
	return visible


func open_menu() -> void:
	visible = true
	var pl := _resolve_player()
	if pl:
		pl.is_input_locked = true
		pl.velocity = Vector2.ZERO
	_refresh_buttons()


func close_menu() -> void:
	visible = false
	var pl := _resolve_player()
	if pl and not pl.is_dead:
		pl.is_input_locked = false


func _refresh_buttons() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var has_save: bool = dm != null and dm.has_method("has_save_file") and dm.has_save_file()
	if continue_btn:
		continue_btn.disabled = not has_save
	if status_label:
		status_label.text = "Save ditemukan — siap melanjutkan." if has_save else "Belum ada save game."


func _on_game_state_changed(_prev_state: int, new_state: int) -> void:
	if new_state == 1: # GameState.MAIN_MENU
		open_menu()
	elif visible and new_state == 2: # GameState.PLAYING
		close_menu()


func _on_new_game_pressed() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("start_new_game_session"):
		dm.start_new_game_session()
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("unlock_audio"):
		audio_mgr.unlock_audio()
	close_menu()
	var gm := get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if gm and gm.has_method("change_state"):
		gm.change_state(2) # GameState.PLAYING
	new_game_started.emit()


func _on_continue_pressed() -> void:
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("unlock_audio"):
		audio_mgr.unlock_audio()
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("load_and_transition"):
		close_menu()
		continue_requested.emit()
		dm.load_and_transition()


func _on_settings_pressed() -> void:
	settings_requested.emit()


func _resolve_player() -> Player:
	if target_player and is_instance_valid(target_player):
		return target_player
	if is_inside_tree():
		var players := get_tree().get_nodes_in_group(&"player")
		if not players.is_empty():
			target_player = players[0] as Player
			return target_player
	return null
