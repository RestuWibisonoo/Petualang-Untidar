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

	# Grant crisp New Game starter pack (2x Health Potion + 30 Koin) cleanly!
	var pl := _resolve_player()
	if pl and dm and dm.has_method("grant_new_game_starter_pack"):
		if pl.character_stats:
			pl.character_stats.reset_all()
		if pl.inventory_manager:
			pl.inventory_manager.clear_inventory()
		dm.grant_new_game_starter_pack(pl)

	close_menu()
	var gm := get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if gm and gm.has_method("change_state"):
		gm.change_state(2) # GameState.PLAYING
	new_game_started.emit()

	# Trigger 1-time New Game onboarding dialogue after a brief cinematic beat
	if is_inside_tree() and dm and dm.has_method("is_intro_seen") and not dm.is_intro_seen():
		var t := get_tree().create_timer(0.35)
		t.timeout.connect(_trigger_new_game_intro_dialogue, CONNECT_ONE_SHOT)


func _trigger_new_game_intro_dialogue() -> void:
	if not is_inside_tree():
		return
	var dm := get_node_or_null("/root/DataManager")
	if not dm or not dm.has_method("is_intro_seen") or dm.is_intro_seen():
		return
	var gm := get_node_or_null("/root/GameManager")
	if gm and "current_state" in gm and int(gm.current_state) != 2:
		return
	var diag_ui := DialogueUI.get_default()
	if not diag_ui or diag_ui.is_dialogue_open():
		return

	dm.mark_intro_seen(true)
	var pl := _resolve_player()
	var intro := DialogueData.new()
	intro.dialogue_id = &"new_game_onboarding_intro"
	intro.speaker_name = "Pak Budi (Satpam Gerbang UNTIDAR)"
	intro.lines = [
		"Selamat datang di Kampus Tuguran Universitas Tidar, Mahasiswa Baru! Aku titipkan bekal awalmu: 2x Ramuan Pemulih [K] & 30 Koin!",
		"Coba dulu latihan kontrol di Arena Training seberang jalan (Combo [J], Heavy [L], Arcane Bolt [R], Guard/Parry [F], Dash [Spasi], Sprint [Shift]).",
		"Setelah itu temui Prof. Untidar di depan Rektorat — Ruang Guild untuk mengambil Quest pertama & menaikkan Guild Rank, lalu belanja atau jual loot di Kantin Mbak Sari.",
		"Saat sudah siap berpetualang lebih jauh, ikuti Jalan Utama Utara ke ujung paling timur (kanan-atas) menuju Zona Gerbang Dungeon! Tekan [M] kapan saja untuk membuka Peta Penuh."
	]
	diag_ui.open_dialogue(intro, pl)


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
