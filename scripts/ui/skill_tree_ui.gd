class_name SkillTreeUI
extends CanvasLayer

## SkillTreeUI.gd
## Toram-style Classless Free-Build Skill Tree modal for Petualang Untidar (640x360).
## Hotkey: [T] to open/close, [ESC] to close.
## Features:
## - Dynamic Build Title header (Adventurer, Spellblade, Iron Paladin, Fortune Hunter, etc.)
## - Left 8-Tree Selector (ATK, MAG, DEF, AGI, VIT, CRT, BUF, LUK + installed Alternate Tomes)
## - Center 3-Tier Diagram with Toram Point-Threshold Progress Bar (0 -> 3 -> 6 SP) & Lv.0..5 nodes
## - Right Inspector with +1 SP Level-Up, 4-Slot Quick Equip ([R][V][1][2]), [SWAP] Book Swapper,
##   and Alternate Tree Tome Replacer (with automatic 100% SP refund on tree swap!)
## - Respec All (50 Koin) refunding all SP across 8 trees while keeping all learned Books & Tomes.

signal opened
signal closed

const RESPEC_GOLD_COST: int = 50
const TREE_CANVAS_SIZE: Vector2 = Vector2(218.0, 178.0)
const NODE_CARD_SIZE: Vector2 = Vector2(88.0, 44.0)
const SLOT_KEYS: Array[String] = ["[R]", "[V]", "[1]", "[2]"]

var _target_player: Player = null
var _selected_slot_id: StringName = &"attack"
var _selected_node_id: StringName = &""
var _tome_swap_mode: bool = false

var _font_bold: Font = null
var _font_reg: Font = null
var _font_cmp: Font = null

var _header_icon: TextureRect = null
var _header_title: Label = null
var _sp_label: Label = null
var _respec_btn: Button = null

var _tree_list_vbox: VBoxContainer = null
var _tree_slot_buttons: Dictionary = {} # StringName -> Button

var _tree_name_label: Label = null
var _swap_tree_btn: Button = null
var _milestone_bar_fill: ColorRect = null
var _milestone_label: Label = null
var _tree_canvas: Control = null
var _lines_layer: Node2D = null
var _nodes_layer: Control = null
var _summary_label: Label = null

var _detail_icon: TextureRect = null
var _detail_name: Label = null
var _detail_meta: Label = null
var _detail_desc: Label = null
var _invest_btn: Button = null
var _quick_slot_btns: Array[Button] = []

var _context_header_label: Label = null
var _context_list_vbox: VBoxContainer = null

var _loadout_widgets: Array[Dictionary] = []
var _status_label: Label = null

static var instance: SkillTreeUI = null


static func is_any_open() -> bool:
	return instance != null and is_instance_valid(instance) and instance.visible


static func get_default() -> SkillTreeUI:
	return instance


static func open_default(player: Player = null) -> void:
	if instance and is_instance_valid(instance):
		instance.open_ui(player)


func _enter_tree() -> void:
	instance = self
	add_to_group(&"skill_tree_ui")


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	layer = 31
	visible = false
	_font_bold = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	_font_reg = load("res://assets/fonts/untidar_pixel.ttf") as Font
	_font_cmp = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	_build_ui()


func _unhandled_input(event: InputEvent) -> void:
	if DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active():
		return
	if ShopUI.is_any_open() or BankStorageUI.is_any_open() or VictoryUI.is_any_open():
		return
	if is_inside_tree():
		for grp in [&"forge_ui", &"customizer_ui", &"fast_travel_ui", &"intro_cutscene_ui", &"kafra_ui", &"pet_ui", &"fishing_ui", &"codex_ui", &"bounty_board_ui"]:
			for mn in get_tree().get_nodes_in_group(grp):
				if mn is CanvasLayer and (mn as CanvasLayer).visible:
					return
	var gm := get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if gm and "current_state" in gm and int(gm.current_state) != 2:
		return

	var is_toggle_key: bool = false
	if InputMap.has_action("skill_tree") and event.is_action_pressed("skill_tree"):
		is_toggle_key = true
	elif event is InputEventKey:
		var ek := event as InputEventKey
		if ek.pressed and not ek.echo and ek.physical_keycode == KEY_T:
			is_toggle_key = true

	if is_toggle_key:
		toggle_ui()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("pause"):
		close_ui()
		get_viewport().set_input_as_handled()


func toggle_ui() -> void:
	if visible:
		close_ui()
	else:
		open_ui()


func open_ui(player: Player = null) -> void:
	if player:
		_target_player = player
	if InventoryUI.is_any_open() and InventoryUI.instance and is_instance_valid(InventoryUI.instance):
		InventoryUI.instance.close_ui()
	if QuestUI.is_any_open() and QuestUI.instance and is_instance_valid(QuestUI.instance):
		QuestUI.instance.close_ui()
	if FullMapOverlay.is_any_open() and FullMapOverlay.instance and is_instance_valid(FullMapOverlay.instance):
		FullMapOverlay.instance.close_map()

	visible = true
	_tome_swap_mode = false
	_set_player_input_locked(true)
	_ensure_valid_selection()
	refresh_all()
	_set_status("Taruh SP ke salah satu dari 8 Pohon! Tier 2 terbuka di 3 SP, Tier 3 di 6 SP.", Color(0.76, 0.90, 1.0))
	_play_sfx(&"ui_confirm", 0.03)
	opened.emit()


func close_ui() -> void:
	var was_open: bool = visible
	visible = false
	_tome_swap_mode = false
	if was_open:
		_set_player_input_locked(false)
		_play_sfx(&"ui_cancel", 0.03)
	closed.emit()


func _set_player_input_locked(locked: bool) -> void:
	var pl := _resolve_player()
	if not pl:
		return
	if locked:
		pl.lock_gameplay_input(true)
	elif not InventoryUI.is_any_open() and not QuestUI.is_any_open() and not (DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active()):
		pl.unlock_gameplay_input(0.14)


func _resolve_player() -> Player:
	if _target_player and is_instance_valid(_target_player):
		return _target_player
	if is_inside_tree():
		var players := get_tree().get_nodes_in_group(&"player")
		if not players.is_empty():
			_target_player = players[0] as Player
			return _target_player
	return null


func _get_csm() -> ClassSkillManager:
	var pl := _resolve_player()
	if pl and pl.class_skill_manager:
		return pl.class_skill_manager
	return ClassSkillManager.get_default()


func _get_stats() -> CharacterStats:
	var pl := _resolve_player()
	if pl and pl.character_stats:
		return pl.character_stats
	return CharacterStats.get_default()


func _play_sfx(sfx_id: StringName, pitch_var: float = 0.04) -> void:
	if not is_inside_tree():
		return
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(sfx_id, pitch_var)


func _build_ui() -> void:
	var theme_res := load("res://resources/ui/untidar_theme.tres") as Theme

	var catcher := Control.new()
	catcher.name = "ClickCatcher"
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(catcher)

	var dimmer := ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.03, 0.04, 0.09, 0.68)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	catcher.add_child(dimmer)

	var panel := PanelContainer.new()
	panel.name = "SkillTreePanel"
	if theme_res:
		panel.theme = theme_res
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -304.0
	panel.offset_right = 304.0
	panel.offset_top = -164.0
	panel.offset_bottom = 164.0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.05, 0.07, 0.14, 0.98)
	psb.border_color = Color(0.54, 0.82, 1.0, 0.96)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(3)
	psb.content_margin_left = 7.0
	psb.content_margin_right = 7.0
	psb.content_margin_top = 5.0
	psb.content_margin_bottom = 5.0
	panel.add_theme_stylebox_override("panel", psb)
	catcher.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 4)
	panel.add_child(root_vb)

	# --- 1. TOP HEADER BAR ---
	var header_hb := HBoxContainer.new()
	header_hb.add_theme_constant_override("separation", 5)
	root_vb.add_child(header_hb)

	_header_icon = TextureRect.new()
	_header_icon.custom_minimum_size = Vector2(16.0, 16.0)
	_header_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_header_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_header_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_header_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header_hb.add_child(_header_icon)

	_header_title = _make_label("BUILD: ADVENTURER", _font_bold, 9, Color(1.0, 0.93, 0.56))
	_header_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hb.add_child(_header_title)

	_sp_label = _make_label("SP Tersedia: 2", _font_bold, 9, Color(1.0, 0.88, 0.30))
	header_hb.add_child(_sp_label)

	_respec_btn = _make_compact_button("Respec (50G)", Vector2(68.0, 18.0))
	_respec_btn.pressed.connect(_on_respec_pressed)
	header_hb.add_child(_respec_btn)

	var close_btn := _make_compact_button("X", Vector2(20.0, 18.0))
	close_btn.pressed.connect(close_ui)
	header_hb.add_child(close_btn)

	# --- 2. 3-COLUMN SPLIT BODY ---
	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 5)
	root_vb.add_child(body_hb)

	# === LEFT COLUMN (~112px): 8 SKILL TREES LIST ===
	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(114.0, 0.0)
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.04, 0.06, 0.11, 0.96)
	lsb.border_color = Color(0.28, 0.40, 0.60, 0.90)
	lsb.set_border_width_all(1)
	lsb.content_margin_left = 3.0
	lsb.content_margin_right = 3.0
	lsb.content_margin_top = 3.0
	lsb.content_margin_bottom = 3.0
	left_panel.add_theme_stylebox_override("panel", lsb)
	body_hb.add_child(left_panel)

	var left_vb := VBoxContainer.new()
	left_vb.add_theme_constant_override("separation", 2)
	left_panel.add_child(left_vb)

	var l_hdr := _make_label("8 POHON SKILL", _font_bold, 8, Color(0.76, 0.88, 1.0))
	l_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_vb.add_child(l_hdr)

	_tree_list_vbox = VBoxContainer.new()
	_tree_list_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree_list_vbox.add_theme_constant_override("separation", 2)
	left_vb.add_child(_tree_list_vbox)

	for slot_id in ClassSkillManager.BASE_TREE_SLOTS:
		var tbtn := Button.new()
		tbtn.name = "TreeTab_%s" % String(slot_id)
		tbtn.custom_minimum_size = Vector2(106.0, 29.0)
		tbtn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		tbtn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var s_cap: StringName = slot_id
		tbtn.pressed.connect(func() -> void: _on_tree_slot_selected(s_cap))
		_tree_list_vbox.add_child(tbtn)
		_tree_slot_buttons[slot_id] = tbtn

	# === CENTER COLUMN (~228px): TREE HEADER + MILESTONE BAR + DIAGRAM + SUMMARY ===
	var center_vb := VBoxContainer.new()
	center_vb.custom_minimum_size = Vector2(228.0, 0.0)
	center_vb.add_theme_constant_override("separation", 3)
	body_hb.add_child(center_vb)

	var tree_hdr := HBoxContainer.new()
	tree_hdr.add_theme_constant_override("separation", 4)
	center_vb.add_child(tree_hdr)

	_tree_name_label = _make_label("Attack Arts", _font_bold, 8, Color(1.0, 0.88, 0.44))
	_tree_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tree_name_label.clip_text = true
	tree_hdr.add_child(_tree_name_label)

	_swap_tree_btn = _make_compact_button("Ganti Pohon", Vector2(72.0, 17.0))
	_swap_tree_btn.pressed.connect(_on_toggle_tome_swap_mode)
	tree_hdr.add_child(_swap_tree_btn)

	# Toram Point-Threshold Milestone Bar (0 -> 3 -> 6 SP)
	var mile_panel := PanelContainer.new()
	var msb := StyleBoxFlat.new()
	msb.bg_color = Color(0.04, 0.06, 0.12, 0.96)
	msb.border_color = Color(0.32, 0.46, 0.68, 0.88)
	msb.set_border_width_all(1)
	msb.content_margin_left = 4.0
	msb.content_margin_right = 4.0
	msb.content_margin_top = 2.0
	msb.content_margin_bottom = 2.0
	mile_panel.add_theme_stylebox_override("panel", msb)
	center_vb.add_child(mile_panel)

	var mile_holder := Control.new()
	mile_holder.custom_minimum_size = Vector2(216.0, 13.0)
	mile_panel.add_child(mile_holder)

	var mile_bg := ColorRect.new()
	mile_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	mile_bg.color = Color(0.08, 0.11, 0.20, 1.0)
	mile_holder.add_child(mile_bg)

	_milestone_bar_fill = ColorRect.new()
	_milestone_bar_fill.position = Vector2.ZERO
	_milestone_bar_fill.size = Vector2(0.0, 13.0)
	_milestone_bar_fill.color = Color(0.32, 0.72, 0.96, 0.72)
	mile_holder.add_child(_milestone_bar_fill)

	_milestone_label = _make_label("T1(0)  ->  T2(3SP)  ->  T3(6SP) | 0 SP", _font_cmp, 8, Color(0.96, 0.98, 1.0))
	_milestone_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_milestone_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_milestone_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mile_holder.add_child(_milestone_label)

	# 3-Tier Diagram Frame
	var tree_frame := PanelContainer.new()
	tree_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.03, 0.05, 0.11, 0.96)
	tsb.border_color = Color(0.28, 0.42, 0.64, 0.90)
	tsb.set_border_width_all(1)
	tsb.content_margin_left = 3.0
	tsb.content_margin_right = 3.0
	tsb.content_margin_top = 3.0
	tsb.content_margin_bottom = 3.0
	tree_frame.add_theme_stylebox_override("panel", tsb)
	center_vb.add_child(tree_frame)

	_tree_canvas = Control.new()
	_tree_canvas.name = "TreeDiagramCanvas"
	_tree_canvas.custom_minimum_size = TREE_CANVAS_SIZE
	_tree_canvas.clip_contents = true
	tree_frame.add_child(_tree_canvas)

	for tier_idx in range(1, 4):
		var req_s: String = "0" if tier_idx == 1 else ("3" if tier_idx == 2 else "6")
		var tlbl := _make_label("T%d\n%sSP" % [tier_idx, req_s], _font_cmp, 8, Color(0.46, 0.58, 0.78, 0.85))
		tlbl.position = Vector2(2.0, _tier_to_y(tier_idx) - 10.0)
		tlbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tree_canvas.add_child(tlbl)

	_lines_layer = Node2D.new()
	_lines_layer.name = "ConnectorLines"
	_tree_canvas.add_child(_lines_layer)

	_nodes_layer = Control.new()
	_nodes_layer.name = "TreeNodesLayer"
	_nodes_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_nodes_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	_tree_canvas.add_child(_nodes_layer)

	# Cross-Tree Total Bonus Summary
	var sum_panel := PanelContainer.new()
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.04, 0.07, 0.13, 0.94)
	ssb.border_color = Color(0.30, 0.44, 0.64, 0.85)
	ssb.set_border_width_all(1)
	ssb.content_margin_left = 5.0
	ssb.content_margin_right = 5.0
	ssb.content_margin_top = 3.0
	ssb.content_margin_bottom = 3.0
	sum_panel.add_theme_stylebox_override("panel", ssb)
	center_vb.add_child(sum_panel)

	_summary_label = _make_label("", _font_cmp, 8, Color(0.84, 0.93, 1.0))
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sum_panel.add_child(_summary_label)

	# === RIGHT COLUMN (~240px): INSPECTOR + CONTEXTUAL SWAP + 4-SLOT LOADOUT ===
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 4)
	body_hb.add_child(right_vb)

	# 2A. Inspector Card
	var detail_panel := PanelContainer.new()
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.05, 0.08, 0.15, 0.96)
	dsb.border_color = Color(0.38, 0.58, 0.82, 0.92)
	dsb.set_border_width_all(1)
	dsb.content_margin_left = 5.0
	dsb.content_margin_right = 5.0
	dsb.content_margin_top = 4.0
	dsb.content_margin_bottom = 4.0
	detail_panel.add_theme_stylebox_override("panel", dsb)
	right_vb.add_child(detail_panel)

	var detail_vb := VBoxContainer.new()
	detail_vb.add_theme_constant_override("separation", 2)
	detail_panel.add_child(detail_vb)

	var d_top := HBoxContainer.new()
	d_top.add_theme_constant_override("separation", 5)
	detail_vb.add_child(d_top)

	_detail_icon = TextureRect.new()
	_detail_icon.custom_minimum_size = Vector2(20.0, 20.0)
	_detail_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	d_top.add_child(_detail_icon)

	var d_title_vb := VBoxContainer.new()
	d_title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_title_vb.add_theme_constant_override("separation", 0)
	d_top.add_child(d_title_vb)

	_detail_name = _make_label("Pilih Node", _font_bold, 8, Color(1.0, 0.94, 0.62))
	_detail_name.clip_text = true
	d_title_vb.add_child(_detail_name)
	_detail_meta = _make_label("", _font_cmp, 8, Color(0.66, 0.84, 0.98))
	_detail_meta.clip_text = true
	d_title_vb.add_child(_detail_meta)

	_detail_desc = _make_label("", _font_cmp, 8, Color(0.92, 0.95, 1.0))
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.custom_minimum_size = Vector2(0.0, 28.0)
	detail_vb.add_child(_detail_desc)

	var d_act_row := HBoxContainer.new()
	d_act_row.add_theme_constant_override("separation", 3)
	detail_vb.add_child(d_act_row)

	_invest_btn = _make_compact_button("Naikkan Lv (+1 SP)", Vector2(102.0, 19.0))
	_invest_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_invest_btn.pressed.connect(_on_invest_selected_pressed)
	d_act_row.add_child(_invest_btn)

	_quick_slot_btns.clear()
	for i in range(4):
		var sbtn := _make_compact_button(SLOT_KEYS[i], Vector2(26.0, 19.0))
		var s_idx: int = i + 1
		sbtn.pressed.connect(func() -> void: _on_equip_selected_to_slot(s_idx))
		d_act_row.add_child(sbtn)
		_quick_slot_btns.append(sbtn)

	# 2B. Contextual Panel (Book Socket Swapper / Alternate Tree Tome Replacer / Grimoire Library)
	var ctx_panel := PanelContainer.new()
	ctx_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.04, 0.07, 0.13, 0.96)
	csb.border_color = Color(0.88, 0.74, 0.30, 0.84)
	csb.set_border_width_all(1)
	csb.content_margin_left = 5.0
	csb.content_margin_right = 5.0
	csb.content_margin_top = 4.0
	csb.content_margin_bottom = 4.0
	ctx_panel.add_theme_stylebox_override("panel", csb)
	right_vb.add_child(ctx_panel)

	var ctx_vb := VBoxContainer.new()
	ctx_vb.add_theme_constant_override("separation", 3)
	ctx_panel.add_child(ctx_vb)

	_context_header_label = _make_label("SOCKET & PERPUSTAKAAN BUKU", _font_bold, 8, Color(1.0, 0.88, 0.42))
	ctx_vb.add_child(_context_header_label)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ctx_vb.add_child(sc)

	_context_list_vbox = VBoxContainer.new()
	_context_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_context_list_vbox.add_theme_constant_override("separation", 2)
	sc.add_child(_context_list_vbox)

	# 2C. 4-Slot Active Skill Loadout Bar ([R], [V], [1], [2])
	var lo_panel := PanelContainer.new()
	var losb := StyleBoxFlat.new()
	losb.bg_color = Color(0.05, 0.08, 0.16, 0.96)
	losb.border_color = Color(0.46, 0.78, 0.98, 0.92)
	losb.set_border_width_all(1)
	losb.content_margin_left = 4.0
	losb.content_margin_right = 4.0
	losb.content_margin_top = 3.0
	losb.content_margin_bottom = 3.0
	lo_panel.add_theme_stylebox_override("panel", losb)
	right_vb.add_child(lo_panel)

	var lo_vb := VBoxContainer.new()
	lo_vb.add_theme_constant_override("separation", 2)
	lo_panel.add_child(lo_vb)

	var lo_hdr := _make_label("LOADOUT 4 SLOT AKTIF (Klik untuk ganti)", _font_cmp, 8, Color(0.74, 0.90, 1.0))
	lo_vb.add_child(lo_hdr)

	var lo_hb := HBoxContainer.new()
	lo_hb.add_theme_constant_override("separation", 4)
	lo_vb.add_child(lo_hb)

	_loadout_widgets.clear()
	for i in range(4):
		var slot_idx: int = i + 1
		var btn := Button.new()
		btn.name = "LoadoutSlotBtn_%d" % slot_idx
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(52.0, 26.0)
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var cap_i: int = slot_idx
		btn.pressed.connect(func() -> void: _on_cycle_active_slot(cap_i))

		var b_hb := HBoxContainer.new()
		b_hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		b_hb.offset_left = 3.0
		b_hb.offset_right = -3.0
		b_hb.add_theme_constant_override("separation", 3)
		b_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(b_hb)

		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(15.0, 15.0)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b_hb.add_child(ic)

		var t_vb := VBoxContainer.new()
		t_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_vb.add_theme_constant_override("separation", -1)
		t_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b_hb.add_child(t_vb)

		var kl := _make_label(SLOT_KEYS[i], _font_bold, 8, Color(1.0, 0.90, 0.42))
		kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_vb.add_child(kl)

		var nl := _make_label("-", _font_cmp, 8, Color(0.92, 0.96, 1.0))
		nl.clip_text = true
		nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t_vb.add_child(nl)

		lo_hb.add_child(btn)
		_loadout_widgets.append({"btn": btn, "icon": ic, "name": nl})

	# --- 3. BOTTOM STATUS FEEDBACK LINE ---
	_status_label = _make_label("", _font_cmp, 8, Color(0.80, 0.92, 1.0))
	_status_label.clip_text = true
	root_vb.add_child(_status_label)


func _make_label(txt: String, fnt: Font, size_px: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if fnt:
		lbl.add_theme_font_override("font", fnt)
	lbl.add_theme_font_size_override("font_size", size_px)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _make_compact_button(txt: String, min_sz: Vector2) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = min_sz
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		btn.add_theme_font_override("font", _font_cmp)
	btn.add_theme_font_size_override("font_size", 8)
	return btn


func _tier_to_y(tier: int) -> float:
	match clampi(tier, 1, 3):
		1:
			return 28.0
		2:
			return 89.0
		_:
			return 150.0


func _col_to_x(col: int) -> float:
	# 2 crisp spacious columns inside 218px diagram canvas (leaving 20px on left for T1/T2/T3 labels)
	if col <= 0:
		return 68.0
	return 168.0


func _node_center_pos(nd: SkillTreeNodeData) -> Vector2:
	return Vector2(_col_to_x(nd.column), _tier_to_y(nd.tier))


func _ensure_valid_selection() -> void:
	var csm := _get_csm()
	if not csm:
		return
	if not ClassSkillManager.BASE_TREE_SLOTS.has(_selected_slot_id):
		_selected_slot_id = &"attack"
	var tdata := csm.get_slot_tree_data(_selected_slot_id)
	if not tdata or tdata.tree_nodes.is_empty():
		_selected_node_id = &""
		return
	if _selected_node_id == &"" or tdata.get_node_by_id(_selected_node_id) == null:
		_selected_node_id = tdata.tree_nodes[0].node_id


func refresh_all() -> void:
	var csm := _get_csm()
	if not csm:
		return
	_ensure_valid_selection()
	_refresh_header(csm)
	_refresh_tree_list(csm)
	_refresh_tree_diagram(csm)
	_refresh_summary(csm)
	_refresh_inspector(csm)
	_refresh_context_panel(csm)
	_refresh_loadout_bar(csm)


func _refresh_header(csm: ClassSkillManager) -> void:
	var b_title: String = csm.get_dynamic_build_title()
	var b_col: Color = csm.get_dynamic_build_color()
	if _header_icon:
		_header_icon.texture = csm.get_dynamic_build_icon()
	if _header_title:
		_header_title.text = "SKILL TREE  •  %s" % b_title.to_upper()
		_header_title.add_theme_color_override("font_color", b_col.lerp(Color.WHITE, 0.25))

	var avail_sp: int = csm.get_available_skill_points()
	var spent_sp: int = csm.get_total_spent_sp()
	if _sp_label:
		_sp_label.text = "SP Tersedia: %d" % avail_sp
		_sp_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30) if avail_sp > 0 else Color(0.72, 0.80, 0.90))

	if _respec_btn:
		var stats := _get_stats()
		var has_gold: bool = stats != null and stats.gold >= RESPEC_GOLD_COST
		_respec_btn.disabled = (spent_sp <= 0) or not has_gold


func _refresh_tree_list(csm: ClassSkillManager) -> void:
	for slot_id in ClassSkillManager.BASE_TREE_SLOTS:
		var btn := _tree_slot_buttons.get(slot_id) as Button
		if not btn:
			continue
		var td := csm.get_slot_tree_data(slot_id)
		var invested: int = csm.get_tree_invested_sp(slot_id)
		var is_sel: bool = (slot_id == _selected_slot_id)
		var is_tome: bool = csm.is_slot_using_tome(slot_id)
		var accent: Color = td.accent_color if td else Color(0.7, 0.82, 0.96)

		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(2)
		sb.set_border_width_all(2 if is_sel else 1)
		sb.bg_color = accent.darkened(0.68) if is_sel else (Color(0.12, 0.10, 0.05, 0.94) if is_tome else Color(0.06, 0.09, 0.16, 0.92))
		sb.border_color = Color(1.0, 0.90, 0.38) if is_sel else (Color(1.0, 0.82, 0.34, 0.85) if is_tome else Color(accent.r, accent.g, accent.b, 0.50))
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_stylebox_override("focus", sb)

		for ch in btn.get_children():
			ch.queue_free()

		var hb := HBoxContainer.new()
		hb.set_anchors_preset(Control.PRESET_FULL_RECT)
		hb.offset_left = 3.0
		hb.offset_right = -3.0
		hb.add_theme_constant_override("separation", 3)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(hb)

		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(14.0, 14.0)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if td and td.badge_icon:
			ic.texture = td.badge_icon
		hb.add_child(ic)

		var short_name: String = td.display_name.replace(" Arts", "") if td else String(slot_id).capitalize()
		var prefix: String = "★" if is_tome else ""
		var nm := _make_label(prefix + short_name, _font_cmp, 8, Color.WHITE if is_sel else accent.lerp(Color.WHITE, 0.35))
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.clip_text = true
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(nm)

		var sp_col: Color = Color(1.0, 0.88, 0.34) if invested >= 6 else (Color(0.46, 0.94, 1.0) if invested >= 3 else Color(0.62, 0.70, 0.82))
		var sp_lbl := _make_label("%d" % invested, _font_bold, 8, sp_col)
		sp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(sp_lbl)


func _refresh_tree_diagram(csm: ClassSkillManager) -> void:
	for ch in _lines_layer.get_children():
		ch.queue_free()
	for ch in _nodes_layer.get_children():
		ch.queue_free()

	var tdata := csm.get_slot_tree_data(_selected_slot_id)
	if not tdata:
		return

	var invested: int = csm.get_tree_invested_sp(_selected_slot_id)
	var is_tome: bool = csm.is_slot_using_tome(_selected_slot_id)
	if _tree_name_label:
		var badge: String = " ★" if is_tome else ""
		_tree_name_label.text = "[%s] %s%s" % [tdata.short_tag, tdata.display_name, badge]
		_tree_name_label.add_theme_color_override("font_color", tdata.accent_color.lerp(Color.WHITE, 0.25))

	if _swap_tree_btn:
		var unlocked_tomes := csm.get_compatible_tomes_for_slot(_selected_slot_id, true)
		var all_compat := csm.get_compatible_tomes_for_slot(_selected_slot_id, false)
		if _tome_swap_mode:
			_swap_tree_btn.text = "Tutup Tome"
		elif is_tome:
			_swap_tree_btn.text = "★ Ganti Pohon"
		elif not unlocked_tomes.is_empty():
			_swap_tree_btn.text = "★ Ganti (%d)" % unlocked_tomes.size()
		else:
			_swap_tree_btn.text = "Tome (%d)" % all_compat.size()
		_swap_tree_btn.disabled = all_compat.is_empty() and not is_tome

	# Milestone bar progress (0 -> 6 SP)
	var ratio: float = clampf(float(invested) / float(ClassSkillManager.TIER_3_REQUIRED_SP), 0.0, 1.0)
	if _milestone_bar_fill:
		_milestone_bar_fill.size.x = 216.0 * ratio
		_milestone_bar_fill.color = Color(tdata.accent_color.r, tdata.accent_color.g, tdata.accent_color.b, 0.65)
	if _milestone_label:
		var t2_mark: String = "✓" if invested >= 3 else "🔒"
		var t3_mark: String = "✓" if invested >= 6 else "🔒"
		_milestone_label.text = "T1  %sT2(3SP)  %sT3(6SP)  •  %d SP" % [t2_mark, t3_mark, invested]

	# 1. Draw Tier-to-Tier Connector Lines
	for nd in tdata.tree_nodes:
		if not nd:
			continue
		var dst_pos: Vector2 = _node_center_pos(nd)
		var dst_tier_ok: bool = csm.is_node_tier_unlocked(_selected_slot_id, nd)
		for prereq_id in nd.prerequisite_node_ids:
			var prereq_nd := tdata.get_node_by_id(prereq_id)
			if not prereq_nd:
				continue
			var src_pos: Vector2 = _node_center_pos(prereq_nd)
			var line := Line2D.new()
			line.points = PackedVector2Array([src_pos, dst_pos])
			if dst_tier_ok and csm.get_node_level(_selected_slot_id, nd.node_id) > 0:
				line.width = 2.4
				line.default_color = tdata.accent_color.lerp(Color(1.0, 0.92, 0.48), 0.35)
			elif dst_tier_ok:
				line.width = 2.0
				line.default_color = Color(0.55, 0.78, 0.98, 0.85)
			else:
				line.width = 1.5
				line.default_color = Color(0.26, 0.32, 0.44, 0.72)
			_lines_layer.add_child(line)

	# 2. Place Node Cards
	for nd in tdata.tree_nodes:
		if not nd:
			continue
		var card := _build_tree_node_button(csm, tdata, nd)
		_nodes_layer.add_child(card)


func _build_tree_node_button(csm: ClassSkillManager, tdata: ClassData, nd: SkillTreeNodeData) -> Button:
	var lv: int = csm.get_node_level(_selected_slot_id, nd.node_id)
	var max_lv: int = maxi(1, nd.max_level)
	var tier_ok: bool = csm.is_node_tier_unlocked(_selected_slot_id, nd)
	var can_up: bool = csm.can_invest_node(_selected_slot_id, nd.node_id)
	var selected: bool = (nd.node_id == _selected_node_id)
	var eff_sid: StringName = csm.get_node_effective_skill_id(_selected_slot_id, nd.node_id)
	var sdata: SkillData = csm.get_skill_data(eff_sid)
	var is_swapped: bool = nd.is_customizable_socket and eff_sid != nd.default_skill_id and eff_sid != &""
	var eq_slot: int = csm.find_equipped_slot_for_skill(eff_sid) if (sdata and sdata.is_active_skill()) else 0

	var btn := Button.new()
	btn.name = "NodeBtn_%s" % String(nd.node_id)
	btn.size = NODE_CARD_SIZE
	btn.position = _node_center_pos(nd) - NODE_CARD_SIZE * 0.5
	btn.clip_text = true
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var nid_cap: StringName = nd.node_id
	btn.pressed.connect(func() -> void: _on_node_selected(nid_cap))

	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(3)
	sb.set_border_width_all(2 if (selected or nd.is_customizable_socket) else 1)
	if lv > 0:
		sb.bg_color = Color(0.18, 0.14, 0.05, 0.98) if is_swapped else tdata.accent_color.darkened(0.68)
		sb.border_color = Color(1.0, 0.90, 0.34) if (selected or nd.is_customizable_socket) else tdata.accent_color.lerp(Color.WHITE, 0.25)
	elif tier_ok:
		sb.bg_color = Color(0.08, 0.13, 0.22, 0.96)
		sb.border_color = Color(1.0, 0.92, 0.46) if selected else (Color(0.96, 0.78, 0.32, 0.92) if nd.is_customizable_socket else (Color(0.46, 0.88, 1.0, 0.92) if can_up else Color(0.36, 0.46, 0.62, 0.85)))
	else:
		sb.bg_color = Color(0.05, 0.06, 0.11, 0.92)
		sb.border_color = Color(1.0, 0.92, 0.48) if selected else Color(0.28, 0.34, 0.46, 0.80)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("focus", sb)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 3.0
	vb.offset_right = -3.0
	vb.offset_top = 2.0
	vb.offset_bottom = -2.0
	vb.add_theme_constant_override("separation", 0)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(vb)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 3)
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top_hb)

	var icon_rect := TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(15.0, 15.0)
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if sdata and sdata.icon:
		icon_rect.texture = sdata.icon
	elif tdata.badge_icon:
		icon_rect.texture = tdata.badge_icon
	icon_rect.modulate = Color.WHITE if lv > 0 else (Color(0.84, 0.90, 1.0, 0.88) if tier_ok else Color(0.46, 0.50, 0.58, 0.72))
	top_hb.add_child(icon_rect)

	var badge_lbl := _make_label("", _font_cmp, 8, Color(1.0, 0.88, 0.32))
	badge_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not tier_ok:
		badge_lbl.text = "🔒%dSP" % csm.get_node_required_tree_sp(nd)
		badge_lbl.add_theme_color_override("font_color", Color(0.70, 0.56, 0.48))
	elif lv >= max_lv:
		badge_lbl.text = "MAX"
		badge_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
	else:
		badge_lbl.text = "Lv.%d/%d" % [lv, max_lv]
		badge_lbl.add_theme_color_override("font_color", Color(0.48, 0.98, 0.64) if lv > 0 else Color(0.68, 0.84, 1.0))
	top_hb.add_child(badge_lbl)

	var raw_name: String = sdata.skill_name if sdata else (nd.socket_label if not nd.socket_label.is_empty() else "Socket")
	if raw_name.length() > 13:
		raw_name = raw_name.substr(0, 12) + "."
	var name_lbl := _make_label(raw_name, _font_cmp, 8, Color.WHITE if lv > 0 else Color(0.76, 0.82, 0.92))
	name_lbl.clip_text = true
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(name_lbl)

	var bot_lbl := _make_label("", _font_cmp, 8, Color(0.68, 0.82, 0.96))
	bot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if eq_slot >= 1 and eq_slot <= 4:
		var swp_p: String = "★" if is_swapped else ""
		bot_lbl.text = "%sSlot %s" % [swp_p, SLOT_KEYS[eq_slot - 1]]
		bot_lbl.add_theme_color_override("font_color", Color(0.54, 0.96, 1.0))
	elif nd.is_customizable_socket:
		var c_str: String = "Aktif" if nd.allowed_category != SkillData.SkillCategory.PASSIVE else "Pasif"
		bot_lbl.text = ("★SWAP " if is_swapped else "SWAP ") + c_str
		bot_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	else:
		bot_lbl.text = "Aktif" if (sdata and sdata.is_active_skill()) else "Pasif"
	vb.add_child(bot_lbl)

	return btn


func _refresh_summary(csm: ClassSkillManager) -> void:
	if not _summary_label:
		return
	var b: Dictionary = csm.get_aggregated_bonuses()
	var parts: PackedStringArray = PackedStringArray()
	if int(b.get("hp", 0)) != 0:
		parts.append("+%dHP" % int(b["hp"]))
	if int(b.get("atk", 0)) != 0:
		parts.append("+%dATK" % int(b["atk"]))
	if int(b.get("def", 0)) != 0:
		parts.append("+%dDEF" % int(b["def"]))
	if float(b.get("speed", 0.0)) > 0.5:
		parts.append("+%dSPD" % int(round(float(b["speed"]))))
	if float(b.get("crit_chance", 0.0)) > 0.001:
		parts.append("+%d%%Crit" % int(round(float(b["crit_chance"]) * 100.0)))
	if float(b.get("attack_speed_mult", 1.0)) > 1.01:
		parts.append("+%d%%ASPD" % int(round((float(b["attack_speed_mult"]) - 1.0) * 100.0)))
	if float(b.get("stamina", 0.0)) > 0.5:
		parts.append("+%dSTA" % int(round(float(b["stamina"]))))
	if int(b.get("skill_power", 0)) > 0:
		parts.append("+%dMAG" % int(b["skill_power"]))
	if float(b.get("gold_mult", 1.0)) > 1.01:
		parts.append("+%d%%G" % int(round((float(b["gold_mult"]) - 1.0) * 100.0)))
	if float(b.get("drop_rate_bonus", 0.0)) > 0.001:
		parts.append("+%d%%Drop" % int(round(float(b["drop_rate_bonus"]) * 100.0)))

	var bonus_str: String = " ".join(parts) if not parts.is_empty() else "Belum ada bonus pasif"
	_summary_label.text = "Buku: %d/15 | Tome: %d/4 | Total SP: %d\n%s" % [
		csm.learned_book_skills.size(),
		csm.unlocked_tomes.size(),
		csm.get_total_spent_sp(),
		bonus_str
	]


func _refresh_inspector(csm: ClassSkillManager) -> void:
	var tdata := csm.get_slot_tree_data(_selected_slot_id)
	if not tdata:
		return
	var nd := tdata.get_node_by_id(_selected_node_id)
	if not nd:
		return

	var lv: int = csm.get_node_level(_selected_slot_id, nd.node_id)
	var max_lv: int = maxi(1, nd.max_level)
	var tier_ok: bool = csm.is_node_tier_unlocked(_selected_slot_id, nd)
	var can_up: bool = csm.can_invest_node(_selected_slot_id, nd.node_id)
	var eff_sid: StringName = csm.get_node_effective_skill_id(_selected_slot_id, nd.node_id)
	var sdata: SkillData = csm.get_skill_data(eff_sid)

	if _detail_icon:
		_detail_icon.texture = sdata.icon if (sdata and sdata.icon) else tdata.badge_icon

	var fallback_lbl: String = nd.socket_label if not nd.socket_label.is_empty() else "Skill Socket"
	var swap_tag: String = " [SWAP]" if nd.is_customizable_socket else ""
	if _detail_name:
		_detail_name.text = "%s (Lv.%d/%d)%s" % [sdata.skill_name if sdata else fallback_lbl, lv, max_lv, swap_tag]
		_detail_name.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34) if nd.is_customizable_socket else Color(0.95, 0.97, 1.0))

	if _detail_meta:
		if sdata and sdata.is_active_skill():
			var pl := _resolve_player()
			var eff_sta: int = int(round(SkillExecutor.get_effective_stamina_cost(pl, sdata))) if pl else int(round(sdata.stamina_cost))
			var eff_cd: float = SkillExecutor.get_effective_cooldown(pl, sdata) if pl else sdata.cooldown
			var dmg_pct: int = maxi(0, (maxi(1, lv) - 1) * 10)
			_detail_meta.text = "Aktif | STA %d | CD %.1fs | +%d%% Power" % [eff_sta, eff_cd, dmg_pct]
		elif sdata:
			_detail_meta.text = "Pasif Permanen | Bonus ×%d (Naik tiap Lv)" % maxi(1, lv)
		else:
			_detail_meta.text = "Socket Kosong — Naikkan Lv.1 lalu isi Buku Skill"

	if _detail_desc:
		if sdata:
			_detail_desc.text = sdata.description
		else:
			_detail_desc.text = "Socket bebas yang bisa diisi Buku Skill kompatibel. Level node tetap terjaga saat menukar buku!"

	if _invest_btn:
		if lv >= max_lv:
			_invest_btn.text = "✓ MAX (Lv.%d)" % max_lv
			_invest_btn.disabled = true
		elif not tier_ok:
			_invest_btn.text = "Butuh %d SP Pohon" % csm.get_node_required_tree_sp(nd)
			_invest_btn.disabled = true
		elif can_up:
			_invest_btn.text = "Buka Lv.1 (1 SP)" if lv == 0 else "Naik Lv.%d (1 SP)" % (lv + 1)
			_invest_btn.disabled = false
		else:
			_invest_btn.text = "SP Kurang (1 SP)"
			_invest_btn.disabled = true

	var can_equip_active: bool = (sdata != null and sdata.is_active_skill() and csm.is_active_skill_available(sdata.skill_id) and (lv >= 1 or sdata.skill_id in [&"arcane_bolt", &"whirlwind_slash"]))
	for i in range(_quick_slot_btns.size()):
		var sb_btn := _quick_slot_btns[i]
		sb_btn.visible = can_equip_active
		if can_equip_active:
			var is_here: bool = (csm.get_equipped_active_skill_id(i + 1) == sdata.skill_id)
			sb_btn.text = SLOT_KEYS[i] + ("✓" if is_here else "")
			sb_btn.disabled = is_here


func _refresh_context_panel(csm: ClassSkillManager) -> void:
	for ch in _context_list_vbox.get_children():
		ch.queue_free()

	# Mode 1: Alternate Tree Tome Swapper
	if _tome_swap_mode:
		var base_td := csm.get_tree_data(_selected_slot_id)
		var base_name: String = base_td.display_name if base_td else String(_selected_slot_id).capitalize()
		_context_header_label.text = "GANTI POHON SLOT: %s (SP Refund 100%%!)" % base_name.to_upper()

		if csm.is_slot_using_tome(_selected_slot_id):
			var reset_row := HBoxContainer.new()
			reset_row.add_theme_constant_override("separation", 4)
			var rlbl := _make_label("Default: %s" % base_name, _font_cmp, 8, Color(0.76, 0.92, 1.0))
			rlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			reset_row.add_child(rlbl)
			var rbtn := _make_compact_button("Kembalikan", Vector2(62.0, 17.0))
			var sid_cap: StringName = _selected_slot_id
			rbtn.pressed.connect(func() -> void: _on_replace_tree_pressed(sid_cap, sid_cap))
			reset_row.add_child(rbtn)
			_context_list_vbox.add_child(reset_row)

		var compat_tomes := csm.get_compatible_tomes_for_slot(_selected_slot_id, false)
		for td in compat_tomes:
			var unlocked: bool = csm.is_tome_unlocked(td.class_id)
			var active_here: bool = (csm.get_active_tree_id_for_slot(_selected_slot_id) == td.class_id)
			var used_elsewhere: StringName = csm.find_slot_using_tome(td.class_id)
			var in_other: bool = (used_elsewhere != &"" and used_elsewhere != _selected_slot_id)

			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(14.0, 14.0)
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture = td.badge_icon
			row.add_child(ic)

			var nm_txt: String = td.display_name + (" (Aktif)" if active_here else (" (Terkunci)" if not unlocked else ""))
			var lbl := _make_label(nm_txt, _font_cmp, 8, Color(1.0, 0.90, 0.42) if active_here else (Color(0.92, 0.96, 1.0) if unlocked else Color(0.54, 0.58, 0.68)))
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.clip_text = true
			row.add_child(lbl)

			var act_btn := _make_compact_button("Aktif ✓" if active_here else ("Dipakai" if in_other else ("Pasang" if unlocked else "🔒")), Vector2(48.0, 17.0))
			act_btn.disabled = active_here or in_other or not unlocked
			var slot_cap: StringName = _selected_slot_id
			var tome_cap: StringName = td.class_id
			act_btn.pressed.connect(func() -> void: _on_replace_tree_pressed(slot_cap, tome_cap))
			row.add_child(act_btn)
			_context_list_vbox.add_child(row)

		var note := _make_label("Dapatkan Tome Pohon Skill dari Toko, Quest, & Peti Rahasia lalu pelajari di Tas [I]!", _font_cmp, 8, Color(0.68, 0.80, 0.94))
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_context_list_vbox.add_child(note)
		return

	# Mode 2: Selected node is a [SWAP] Socket
	var tdata := csm.get_slot_tree_data(_selected_slot_id)
	var nd := tdata.get_node_by_id(_selected_node_id) if tdata else null
	if nd and nd.is_customizable_socket:
		var lv: int = csm.get_node_level(_selected_slot_id, nd.node_id)
		var cat_lbl: String = "AKTIF" if nd.allowed_category != SkillData.SkillCategory.PASSIVE else "PASIF"
		_context_header_label.text = "[SWAP] SOCKET %s (Lv.%d Tetap Terjaga!)" % [cat_lbl, lv]
		if lv < 1:
			var lock_lbl := _make_label("Naikkan socket ini minimal ke Lv.1 dengan SP untuk memasang / menukar Buku Skill!", _font_cmp, 8, Color(0.96, 0.78, 0.44))
			lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_context_list_vbox.add_child(lock_lbl)
			return

		var eff_sid: StringName = csm.get_node_effective_skill_id(_selected_slot_id, nd.node_id)
		var options: Array[SkillData] = csm.get_compatible_socket_skills(_selected_slot_id, nd.node_id)
		if options.is_empty():
			var emp := _make_label("Belum ada Buku Skill %s dipelajari. Pelajari Grimoire di Tas [I]!" % cat_lbl.to_lower(), _font_cmp, 8, Color(0.76, 0.84, 0.94))
			emp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_context_list_vbox.add_child(emp)
			return

		for opt in options:
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(14.0, 14.0)
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture = opt.icon
			row.add_child(ic)

			var tag: String = " (Def)" if opt.skill_id == nd.default_skill_id else " (Buku)"
			var lbl := _make_label(opt.skill_name + tag, _font_cmp, 8, Color(1.0, 0.92, 0.44) if opt.skill_id == eff_sid else Color(0.90, 0.96, 1.0))
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.clip_text = true
			row.add_child(lbl)

			var sbtn := _make_compact_button("Aktif ✓" if opt.skill_id == eff_sid else "Tukar", Vector2(44.0, 16.0))
			sbtn.disabled = (opt.skill_id == eff_sid)
			var sl_c: StringName = _selected_slot_id
			var nd_c: StringName = nd.node_id
			var op_c: StringName = opt.skill_id
			sbtn.pressed.connect(func() -> void: _on_swap_socket_pressed(sl_c, nd_c, op_c))
			row.add_child(sbtn)
			_context_list_vbox.add_child(row)

		if nd.default_skill_id == &"" and eff_sid != &"":
			var clr := _make_compact_button("Kosongkan Socket", Vector2(100.0, 16.0))
			var sl_c2: StringName = _selected_slot_id
			var nd_c2: StringName = nd.node_id
			clr.pressed.connect(func() -> void: _on_swap_socket_pressed(sl_c2, nd_c2, &""))
			_context_list_vbox.add_child(clr)
		return

	# Mode 3: Grimoire Library Overview (Books & Unlocked Tomes)
	_context_header_label.text = "KOLEKSI BUKU SKILL (%d/15) & TOME (%d/4)" % [csm.learned_book_skills.size(), csm.unlocked_tomes.size()]
	if csm.learned_book_skills.is_empty() and csm.unlocked_tomes.is_empty():
		var none_lbl := _make_label("Temukan Buku Skill & Tome di Toko, Peti Rahasia, Arena, Mini-Boss, & Boss lalu pelajari di Tas [I]!", _font_cmp, 8, Color(0.76, 0.84, 0.94))
		none_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_context_list_vbox.add_child(none_lbl)
		return

	for sid in csm.learned_book_skills:
		var sd := csm.get_skill_data(sid)
		if not sd:
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 3)
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(13.0, 13.0)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture = sd.icon
		row.add_child(ic)

		var lbl := _make_label(sd.skill_name, _font_cmp, 8, Color(0.60, 0.98, 0.74) if sd.is_active_skill() else Color(0.96, 0.88, 0.50))
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		row.add_child(lbl)

		if sd.is_active_skill():
			for slot_i in range(1, 5):
				var eb := _make_compact_button(SLOT_KEYS[slot_i - 1], Vector2(21.0, 15.0))
				var s_cap: StringName = sid
				var i_cap: int = slot_i
				eb.pressed.connect(func() -> void: _on_equip_skill_to_slot(i_cap, s_cap))
				row.add_child(eb)
		else:
			var plbl := _make_label("Pasif", _font_cmp, 8, Color(0.74, 0.82, 0.94))
			row.add_child(plbl)
		_context_list_vbox.add_child(row)


func _refresh_loadout_bar(csm: ClassSkillManager) -> void:
	for i in range(4):
		var w: Dictionary = _loadout_widgets[i]
		var sd: SkillData = csm.get_equipped_active_skill(i + 1)
		var ic := w["icon"] as TextureRect
		var nl := w["name"] as Label
		if ic:
			ic.texture = sd.icon if (sd and sd.icon) else null
			ic.visible = (sd != null and sd.icon != null)
		if nl:
			if sd:
				var sname: String = sd.skill_name
				nl.text = sname.substr(0, 7) if sname.length() > 7 else sname
				nl.add_theme_color_override("font_color", Color(0.94, 0.97, 1.0))
			else:
				nl.text = "Kosong"
				nl.add_theme_color_override("font_color", Color(0.54, 0.60, 0.72))


func _on_tree_slot_selected(slot_id: StringName) -> void:
	_selected_slot_id = slot_id
	_selected_node_id = &""
	_tome_swap_mode = false
	var csm := _get_csm()
	if csm:
		csm.selected_tree_slot = slot_id
	_ensure_valid_selection()
	refresh_all()
	_play_sfx(&"ui_confirm", 0.05)


func _on_node_selected(node_id: StringName) -> void:
	_selected_node_id = node_id
	_tome_swap_mode = false
	refresh_all()
	_play_sfx(&"ui_confirm", 0.06)


func _on_toggle_tome_swap_mode() -> void:
	_tome_swap_mode = not _tome_swap_mode
	refresh_all()
	_play_sfx(&"ui_confirm", 0.04)


func _on_invest_selected_pressed() -> void:
	var csm := _get_csm()
	if not csm or _selected_node_id == &"":
		return
	if csm.invest_node(_selected_slot_id, _selected_node_id):
		var lv: int = csm.get_node_level(_selected_slot_id, _selected_node_id)
		var eff_sid := csm.get_node_effective_skill_id(_selected_slot_id, _selected_node_id)
		var sd := csm.get_skill_data(eff_sid)
		refresh_all()
		_set_status("%s naik ke Lv.%d! Build: %s" % [sd.skill_name if sd else String(_selected_node_id), lv, csm.get_dynamic_build_title()], Color(0.50, 1.0, 0.62))
		_play_sfx(&"level_up", 0.05)
	else:
		_set_status("Belum bisa menaikkan node (cek SP tersedia atau syarat SP Pohon).", Color(1.0, 0.62, 0.48))
		_play_sfx(&"ui_cancel", 0.04)


func _on_swap_socket_pressed(slot_id: StringName, node_id: StringName, new_skill_id: StringName) -> void:
	var csm := _get_csm()
	if not csm:
		return
	if csm.swap_socket_skill(slot_id, node_id, new_skill_id):
		var sd := csm.get_skill_data(new_skill_id)
		var lv: int = csm.get_node_level(slot_id, node_id)
		refresh_all()
		if sd:
			_set_status("Socket ditukar ke %s (Lv.%d tetap terjaga)!" % [sd.skill_name, lv], Color(1.0, 0.90, 0.36))
		else:
			_set_status("Socket dikembalikan ke default.", Color(0.76, 0.88, 1.0))
		_play_sfx(&"quest_complete", 0.04)
	else:
		_set_status("Skill tidak kompatibel atau pasif sudah terpasang di pohon lain!", Color(1.0, 0.60, 0.45))
		_play_sfx(&"ui_cancel", 0.04)


func _on_replace_tree_pressed(slot_id: StringName, new_tree_id: StringName) -> void:
	var csm := _get_csm()
	if not csm:
		return
	var refunded: int = csm.get_tree_invested_sp(slot_id)
	if csm.replace_slot_tree(slot_id, new_tree_id):
		_selected_node_id = &""
		_tome_swap_mode = false
		_ensure_valid_selection()
		refresh_all()
		var td := csm.get_slot_tree_data(slot_id)
		var refund_txt: String = " (+%d SP dikembalikan ke pool!)" % refunded if refunded > 0 else ""
		_set_status("Slot diganti ke %s%s" % [td.display_name if td else String(new_tree_id), refund_txt], Color(1.0, 0.90, 0.36))
		_play_sfx(&"quest_complete", 0.03)
	else:
		_set_status("Gagal mengganti pohon (pastikan Tome sudah terbuka & belum dipakai slot lain).", Color(1.0, 0.60, 0.45))
		_play_sfx(&"ui_cancel", 0.04)


func _on_equip_selected_to_slot(slot_index: int) -> void:
	var csm := _get_csm()
	if not csm or _selected_node_id == &"":
		return
	var sid := csm.get_node_effective_skill_id(_selected_slot_id, _selected_node_id)
	_on_equip_skill_to_slot(slot_index, sid)


func _on_equip_skill_to_slot(slot_index: int, skill_id: StringName) -> void:
	var csm := _get_csm()
	if not csm:
		return
	if csm.equip_active_skill(slot_index, skill_id):
		var sd := csm.get_skill_data(skill_id)
		refresh_all()
		_set_status("%s dipasang ke slot %s!" % [sd.skill_name if sd else String(skill_id), SLOT_KEYS[slot_index - 1]], Color(0.56, 0.96, 1.0))
		_play_sfx(&"ui_confirm", 0.04)


func _on_cycle_active_slot(slot_index: int) -> void:
	var csm := _get_csm()
	if not csm:
		return
	var avail := csm.get_available_active_skills()
	if avail.is_empty():
		return
	var cur_id := csm.get_equipped_active_skill_id(slot_index)
	var cur_idx: int = -1
	for i in range(avail.size()):
		if avail[i].skill_id == cur_id:
			cur_idx = i
			break
	var next_skill: SkillData = avail[(cur_idx + 1) % avail.size()]
	if csm.equip_active_skill(slot_index, next_skill.skill_id):
		refresh_all()
		_set_status("Slot %s -> %s." % [SLOT_KEYS[slot_index - 1], next_skill.skill_name], Color(0.56, 0.96, 1.0))
		_play_sfx(&"ui_confirm", 0.05)


func _on_respec_pressed() -> void:
	var csm := _get_csm()
	if not csm:
		return
	if csm.respec_all_trees(RESPEC_GOLD_COST, _get_stats()):
		refresh_all()
		_set_status("Respec Semua Pohon berhasil (-%dG)! Semua SP kembali; Buku & Tome tetap utuh." % RESPEC_GOLD_COST, Color(1.0, 0.90, 0.36))
		_play_sfx(&"quest_complete", 0.03)
	else:
		_set_status("Respec butuh %d Koin & minimal 1 SP terpakai." % RESPEC_GOLD_COST, Color(1.0, 0.62, 0.48))
		_play_sfx(&"ui_cancel", 0.04)


func _set_status(msg: String, col: Color) -> void:
	if _status_label:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", col)
