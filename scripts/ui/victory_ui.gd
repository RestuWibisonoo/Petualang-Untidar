class_name VictoryUI
extends CanvasLayer

## VictoryUI.gd
## Celebratory pixel-crisp Victory / Epilog & Credits overlay displayed after first-time
## Boss Gorgon defeat in DungeonRoom. Summarizes Hero identity, Guild Rank, Adventure Stats,
## all 8 Achievements, Credits, and offers Post-Game Exploration or Return to Main Menu.

signal post_game_continued
signal main_menu_requested

static var instance: VictoryUI = null

var _backdrop: ColorRect = null
var _hero_name_label: Label = null
var _hero_meta_label: Label = null
var _stats_label: Label = null
var _trophy_header_label: Label = null
var _trophy_list_box: VBoxContainer = null
var _continue_btn: Button = null
var _main_menu_btn: Button = null
var _target_player: Player = null


func _enter_tree() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


static func is_any_open() -> bool:
	return instance != null and is_instance_valid(instance) and instance.visible


func _ready() -> void:
	layer = 33
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"victory_ui")
	visible = false
	_build_ui()


func open_victory(player: Player = null) -> void:
	_target_player = player
	var pl := _resolve_player()
	if pl:
		pl.lock_gameplay_input(true)
		pl.set_physics_process(false)
	_refresh_summary()
	visible = true
	if _backdrop:
		_backdrop.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_backdrop, "modulate:a", 1.0, 0.28)
	_play_sfx(&"level_up")
	if _continue_btn:
		_continue_btn.call_deferred("grab_focus")


func close_victory(resume_player: bool = true) -> void:
	if not visible:
		return
	visible = false
	if resume_player:
		var pl := _resolve_player()
		if pl:
			pl.set_physics_process(true)
			pl.unlock_gameplay_input(0.16)


func _build_ui() -> void:
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font

	_backdrop = ColorRect.new()
	_backdrop.name = "VictoryBackdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.03, 0.04, 0.09, 0.86)
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "VictoryPanel"
	panel.custom_minimum_size = Vector2(476.0, 316.0)
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.07, 0.09, 0.16, 0.98)
	psb.border_color = Color(0.98, 0.80, 0.30, 1.0)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(3)
	psb.content_margin_left = 12.0
	psb.content_margin_right = 12.0
	psb.content_margin_top = 10.0
	psb.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", psb)
	center.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 7)
	panel.add_child(root_vb)

	# --- Celebratory Golden Header Banner ---
	var banner := PanelContainer.new()
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.16, 0.12, 0.05, 0.96)
	bsb.border_color = Color(0.98, 0.82, 0.32, 0.92)
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(2)
	bsb.content_margin_left = 8.0
	bsb.content_margin_right = 8.0
	bsb.content_margin_top = 5.0
	bsb.content_margin_bottom = 5.0
	banner.add_theme_stylebox_override("panel", bsb)
	root_vb.add_child(banner)

	var banner_vb := VBoxContainer.new()
	banner_vb.add_theme_constant_override("separation", 2)
	banner.add_child(banner_vb)

	var title_lbl := Label.new()
	title_lbl.name = "VictoryTitleLabel"
	title_lbl.text = "KEMENANGAN PETUALANG UNTIDAR!"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		title_lbl.add_theme_font_override("font", font_bold)
	title_lbl.add_theme_font_size_override("font_size", 11)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36))
	title_lbl.add_theme_color_override("font_outline_color", Color(0.12, 0.06, 0.02))
	title_lbl.add_theme_constant_override("outline_size", 2)
	banner_vb.add_child(title_lbl)

	var epilog_lbl := Label.new()
	epilog_lbl.text = "Boss Gorgon Penjaga Labirin telah ditaklukkan! Kedamaian Kampus Tuguran UNTIDAR kembali terjaga."
	epilog_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	epilog_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	epilog_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		epilog_lbl.add_theme_font_override("font", font_cmp)
	epilog_lbl.add_theme_font_size_override("font_size", 8)
	epilog_lbl.add_theme_color_override("font_color", Color(0.95, 0.92, 0.80))
	banner_vb.add_child(epilog_lbl)

	# --- 2-Column Content Row (Hero Stats + Credits | 8 Achievements) ---
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 8)
	root_vb.add_child(cols)

	# Left Column: Hero + Stats + Credits
	var left_card := _make_inner_card()
	left_card.custom_minimum_size = Vector2(214.0, 0.0)
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left_card)

	var left_vb := VBoxContainer.new()
	left_vb.add_theme_constant_override("separation", 4)
	left_card.add_child(left_vb)

	left_vb.add_child(_make_section_label("PROFIL PAHLAWAN", font_bold))

	_hero_name_label = Label.new()
	_hero_name_label.name = "HeroNameLabel"
	_hero_name_label.text = "Petualang"
	_hero_name_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		_hero_name_label.add_theme_font_override("font", font_bold)
	_hero_name_label.add_theme_font_size_override("font_size", 10)
	_hero_name_label.add_theme_color_override("font_color", Color(1.0, 1.0, 1.0))
	left_vb.add_child(_hero_name_label)

	_hero_meta_label = Label.new()
	_hero_meta_label.name = "HeroMetaLabel"
	_hero_meta_label.text = "Lv.1  |  Guild Rank E  |  0 Koin"
	_hero_meta_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		_hero_meta_label.add_theme_font_override("font", font_cmp)
	_hero_meta_label.add_theme_font_size_override("font_size", 8)
	_hero_meta_label.add_theme_color_override("font_color", Color(0.84, 0.62, 1.0))
	left_vb.add_child(_hero_meta_label)

	left_vb.add_child(_make_divider())
	left_vb.add_child(_make_section_label("STATISTIK PETUALANGAN", font_bold))

	_stats_label = Label.new()
	_stats_label.name = "AdventureStatsLabel"
	_stats_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		_stats_label.add_theme_font_override("font", font_cmp)
	_stats_label.add_theme_font_size_override("font_size", 8)
	_stats_label.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	_stats_label.add_theme_constant_override("line_spacing", 2)
	left_vb.add_child(_stats_label)

	left_vb.add_child(_make_divider())
	left_vb.add_child(_make_section_label("CREDITS", font_bold))

	var credits_lbl := Label.new()
	credits_lbl.text = "Petualang Untidar • Action-RPG 2D Pixel Art\nKampus Tuguran — Universitas Tidar\nTerima kasih telah berpetualang!"
	credits_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credits_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		credits_lbl.add_theme_font_override("font", font_cmp)
	credits_lbl.add_theme_font_size_override("font_size", 8)
	credits_lbl.add_theme_color_override("font_color", Color(0.70, 0.78, 0.90))
	credits_lbl.add_theme_constant_override("line_spacing", 1)
	left_vb.add_child(credits_lbl)

	# Right Column: 8 Achievements Checklist
	var right_card := _make_inner_card()
	right_card.custom_minimum_size = Vector2(226.0, 0.0)
	right_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right_card)

	var right_vb := VBoxContainer.new()
	right_vb.add_theme_constant_override("separation", 4)
	right_card.add_child(right_vb)

	_trophy_header_label = _make_section_label("TROFI & PENCAPAIAN (0/8)", font_bold)
	right_vb.add_child(_trophy_header_label)

	_trophy_list_box = VBoxContainer.new()
	_trophy_list_box.name = "TrophyListBox"
	_trophy_list_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_trophy_list_box.add_theme_constant_override("separation", 4)
	right_vb.add_child(_trophy_list_box)

	var postgame_hint := Label.new()
	postgame_hint.text = "Post-Game: Kunjungi Lemari Trofi Guild & Altar Rematch Gorgon untuk naik ke Rank A / S!"
	postgame_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	postgame_hint.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		postgame_hint.add_theme_font_override("font", font_cmp)
	postgame_hint.add_theme_font_size_override("font_size", 8)
	postgame_hint.add_theme_color_override("font_color", Color(0.62, 0.90, 1.0))
	right_vb.add_child(postgame_hint)

	# --- Footer Action Buttons ---
	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 12)
	root_vb.add_child(footer)

	_continue_btn = Button.new()
	_continue_btn.name = "ContinuePostGameButton"
	_continue_btn.text = "Lanjutkan Eksplorasi (Post-Game)"
	_continue_btn.custom_minimum_size = Vector2(228.0, 26.0)
	_continue_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		_continue_btn.add_theme_font_override("font", font_bold)
	_continue_btn.add_theme_font_size_override("font_size", 9)
	_style_button(_continue_btn, Color(0.24, 0.18, 0.06, 1.0), Color(1.0, 0.84, 0.30, 1.0), Color(1.0, 0.96, 0.78))
	_continue_btn.pressed.connect(_on_continue_pressed)
	footer.add_child(_continue_btn)

	_main_menu_btn = Button.new()
	_main_menu_btn.name = "BackToMainMenuButton"
	_main_menu_btn.text = "Kembali ke Main Menu"
	_main_menu_btn.custom_minimum_size = Vector2(150.0, 26.0)
	_main_menu_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		_main_menu_btn.add_theme_font_override("font", font_bold)
	_main_menu_btn.add_theme_font_size_override("font_size", 9)
	_style_button(_main_menu_btn, Color(0.11, 0.14, 0.22, 1.0), Color(0.42, 0.54, 0.74, 0.95), Color(0.90, 0.94, 1.0))
	_main_menu_btn.pressed.connect(_on_main_menu_pressed)
	footer.add_child(_main_menu_btn)


func _make_inner_card() -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.07, 0.13, 0.94)
	sb.border_color = Color(0.28, 0.36, 0.52, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	pc.add_theme_stylebox_override("panel", sb)
	return pc


func _make_section_label(txt: String, f: Font) -> Label:
	var l := Label.new()
	l.text = txt
	l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if f:
		l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36))
	return l


func _make_divider() -> ColorRect:
	var d := ColorRect.new()
	d.custom_minimum_size = Vector2(0.0, 1.0)
	d.color = Color(0.28, 0.36, 0.52, 0.55)
	return d


func _style_button(btn: Button, bg: Color, border: Color, font_col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	btn.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = bg.lightened(0.16)
	sbh.border_color = border.lightened(0.12)
	btn.add_theme_stylebox_override("hover", sbh)
	btn.add_theme_stylebox_override("focus", sbh)
	var sbp := sb.duplicate() as StyleBoxFlat
	sbp.bg_color = bg.darkened(0.12)
	btn.add_theme_stylebox_override("pressed", sbp)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", Color.WHITE)


func _refresh_summary() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var pl := _resolve_player()
	var stats: CharacterStats = pl.character_stats if (pl and pl.character_stats) else CharacterStats.get_default()

	var app: Dictionary = dm.get_character_appearance() if (dm and dm.has_method("get_character_appearance")) else {}
	var adv: Dictionary = dm.get_adventure_stats() if (dm and dm.has_method("get_adventure_stats")) else {}
	var achs: Array[Dictionary] = dm.get_all_achievements_status() if (dm and dm.has_method("get_all_achievements_status")) else []

	var pname: String = str(app.get("player_name", "Petualang"))
	var lvl: int = stats.level if stats else 1
	var rank_sn: StringName = stats.guild_rank if stats else &"E"
	var gold_val: int = stats.gold if stats else 0

	if _hero_name_label:
		_hero_name_label.text = pname
	if _hero_meta_label:
		_hero_meta_label.text = "Lv.%d  |  Guild Rank %s  |  %d Koin" % [lvl, String(rank_sn), gold_val]
		_hero_meta_label.add_theme_color_override("font_color", CharacterStats.get_rank_color(rank_sn))

	if _stats_label:
		_stats_label.text = (
			"Waktu Bermain    : %s\n" % str(adv.get("playtime_formatted", "00:00"))
			+ "Musuh Dikalahkan : %d\n" % int(adv.get("total_kills", 0))
			+ "Perfect Parry    : %d\n" % int(adv.get("total_parries", 0))
			+ "Tempa / Craft FT : %d\n" % int(adv.get("total_upgrades", 0))
			+ "Peti Harta       : %d" % int(adv.get("chests_opened_count", 0))
		)

	var unlocked_cnt: int = int(adv.get("achievements_unlocked", 0))
	var total_cnt: int = int(adv.get("achievements_total", achs.size()))
	if _trophy_header_label:
		_trophy_header_label.text = "TROFI & PENCAPAIAN (%d/%d)" % [unlocked_cnt, total_cnt]

	if _trophy_list_box:
		for ch in _trophy_list_box.get_children():
			ch.queue_free()
		var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
		for entry in achs:
			var ok: bool = bool(entry.get("unlocked", false))
			var row := Label.new()
			row.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			if font_cmp:
				row.add_theme_font_override("font", font_cmp)
			row.add_theme_font_size_override("font_size", 8)
			if ok:
				row.text = "[✓] %s" % str(entry.get("title", ""))
				row.add_theme_color_override("font_color", Color(0.98, 0.90, 0.44))
			else:
				row.text = "[ ] %s" % str(entry.get("title", ""))
				row.add_theme_color_override("font_color", Color(0.46, 0.52, 0.64))
			_trophy_list_box.add_child(row)


func _on_continue_pressed() -> void:
	_play_sfx(&"ui_confirm")
	close_victory(true)
	var pl := _resolve_player()
	if pl and is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("Post-Game Aktif! Jelajahi Dunia & Tantang Ulang Gorgon!", pl.global_position + Vector2(0.0, -28.0), Color(1.0, 0.90, 0.36))
	post_game_continued.emit()


func _on_main_menu_pressed() -> void:
	_play_sfx(&"ui_click")
	close_victory(false)
	var gm := get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if gm and gm.has_method("change_state"):
		gm.change_state(1) # GameState.MAIN_MENU
	main_menu_requested.emit()


func _play_sfx(sfx_id: StringName) -> void:
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(sfx_id, 0.04)


func _resolve_player() -> Player:
	if _target_player and is_instance_valid(_target_player):
		return _target_player
	if not is_inside_tree():
		return null
	var players := get_tree().get_nodes_in_group(&"player")
	if not players.is_empty():
		return players[0] as Player
	return null
