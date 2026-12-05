class_name CharacterCustomizerUI
extends CanvasLayer

## CharacterCustomizerUI.gd
## Crisp 640x360 pixel-art Modular Character Customization UI for Petualang Untidar.
## Features live animated 4-direction character preview using ModularVisuals palette recolor,
## optional adventurer name input, skin tone, anime hair color, and UNTIDAR jacket swatches.
## Accessible both on New Game (with fast "Langsung Mulai" bypass) and in-game via WardrobeMirror.

signal customizer_closed(confirmed: bool)
signal appearance_saved(profile: Dictionary)

static var instance: CharacterCustomizerUI = null

const DIR_KEYS: Array[StringName] = [&"down", &"left", &"right", &"up"]
const DIR_LABELS: Array[String] = ["Bawah", "Kiri", "Kanan", "Atas"]
const DIR_BASE_FRAMES: Dictionary = {
	&"down": 0,
	&"up": 4,
	&"right": 8,
	&"left": 12,
}

var _panel_root: PanelContainer = null
var _title_label: Label = null
var _name_input: LineEdit = null
var _preview_name_label: Label = null
var _preview_vis: ModularVisuals = null
var _dir_buttons: Array[Button] = []
var _skin_buttons: Array[Button] = []
var _hair_buttons: Array[Button] = []
var _outfit_buttons: Array[Button] = []
var _btn_quick_or_reset: Button = null
var _btn_confirm: Button = null
var _btn_cancel: Button = null

var _draft_profile: Dictionary = {
	"player_name": "Petualang",
	"skin_preset": 0,
	"hair_color_preset": 0,
	"outfit_color_preset": 0,
}
var _preview_dir_idx: int = 0
var _preview_anim_timer: float = 0.0
var _preview_walk_step: int = 0

var _is_new_game_mode: bool = false
var _new_game_callback: Callable = Callable()
var _target_player: Player = null


func _enter_tree() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


static func get_default() -> CharacterCustomizerUI:
	return instance


func _ready() -> void:
	layer = 32
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"customizer_ui")
	_build_ui()
	visible = false


func is_open() -> bool:
	return visible


func open_for_new_game(on_start_callback: Callable) -> void:
	_is_new_game_mode = true
	_new_game_callback = on_start_callback
	_target_player = _resolve_player()
	_load_current_profile()
	_configure_mode_buttons()
	_show_panel()


func open_for_in_game(player: Player = null) -> void:
	_is_new_game_mode = false
	_new_game_callback = Callable()
	_target_player = player if player else _resolve_player()
	_load_current_profile()
	_configure_mode_buttons()
	_show_panel()


func close_customizer(confirmed: bool = false) -> void:
	if not visible:
		return
	visible = false
	if not _is_new_game_mode:
		var pl := _target_player if (_target_player and is_instance_valid(_target_player)) else _resolve_player()
		if pl and not pl.is_dead:
			pl.unlock_gameplay_input(0.18)
	customizer_closed.emit(confirmed)


func _show_panel() -> void:
	visible = true
	_preview_dir_idx = 0
	_preview_walk_step = 0
	_preview_anim_timer = 0.0
	if _target_player and is_instance_valid(_target_player):
		_target_player.lock_gameplay_input(true)
	_sync_controls_from_draft()
	_apply_draft_to_preview()
	if _btn_confirm:
		_btn_confirm.call_deferred("grab_focus")


func _load_current_profile() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("get_character_appearance"):
		_draft_profile = dm.get_character_appearance()
	else:
		_draft_profile = {
			"player_name": "Petualang",
			"skin_preset": 0,
			"hair_color_preset": 0,
			"outfit_color_preset": 0,
		}


func _configure_mode_buttons() -> void:
	if _title_label:
		_title_label.text = "BUAT KARAKTER PETUALANG" if _is_new_game_mode else "CERMIN PENAMPILAN GUILD"
	if _btn_quick_or_reset:
		_btn_quick_or_reset.text = "Langsung Mulai" if _is_new_game_mode else "Reset Default"
	if _btn_confirm:
		_btn_confirm.text = "Simpan & Mulai" if _is_new_game_mode else "Simpan Gaya"
	if _btn_cancel:
		_btn_cancel.text = "Kembali" if _is_new_game_mode else "Tutup [ESC]"


func _build_ui() -> void:
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	var font_reg := load("res://assets/fonts/untidar_pixel.ttf") as Font
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font

	# Dimmed fullscreen scrim
	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.03, 0.05, 0.10, 0.78)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.add_child(center)

	_panel_root = PanelContainer.new()
	_panel_root.name = "CustomizerPanel"
	_panel_root.custom_minimum_size = Vector2(520.0, 292.0)
	_panel_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.10, 0.17, 0.98)
	sb.border_color = Color(0.95, 0.78, 0.28, 0.96)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	_panel_root.add_theme_stylebox_override("panel", sb)
	center.add_child(_panel_root)

	var outer_vb := VBoxContainer.new()
	outer_vb.add_theme_constant_override("separation", 8)
	_panel_root.add_child(outer_vb)

	# Header
	_title_label = Label.new()
	_title_label.text = "KUSTOMISASI KARAKTER"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		_title_label.add_theme_font_override("font", font_bold)
	_title_label.add_theme_font_size_override("font_size", 11)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.44))
	outer_vb.add_child(_title_label)

	# Body 2-column split: Live Preview (Left) | Controls (Right)
	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 12)
	outer_vb.add_child(body_hb)

	# --- LEFT: LIVE ANIMATED PREVIEW ---
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(174.0, 0.0)
	left_vb.add_theme_constant_override("separation", 6)
	body_hb.add_child(left_vb)

	var stage := PanelContainer.new()
	stage.custom_minimum_size = Vector2(174.0, 174.0)
	var stage_sb := StyleBoxFlat.new()
	stage_sb.bg_color = Color(0.05, 0.08, 0.14, 1.0)
	stage_sb.border_color = Color(0.36, 0.48, 0.68, 0.90)
	stage_sb.set_border_width_all(1)
	stage_sb.set_corner_radius_all(2)
	stage.add_theme_stylebox_override("panel", stage_sb)
	left_vb.add_child(stage)

	var stage_ctrl := Control.new()
	stage_ctrl.custom_minimum_size = Vector2(172.0, 172.0)
	stage_ctrl.clip_contents = true
	stage.add_child(stage_ctrl)

	# Subtle pedestal shadow under character
	var ped := ColorRect.new()
	ped.position = Vector2(56.0, 122.0)
	ped.size = Vector2(60.0, 14.0)
	ped.color = Color(0.14, 0.22, 0.36, 0.65)
	stage_ctrl.add_child(ped)

	# Live ModularVisuals preview rig (pixel-crisp 3.5x zoom!)
	_preview_vis = _create_preview_modular_rig()
	_preview_vis.position = Vector2(86.0, 86.0)
	_preview_vis.scale = Vector2(3.5, 3.5)
	stage_ctrl.add_child(_preview_vis)

	_preview_name_label = Label.new()
	_preview_name_label.text = "Petualang"
	_preview_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_name_label.position = Vector2(6.0, 144.0)
	_preview_name_label.custom_minimum_size = Vector2(160.0, 18.0)
	_preview_name_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		_preview_name_label.add_theme_font_override("font", font_bold)
	_preview_name_label.add_theme_font_size_override("font_size", 9)
	_preview_name_label.add_theme_color_override("font_color", Color(0.92, 0.96, 1.0))
	stage_ctrl.add_child(_preview_name_label)

	# 4-Direction turn buttons
	var dir_hb := HBoxContainer.new()
	dir_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	dir_hb.add_theme_constant_override("separation", 4)
	left_vb.add_child(dir_hb)
	_dir_buttons.clear()
	for i in range(DIR_LABELS.size()):
		var db := _make_chip_button(DIR_LABELS[i], font_cmp, Vector2(40.0, 22.0))
		var idx_cap: int = i
		db.pressed.connect(func() -> void:
			_play_click()
			_preview_dir_idx = idx_cap
			_refresh_dir_buttons()
			_update_preview_frame()
		)
		dir_hb.add_child(db)
		_dir_buttons.append(db)

	# --- RIGHT: NAME & COLOR SWATCHES ---
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 7)
	body_hb.add_child(right_vb)

	# 1. Name input
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 8)
	right_vb.add_child(name_row)
	name_row.add_child(_make_section_label("Nama:", font_bold, Vector2(62.0, 22.0)))

	_name_input = LineEdit.new()
	_name_input.name = "NameInput"
	_name_input.text = "Petualang"
	_name_input.placeholder_text = "Nama karakter (opsional)"
	_name_input.max_length = 14
	_name_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_input.custom_minimum_size = Vector2(0.0, 24.0)
	_name_input.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_reg:
		_name_input.add_theme_font_override("font", font_reg)
	_name_input.add_theme_font_size_override("font_size", 9)
	_name_input.text_changed.connect(_on_name_changed)
	name_row.add_child(_name_input)

	# 2. Skin Tone Swatches (4)
	right_vb.add_child(_make_section_label("Warna Kulit", font_bold))
	var skin_hb := HBoxContainer.new()
	skin_hb.add_theme_constant_override("separation", 5)
	right_vb.add_child(skin_hb)
	_skin_buttons.clear()
	for i in range(ModularVisuals.SKIN_PRESETS.size()):
		var p: Dictionary = ModularVisuals.SKIN_PRESETS[i]
		var btn := _make_swatch_button(String(p["name"]), p["swatch"] as Color, font_cmp, Vector2(72.0, 24.0))
		var idx_cap: int = i
		btn.pressed.connect(func() -> void:
			_play_click()
			_draft_profile["skin_preset"] = idx_cap
			_refresh_swatch_highlights()
			_apply_draft_to_preview()
		)
		skin_hb.add_child(btn)
		_skin_buttons.append(btn)

	# 3. Anime Hair Color Swatches (6 in 3x2 grid)
	right_vb.add_child(_make_section_label("Warna Rambut", font_bold))
	var hair_grid := GridContainer.new()
	hair_grid.columns = 3
	hair_grid.add_theme_constant_override("h_separation", 5)
	hair_grid.add_theme_constant_override("v_separation", 5)
	right_vb.add_child(hair_grid)
	_hair_buttons.clear()
	for i in range(ModularVisuals.HAIR_PRESETS.size()):
		var p: Dictionary = ModularVisuals.HAIR_PRESETS[i]
		var btn := _make_swatch_button(String(p["name"]), p["swatch"] as Color, font_cmp, Vector2(96.0, 23.0))
		var idx_cap: int = i
		btn.pressed.connect(func() -> void:
			_play_click()
			_draft_profile["hair_color_preset"] = idx_cap
			_refresh_swatch_highlights()
			_apply_draft_to_preview()
		)
		hair_grid.add_child(btn)
		_hair_buttons.append(btn)

	# 4. UNTIDAR Jacket / Outfit Swatches (4)
	right_vb.add_child(_make_section_label("Jaket Almamater", font_bold))
	var outfit_hb := HBoxContainer.new()
	outfit_hb.add_theme_constant_override("separation", 5)
	right_vb.add_child(outfit_hb)
	_outfit_buttons.clear()
	for i in range(ModularVisuals.OUTFIT_PRESETS.size()):
		var p: Dictionary = ModularVisuals.OUTFIT_PRESETS[i]
		var btn := _make_swatch_button(String(p["name"]), p["swatch"] as Color, font_cmp, Vector2(72.0, 24.0))
		var idx_cap: int = i
		btn.pressed.connect(func() -> void:
			_play_click()
			_draft_profile["outfit_color_preset"] = idx_cap
			_refresh_swatch_highlights()
			_apply_draft_to_preview()
		)
		outfit_hb.add_child(btn)
		_outfit_buttons.append(btn)

	# --- BOTTOM ACTION BAR ---
	var foot_hb := HBoxContainer.new()
	foot_hb.alignment = BoxContainer.ALIGNMENT_END
	foot_hb.add_theme_constant_override("separation", 8)
	outer_vb.add_child(foot_hb)

	_btn_quick_or_reset = _make_action_button("Langsung Mulai", font_bold, Color(0.16, 0.24, 0.36), Color(0.54, 0.72, 0.96))
	_btn_quick_or_reset.pressed.connect(_on_quick_or_reset_pressed)
	foot_hb.add_child(_btn_quick_or_reset)

	_btn_cancel = _make_action_button("Kembali", font_bold, Color(0.24, 0.14, 0.16), Color(0.86, 0.44, 0.46))
	_btn_cancel.pressed.connect(_on_cancel_pressed)
	foot_hb.add_child(_btn_cancel)

	_btn_confirm = _make_action_button("Simpan & Mulai", font_bold, Color(0.16, 0.40, 0.24), Color(0.98, 0.84, 0.36))
	_btn_confirm.pressed.connect(_on_confirm_pressed)
	foot_hb.add_child(_btn_confirm)


func _create_preview_modular_rig() -> ModularVisuals:
	var vis := ModularVisuals.new()
	vis.name = "PreviewModularVisuals"
	var layer_textures: Array[Array] = [
		[ModularVisuals.LAYER_ACCESSORY_BACK, "res://assets/characters/player/accessory_back.png", true],
		[ModularVisuals.LAYER_BODY, "res://assets/characters/player/body.png", true],
		[ModularVisuals.LAYER_LEGWEAR, "res://assets/characters/player/legwear.png", true],
		[ModularVisuals.LAYER_CLOTHING, "res://assets/characters/player/clothing.png", true],
		[ModularVisuals.LAYER_ARMOR, "res://assets/characters/player/armor.png", true],
		[ModularVisuals.LAYER_HEADGEAR, "res://assets/characters/player/headgear.png", false],
		[ModularVisuals.LAYER_HAIR, "res://assets/characters/player/hair.png", true],
		[ModularVisuals.LAYER_ACCESSORY_FRONT, "res://assets/characters/player/accessory_front.png", true],
		[ModularVisuals.LAYER_WEAPON, "res://assets/characters/player/weapon.png", true],
		[ModularVisuals.LAYER_EFFECTS, "res://assets/characters/player/effects.png", false],
	]
	for spec in layer_textures:
		var sp := Sprite2D.new()
		sp.name = String(spec[0])
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if ResourceLoader.exists(String(spec[1])):
			sp.texture = load(String(spec[1])) as Texture2D
		sp.hframes = 4
		sp.vframes = 4
		sp.frame = 0
		sp.visible = bool(spec[2])
		vis.add_child(sp)
	return vis


func _make_section_label(txt: String, f: Font, min_sz: Vector2 = Vector2.ZERO) -> Label:
	var l := Label.new()
	l.text = txt
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if min_sz != Vector2.ZERO:
		l.custom_minimum_size = min_sz
	if f:
		l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(0.84, 0.90, 1.0))
	return l


func _make_chip_button(txt: String, f: Font, min_sz: Vector2) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = min_sz
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if f:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", 8)
	return b


func _make_swatch_button(txt: String, swatch_col: Color, f: Font, min_sz: Vector2) -> Button:
	var b := Button.new()
	b.text = "  " + txt
	b.custom_minimum_size = min_sz
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if f:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", 8)

	var dot := ColorRect.new()
	dot.name = "SwatchDot"
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.position = Vector2(5.0, (min_sz.y - 10.0) * 0.5)
	dot.size = Vector2(10.0, 10.0)
	dot.color = swatch_col
	b.add_child(dot)
	return b


func _make_action_button(txt: String, f: Font, bg: Color, border: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(108.0, 26.0)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if f:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", 9)
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = bg
	sb_n.border_color = border
	sb_n.set_border_width_all(1)
	sb_n.set_corner_radius_all(2)
	b.add_theme_stylebox_override("normal", sb_n)
	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = bg.lightened(0.18)
	sb_h.set_border_width_all(2)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("focus", sb_h)
	return b


func _style_toggle_button(btn: Button, selected: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.18, 0.28, 0.44, 1.0) if selected else Color(0.10, 0.14, 0.22, 1.0)
	sb.border_color = Color(1.0, 0.86, 0.32, 1.0) if selected else Color(0.32, 0.40, 0.54, 0.85)
	sb.set_border_width_all(2 if selected else 1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 14.0 if btn.has_node("SwatchDot") else 4.0
	sb.content_margin_right = 4.0
	btn.add_theme_stylebox_override("normal", sb)
	var sb_h := sb.duplicate() as StyleBoxFlat
	sb_h.bg_color = sb.bg_color.lightened(0.14)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("focus", sb_h)


func _sync_controls_from_draft() -> void:
	var pname: String = str(_draft_profile.get("player_name", "Petualang"))
	if _name_input and _name_input.text != pname:
		_name_input.text = pname
	if _preview_name_label:
		_preview_name_label.text = pname
	_refresh_dir_buttons()
	_refresh_swatch_highlights()


func _refresh_dir_buttons() -> void:
	for i in range(_dir_buttons.size()):
		_style_toggle_button(_dir_buttons[i], i == _preview_dir_idx)


func _refresh_swatch_highlights() -> void:
	var sk: int = int(_draft_profile.get("skin_preset", 0))
	var hr: int = int(_draft_profile.get("hair_color_preset", 0))
	var of: int = int(_draft_profile.get("outfit_color_preset", 0))
	for i in range(_skin_buttons.size()):
		_style_toggle_button(_skin_buttons[i], i == sk)
	for i in range(_hair_buttons.size()):
		_style_toggle_button(_hair_buttons[i], i == hr)
	for i in range(_outfit_buttons.size()):
		_style_toggle_button(_outfit_buttons[i], i == of)


func _apply_draft_to_preview() -> void:
	if _preview_vis:
		_preview_vis.apply_appearance_profile(_draft_profile)
	_update_preview_frame()


func _update_preview_frame() -> void:
	if not _preview_vis:
		return
	var dir_key: StringName = DIR_KEYS[clampi(_preview_dir_idx, 0, DIR_KEYS.size() - 1)]
	_preview_vis.set_facing_direction(dir_key)
	var base_f: int = int(DIR_BASE_FRAMES.get(dir_key, 0))
	_preview_vis.sync_frame_to_all_layers(base_f + (_preview_walk_step % 4))


func _process(delta: float) -> void:
	if not visible:
		return
	_preview_anim_timer += delta
	if _preview_anim_timer >= 0.22:
		_preview_anim_timer = 0.0
		_preview_walk_step = (_preview_walk_step + 1) % 4
		_update_preview_frame()


func _on_name_changed(new_txt: String) -> void:
	var clean := new_txt.strip_edges()
	_draft_profile["player_name"] = clean if not clean.is_empty() else "Petualang"
	if _preview_name_label:
		_preview_name_label.text = str(_draft_profile["player_name"])


func _on_quick_or_reset_pressed() -> void:
	_play_click()
	if _is_new_game_mode:
		# Fast-path: start immediately with current/default look
		var cb := _new_game_callback
		close_customizer(true)
		if cb.is_valid():
			cb.call()
	else:
		_draft_profile = {
			"player_name": "Petualang",
			"skin_preset": 0,
			"hair_color_preset": 0,
			"outfit_color_preset": 0,
		}
		_sync_controls_from_draft()
		_apply_draft_to_preview()


func _on_confirm_pressed() -> void:
	_play_click()
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("set_character_appearance"):
		dm.set_character_appearance(_draft_profile, true)
	appearance_saved.emit(_draft_profile.duplicate())

	if _is_new_game_mode:
		var cb := _new_game_callback
		close_customizer(true)
		if cb.is_valid():
			cb.call()
	else:
		if is_inside_tree():
			var eb := get_node_or_null("/root/EventBus")
			var pl := _target_player if (_target_player and is_instance_valid(_target_player)) else _resolve_player()
			if eb and eb.has_signal("show_floating_text") and pl:
				eb.show_floating_text.emit("Penampilan Diperbarui!", pl.global_position + Vector2(0.0, -24.0), Color(1.0, 0.90, 0.44))
		close_customizer(true)


func _on_cancel_pressed() -> void:
	_play_click()
	close_customizer(false)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_on_cancel_pressed()
		get_viewport().set_input_as_handled()


func _play_click() -> void:
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"ui_click", 0.04)


func _resolve_player() -> Player:
	if not is_inside_tree():
		return null
	var players := get_tree().get_nodes_in_group(&"player")
	if not players.is_empty():
		return players[0] as Player
	return null
