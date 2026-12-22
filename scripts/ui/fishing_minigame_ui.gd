class_name FishingMiniGameUI
extends CanvasLayer

## FishingMiniGameUI.gd
## Crisp pixel-art horizontal Timing Bar fishing mini-game (640x360, Web & Android friendly).
## Cursor sweeps back and forth over Green (Success) & center Gold (Perfect Catch!) zones.
## Press [Space] / [E] / Click or big touch button [TARIK!] to reel in!

signal fishing_started(zone_tier: StringName)
signal fishing_finished(result: StringName, caught_item_id: StringName)

const BAR_WIDTH: float = 220.0
const BAR_HEIGHT: float = 16.0
const GREEN_MIN: float = 0.28
const GREEN_MAX: float = 0.72
const GOLD_MIN: float = 0.44
const GOLD_MAX: float = 0.56

var _target_player: Player = null
var _zone_tier: StringName = &"river"
var _is_playing: bool = false
var _cursor_pos: float = 0.0 # 0.0 .. 1.0
var _cursor_dir: float = 1.0
var _cursor_speed: float = 1.35

var _title_lbl: Label = null
var _status_lbl: Label = null
var _cursor_rect: ColorRect = null
var _reel_btn: Button = null
var _font_bold: Font = null
var _font_cmp: Font = null

static var instance: FishingMiniGameUI = null


static func is_any_open() -> bool:
	return instance != null and is_instance_valid(instance) and instance.visible


func _enter_tree() -> void:
	instance = self
	add_to_group(&"fishing_ui")


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	layer = 33
	visible = false
	_font_bold = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	_font_cmp = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	_build_ui()


func _build_ui() -> void:
	var catcher := Control.new()
	catcher.name = "ClickCatcher"
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	catcher.gui_input.connect(func(ev: InputEvent) -> void:
		if _is_playing and ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			attempt_reel()
	)
	add_child(catcher)

	var panel := PanelContainer.new()
	panel.name = "FishingPanel"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -152.0
	panel.offset_right = 152.0
	panel.offset_top = -112.0
	panel.offset_bottom = -14.0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.055, 0.095, 0.175, 0.96)
	psb.border_color = Color(0.42, 0.86, 1.0, 0.96)
	psb.set_border_width_all(2)
	psb.content_margin_left = 10.0
	psb.content_margin_right = 10.0
	psb.content_margin_top = 7.0
	psb.content_margin_bottom = 7.0
	panel.add_theme_stylebox_override("panel", psb)
	catcher.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)

	_title_lbl = Label.new()
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_title_lbl.add_theme_font_override("font", _font_bold)
	_title_lbl.add_theme_font_size_override("font_size", 8)
	_title_lbl.add_theme_color_override("font_color", Color(0.56, 0.94, 1.0))
	_title_lbl.text = "MEMANCING — TEKAN [SPASI] / [E] / TARIK!"
	vb.add_child(_title_lbl)

	# Horizontal Timing Bar
	var bar_center := CenterContainer.new()
	vb.add_child(bar_center)

	var bar_bg := Control.new()
	bar_bg.name = "TimingBar"
	bar_bg.custom_minimum_size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_center.add_child(bar_bg)

	var track := ColorRect.new()
	track.size = Vector2(BAR_WIDTH, BAR_HEIGHT)
	track.color = Color(0.10, 0.14, 0.24, 1.0)
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(track)

	var green_zone := ColorRect.new()
	green_zone.position = Vector2(BAR_WIDTH * GREEN_MIN, 2.0)
	green_zone.size = Vector2(BAR_WIDTH * (GREEN_MAX - GREEN_MIN), BAR_HEIGHT - 4.0)
	green_zone.color = Color(0.24, 0.78, 0.44, 0.92)
	green_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(green_zone)

	var gold_zone := ColorRect.new()
	gold_zone.position = Vector2(BAR_WIDTH * GOLD_MIN, 1.0)
	gold_zone.size = Vector2(BAR_WIDTH * (GOLD_MAX - GOLD_MIN), BAR_HEIGHT - 2.0)
	gold_zone.color = Color(1.0, 0.86, 0.26, 0.98)
	gold_zone.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(gold_zone)

	_cursor_rect = ColorRect.new()
	_cursor_rect.name = "Cursor"
	_cursor_rect.size = Vector2(5.0, BAR_HEIGHT + 4.0)
	_cursor_rect.position = Vector2(0.0, -2.0)
	_cursor_rect.color = Color(1.0, 1.0, 1.0, 1.0)
	_cursor_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.add_child(_cursor_rect)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 8)
	vb.add_child(btn_row)

	_reel_btn = Button.new()
	_reel_btn.name = "ReelButton"
	_reel_btn.focus_mode = Control.FOCUS_NONE
	_reel_btn.custom_minimum_size = Vector2(124, 24)
	if _font_bold:
		_reel_btn.add_theme_font_override("font", _font_bold)
	_reel_btn.add_theme_font_size_override("font_size", 8)
	_reel_btn.text = "TARIK KAIL! [Spasi]"
	_reel_btn.pressed.connect(attempt_reel)
	btn_row.add_child(_reel_btn)

	var cancel_btn := Button.new()
	cancel_btn.name = "CancelFishBtn"
	cancel_btn.focus_mode = Control.FOCUS_NONE
	cancel_btn.custom_minimum_size = Vector2(56, 24)
	if _font_cmp:
		cancel_btn.add_theme_font_override("font", _font_cmp)
	cancel_btn.add_theme_font_size_override("font_size", 8)
	cancel_btn.text = "Batal"
	cancel_btn.pressed.connect(cancel_fishing)
	btn_row.add_child(cancel_btn)

	_status_lbl = Label.new()
	_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_status_lbl.add_theme_font_override("font", _font_cmp)
	_status_lbl.add_theme_font_size_override("font_size", 8)
	_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0))
	_status_lbl.text = "Hijau = Berhasil • Emas Tengah = PERFECT CATCH!"
	vb.add_child(_status_lbl)


func start_fishing(player: Player, zone_tier: StringName = &"river", spot_title: String = "Memancing") -> void:
	_target_player = player
	if not _target_player and is_inside_tree():
		var pls := get_tree().get_nodes_in_group(&"player")
		if not pls.is_empty():
			_target_player = pls[0] as Player
	if _target_player and is_instance_valid(_target_player):
		_target_player.lock_gameplay_input(true)
	_zone_tier = zone_tier
	_cursor_pos = 0.06
	_cursor_dir = 1.0
	_cursor_speed = 1.48 if zone_tier == &"oasis" else (1.35 if zone_tier == &"forest" else 1.22)
	_is_playing = true
	if _title_lbl:
		_title_lbl.text = "%s — TEKAN [SPASI] / TARIK!" % spot_title.to_upper()
	if _status_lbl:
		_status_lbl.text = "Hijau = Berhasil • Emas Tengah = PERFECT CATCH!"
	visible = true
	fishing_started.emit(zone_tier)


func cancel_fishing() -> void:
	_is_playing = false
	visible = false
	if _target_player and is_instance_valid(_target_player):
		_target_player.unlock_gameplay_input(0.14)
	fishing_finished.emit(&"cancelled", &"")


func _process(delta: float) -> void:
	if not visible or not _is_playing:
		return
	_cursor_pos += _cursor_dir * _cursor_speed * delta
	if _cursor_pos >= 1.0:
		_cursor_pos = 1.0
		_cursor_dir = -1.0
	elif _cursor_pos <= 0.0:
		_cursor_pos = 0.0
		_cursor_dir = 1.0
	if _cursor_rect:
		_cursor_rect.position.x = clampf(_cursor_pos * (BAR_WIDTH - 5.0), 0.0, BAR_WIDTH - 5.0)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _is_playing:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		cancel_fishing()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("dodge") or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		attempt_reel()
		get_viewport().set_input_as_handled()


func attempt_reel(forced_cursor: float = -1.0) -> Dictionary:
	if not _is_playing:
		return {"result": &"inactive", "item_id": &""}
	var pos_val: float = _cursor_pos if forced_cursor < 0.0 else clampf(forced_cursor, 0.0, 1.0)
	_is_playing = false

	var result_kind: StringName = &"miss"
	if pos_val >= GOLD_MIN and pos_val <= GOLD_MAX:
		result_kind = &"perfect"
	elif pos_val >= GREEN_MIN and pos_val <= GREEN_MAX:
		result_kind = &"catch"

	var caught_id: StringName = &""
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	var toast_pos: Vector2 = _target_player.global_position + Vector2(0.0, -28.0) if (_target_player and is_instance_valid(_target_player)) else Vector2(320.0, 140.0)

	if result_kind == &"miss":
		if am and am.has_method("play_sfx_by_id"):
			am.play_sfx_by_id(&"fishing_splash", 0.12)
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("Ikan terlepas! Coba lagi...", toast_pos, Color(0.86, 0.72, 0.62))
	else:
		caught_id = _roll_catch_item(result_kind == &"perfect", _zone_tier)
		var inv: InventoryManager = _target_player.inventory_manager if (_target_player and _target_player.inventory_manager) else InventoryManager.get_default()
		var item_res: ItemData = dm.resolve_item_resource(caught_id) as ItemData if (dm and dm.has_method("resolve_item_resource")) else null
		if item_res and inv:
			if inv.can_fit_item(item_res, 1):
				inv.add_item(item_res, 1)
			else:
				if eb and eb.has_signal("show_floating_text"):
					eb.show_floating_text.emit("Tas penuh! Kosongkan 1 slot dulu.", toast_pos, Color(1.0, 0.54, 0.44))
		if dm and dm.has_method("record_fish_caught"):
			dm.record_fish_caught()
		if am and am.has_method("play_sfx_by_id"):
			am.play_sfx_by_id(&"fishing_splash", 0.05)
			if result_kind == &"perfect":
				am.play_sfx_by_id(&"level_up", 0.03)
		if eb and eb.has_signal("show_floating_text") and item_res:
			var prefix: String = "★ PERFECT CATCH: " if result_kind == &"perfect" else "Tangkapan: "
			var col: Color = Color(1.0, 0.88, 0.30) if result_kind == &"perfect" else Color(0.54, 0.96, 1.0)
			eb.show_floating_text.emit("%s%s!" % [prefix, item_res.item_name], toast_pos, col)

	visible = false
	if _target_player and is_instance_valid(_target_player):
		_target_player.unlock_gameplay_input(0.14)
	fishing_finished.emit(result_kind, caught_id)
	return {"result": result_kind, "item_id": caught_id}


func _roll_catch_item(is_perfect: bool, tier: StringName) -> StringName:
	var r: float = randf()
	if is_perfect:
		if tier == &"oasis":
			if r < 0.25:
				return &"oridecon_shard"
			if r < 0.50:
				return &"sunken_pouch"
			return &"golden_koi"
		if tier == &"forest":
			if r < 0.25:
				return &"elunium_shard"
			if r < 0.55:
				return &"sunken_pouch"
			return &"golden_koi"
		if r < 0.14:
			return &"egg_poring"
		if r < 0.52:
			return &"golden_koi"
		if r < 0.82:
			return &"sunken_pouch"
		return &"crystal_trout"
	else:
		if r < 0.42:
			return &"river_carp"
		if r < 0.72:
			return &"crystal_trout"
		if r < 0.84:
			return &"sunken_pouch"
		if r < 0.92:
			return &"golden_koi"
		return &"old_boot"
