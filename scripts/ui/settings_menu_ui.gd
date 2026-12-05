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

	_sync_from_audio_manager()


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
