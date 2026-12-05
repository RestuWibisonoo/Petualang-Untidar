class_name GameOverUI
extends CanvasLayer

## GameOverUI.gd
## Modal Game Over screen triggered when Player dies (GameState.GAME_OVER).
## Provides Load Last Save, Retry Current Area, and Return to Main Menu options.

signal retry_requested
signal main_menu_requested

@onready var load_save_btn: Button = %LoadSaveButton
@onready var retry_btn: Button = %RetryButton
@onready var main_menu_btn: Button = %GameOverMainMenuButton


func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	if load_save_btn:
		load_save_btn.pressed.connect(_on_load_save_pressed)
	if retry_btn:
		retry_btn.pressed.connect(_on_retry_pressed)
	if main_menu_btn:
		main_menu_btn.pressed.connect(_on_main_menu_pressed)

	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb and eb.has_signal("game_state_changed") and not eb.game_state_changed.is_connected(_on_game_state_changed):
		eb.game_state_changed.connect(_on_game_state_changed)


func is_open() -> bool:
	return visible


func open_menu() -> void:
	visible = true
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var has_save: bool = dm != null and dm.has_method("has_save_file") and dm.has_save_file()
	if load_save_btn:
		load_save_btn.disabled = not has_save
	if load_save_btn and not load_save_btn.disabled:
		load_save_btn.call_deferred("grab_focus")
	elif retry_btn:
		retry_btn.call_deferred("grab_focus")


func close_menu() -> void:
	visible = false


func _on_game_state_changed(_prev_state: int, new_state: int) -> void:
	if new_state == 5: # GameState.GAME_OVER
		open_menu()
	else:
		close_menu()


func _on_load_save_pressed() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("load_and_transition"):
		close_menu()
		dm.load_and_transition()


func _on_retry_pressed() -> void:
	close_menu()
	var gm := get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if gm and gm.has_method("change_state"):
		gm.change_state(2) # GameState.PLAYING
	retry_requested.emit()
	var sm := get_node_or_null("/root/SceneManager") if is_inside_tree() else null
	if sm and sm.has_method("reload_current_scene"):
		sm.reload_current_scene(true)


func _on_main_menu_pressed() -> void:
	close_menu()
	var gm := get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if gm and gm.has_method("change_state"):
		gm.change_state(1) # GameState.MAIN_MENU
	main_menu_requested.emit()
