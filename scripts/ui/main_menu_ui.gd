class_name MainMenuUI
extends CanvasLayer

## MainMenuUI.gd
## Indie-polished Title Screen overlay featuring a live animated Kampus Tuguran diorama
## backdrop with vignette, floating title, Save Info Card, safe New Game overwrite confirmation,
## Controls Guide modal, keyboard/mouse navigation, and UI audio feedback.

signal new_game_started
signal continue_requested
signal settings_requested

@onready var backdrop_rect: TextureRect = get_node_or_null("Backdrop") as TextureRect
@onready var title_banner: Control = get_node_or_null("%TitleBanner") as Control
@onready var main_panel: Control = get_node_or_null("%Panel") as Control
@onready var save_info_card: PanelContainer = get_node_or_null("%SaveInfoCard") as PanelContainer
@onready var continue_btn: Button = %ContinueButton
@onready var new_game_btn: Button = %NewGameButton
@onready var controls_btn: Button = get_node_or_null("%ControlsButton") as Button
@onready var settings_btn: Button = %MainSettingsButton
@onready var status_label: Label = %MainMenuStatusLabel

var target_player: Player = null

var _anim_time: float = 0.0
var _title_base_y: float = 0.0
var _title_base_captured: bool = false
var _showcase_active: bool = false
var _saved_cam_top_level: bool = false
var _saved_cam_pos: Vector2 = Vector2.ZERO
var _saved_cam_smoothing: bool = false
var _hidden_hud_nodes: Array[CanvasLayer] = []

var _confirm_modal: Control = null
var _confirm_yes_btn: Button = null
var _confirm_no_btn: Button = null
var _controls_modal: Control = null
var _controls_close_btn: Button = null
var watch_intro_btn: Button = null


func _ready() -> void:
	layer = 31
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	if continue_btn:
		continue_btn.pressed.connect(_on_continue_pressed)
	if new_game_btn:
		new_game_btn.pressed.connect(_on_new_game_button_clicked)
	if controls_btn:
		controls_btn.pressed.connect(_on_controls_pressed)
		_setup_watch_intro_button()
	if settings_btn:
		settings_btn.pressed.connect(_on_settings_pressed)

	_setup_button_polish()
	_build_confirm_modal()
	_build_controls_modal()

	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb and eb.has_signal("game_state_changed") and not eb.game_state_changed.is_connected(_on_game_state_changed):
		eb.game_state_changed.connect(_on_game_state_changed)


func _setup_watch_intro_button() -> void:
	if not controls_btn or not controls_btn.get_parent():
		return
	var parent_vbox := controls_btn.get_parent()
	var idx: int = controls_btn.get_index()

	# Pair "Panduan Kontrol" + "Tonton Intro" cleanly side-by-side so Main Menu height stays compact!
	var row := HBoxContainer.new()
	row.name = "ControlsAndIntroRow"
	row.add_theme_constant_override("separation", 5)
	parent_vbox.add_child(row)
	parent_vbox.move_child(row, idx)

	parent_vbox.remove_child(controls_btn)
	controls_btn.text = "Kontrol"
	controls_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(controls_btn)

	watch_intro_btn = Button.new()
	watch_intro_btn.name = "WatchIntroButton"
	watch_intro_btn.text = "Tonton Intro"
	watch_intro_btn.custom_minimum_size = Vector2(0.0, 23.0)
	watch_intro_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	watch_intro_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	watch_intro_btn.add_theme_font_size_override("font_size", 8)
	watch_intro_btn.pressed.connect(_on_watch_intro_pressed)
	row.add_child(watch_intro_btn)


func _on_watch_intro_pressed() -> void:
	_play_ui_click(false)
	var intro_ui := IntroCutsceneUI.get_default()
	if not intro_ui:
		return
	visible = false
	if not intro_ui.intro_finished.is_connected(_on_replay_intro_finished_main_menu):
		intro_ui.intro_finished.connect(_on_replay_intro_finished_main_menu, CONNECT_ONE_SHOT)
	intro_ui.play_intro(_resolve_player(), true)


func _on_replay_intro_finished_main_menu(_was_skipped: bool) -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var gm := get_node_or_null("/root/GameManager")
	if gm and "current_state" in gm and int(gm.current_state) != 1:
		return
	visible = true
	_refresh_buttons()
	if watch_intro_btn and is_instance_valid(watch_intro_btn):
		watch_intro_btn.call_deferred("grab_focus")


func _setup_button_polish() -> void:
	var btns: Array[Button] = []
	for b in [continue_btn, new_game_btn, controls_btn, watch_intro_btn, settings_btn]:
		if b:
			btns.append(b)
	for b in btns:
		b.focus_entered.connect(_play_ui_hover)
		b.mouse_entered.connect(_play_ui_hover)


func _play_ui_hover() -> void:
	if not visible or not is_inside_tree():
		return
	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"ui_hover", 0.04)


func _play_ui_click(cancel: bool = false) -> void:
	if not is_inside_tree():
		return
	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"ui_cancel" if cancel else &"ui_confirm", 0.04)


func _build_confirm_modal() -> void:
	var theme_res := load("res://resources/ui/untidar_theme.tres") as Theme
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font

	_confirm_modal = ColorRect.new()
	_confirm_modal.name = "ConfirmNewGameModal"
	_confirm_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_confirm_modal.color = Color(0.02, 0.04, 0.09, 0.78)
	_confirm_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_modal.visible = false
	add_child(_confirm_modal)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	if theme_res:
		cc.theme = theme_res
	_confirm_modal.add_child(cc)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(286.0, 126.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.10, 0.18, 0.98)
	sb.border_color = Color(0.96, 0.78, 0.34, 0.96)
	sb.set_border_width_all(2)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 12.0
	sb.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", sb)
	cc.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var ttl := Label.new()
	ttl.text = "TIMPA SAVE LAMA?"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		ttl.add_theme_font_override("font", font_bold)
	ttl.add_theme_font_size_override("font_size", 10)
	ttl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	vbox.add_child(ttl)

	var desc := Label.new()
	desc.text = "Save petualangan sebelumnya sudah ditemukan.\nMulai baru akan menimpa progres lama. Lanjutkan?"
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		desc.add_theme_font_override("font", font_cmp)
	desc.add_theme_font_size_override("font_size", 8)
	desc.add_theme_color_override("font_color", Color(0.90, 0.94, 1.0))
	vbox.add_child(desc)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vbox.add_child(row)

	_confirm_yes_btn = Button.new()
	_confirm_yes_btn.name = "ConfirmNewGameYesButton"
	_confirm_yes_btn.text = "Ya, Mulai Baru"
	_confirm_yes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_yes_btn.custom_minimum_size = Vector2(0.0, 24.0)
	_confirm_yes_btn.add_theme_font_size_override("font_size", 8)
	_confirm_yes_btn.pressed.connect(_on_confirm_new_game_yes)
	row.add_child(_confirm_yes_btn)

	_confirm_no_btn = Button.new()
	_confirm_no_btn.name = "ConfirmNewGameNoButton"
	_confirm_no_btn.text = "Batal"
	_confirm_no_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_no_btn.custom_minimum_size = Vector2(0.0, 24.0)
	_confirm_no_btn.add_theme_font_size_override("font_size", 8)
	_confirm_no_btn.pressed.connect(_close_confirm_modal)
	row.add_child(_confirm_no_btn)


func _build_controls_modal() -> void:
	var theme_res := load("res://resources/ui/untidar_theme.tres") as Theme
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font

	_controls_modal = ColorRect.new()
	_controls_modal.name = "ControlsGuideModal"
	_controls_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_controls_modal.color = Color(0.02, 0.04, 0.09, 0.80)
	_controls_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	_controls_modal.visible = false
	add_child(_controls_modal)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	if theme_res:
		cc.theme = theme_res
	_controls_modal.add_child(cc)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(468.0, 246.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.10, 0.18, 0.98)
	sb.border_color = Color(0.90, 0.76, 0.36, 0.96)
	sb.set_border_width_all(2)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", sb)
	cc.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
	panel.add_child(vbox)

	var ttl := Label.new()
	ttl.text = "PANDUAN KONTROL PETUALANG UNTIDAR"
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ttl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		ttl.add_theme_font_override("font", font_bold)
	ttl.add_theme_font_size_override("font_size", 10)
	ttl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.40))
	vbox.add_child(ttl)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0.0, 1.0)
	div.color = Color(0.86, 0.72, 0.34, 0.55)
	vbox.add_child(div)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 14)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(cols)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.add_theme_constant_override("separation", 4)
	cols.add_child(left_col)

	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.add_theme_constant_override("separation", 4)
	cols.add_child(right_col)

	_add_control_header(left_col, "GERAK & PERTEMPURAN", font_bold)
	for entry in [
		["WASD / Panah", "Berjalan 8 Arah"],
		["Shift (Tahan)", "Lari Cepat (Sprint)"],
		["Spasi", "Dash (Kebal Sesaat / i-frame)"],
		["J / Klik Kiri", "Serangan Combo 3-Hit"],
		["L / Klik Kanan", "Heavy Cleave (Area Luas)"],
		["F (Tahan/Tap)", "Guard & Perfect Parry (Stun!)"],
		["R / V / 1 / 2", "4 Slot Active Skill Bebas"],
	]:
		_add_control_row(left_col, entry[0], entry[1], font_cmp)

	_add_control_header(right_col, "EKSPLORASI & MENU", font_bold)
	for entry in [
		["E", "Bicara / Masuk Pintu / Buka Peti"],
		["K / G", "Quick Potion HP / Stamina Tonic"],
		["I", "Tas Inventory & Equipment"],
		["T", "Skill Tree 8-Pohon & Socket [SWAP]"],
		["Q", "Daftar Quest & Progres"],
		["M", "Buka / Tutup Peta Penuh"],
		["ESC", "Jeda Game / Lewati Cutscene"],
	]:
		_add_control_row(right_col, entry[0], entry[1], font_cmp)

	_controls_close_btn = Button.new()
	_controls_close_btn.name = "CloseControlsButton"
	_controls_close_btn.text = "Tutup Panduan [ESC]"
	_controls_close_btn.custom_minimum_size = Vector2(150.0, 23.0)
	_controls_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_controls_close_btn.add_theme_font_size_override("font_size", 8)
	_controls_close_btn.pressed.connect(_close_controls_modal)
	vbox.add_child(_controls_close_btn)


func _add_control_header(parent: VBoxContainer, text_val: String, font_bold: Font) -> void:
	var h := Label.new()
	h.text = text_val
	h.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		h.add_theme_font_override("font", font_bold)
	h.add_theme_font_size_override("font_size", 8)
	h.add_theme_color_override("font_color", Color(0.56, 0.88, 1.0))
	parent.add_child(h)


func _add_control_row(parent: VBoxContainer, key_txt: String, desc_txt: String, font_cmp: Font) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var kl := Label.new()
	kl.text = "[%s]" % key_txt
	kl.custom_minimum_size = Vector2(84.0, 0.0)
	kl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		kl.add_theme_font_override("font", font_cmp)
	kl.add_theme_font_size_override("font_size", 8)
	kl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.46))
	row.add_child(kl)

	var dl := Label.new()
	dl.text = desc_txt
	dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		dl.add_theme_font_override("font", font_cmp)
	dl.add_theme_font_size_override("font_size", 8)
	dl.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	row.add_child(dl)
	parent.add_child(row)


func is_open() -> bool:
	return visible


func is_confirm_modal_open() -> bool:
	return _confirm_modal != null and _confirm_modal.visible


func is_controls_modal_open() -> bool:
	return _controls_modal != null and _controls_modal.visible


func open_menu() -> void:
	visible = true
	_anim_time = 0.0
	if _confirm_modal:
		_confirm_modal.visible = false
	if _controls_modal:
		_controls_modal.visible = false

	var pl := _resolve_player()
	if pl:
		pl.is_input_locked = true
		pl.velocity = Vector2.ZERO

	_activate_live_diorama()
	_refresh_buttons()
	call_deferred("_focus_primary_button")


func close_menu() -> void:
	visible = false
	if _confirm_modal:
		_confirm_modal.visible = false
	if _controls_modal:
		_controls_modal.visible = false
	_deactivate_live_diorama()
	var pl := _resolve_player()
	if pl and not pl.is_dead:
		pl.is_input_locked = false


func _focus_primary_button() -> void:
	if not visible:
		return
	if continue_btn and not continue_btn.disabled:
		continue_btn.grab_focus()
	elif new_game_btn:
		new_game_btn.grab_focus()


func _activate_live_diorama() -> void:
	var world := _resolve_world()
	if backdrop_rect:
		# Reveal live animated Kampus Tuguran diorama whenever mounted inside a WorldBase!
		backdrop_rect.visible = (world == null)

	if world and _hidden_hud_nodes.is_empty():
		for node_path in ["HUD/GameplayHUD", "TouchControls"]:
			var cl := world.get_node_or_null(node_path) as CanvasLayer
			if cl and cl.visible:
				cl.visible = false
				_hidden_hud_nodes.append(cl)
		var zone_lbl := world.get_node_or_null("HUD/ZoneLabel") as CanvasItem
		if zone_lbl:
			zone_lbl.visible = false

	# Gently showcase iconic Rektorat & Taman Utara Fountain Plaza on Kampus Tuguran! (Idempotent)
	if not _showcase_active:
		var pl := _resolve_player()
		if pl and pl.camera and world and world.map_bounds.size.x >= 1200.0:
			_saved_cam_top_level = pl.camera.top_level
			_saved_cam_pos = pl.camera.position
			_saved_cam_smoothing = pl.camera.position_smoothing_enabled
			pl.camera.top_level = true
			pl.camera.position_smoothing_enabled = false
			pl.camera.global_position = Vector2(760.0, 505.0)
			_showcase_active = true


func _deactivate_live_diorama() -> void:
	for cl in _hidden_hud_nodes:
		if cl and is_instance_valid(cl):
			cl.visible = true
	_hidden_hud_nodes.clear()

	if _showcase_active:
		var pl := _resolve_player()
		if pl and pl.camera:
			pl.camera.top_level = _saved_cam_top_level
			pl.camera.position = _saved_cam_pos
			pl.camera.position_smoothing_enabled = _saved_cam_smoothing
		_showcase_active = false


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta

	# Gentle floating animation on TitleBanner
	if title_banner:
		if not _title_base_captured:
			_title_base_y = title_banner.position.y
			_title_base_captured = true
		title_banner.position.y = _title_base_y + sin(_anim_time * 2.1) * 2.6

	# Serene live camera showcase drift across Taman Utara Fountain & Rektorat Plaza
	if _showcase_active:
		var pl := _resolve_player()
		if pl and pl.camera:
			var center := Vector2(760.0, 505.0)
			var drift := Vector2(sin(_anim_time * 0.28) * 64.0, cos(_anim_time * 0.22) * 24.0)
			pl.camera.global_position = center + drift


func _refresh_buttons() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var has_save: bool = dm != null and dm.has_method("has_save_file") and dm.has_save_file()
	if continue_btn:
		continue_btn.disabled = not has_save

	if status_label:
		if has_save and dm.has_method("get_save_summary"):
			var info: Dictionary = dm.get_save_summary()
			if bool(info.get("exists", false)):
				status_label.text = "Save: Lv.%d • Rank %s • %d Koin • %s" % [
					int(info.get("level", 1)),
					str(info.get("guild_rank", "E")),
					int(info.get("gold", 0)),
					str(info.get("zone_name", "Kampus Tuguran")),
				]
				status_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56))
			else:
				status_label.text = "Save ditemukan — siap melanjutkan."
				status_label.add_theme_color_override("font_color", Color(0.68, 0.96, 0.72))
		else:
			status_label.text = "Belum ada save — mulai petualangan barumu!"
			status_label.add_theme_color_override("font_color", Color(0.76, 0.86, 0.98))


func _on_game_state_changed(_prev_state: int, new_state: int) -> void:
	if new_state == 1: # GameState.MAIN_MENU
		open_menu()
	elif visible and new_state == 2: # GameState.PLAYING
		close_menu()


func _on_new_game_button_clicked() -> void:
	_play_ui_click(false)
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var has_save: bool = dm != null and dm.has_method("has_save_file") and dm.has_save_file()
	if has_save and _confirm_modal:
		_confirm_modal.visible = true
		if _confirm_no_btn:
			_confirm_no_btn.grab_focus()
		return
	_open_customizer_or_start_new_game()


func _on_confirm_new_game_yes() -> void:
	_play_ui_click(false)
	if _confirm_modal:
		_confirm_modal.visible = false
	_open_customizer_or_start_new_game()


func _open_customizer_or_start_new_game() -> void:
	var cust := CharacterCustomizerUI.get_default()
	if cust and cust.has_method("open_for_new_game"):
		cust.open_for_new_game(Callable(self, "_on_new_game_pressed"))
		return
	_on_new_game_pressed()


func _close_confirm_modal() -> void:
	_play_ui_click(true)
	if _confirm_modal:
		_confirm_modal.visible = false
	if new_game_btn:
		new_game_btn.grab_focus()


func _on_controls_pressed() -> void:
	_play_ui_click(false)
	if _controls_modal:
		_controls_modal.visible = true
		if _controls_close_btn:
			_controls_close_btn.grab_focus()


func _close_controls_modal() -> void:
	_play_ui_click(true)
	if _controls_modal:
		_controls_modal.visible = false
	if controls_btn:
		controls_btn.grab_focus()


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

	# Trigger 1-time New Game 5-Act Intro Cutscene -> Pak Budi onboarding dialogue after a brief beat
	# (Preserves 0.35s delay so runtime_validation_phase_7.gd sees clean immediate PLAYING unlock!)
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

	dm.mark_intro_seen(true)
	var pl := _resolve_player()
	var intro_ui := IntroCutsceneUI.get_default()
	if intro_ui and not intro_ui.is_open():
		if not intro_ui.intro_finished.is_connected(_on_new_game_intro_cutscene_finished):
			intro_ui.intro_finished.connect(_on_new_game_intro_cutscene_finished, CONNECT_ONE_SHOT)
		intro_ui.play_intro(pl, false)
		return

	_open_pak_budi_welcome_dialogue()


func _on_new_game_intro_cutscene_finished(_was_skipped: bool) -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var gm := get_node_or_null("/root/GameManager")
	if gm and "current_state" in gm and int(gm.current_state) != 2:
		return
	_open_pak_budi_welcome_dialogue()


func _open_pak_budi_welcome_dialogue() -> void:
	var diag_ui := DialogueUI.get_default()
	if not diag_ui or diag_ui.is_dialogue_open():
		return
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var pl := _resolve_player()
	var hero_name: String = "Petualang"
	if dm and dm.has_method("get_character_appearance"):
		var app: Dictionary = dm.get_character_appearance()
		var pn: String = str(app.get("player_name", "")).strip_edges()
		if not pn.is_empty():
			hero_name = pn
	var intro := DialogueData.new()
	intro.dialogue_id = &"new_game_onboarding_intro"
	intro.speaker_name = "Pak Budi (Satpam Gerbang UNTIDAR)"
	intro.lines = [
		"Weh, %s! Akhirnya nongol juga di kampus—semester berapa sekarang, Bang? Hehe, bercanda! Tapi gawat, retakan monster muncul di sekitar kampus! Aku titipkan bekal awalmu: 2x Ramuan Pemulih [K] & 30 Koin!" % hero_name,
		"Buka kekuatan Sistem barumu lewat Skill Tree [T] (bebas taruh SP di 8 pohon!), lalu coba latihan di Arena Training seberang jalan sebelum menemui Prof. Untidar di Rektorat — Ruang Guild.",
		"Saat sudah siap berpetualang lebih jauh, jelajahi Zona Gerbang Dungeon (kanan-atas) dan Lembah Tidar (kanan-bawah)! Tekan [M] kapan saja untuk Peta Penuh."
	]
	diag_ui.open_dialogue(intro, pl)


func _on_continue_pressed() -> void:
	_play_ui_click(false)
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("unlock_audio"):
		audio_mgr.unlock_audio()
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("load_and_transition"):
		close_menu()
		continue_requested.emit()
		dm.load_and_transition()


func _on_settings_pressed() -> void:
	_play_ui_click(false)
	settings_requested.emit()


func _input(event: InputEvent) -> void:
	if not visible or IntroCutsceneUI.is_any_open():
		return
	var cust := CharacterCustomizerUI.get_default()
	if cust and cust.is_open():
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if _confirm_modal and _confirm_modal.visible:
			_close_confirm_modal()
			get_viewport().set_input_as_handled()
		elif _controls_modal and _controls_modal.visible:
			_close_controls_modal()
			get_viewport().set_input_as_handled()


func _resolve_player() -> Player:
	if target_player and is_instance_valid(target_player):
		return target_player
	if is_inside_tree():
		var players := get_tree().get_nodes_in_group(&"player")
		if not players.is_empty():
			target_player = players[0] as Player
			return target_player
	return null


func _resolve_world() -> WorldBase:
	var n: Node = get_parent()
	while n:
		if n is WorldBase:
			return n as WorldBase
		n = n.get_parent()
	return null
