class_name SettingsMenuUI
extends CanvasLayer

## SettingsMenuUI.gd
## Audio settings modal (Master, BGM, SFX volume sliders) persisting via DataManager.
## Works during pause (PROCESS_MODE_ALWAYS) with keyboard, mouse, and touchscreen.

signal opened
signal closed

@onready var master_slider: HSlider = %MasterSlider
@onready var master_value_label: Label = %MasterValueLabel
@onready var bgm_slider: HSlider = %BgmSlider
@onready var bgm_value_label: Label = %BgmValueLabel
@onready var sfx_slider: HSlider = %SfxSlider
@onready var sfx_value_label: Label = %SfxValueLabel
@onready var close_btn: Button = %CloseSettingsButton

var _time_mode_btn: Button = null
var _weather_mode_btn: Button = null
var _aura_toggle_btn: Button = null
var _render_mode_btn: Button = null
var _is_open: bool = false


func _ready() -> void:
	layer = 29
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

	if master_slider:
		master_slider.value_changed.connect(_on_master_changed)
	if bgm_slider:
		bgm_slider.value_changed.connect(_on_bgm_changed)
	if sfx_slider:
		sfx_slider.value_changed.connect(_on_sfx_changed)
	if close_btn:
		close_btn.pressed.connect(close_menu)

	_setup_time_mode_row()
	_sync_from_audio_manager()


func _setup_time_mode_row() -> void:
	var vbox := close_btn.get_parent() as VBoxContainer if close_btn else null
	if not vbox:
		return
	var panel := get_node_or_null("CenterContainer/Panel") as PanelContainer
	if panel:
		panel.custom_minimum_size = Vector2(304.0, 286.0)
	var title := vbox.get_node_or_null("Title") as Label
	if title:
		title.text = "PENGATURAN GAME"

	var row := HBoxContainer.new()
	row.name = "TimeModeRow"
	row.add_theme_constant_override("separation", 8)

	var lbl := Label.new()
	lbl.text = "Waktu"
	lbl.custom_minimum_size = Vector2(56.0, 0.0)
	lbl.add_theme_font_size_override("font_size", 8)
	row.add_child(lbl)

	_time_mode_btn = Button.new()
	_time_mode_btn.name = "TimeModeButton"
	_time_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_time_mode_btn.custom_minimum_size = Vector2(0.0, 22.0)
	_time_mode_btn.add_theme_font_size_override("font_size", 8)
	_time_mode_btn.pressed.connect(_on_time_mode_pressed)
	row.add_child(_time_mode_btn)

	vbox.add_child(row)
	vbox.move_child(row, close_btn.get_index())

	# Weather Mode Row (Wave 18)
	var w_row := HBoxContainer.new()
	w_row.name = "WeatherModeRow"
	w_row.add_theme_constant_override("separation", 8)

	var w_lbl := Label.new()
	w_lbl.text = "Cuaca"
	w_lbl.custom_minimum_size = Vector2(56.0, 0.0)
	w_lbl.add_theme_font_size_override("font_size", 8)
	w_row.add_child(w_lbl)

	_weather_mode_btn = Button.new()
	_weather_mode_btn.name = "WeatherModeButton"
	_weather_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_weather_mode_btn.custom_minimum_size = Vector2(0.0, 22.0)
	_weather_mode_btn.add_theme_font_size_override("font_size", 8)
	_weather_mode_btn.pressed.connect(_on_weather_mode_pressed)
	w_row.add_child(_weather_mode_btn)

	vbox.add_child(w_row)
	vbox.move_child(w_row, close_btn.get_index())

	# Visual Aura Toggle Row (Wave 18)
	var a_row := HBoxContainer.new()
	a_row.name = "AuraToggleRow"
	a_row.add_theme_constant_override("separation", 8)

	var a_lbl := Label.new()
	a_lbl.text = "Aura"
	a_lbl.custom_minimum_size = Vector2(56.0, 0.0)
	a_lbl.add_theme_font_size_override("font_size", 8)
	a_row.add_child(a_lbl)

	_aura_toggle_btn = Button.new()
	_aura_toggle_btn.name = "AuraToggleButton"
	_aura_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aura_toggle_btn.custom_minimum_size = Vector2(0.0, 22.0)
	_aura_toggle_btn.add_theme_font_size_override("font_size", 8)
	_aura_toggle_btn.pressed.connect(_on_aura_toggle_pressed)
	a_row.add_child(_aura_toggle_btn)

	vbox.add_child(a_row)
	vbox.move_child(a_row, close_btn.get_index())

	# World Render Mode Toggle Row (Wave 20: 2.5D 360° vs 2D Classic)
	var r_row := HBoxContainer.new()
	r_row.name = "RenderModeRow"
	r_row.add_theme_constant_override("separation", 8)

	var r_lbl := Label.new()
	r_lbl.text = "Dunia"
	r_lbl.custom_minimum_size = Vector2(56.0, 0.0)
	r_lbl.add_theme_font_size_override("font_size", 8)
	r_row.add_child(r_lbl)

	_render_mode_btn = Button.new()
	_render_mode_btn.name = "RenderModeButton"
	_render_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_render_mode_btn.custom_minimum_size = Vector2(0.0, 22.0)
	_render_mode_btn.add_theme_font_size_override("font_size", 8)
	_render_mode_btn.pressed.connect(_on_render_mode_pressed)
	r_row.add_child(_render_mode_btn)

	vbox.add_child(r_row)
	vbox.move_child(r_row, close_btn.get_index())

	_refresh_time_mode_button()
	_refresh_weather_mode_button()
	_refresh_aura_toggle_button()
	_refresh_render_mode_button()


func _on_render_mode_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"ui_click", 0.04)
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("toggle_world_render_mode"):
		dm.toggle_world_render_mode()
		_refresh_render_mode_button()


func _refresh_render_mode_button() -> void:
	if not _render_mode_btn:
		return
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var mode_lbl: String = dm.get_world_render_mode_label() if (dm and dm.has_method("get_world_render_mode_label")) else "2.5D Putar 360°"
	_render_mode_btn.text = "Mode Dunia: %s" % mode_lbl


func _on_weather_mode_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"ui_click", 0.04)
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("cycle_weather_mode"):
		dm.cycle_weather_mode()
		_refresh_weather_mode_button()


func _refresh_weather_mode_button() -> void:
	if not _weather_mode_btn:
		return
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var lbl: String = dm.get_weather_mode_label() if (dm and dm.has_method("get_weather_mode_label")) else "Otomatis"
	_weather_mode_btn.text = "Cuaca: %s" % lbl


func _on_aura_toggle_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"ui_click", 0.04)
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("toggle_aura_enabled"):
		dm.toggle_aura_enabled()
		_refresh_aura_toggle_button()


func _refresh_aura_toggle_button() -> void:
	if not _aura_toggle_btn:
		return
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var on: bool = bool(dm.aura_enabled) if (dm and "aura_enabled" in dm) else true
	_aura_toggle_btn.text = "Aura Visual: %s" % ("ON" if on else "OFF")


func _on_time_mode_pressed() -> void:
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"ui_click", 0.04)
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("cycle_time_mode"):
		dm.cycle_time_mode()
		_refresh_time_mode_button()


func _refresh_time_mode_button() -> void:
	if not _time_mode_btn:
		return
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var mode_lbl: String = dm.get_time_mode_label() if (dm and dm.has_method("get_time_mode_label")) else "Otomatis"
	_time_mode_btn.text = "Mode Waktu: %s" % mode_lbl


func is_open() -> bool:
	return _is_open


func open_menu() -> void:
	_is_open = true
	visible = true
	_sync_from_audio_manager()
	if close_btn:
		close_btn.call_deferred("grab_focus")
	opened.emit()


func close_menu() -> void:
	if not _is_open:
		return
	_is_open = false
	visible = false
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("save_settings"):
		dm.save_settings()
	closed.emit()


func _sync_from_audio_manager() -> void:
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	var m_vol: float = 1.0
	var b_vol: float = 1.0
	var s_vol: float = 1.0
	if audio_mgr and audio_mgr.has_method("get_audio_settings"):
		var s: Dictionary = audio_mgr.get_audio_settings()
		m_vol = float(s.get("master", 1.0))
		b_vol = float(s.get("bgm", 1.0))
		s_vol = float(s.get("sfx", 1.0))

	if master_slider:
		master_slider.set_value_no_signal(m_vol * 100.0)
	if bgm_slider:
		bgm_slider.set_value_no_signal(b_vol * 100.0)
	if sfx_slider:
		sfx_slider.set_value_no_signal(s_vol * 100.0)
	_refresh_labels(m_vol, b_vol, s_vol)
	_refresh_time_mode_button()
	_refresh_weather_mode_button()
	_refresh_aura_toggle_button()
	_refresh_render_mode_button()


func _refresh_labels(m_vol: float, b_vol: float, s_vol: float) -> void:
	if master_value_label:
		master_value_label.text = "%d%%" % int(round(m_vol * 100.0))
	if bgm_value_label:
		bgm_value_label.text = "%d%%" % int(round(b_vol * 100.0))
	if sfx_value_label:
		sfx_value_label.text = "%d%%" % int(round(s_vol * 100.0))


func _on_master_changed(val: float) -> void:
	var ratio: float = clampf(val / 100.0, 0.0, 1.0)
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("set_master_volume"):
		audio_mgr.set_master_volume(ratio)
	if master_value_label:
		master_value_label.text = "%d%%" % int(round(val))


func _on_bgm_changed(val: float) -> void:
	var ratio: float = clampf(val / 100.0, 0.0, 1.0)
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("set_bgm_volume"):
		audio_mgr.set_bgm_volume(ratio)
	if bgm_value_label:
		bgm_value_label.text = "%d%%" % int(round(val))


func _on_sfx_changed(val: float) -> void:
	var ratio: float = clampf(val / 100.0, 0.0, 1.0)
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("set_sfx_volume"):
		audio_mgr.set_sfx_volume(ratio)
	if sfx_value_label:
		sfx_value_label.text = "%d%%" % int(round(val))


func _unhandled_input(event: InputEvent) -> void:
	if not _is_open:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close_menu()
		get_viewport().set_input_as_handled()
