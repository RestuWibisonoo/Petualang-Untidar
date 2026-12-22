class_name PauseMenuUI
extends CanvasLayer

## PauseMenuUI.gd
## Pause menu modal supporting Resume, Save/Load (user://savegame.json),
## Web Base64 Backup Export/Import, Audio Settings, and Return to Main Menu.

signal settings_requested
signal main_menu_requested

@onready var main_panel: Control = %PausePanel
@onready var backup_panel: Control = %BackupPanel
@onready var resume_btn: Button = %ResumeButton
@onready var save_btn: Button = %SaveButton
@onready var load_btn: Button = %LoadButton
@onready var backup_btn: Button = %BackupButton
@onready var settings_btn: Button = %SettingsButton
@onready var main_menu_btn: Button = %MainMenuButton
@onready var status_label: Label = %StatusLabel

@onready var base64_input: TextEdit = %Base64TextEdit
@onready var export_b64_btn: Button = %ExportBase64Button
@onready var import_b64_btn: Button = %ImportBase64Button
@onready var back_from_backup_btn: Button = %BackFromBackupButton
@onready var backup_status_label: Label = %BackupStatusLabel

var target_world: WorldBase = null
var watch_intro_btn: Button = null


func _ready() -> void:
	layer = 28
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	if backup_panel:
		backup_panel.visible = false

	if resume_btn:
		resume_btn.pressed.connect(_on_resume_pressed)
		_setup_skill_tree_button()
		_setup_pet_menu_button()
		_setup_codex_menu_button()
		_setup_bounty_menu_button()
	if save_btn:
		save_btn.pressed.connect(_on_save_pressed)
	if load_btn:
		load_btn.pressed.connect(_on_load_pressed)
	if backup_btn:
		backup_btn.pressed.connect(_on_open_backup_panel)
	if settings_btn:
		settings_btn.pressed.connect(_on_settings_pressed)
		_setup_watch_intro_button()
	if main_menu_btn:
		main_menu_btn.pressed.connect(_on_main_menu_pressed)

	if export_b64_btn:
		export_b64_btn.pressed.connect(_on_export_base64)
	if import_b64_btn:
		import_b64_btn.pressed.connect(_on_import_base64)
	if back_from_backup_btn:
		back_from_backup_btn.pressed.connect(_on_close_backup_panel)

	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb and eb.has_signal("game_state_changed") and not eb.game_state_changed.is_connected(_on_game_state_changed):
		eb.game_state_changed.connect(_on_game_state_changed)


func is_open() -> bool:
	return visible


func open_menu() -> void:
	visible = true
	if main_panel:
		main_panel.visible = true
	if backup_panel:
		backup_panel.visible = false
	_refresh_buttons()
	if resume_btn:
		resume_btn.call_deferred("grab_focus")


func close_menu() -> void:
	visible = false
	if backup_panel:
		backup_panel.visible = false


func _refresh_buttons() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var has_save: bool = dm != null and dm.has_method("has_save_file") and dm.has_save_file()
	if load_btn:
		load_btn.disabled = not has_save
	if status_label:
		status_label.text = ""


func _on_game_state_changed(_prev_state: int, new_state: int) -> void:
	if new_state == 3: # GameState.PAUSED
		open_menu()
	else:
		close_menu()


func _on_resume_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"ui_confirm", 0.04)
	var gm := get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if gm and gm.has_method("resume_game"):
		gm.resume_game()
	else:
		close_menu()


func _setup_skill_tree_button() -> void:
	if not resume_btn or not resume_btn.get_parent():
		return
	var btn := Button.new()
	btn.name = "SkillTreeMenuButton"
	btn.text = "Skill Tree & Build [T]"
	btn.custom_minimum_size = Vector2(0.0, 22.0)
	btn.add_theme_font_size_override("font_size", 8)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.pressed.connect(func() -> void:
		_on_resume_pressed()
		SkillTreeUI.open_default()
	)
	var p := resume_btn.get_parent()
	p.add_child(btn)
	p.move_child(btn, resume_btn.get_index() + 1)


func _setup_pet_menu_button() -> void:
	if not resume_btn or not resume_btn.get_parent():
		return
	var btn := Button.new()
	btn.name = "PetMenuPauseButton"
	btn.text = "Pet Companion [P]"
	btn.custom_minimum_size = Vector2(0.0, 22.0)
	btn.add_theme_font_size_override("font_size", 8)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.pressed.connect(func() -> void:
		_on_resume_pressed()
		PetUI.open_default()
	)
	var p := resume_btn.get_parent()
	p.add_child(btn)
	p.move_child(btn, resume_btn.get_index() + 2)


func _setup_codex_menu_button() -> void:
	if not resume_btn or not resume_btn.get_parent():
		return
	var btn := Button.new()
	btn.name = "CodexMenuPauseButton"
	btn.text = "Codex Monster & Kartu [B]"
	btn.custom_minimum_size = Vector2(0.0, 22.0)
	btn.add_theme_font_size_override("font_size", 8)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.pressed.connect(func() -> void:
		_on_resume_pressed()
		CodexUI.open_default()
	)
	var p := resume_btn.get_parent()
	p.add_child(btn)
	p.move_child(btn, resume_btn.get_index() + 3)


func _setup_bounty_menu_button() -> void:
	if not resume_btn or not resume_btn.get_parent():
		return
	var btn := Button.new()
	btn.name = "BountyMenuPauseButton"
	btn.text = "Papan Bounty Berburu"
	btn.custom_minimum_size = Vector2(0.0, 22.0)
	btn.add_theme_font_size_override("font_size", 8)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.pressed.connect(func() -> void:
		_on_resume_pressed()
		BountyBoardUI.open_default()
	)
	var p := resume_btn.get_parent()
	p.add_child(btn)
	p.move_child(btn, resume_btn.get_index() + 4)


func _setup_watch_intro_button() -> void:
	if not settings_btn or not settings_btn.get_parent():
		return
	watch_intro_btn = Button.new()
	watch_intro_btn.name = "WatchIntroPauseButton"
	watch_intro_btn.text = "Tonton Intro"
	watch_intro_btn.custom_minimum_size = Vector2(0.0, 22.0)
	watch_intro_btn.add_theme_font_size_override("font_size", 8)
	watch_intro_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	watch_intro_btn.pressed.connect(_on_watch_intro_pressed)
	var p := settings_btn.get_parent()
	p.add_child(watch_intro_btn)
	p.move_child(watch_intro_btn, settings_btn.get_index() + 1)


func _on_watch_intro_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"ui_click", 0.04)
	var intro_ui := IntroCutsceneUI.get_default()
	if not intro_ui:
		return
	visible = false
	var world := _resolve_world()
	var pl: Player = world.player if world else null
	if not intro_ui.intro_finished.is_connected(_on_replay_intro_finished_pause):
		intro_ui.intro_finished.connect(_on_replay_intro_finished_pause, CONNECT_ONE_SHOT)
	intro_ui.play_intro(pl, true)


func _on_replay_intro_finished_pause(_was_skipped: bool) -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var gm := get_node_or_null("/root/GameManager")
	if gm and "current_state" in gm and int(gm.current_state) == 3: # GameState.PAUSED
		visible = true
		if watch_intro_btn and is_instance_valid(watch_intro_btn):
			watch_intro_btn.call_deferred("grab_focus")


func _on_save_pressed() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("save_game"):
		var world := _resolve_world()
		var ok: bool = dm.save_game(world)
		if status_label:
			status_label.text = "Game berhasil disimpan!" if ok else "Gagal menyimpan game."
		_refresh_buttons_keep_status()


func _refresh_buttons_keep_status() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var has_save: bool = dm != null and dm.has_method("has_save_file") and dm.has_save_file()
	if load_btn:
		load_btn.disabled = not has_save


func _on_load_pressed() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("load_and_transition"):
		var ok: bool = dm.load_and_transition()
		if not ok and status_label:
			status_label.text = "Gagal memuat save file!"


func _on_open_backup_panel() -> void:
	if main_panel:
		main_panel.visible = false
	if backup_panel:
		backup_panel.visible = true
	if backup_status_label:
		backup_status_label.text = "Salin teks Base64 untuk cadangan browser Web."


func _on_close_backup_panel() -> void:
	if backup_panel:
		backup_panel.visible = false
	if main_panel:
		main_panel.visible = true


func _on_export_base64() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("export_save_base64"):
		var b64: String = dm.export_save_base64(_resolve_world())
		if base64_input:
			base64_input.text = b64
		DisplayServer.clipboard_set(b64)
		if backup_status_label:
			backup_status_label.text = "Save Base64 diekspor & disalin ke clipboard!"


func _on_import_base64() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if not dm or not base64_input:
		return
	var ok: bool = dm.import_save_base64(base64_input.text, _resolve_world(), true)
	if backup_status_label:
		backup_status_label.text = "Cadangan Base64 berhasil dimuat!" if ok else "Kode Base64 tidak valid atau rusak!"
	if ok:
		_refresh_buttons_keep_status()


func _on_settings_pressed() -> void:
	settings_requested.emit()


func _on_main_menu_pressed() -> void:
	close_menu()
	var gm := get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if gm and gm.has_method("change_state"):
		gm.change_state(1) # GameState.MAIN_MENU
	main_menu_requested.emit()


func _resolve_world() -> WorldBase:
	if target_world and is_instance_valid(target_world):
		return target_world
	if is_inside_tree() and get_tree().current_scene is WorldBase:
		return get_tree().current_scene as WorldBase
	return null
