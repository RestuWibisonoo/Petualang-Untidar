class_name PetUI
extends CanvasLayer

## PetUI.gd
## Classic RO Pet Companion Management UI for Petualang Untidar (640x360).
## Hotkey [P] + accessible from InventoryUI & PauseMenuUI.
## Lists all 5 Pets, Loyalty bar (0..100), Passive Aura, Auto-Loot radius,
## Custom Nickname editor, Summon / Rest toggle, and Feed button (Pet Food / Fish).

signal pet_ui_opened
signal pet_ui_closed

var _target_player: Player = null
var _active_mode_tab: int = 0 # 0 = Pet (Auto-Loot), 1 = Rekan Mercenary (AI Party)
var _selected_pet_id: StringName = &"pet_poring"
var _selected_merc_id: StringName = &"merc_vanguard"
var _font_bold: Font = null
var _font_cmp: Font = null

var _tab_pet_btn: Button = null
var _tab_merc_btn: Button = null
var _pet_list_vbox: VBoxContainer = null
var _preview_tex: TextureRect = null
var _detail_name_lbl: Label = null
var _detail_species_lbl: Label = null
var _loyalty_bar: ProgressBar = null
var _loyalty_lbl: Label = null
var _aura_lbl: Label = null
var _obtain_lbl: Label = null
var _nickname_input: LineEdit = null
var _save_nick_btn: Button = null
var _summon_btn: Button = null
var _feed_btn: Button = null
var _status_lbl: Label = null

static var instance: PetUI = null


static func is_any_open() -> bool:
	return instance != null and is_instance_valid(instance) and instance.visible


static func get_default() -> PetUI:
	return instance


static func open_default(player: Player = null) -> void:
	if instance and is_instance_valid(instance):
		instance.open_ui(player)


func _enter_tree() -> void:
	instance = self
	add_to_group(&"pet_ui")


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	layer = 32
	visible = false
	_font_bold = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	_font_cmp = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	_build_ui()


func _build_ui() -> void:
	var theme_res := load("res://resources/ui/untidar_theme.tres") as Theme

	var catcher := Control.new()
	catcher.name = "ClickCatcher"
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(catcher)

	var dimmer := ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.03, 0.04, 0.09, 0.56)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	catcher.add_child(dimmer)

	var panel := PanelContainer.new()
	panel.name = "PetPanel"
	if theme_res:
		panel.theme = theme_res
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -252.0
	panel.offset_right = 252.0
	panel.offset_top = -142.0
	panel.offset_bottom = 142.0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.065, 0.095, 0.165, 0.97)
	psb.border_color = Color(1.0, 0.72, 0.86, 0.95)
	psb.set_border_width_all(2)
	psb.content_margin_left = 10.0
	psb.content_margin_right = 10.0
	psb.content_margin_top = 8.0
	psb.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", psb)
	catcher.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 6)
	panel.add_child(root_vb)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	root_vb.add_child(hdr)

	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		title.add_theme_font_override("font", _font_bold)
	title.add_theme_font_size_override("font_size", 8)
	title.add_theme_color_override("font_color", Color(1.0, 0.80, 0.90))
	title.text = "COMPANION & PET [P]"
	hdr.add_child(title)

	_tab_pet_btn = Button.new()
	_tab_pet_btn.name = "TabPetBtn"
	_tab_pet_btn.focus_mode = Control.FOCUS_NONE
	_tab_pet_btn.custom_minimum_size = Vector2(96, 18)
	if _font_bold:
		_tab_pet_btn.add_theme_font_override("font", _font_bold)
	_tab_pet_btn.add_theme_font_size_override("font_size", 8)
	_tab_pet_btn.text = "Pet (Auto-Loot)"
	_tab_pet_btn.pressed.connect(func() -> void: select_companion_tab(0))
	hdr.add_child(_tab_pet_btn)

	_tab_merc_btn = Button.new()
	_tab_merc_btn.name = "TabMercBtn"
	_tab_merc_btn.focus_mode = Control.FOCUS_NONE
	_tab_merc_btn.custom_minimum_size = Vector2(118, 18)
	if _font_bold:
		_tab_merc_btn.add_theme_font_override("font", _font_bold)
	_tab_merc_btn.add_theme_font_size_override("font_size", 8)
	_tab_merc_btn.text = "Rekan AI (Party)"
	_tab_merc_btn.pressed.connect(func() -> void: select_companion_tab(1))
	hdr.add_child(_tab_merc_btn)

	var close_btn := Button.new()
	close_btn.name = "CloseButton"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(46, 18)
	if _font_bold:
		close_btn.add_theme_font_override("font", _font_bold)
	close_btn.add_theme_font_size_override("font_size", 8)
	close_btn.text = "Tutup"
	close_btn.pressed.connect(close_ui)
	hdr.add_child(close_btn)

	# Split body
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	root_vb.add_child(body)

	# Left: 5-Pet Roster
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(184.0, 0.0)
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.05, 0.075, 0.135, 0.92)
	lsb.border_color = Color(0.30, 0.42, 0.64, 0.82)
	lsb.set_border_width_all(1)
	lsb.content_margin_left = 5.0
	lsb.content_margin_right = 5.0
	lsb.content_margin_top = 5.0
	lsb.content_margin_bottom = 5.0
	left_panel.add_theme_stylebox_override("panel", lsb)
	body.add_child(left_panel)

	_pet_list_vbox = VBoxContainer.new()
	_pet_list_vbox.add_theme_constant_override("separation", 4)
	left_panel.add_child(_pet_list_vbox)

	# Right: Pet Detail & Actions
	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", lsb)
	body.add_child(right_panel)

	var det_vb := VBoxContainer.new()
	det_vb.add_theme_constant_override("separation", 5)
	right_panel.add_child(det_vb)

	var top_det := HBoxContainer.new()
	top_det.add_theme_constant_override("separation", 8)
	det_vb.add_child(top_det)

	var preview_bg := PanelContainer.new()
	preview_bg.custom_minimum_size = Vector2(54, 54)
	var pbg_sb := StyleBoxFlat.new()
	pbg_sb.bg_color = Color(0.10, 0.14, 0.24, 0.95)
	pbg_sb.border_color = Color(0.76, 0.62, 0.92, 0.85)
	pbg_sb.set_border_width_all(1)
	preview_bg.add_theme_stylebox_override("panel", pbg_sb)
	top_det.add_child(preview_bg)

	_preview_tex = TextureRect.new()
	_preview_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview_bg.add_child(_preview_tex)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 2)
	top_det.add_child(info_vb)

	_detail_name_lbl = Label.new()
	_detail_name_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_detail_name_lbl.add_theme_font_override("font", _font_bold)
	_detail_name_lbl.add_theme_font_size_override("font_size", 8)
	info_vb.add_child(_detail_name_lbl)

	_detail_species_lbl = Label.new()
	_detail_species_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_detail_species_lbl.add_theme_font_override("font", _font_cmp)
	_detail_species_lbl.add_theme_font_size_override("font_size", 8)
	_detail_species_lbl.add_theme_color_override("font_color", Color(0.72, 0.84, 0.96))
	info_vb.add_child(_detail_species_lbl)

	_loyalty_lbl = Label.new()
	_loyalty_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_loyalty_lbl.add_theme_font_override("font", _font_bold)
	_loyalty_lbl.add_theme_font_size_override("font_size", 8)
	info_vb.add_child(_loyalty_lbl)

	_loyalty_bar = ProgressBar.new()
	_loyalty_bar.max_value = 100.0
	_loyalty_bar.custom_minimum_size = Vector2(0, 8)
	_loyalty_bar.show_percentage = false
	info_vb.add_child(_loyalty_bar)

	_aura_lbl = Label.new()
	_aura_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_aura_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _font_cmp:
		_aura_lbl.add_theme_font_override("font", _font_cmp)
	_aura_lbl.add_theme_font_size_override("font_size", 8)
	_aura_lbl.add_theme_color_override("font_color", Color(0.50, 0.98, 0.66))
	det_vb.add_child(_aura_lbl)

	_obtain_lbl = Label.new()
	_obtain_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_obtain_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _font_cmp:
		_obtain_lbl.add_theme_font_override("font", _font_cmp)
	_obtain_lbl.add_theme_font_size_override("font_size", 8)
	_obtain_lbl.add_theme_color_override("font_color", Color(0.84, 0.86, 0.94))
	det_vb.add_child(_obtain_lbl)

	# Nickname editor row
	var nick_row := HBoxContainer.new()
	nick_row.add_theme_constant_override("separation", 4)
	det_vb.add_child(nick_row)

	_nickname_input = LineEdit.new()
	_nickname_input.name = "NicknameInput"
	_nickname_input.placeholder_text = "Nama panggilan Pet (maks 16)"
	_nickname_input.max_length = 16
	_nickname_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_nickname_input.custom_minimum_size = Vector2(0, 20)
	if _font_cmp:
		_nickname_input.add_theme_font_override("font", _font_cmp)
	_nickname_input.add_theme_font_size_override("font_size", 8)
	nick_row.add_child(_nickname_input)

	_save_nick_btn = Button.new()
	_save_nick_btn.name = "SaveNicknameBtn"
	_save_nick_btn.focus_mode = Control.FOCUS_NONE
	_save_nick_btn.custom_minimum_size = Vector2(56, 20)
	if _font_bold:
		_save_nick_btn.add_theme_font_override("font", _font_bold)
	_save_nick_btn.add_theme_font_size_override("font_size", 8)
	_save_nick_btn.text = "Simpan"
	_save_nick_btn.pressed.connect(_on_save_nickname)
	nick_row.add_child(_save_nick_btn)

	# Action buttons
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 6)
	det_vb.add_child(act_row)

	_summon_btn = Button.new()
	_summon_btn.name = "SummonPetBtn"
	_summon_btn.focus_mode = Control.FOCUS_NONE
	_summon_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summon_btn.custom_minimum_size = Vector2(0, 22)
	if _font_bold:
		_summon_btn.add_theme_font_override("font", _font_bold)
	_summon_btn.add_theme_font_size_override("font_size", 8)
	_summon_btn.text = "Panggil Pet"
	_summon_btn.pressed.connect(_on_summon_pressed)
	act_row.add_child(_summon_btn)

	_feed_btn = Button.new()
	_feed_btn.name = "FeedPetBtn"
	_feed_btn.focus_mode = Control.FOCUS_NONE
	_feed_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_feed_btn.custom_minimum_size = Vector2(0, 22)
	if _font_bold:
		_feed_btn.add_theme_font_override("font", _font_bold)
	_feed_btn.add_theme_font_size_override("font_size", 8)
	_feed_btn.text = "Beri Makan"
	_feed_btn.pressed.connect(_on_feed_pressed)
	act_row.add_child(_feed_btn)

	_status_lbl = Label.new()
	_status_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_status_lbl.add_theme_font_override("font", _font_cmp)
	_status_lbl.add_theme_font_size_override("font_size", 8)
	_status_lbl.add_theme_color_override("font_color", Color(0.76, 0.90, 1.0))
	_status_lbl.text = "Tip: Tetaskan Telur Pet dari Tas [I] atau jinakkan monster dengan Sweet Taming Apple!"
	root_vb.add_child(_status_lbl)


func open_ui(player: Player = null) -> void:
	if InventoryUI.is_any_open() and InventoryUI.instance:
		InventoryUI.instance.close_ui()
	if QuestUI.is_any_open() and QuestUI.instance:
		QuestUI.instance.close_ui()
	if SkillTreeUI.is_any_open() and SkillTreeUI.instance:
		SkillTreeUI.instance.close_ui()

	_target_player = player
	if not _target_player and is_inside_tree():
		var pls := get_tree().get_nodes_in_group(&"player")
		if not pls.is_empty():
			_target_player = pls[0] as Player
	if _target_player and is_instance_valid(_target_player):
		_target_player.lock_gameplay_input(true)

	var pm := _get_pm()
	if pm and pm.get_active_pet_id() != &"":
		_selected_pet_id = pm.get_active_pet_id()

	visible = true
	refresh_ui()
	pet_ui_opened.emit()


func close_ui() -> void:
	if not visible:
		return
	visible = false
	if _target_player and is_instance_valid(_target_player):
		if not InventoryUI.is_any_open() and not QuestUI.is_any_open() and not SkillTreeUI.is_any_open():
			var d_open: bool = DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active()
			if not d_open:
				_target_player.unlock_gameplay_input(0.14)
	pet_ui_closed.emit()


func toggle_ui(player: Player = null) -> void:
	if visible:
		close_ui()
	else:
		open_ui(player)


func _unhandled_input(event: InputEvent) -> void:
	if IntroCutsceneUI.is_any_open() or KafraServiceUI.is_any_open() or CodexUI.is_any_open() or FishingMiniGameUI.is_any_open() or BountyBoardUI.is_any_open():
		return
	if DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active():
		return
	if visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		close_ui()
		get_viewport().set_input_as_handled()
		return
	if _nickname_input and _nickname_input.has_focus():
		return
	if (InputMap.has_action("pet_menu") and event.is_action_pressed("pet_menu")) or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).physical_keycode == KEY_P):
		toggle_ui()
		get_viewport().set_input_as_handled()


func select_companion_tab(tab_idx: int) -> void:
	_active_mode_tab = clampi(tab_idx, 0, 1)
	refresh_ui()


func refresh_ui() -> void:
	if _tab_pet_btn:
		_tab_pet_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36) if _active_mode_tab == 0 else Color(0.76, 0.84, 0.94))
	if _tab_merc_btn:
		_tab_merc_btn.add_theme_color_override("font_color", Color(0.54, 0.96, 1.0) if _active_mode_tab == 1 else Color(0.76, 0.84, 0.94))
	if _active_mode_tab == 1:
		_refresh_mercenary_tab()
		return

	if _loyalty_bar:
		_loyalty_bar.visible = true
	if _nickname_input and _nickname_input.get_parent():
		(_nickname_input.get_parent() as Control).visible = true
	if _feed_btn:
		_feed_btn.visible = true

	var pm := _get_pm()
	var inv := _get_inv()
	if not _pet_list_vbox:
		return
	for ch in _pet_list_vbox.get_children():
		ch.queue_free()

	for pid in PetManager.PET_ORDER:
		var def := PetManager.get_pet_definition(pid)
		var owned: bool = pm != null and pm.has_pet(pid)
		var is_act: bool = pm != null and pm.get_active_pet_id() == pid
		var btn := Button.new()
		btn.name = "PetRow_%s" % String(pid)
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0, 34)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if _font_bold:
			btn.add_theme_font_override("font", _font_bold)
		btn.add_theme_font_size_override("font_size", 8)
		var tag: String = "[AKTIF]" if is_act else ("Lv.%d" % pm.get_pet_loyalty(pid) if owned else "[Terkunci]")
		var display_n: String = pm.get_pet_nickname(pid) if owned else String(def["name"])
		btn.text = "%s\n%s" % [display_n, tag]
		var sel: bool = (pid == _selected_pet_id)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.18, 0.24, 0.38, 0.96) if sel else (Color(0.09, 0.13, 0.22, 0.92) if owned else Color(0.06, 0.08, 0.12, 0.78))
		sb.border_color = (def["accent"] as Color) if sel else (Color(0.42, 0.56, 0.78, 0.80) if owned else Color(0.24, 0.28, 0.38, 0.65))
		sb.set_border_width_all(1)
		sb.content_margin_left = 6.0
		sb.content_margin_right = 5.0
		sb.content_margin_top = 2.0
		sb.content_margin_bottom = 2.0
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_color_override("font_color", (def["accent"] as Color) if owned else Color(0.55, 0.60, 0.70))
		var cap_id: StringName = pid
		btn.pressed.connect(func() -> void:
			_selected_pet_id = cap_id
			refresh_ui()
		)
		_pet_list_vbox.add_child(btn)

	# Detail pane
	var sdef := PetManager.get_pet_definition(_selected_pet_id)
	var s_owned: bool = pm != null and pm.has_pet(_selected_pet_id)
	var s_active: bool = pm != null and pm.get_active_pet_id() == _selected_pet_id
	var loy: int = pm.get_pet_loyalty(_selected_pet_id) if s_owned else 0
	var tier := PetManager.get_loyalty_tier_info(loy)

	if _preview_tex:
		var sheet_path: String = String(sdef.get("sheet", ""))
		if not sheet_path.is_empty() and ResourceLoader.exists(sheet_path):
			var atlas := AtlasTexture.new()
			atlas.atlas = load(sheet_path) as Texture2D
			atlas.region = Rect2(0, 0, 32, 32)
			_preview_tex.texture = atlas
			_preview_tex.modulate = Color.WHITE if s_owned else Color(0.25, 0.28, 0.36, 0.85)
		else:
			_preview_tex.texture = null

	if _detail_name_lbl:
		_detail_name_lbl.text = pm.get_pet_nickname(_selected_pet_id) if s_owned else String(sdef.get("name", "Pet"))
		_detail_name_lbl.add_theme_color_override("font_color", sdef.get("accent", Color.WHITE) as Color)
	if _detail_species_lbl:
		_detail_species_lbl.text = "%s • Auto-Loot %.0fpx" % [String(sdef.get("species", "")), float(sdef.get("loot_radius", 68.0))]
	if _loyalty_lbl:
		_loyalty_lbl.text = "Loyalty: %d/100 (%s)" % [loy, String(tier["name"])] if s_owned else "Status: Belum Dimiliki"
		_loyalty_lbl.add_theme_color_override("font_color", (tier["color"] as Color) if s_owned else Color(0.68, 0.72, 0.80))
	if _loyalty_bar:
		_loyalty_bar.value = float(loy)
	if _aura_lbl:
		_aura_lbl.text = "Aura: %s" % String(sdef.get("aura_desc", ""))
	if _obtain_lbl:
		_obtain_lbl.text = "Cara Dapat: %s" % String(sdef.get("obtain_hint", ""))

	if _nickname_input:
		_nickname_input.editable = s_owned
		if not _nickname_input.has_focus():
			_nickname_input.text = pm.get_pet_nickname(_selected_pet_id) if s_owned else ""
	if _save_nick_btn:
		_save_nick_btn.disabled = not s_owned

	if _summon_btn:
		_summon_btn.disabled = not s_owned
		_summon_btn.text = "Istirahatkan" if s_active else "Panggil Pet"

	if _feed_btn:
		var avail_food: StringName = pm.find_available_pet_food(inv) if (pm and inv) else &""
		_feed_btn.disabled = (not s_owned) or (avail_food == &"")
		if avail_food == &"pet_food":
			_feed_btn.text = "Beri Makan (Pet Food +15)"
		elif avail_food == &"river_carp":
			_feed_btn.text = "Beri Makan (River Carp +25)"
		elif avail_food == &"crystal_trout":
			_feed_btn.text = "Beri Makan (Trout +25)"
		else:
			_feed_btn.text = "Beri Makan (Butuh Pet Food/Ikan)"


func _on_save_nickname() -> void:
	var pm := _get_pm()
	if not pm or not pm.has_pet(_selected_pet_id) or not _nickname_input:
		return
	pm.set_pet_nickname(_selected_pet_id, _nickname_input.text)
	_set_status("Nama panggilan diperbarui menjadi '%s'!" % pm.get_pet_nickname(_selected_pet_id), Color(0.56, 0.96, 1.0))
	refresh_ui()


func _refresh_mercenary_tab() -> void:
	var mm := _get_mm()
	if not _pet_list_vbox:
		return
	for ch in _pet_list_vbox.get_children():
		ch.queue_free()

	if _loyalty_bar:
		_loyalty_bar.visible = false
	if _nickname_input and _nickname_input.get_parent():
		(_nickname_input.get_parent() as Control).visible = false
	if _feed_btn:
		_feed_btn.visible = false

	for mid in MercenaryManager.MERC_ORDER:
		var def := MercenaryManager.get_merc_definition(mid)
		var owned: bool = mm != null and mm.has_mercenary(mid)
		var is_act: bool = mm != null and mm.get_active_mercenary_id() == mid
		var btn := Button.new()
		btn.name = "MercRow_%s" % String(mid)
		btn.focus_mode = Control.FOCUS_NONE
		btn.custom_minimum_size = Vector2(0, 44)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if _font_bold:
			btn.add_theme_font_override("font", _font_bold)
		btn.add_theme_font_size_override("font_size", 8)
		var tag: String = "[AKTIF]" if is_act else ("[SIAP]" if owned else "[Terkunci]")
		btn.text = "%s (%s)\n%s" % [String(def["name"]), String(def["title"]), tag]
		var sel: bool = (mid == _selected_merc_id)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.16, 0.24, 0.40, 0.96) if sel else (Color(0.09, 0.13, 0.22, 0.92) if owned else Color(0.06, 0.08, 0.12, 0.78))
		sb.border_color = (def["accent"] as Color) if sel else Color(0.32, 0.44, 0.66, 0.80)
		sb.set_border_width_all(1)
		sb.content_margin_left = 6.0
		sb.content_margin_right = 5.0
		sb.content_margin_top = 3.0
		sb.content_margin_bottom = 3.0
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_color_override("font_color", (def["accent"] as Color) if owned else Color(0.56, 0.60, 0.70))
		var cap_id: StringName = mid
		btn.pressed.connect(func() -> void:
			_selected_merc_id = cap_id
			refresh_ui()
		)
		_pet_list_vbox.add_child(btn)

	var sdef := MercenaryManager.get_merc_definition(_selected_merc_id)
	var s_owned: bool = mm != null and mm.has_mercenary(_selected_merc_id)
	var s_active: bool = mm != null and mm.get_active_mercenary_id() == _selected_merc_id
	if _preview_tex:
		var spath: String = String(sdef.get("sheet", ""))
		if not spath.is_empty() and ResourceLoader.exists(spath):
			var atlas := AtlasTexture.new()
			atlas.atlas = load(spath) as Texture2D
			atlas.region = Rect2(0, 0, 32, 32)
			_preview_tex.texture = atlas
			_preview_tex.modulate = Color.WHITE if s_owned else Color(0.28, 0.30, 0.38, 0.85)
		else:
			_preview_tex.texture = null
	if _detail_name_lbl:
		_detail_name_lbl.text = "%s — %s" % [String(sdef.get("name", "")), String(sdef.get("title", ""))]
		_detail_name_lbl.add_theme_color_override("font_color", sdef.get("accent", Color.WHITE) as Color)
	if _detail_species_lbl:
		_detail_species_lbl.text = "Peran AI: %s" % String(sdef.get("role", ""))
	if _loyalty_lbl:
		_loyalty_lbl.text = "Status: %s" % ("Aktif di Party ★" if s_active else ("Sudah Direkrut" if s_owned else "Belum Direkrut"))
		_loyalty_lbl.add_theme_color_override("font_color", Color(0.48, 1.0, 0.66) if s_owned else Color(0.70, 0.74, 0.82))
	if _aura_lbl:
		_aura_lbl.text = String(sdef.get("aura_desc", ""))
	if _obtain_lbl:
		_obtain_lbl.text = "Kontrak: %s" % String(sdef.get("obtain_hint", ""))
	if _summon_btn:
		_summon_btn.disabled = not s_owned
		_summon_btn.text = "Istirahatkan Rekan" if s_active else "Panggil Rekan AI"


func _on_summon_pressed() -> void:
	if _active_mode_tab == 1:
		var mm := _get_mm()
		if not mm or not mm.has_mercenary(_selected_merc_id):
			return
		var mdef := MercenaryManager.get_merc_definition(_selected_merc_id)
		if mm.get_active_mercenary_id() == _selected_merc_id:
			mm.rest_mercenary()
			_set_status("Rekan AI diistirahatkan.", Color(0.82, 0.88, 0.96))
		else:
			mm.summon_mercenary(_selected_merc_id)
			_set_status("%s bergabung ke garis depan party!" % String(mdef.get("name", "Rekan")), Color(0.48, 1.0, 0.66))
		var am_m := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		if am_m and am_m.has_method("play_sfx_by_id"):
			am_m.play_sfx_by_id(&"equip_item", 0.05)
		refresh_ui()
		return
	var pm := _get_pm()
	if not pm or not pm.has_pet(_selected_pet_id):
		return
	if pm.get_active_pet_id() == _selected_pet_id:
		pm.rest_pet()
		_set_status("Pet diistirahatkan ke dalam kapsul.", Color(0.82, 0.88, 0.96))
	else:
		pm.summon_pet(_selected_pet_id)
		_set_status("%s dipanggil menemani petualangan!" % pm.get_pet_nickname(_selected_pet_id), Color(0.48, 1.0, 0.66))
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"equip_item", 0.05)
	refresh_ui()


func _on_feed_pressed() -> void:
	var pm := _get_pm()
	var inv := _get_inv()
	if not pm or not inv:
		return
	var res := pm.feed_pet(_selected_pet_id, &"", inv)
	if bool(res.get("ok", false)):
		var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		if am and am.has_method("play_sfx_by_id"):
			am.play_sfx_by_id(&"potion_heal", 0.08)
		_set_status("♥ %s senang! Loyalty +%d -> %d/100 (%s)" % [
			pm.get_pet_nickname(_selected_pet_id),
			int(res["gain"]),
			int(res["loyalty"]),
			String(res["tier"]),
		], Color(1.0, 0.72, 0.88))
		if is_inside_tree():
			for p in get_tree().get_nodes_in_group(&"pet_companion"):
				if p is PetCompanion:
					(p as PetCompanion).play_happy_hop("♥")
	else:
		_set_status("Tidak ada Pet Food atau Ikan di tas!", Color(1.0, 0.56, 0.44))
	refresh_ui()


func _set_status(msg: String, col: Color) -> void:
	if _status_lbl:
		_status_lbl.text = msg
		_status_lbl.add_theme_color_override("font_color", col)


func _get_pm() -> PetManager:
	if _target_player and _target_player.pet_manager:
		return _target_player.pet_manager
	return PetManager.get_default()


func _get_mm() -> MercenaryManager:
	if _target_player and _target_player.mercenary_manager:
		return _target_player.mercenary_manager
	return MercenaryManager.get_default()


func _get_inv() -> InventoryManager:
	if _target_player and _target_player.inventory_manager:
		return _target_player.inventory_manager
	return InventoryManager.get_default()
