class_name SkillTreeUI
extends CanvasLayer

## SkillTreeUI.gd
## Visual 3-Tier Customizable Skill Tree & Class Switcher modal for Petualang Untidar (640x360).
## Hotkey: [T] to open/close, [ESC] to close.
## Features:
## - Class Switcher Bar for unlocked Classes (Novice / Swordsman / Assassin / Mage)
## - Interactive 3-Tier Skill Tree Diagram with Line2D prerequisite connectors
## - Highlighted [SWAP] Socket Nodes replaceable with compatible skills from learned Skill Books
## - Active Skill Loadout [R] & [V] quick selector
## - Respec button (50 Koin) returning all spent SP while preserving learned Skill Books

signal opened
signal closed

const RESPEC_GOLD_COST: int = 50
const TREE_CANVAS_SIZE: Vector2 = Vector2(246.0, 206.0)
const NODE_CARD_SIZE: Vector2 = Vector2(68.0, 48.0)

var _target_player: Player = null
var _selected_node_id: StringName = &""

var _font_bold: Font = null
var _font_reg: Font = null
var _font_cmp: Font = null

var _header_icon: TextureRect = null
var _header_title: Label = null
var _sp_label: Label = null
var _respec_btn: Button = null
var _class_tabs_box: HBoxContainer = null
var _class_tab_buttons: Dictionary = {} # StringName -> Button

var _tree_canvas: Control = null
var _lines_layer: Node2D = null
var _nodes_layer: Control = null
var _summary_label: Label = null

var _detail_icon: TextureRect = null
var _detail_name: Label = null
var _detail_meta: Label = null
var _detail_desc: Label = null
var _unlock_btn: Button = null
var _equip_r_btn: Button = null
var _equip_v_btn: Button = null

var _socket_header_label: Label = null
var _socket_list_vbox: VBoxContainer = null

var _slot1_icon: TextureRect = null
var _slot1_name: Label = null
var _slot1_cycle_btn: Button = null
var _slot2_icon: TextureRect = null
var _slot2_name: Label = null
var _slot2_cycle_btn: Button = null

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
		for grp in [&"forge_ui", &"customizer_ui", &"fast_travel_ui"]:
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
	_set_player_input_locked(true)
	_ensure_valid_selection()
	refresh_all()
	_set_status("Pilih node untuk membuka skill atau menukar [SWAP] Socket dari Buku Skill.", Color(0.76, 0.88, 1.0))
	_play_sfx(&"ui_confirm", 0.03)
	opened.emit()


func close_ui() -> void:
	var was_open: bool = visible
	visible = false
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
	dimmer.color = Color(0.03, 0.04, 0.09, 0.66)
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
	panel.offset_left = -296.0
	panel.offset_right = 296.0
	panel.offset_top = -160.0
	panel.offset_bottom = 160.0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.06, 0.08, 0.16, 0.97)
	psb.border_color = Color(0.56, 0.82, 1.0, 0.96)
	psb.set_border_width_all(2)
	psb.set_corner_radius_all(3)
	psb.content_margin_left = 8.0
	psb.content_margin_right = 8.0
	psb.content_margin_top = 6.0
	psb.content_margin_bottom = 6.0
	panel.add_theme_stylebox_override("panel", psb)
	catcher.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 5)
	panel.add_child(root_vb)

	# --- 1. Top Header Bar ---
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

	_header_title = _make_label("SKILL TREE", _font_bold, 9, Color(1.0, 0.93, 0.56))
	header_hb.add_child(_header_title)

	_class_tabs_box = HBoxContainer.new()
	_class_tabs_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_class_tabs_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_class_tabs_box.add_theme_constant_override("separation", 3)
	header_hb.add_child(_class_tabs_box)

	for cid in ClassSkillManager.CLASS_ORDER:
		var cbtn := _make_compact_button(String(cid).capitalize(), Vector2(56.0, 19.0))
		var cid_cap: StringName = cid
		cbtn.pressed.connect(func() -> void: _on_class_tab_pressed(cid_cap))
		_class_tabs_box.add_child(cbtn)
		_class_tab_buttons[cid] = cbtn

	_sp_label = _make_label("SP: 0", _font_bold, 9, Color(1.0, 0.88, 0.30))
	header_hb.add_child(_sp_label)

	_respec_btn = _make_compact_button("Respec 50G", Vector2(60.0, 19.0))
	_respec_btn.pressed.connect(_on_respec_pressed)
	header_hb.add_child(_respec_btn)

	var close_btn := _make_compact_button("X", Vector2(20.0, 19.0))
	close_btn.pressed.connect(close_ui)
	header_hb.add_child(close_btn)

	# --- 2. Split Main Area ---
	var body_hb := HBoxContainer.new()
	body_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hb.add_theme_constant_override("separation", 8)
	root_vb.add_child(body_hb)

	# === LEFT COLUMN: Visual 3-Tier Skill Tree Canvas + Summary ===
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(252.0, 0.0)
	left_vb.add_theme_constant_override("separation", 4)
	body_hb.add_child(left_vb)

	var tree_frame := PanelContainer.new()
	tree_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.04, 0.06, 0.12, 0.96)
	tsb.border_color = Color(0.28, 0.42, 0.64, 0.90)
	tsb.set_border_width_all(1)
	tsb.content_margin_left = 3.0
	tsb.content_margin_right = 3.0
	tsb.content_margin_top = 3.0
	tsb.content_margin_bottom = 3.0
	tree_frame.add_theme_stylebox_override("panel", tsb)
	left_vb.add_child(tree_frame)

	_tree_canvas = Control.new()
	_tree_canvas.name = "TreeDiagramCanvas"
	_tree_canvas.custom_minimum_size = TREE_CANVAS_SIZE
	_tree_canvas.clip_contents = true
	tree_frame.add_child(_tree_canvas)

	# Subtle Tier labels on far left edge
	for tier_idx in range(1, 4):
		var tlbl := _make_label("T%d" % tier_idx, _font_cmp, 8, Color(0.45, 0.56, 0.74, 0.80))
		tlbl.position = Vector2(2.0, _tier_to_y(tier_idx) - 6.0)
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

	var summary_panel := PanelContainer.new()
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.05, 0.08, 0.14, 0.92)
	ssb.border_color = Color(0.32, 0.44, 0.62, 0.85)
	ssb.set_border_width_all(1)
	ssb.content_margin_left = 5.0
	ssb.content_margin_right = 5.0
	ssb.content_margin_top = 3.0
	ssb.content_margin_bottom = 3.0
	summary_panel.add_theme_stylebox_override("panel", ssb)
	left_vb.add_child(summary_panel)

	_summary_label = _make_label("", _font_cmp, 8, Color(0.84, 0.92, 1.0))
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summary_panel.add_child(_summary_label)

	# === RIGHT COLUMN: Inspector + [SWAP] Socket Swapper + [R]/[V] Loadout ===
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 4)
	body_hb.add_child(right_vb)

	# 2A. Inspector Card
	var detail_panel := PanelContainer.new()
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.05, 0.08, 0.15, 0.95)
	dsb.border_color = Color(0.38, 0.56, 0.80, 0.90)
	dsb.set_border_width_all(1)
	dsb.content_margin_left = 6.0
	dsb.content_margin_right = 6.0
	dsb.content_margin_top = 5.0
	dsb.content_margin_bottom = 5.0
	detail_panel.add_theme_stylebox_override("panel", dsb)
	right_vb.add_child(detail_panel)

	var detail_vb := VBoxContainer.new()
	detail_vb.add_theme_constant_override("separation", 3)
	detail_panel.add_child(detail_vb)

	var d_top := HBoxContainer.new()
	d_top.add_theme_constant_override("separation", 6)
	detail_vb.add_child(d_top)

	_detail_icon = TextureRect.new()
	_detail_icon.custom_minimum_size = Vector2(22.0, 22.0)
	_detail_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	d_top.add_child(_detail_icon)

	var d_title_vb := VBoxContainer.new()
	d_title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_title_vb.add_theme_constant_override("separation", 1)
	d_top.add_child(d_title_vb)

	_detail_name = _make_label("Pilih Node Skill", _font_bold, 9, Color(1.0, 0.94, 0.62))
	d_title_vb.add_child(_detail_name)
	_detail_meta = _make_label("", _font_cmp, 8, Color(0.68, 0.84, 0.98))
	d_title_vb.add_child(_detail_meta)

	_detail_desc = _make_label("", _font_cmp, 8, Color(0.92, 0.95, 1.0))
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.custom_minimum_size = Vector2(0.0, 30.0)
	detail_vb.add_child(_detail_desc)

	var d_btn_row := HBoxContainer.new()
	d_btn_row.add_theme_constant_override("separation", 4)
	detail_vb.add_child(d_btn_row)

	_unlock_btn = _make_compact_button("Buka Node (1 SP)", Vector2(118.0, 20.0))
	_unlock_btn.pressed.connect(_on_unlock_selected_pressed)
	d_btn_row.add_child(_unlock_btn)

	_equip_r_btn = _make_compact_button("Pasang [R]", Vector2(68.0, 20.0))
	_equip_r_btn.pressed.connect(func() -> void: _on_equip_selected_to_slot(1))
	d_btn_row.add_child(_equip_r_btn)

	_equip_v_btn = _make_compact_button("Pasang [V]", Vector2(68.0, 20.0))
	_equip_v_btn.pressed.connect(func() -> void: _on_equip_selected_to_slot(2))
	d_btn_row.add_child(_equip_v_btn)

	# 2B. Socket Swapper / Grimoire Panel
	var socket_panel := PanelContainer.new()
	socket_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var skb := StyleBoxFlat.new()
	skb.bg_color = Color(0.04, 0.07, 0.13, 0.95)
	skb.border_color = Color(0.86, 0.72, 0.30, 0.82)
	skb.set_border_width_all(1)
	skb.content_margin_left = 6.0
	skb.content_margin_right = 6.0
	skb.content_margin_top = 4.0
	skb.content_margin_bottom = 4.0
	socket_panel.add_theme_stylebox_override("panel", skb)
	right_vb.add_child(socket_panel)

	var socket_vb := VBoxContainer.new()
	socket_vb.add_theme_constant_override("separation", 3)
	socket_panel.add_child(socket_vb)

	_socket_header_label = _make_label("SOCKET & PERPUSTAKAAN BUKU SKILL", _font_bold, 8, Color(1.0, 0.88, 0.42))
	socket_vb.add_child(_socket_header_label)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	socket_vb.add_child(sc)

	_socket_list_vbox = VBoxContainer.new()
	_socket_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_socket_list_vbox.add_theme_constant_override("separation", 3)
	sc.add_child(_socket_list_vbox)

	# 2C. Active Skill Loadout [R] & [V]
	var loadout_panel := PanelContainer.new()
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.06, 0.09, 0.17, 0.96)
	lsb.border_color = Color(0.46, 0.76, 0.96, 0.90)
	lsb.set_border_width_all(1)
	lsb.content_margin_left = 6.0
	lsb.content_margin_right = 6.0
	lsb.content_margin_top = 4.0
	lsb.content_margin_bottom = 4.0
	loadout_panel.add_theme_stylebox_override("panel", lsb)
	right_vb.add_child(loadout_panel)

	var loadout_hb := HBoxContainer.new()
	loadout_hb.add_theme_constant_override("separation", 6)
	loadout_panel.add_child(loadout_hb)

	var s1_pair := _build_loadout_slot_widget("[R]", 1)
	_slot1_icon = s1_pair["icon"] as TextureRect
	_slot1_name = s1_pair["name"] as Label
	_slot1_cycle_btn = s1_pair["btn"] as Button
	loadout_hb.add_child(s1_pair["root"] as Control)

	var s2_pair := _build_loadout_slot_widget("[V]", 2)
	_slot2_icon = s2_pair["icon"] as TextureRect
	_slot2_name = s2_pair["name"] as Label
	_slot2_cycle_btn = s2_pair["btn"] as Button
	loadout_hb.add_child(s2_pair["root"] as Control)

	# --- 3. Bottom Status Feedback Line ---
	_status_label = _make_label("", _font_cmp, 8, Color(0.80, 0.92, 1.0))
	_status_label.clip_text = true
	root_vb.add_child(_status_label)


func _build_loadout_slot_widget(key_label: String, slot_index: int) -> Dictionary:
	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 4)

	var key_lbl := _make_label(key_label, _font_bold, 8, Color(1.0, 0.90, 0.42))
	hb.add_child(key_lbl)

	var icon_rect := TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(16.0, 16.0)
	icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(icon_rect)

	var name_lbl := _make_label("-", _font_cmp, 8, Color(0.95, 0.97, 1.0))
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.clip_text = true
	hb.add_child(name_lbl)

	var btn := _make_compact_button("Ganti", Vector2(38.0, 18.0))
	var s_idx: int = slot_index
	btn.pressed.connect(func() -> void: _on_cycle_active_slot(s_idx))
	hb.add_child(btn)

	return {"root": hb, "icon": icon_rect, "name": name_lbl, "btn": btn}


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
			return 34.0
		2:
			return 103.0
		_:
			return 172.0


func _col_to_x(col: int) -> float:
	match clampi(col, 0, 2):
		0:
			return 52.0
		1:
			return 128.0
		_:
			return 204.0


func _node_center_pos(nd: SkillTreeNodeData) -> Vector2:
	return Vector2(_col_to_x(nd.column), _tier_to_y(nd.tier))


func _ensure_valid_selection() -> void:
	var csm := _get_csm()
	if not csm:
		return
	var cdata := csm.get_class_data()
	if not cdata or cdata.tree_nodes.is_empty():
		_selected_node_id = &""
		return
	if _selected_node_id == &"" or cdata.get_node_by_id(_selected_node_id) == null:
		_selected_node_id = cdata.tree_nodes[0].node_id


func refresh_all() -> void:
	var csm := _get_csm()
	if not csm:
		return
	_ensure_valid_selection()
	_refresh_header(csm)
	_refresh_tree_diagram(csm)
	_refresh_summary(csm)
	_refresh_inspector(csm)
	_refresh_socket_panel(csm)
	_refresh_loadout(csm)


func _refresh_header(csm: ClassSkillManager) -> void:
	var cdata := csm.get_class_data()
	if cdata:
		if _header_icon:
			_header_icon.texture = cdata.badge_icon
		if _header_title:
			_header_title.text = "%s (%s)" % [cdata.display_name, cdata.role_tag]
			_header_title.add_theme_color_override("font_color", cdata.accent_color.lerp(Color.WHITE, 0.25))

	var avail_sp: int = csm.get_available_skill_points()
	var spent_sp: int = csm.get_spent_skill_points()
	if _sp_label:
		_sp_label.text = "SP: %d" % avail_sp
		_sp_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30) if avail_sp > 0 else Color(0.72, 0.80, 0.90))

	if _respec_btn:
		var stats := _get_stats()
		var has_gold: bool = stats != null and stats.gold >= RESPEC_GOLD_COST
		var overrides: Dictionary = csm.socket_overrides_by_class.get(csm.active_class_id, {})
		_respec_btn.disabled = (spent_sp <= 0 and overrides.is_empty()) or not has_gold

	for cid in ClassSkillManager.CLASS_ORDER:
		var btn := _class_tab_buttons.get(cid) as Button
		if not btn:
			continue
		var cls := csm.get_class_data(cid)
		var unlocked: bool = csm.is_class_unlocked(cid)
		var is_active: bool = (cid == csm.active_class_id)
		var label_name: String = cls.display_name if cls else String(cid).capitalize()
		btn.text = label_name if unlocked else "🔒 " + label_name.substr(0, 5)

		var sb := StyleBoxFlat.new()
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(2)
		if is_active and cls:
			sb.bg_color = cls.accent_color.darkened(0.62)
			sb.border_color = cls.accent_color.lerp(Color.WHITE, 0.25)
		elif unlocked:
			sb.bg_color = Color(0.09, 0.13, 0.22, 0.95)
			sb.border_color = Color(0.42, 0.56, 0.76, 0.90)
		else:
			sb.bg_color = Color(0.06, 0.08, 0.13, 0.78)
			sb.border_color = Color(0.26, 0.30, 0.40, 0.70)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		btn.add_theme_color_override("font_color", Color.WHITE if is_active else (Color(0.84, 0.92, 1.0) if unlocked else Color(0.54, 0.58, 0.68)))


func _refresh_tree_diagram(csm: ClassSkillManager) -> void:
	for ch in _lines_layer.get_children():
		ch.queue_free()
	for ch in _nodes_layer.get_children():
		ch.queue_free()

	var cdata := csm.get_class_data()
	if not cdata:
		return

	# 1. Draw prerequisite Line2D connectors
	for nd in cdata.tree_nodes:
		if not nd:
			continue
		var dst_pos: Vector2 = _node_center_pos(nd)
		var dst_unlocked: bool = csm.is_node_unlocked(nd.node_id)
		for prereq_id in nd.prerequisite_node_ids:
			var prereq_nd := cdata.get_node_by_id(prereq_id)
			if not prereq_nd:
				continue
			var src_pos: Vector2 = _node_center_pos(prereq_nd)
			var src_unlocked: bool = csm.is_node_unlocked(prereq_id)
			var line := Line2D.new()
			line.points = PackedVector2Array([src_pos, dst_pos])
			if src_unlocked and dst_unlocked:
				line.width = 2.5
				line.default_color = cdata.accent_color.lerp(Color(1.0, 0.92, 0.48), 0.35)
			elif src_unlocked:
				line.width = 2.0
				line.default_color = Color(0.55, 0.76, 0.96, 0.85)
			else:
				line.width = 1.5
				line.default_color = Color(0.28, 0.34, 0.46, 0.72)
			_lines_layer.add_child(line)

	# 2. Place interactive node cards
	for nd in cdata.tree_nodes:
		if not nd:
			continue
		var card := _build_tree_node_button(csm, cdata, nd)
		_nodes_layer.add_child(card)


func _build_tree_node_button(csm: ClassSkillManager, cdata: ClassData, nd: SkillTreeNodeData) -> Button:
	var unlocked: bool = csm.is_node_unlocked(nd.node_id)
	var can_unlock: bool = csm.can_unlock_tree_node(nd.node_id)
	var selected: bool = (nd.node_id == _selected_node_id)
	var eff_sid: StringName = csm.get_node_effective_skill_id(nd.node_id)
	var sdata: SkillData = csm.get_skill_data(eff_sid)
	var is_swapped: bool = nd.is_customizable_socket and eff_sid != nd.default_skill_id and eff_sid != &""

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
	if unlocked:
		sb.bg_color = cdata.accent_color.darkened(0.68) if not is_swapped else Color(0.18, 0.15, 0.05, 0.98)
		sb.border_color = Color(1.0, 0.88, 0.34) if (selected or nd.is_customizable_socket) else cdata.accent_color.lerp(Color.WHITE, 0.22)
	elif can_unlock:
		sb.bg_color = Color(0.08, 0.14, 0.24, 0.96)
		sb.border_color = Color(1.0, 0.92, 0.45) if selected else Color(0.44, 0.88, 1.0, 0.96)
	else:
		sb.bg_color = Color(0.06, 0.07, 0.12, 0.92)
		sb.border_color = Color(1.0, 0.92, 0.48) if selected else (Color(0.66, 0.54, 0.24, 0.78) if nd.is_customizable_socket else Color(0.30, 0.36, 0.48, 0.85))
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
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(vb)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 3)
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top_hb)

	var icon_rect := TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(16.0, 16.0)
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if sdata and sdata.icon:
		icon_rect.texture = sdata.icon
	elif ResourceLoader.exists("res://assets/skills/skill_second_wind.png"):
		icon_rect.texture = load("res://assets/skills/skill_second_wind.png") as Texture2D
	icon_rect.modulate = Color.WHITE if unlocked else (Color(0.86, 0.92, 1.0, 0.90) if can_unlock else Color(0.50, 0.54, 0.62, 0.76))
	top_hb.add_child(icon_rect)

	var tag_lbl := _make_label("", _font_cmp, 8, Color(1.0, 0.88, 0.32))
	tag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if nd.is_customizable_socket:
		tag_lbl.text = "★SWP" if is_swapped else "SWAP"
		tag_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32))
	elif unlocked:
		tag_lbl.text = "OK"
		tag_lbl.add_theme_color_override("font_color", Color(0.46, 0.98, 0.60))
	else:
		tag_lbl.text = "%dSP" % maxi(1, nd.sp_cost)
		tag_lbl.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0) if can_unlock else Color(0.56, 0.60, 0.70))
	top_hb.add_child(tag_lbl)

	var display_txt: String = sdata.skill_name if sdata else (nd.socket_label if not nd.socket_label.is_empty() else "Socket")
	if display_txt.length() > 11:
		display_txt = display_txt.substr(0, 10) + "."
	var name_lbl := _make_label(display_txt, _font_cmp, 8, Color.WHITE if unlocked else Color(0.76, 0.82, 0.92))
	name_lbl.clip_text = true
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(name_lbl)

	var sub_lbl := _make_label("", _font_cmp, 8, Color(0.66, 0.80, 0.96))
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if nd.is_customizable_socket:
		sub_lbl.text = "Aktif" if nd.allowed_category != SkillData.SkillCategory.PASSIVE else "Pasif"
		sub_lbl.add_theme_color_override("font_color", Color(1.0, 0.82, 0.44) if unlocked else Color(0.66, 0.60, 0.44))
	else:
		sub_lbl.text = "Aktif" if (sdata and sdata.is_active_skill()) else "Pasif"
	vb.add_child(sub_lbl)

	return btn


func _refresh_summary(csm: ClassSkillManager) -> void:
	if not _summary_label:
		return
	var cdata := csm.get_class_data()
	var b: Dictionary = csm.get_aggregated_bonuses()
	var w_lbl: String = "Pedang"
	if cdata:
		match cdata.preferred_weapon_style:
			&"dagger":
				w_lbl = "Belati"
			&"staff":
				w_lbl = "Tongkat"
	var parts: PackedStringArray = PackedStringArray()
	if int(b.get("max_hp", 0)) != 0:
		parts.append("+%d HP" % int(b["max_hp"]))
	if int(b.get("attack", 0)) != 0:
		parts.append("+%d ATK" % int(b["attack"]))
	if int(b.get("defense", 0)) != 0:
		parts.append("+%d DEF" % int(b["defense"]))
	if float(b.get("crit_chance", 0.0)) > 0.001:
		parts.append("+%d%% Crit" % int(round(float(b["crit_chance"]) * 100.0)))
	if float(b.get("attack_speed_mult", 1.0)) > 1.01:
		parts.append("+%d%% ASPD" % int(round((float(b["attack_speed_mult"]) - 1.0) * 100.0)))
	if float(b.get("max_stamina", 0.0)) > 0.5:
		parts.append("+%d STA" % int(round(float(b["max_stamina"]))))
	var bonus_str: String = ", ".join(parts) if not parts.is_empty() else "Bonus Dasar"
	var learned_cnt: int = csm.learned_book_skills.size()
	_summary_label.text = "Senjata: %s | Buku: %d/10\nBonus: %s" % [w_lbl, learned_cnt, bonus_str]


func _refresh_inspector(csm: ClassSkillManager) -> void:
	var cdata := csm.get_class_data()
	if not cdata:
		return
	var nd := cdata.get_node_by_id(_selected_node_id)
	if not nd:
		return

	var unlocked: bool = csm.is_node_unlocked(nd.node_id)
	var can_unlock: bool = csm.can_unlock_tree_node(nd.node_id)
	var eff_sid: StringName = csm.get_node_effective_skill_id(nd.node_id)
	var sdata: SkillData = csm.get_skill_data(eff_sid)

	if _detail_icon:
		_detail_icon.texture = sdata.icon if (sdata and sdata.icon) else cdata.badge_icon

	var title_suffix: String = " [SWAP SOCKET]" if nd.is_customizable_socket else ""
	if _detail_name:
		var fallback_lbl: String = nd.socket_label if not nd.socket_label.is_empty() else "Skill Socket"
		_detail_name.text = (sdata.skill_name if sdata else fallback_lbl) + title_suffix
		_detail_name.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34) if nd.is_customizable_socket else Color(0.95, 0.97, 1.0))

	if _detail_meta:
		if sdata and sdata.is_active_skill():
			var pl := _resolve_player()
			var eff_sta: int = int(round(SkillExecutor.get_effective_stamina_cost(pl, sdata))) if pl else int(round(sdata.stamina_cost))
			var eff_cd: float = SkillExecutor.get_effective_cooldown(pl, sdata) if pl else sdata.cooldown
			_detail_meta.text = "%s | %s | STA %d | CD %.1fs" % [sdata.get_category_label(), sdata.get_compatible_classes_label(), eff_sta, eff_cd]
		elif sdata:
			_detail_meta.text = "%s | %s" % [sdata.get_category_label(), sdata.get_compatible_classes_label()]
		else:
			_detail_meta.text = "Socket Kosong — Buka lalu isi dari Buku Skill"

	if _detail_desc:
		if sdata:
			_detail_desc.text = sdata.description
		else:
			_detail_desc.text = "Socket khusus yang bisa diisi skill kompatibel dari Buku Skill (Grimoire) yang sudah dipelajari."

	if _unlock_btn:
		if unlocked:
			_unlock_btn.text = "✓ Node Terbuka"
			_unlock_btn.disabled = true
		elif can_unlock:
			_unlock_btn.text = "Buka Node (%d SP)" % maxi(1, nd.sp_cost)
			_unlock_btn.disabled = false
		else:
			var prereq_ok: bool = true
			for pid in nd.prerequisite_node_ids:
				if not csm.is_node_unlocked(pid):
					prereq_ok = false
					break
			_unlock_btn.text = ("Perlu Prasyarat" if not prereq_ok else "SP Kurang (%d SP)" % maxi(1, nd.sp_cost))
			_unlock_btn.disabled = true

	var show_active_equip: bool = unlocked and sdata != null and sdata.is_active_skill()
	if _equip_r_btn:
		_equip_r_btn.visible = show_active_equip
		if show_active_equip:
			var is_r: bool = (csm.get_equipped_active_skill_id(1) == sdata.skill_id)
			_equip_r_btn.text = "Di [R] ✓" if is_r else "Pasang [R]"
			_equip_r_btn.disabled = is_r
	if _equip_v_btn:
		_equip_v_btn.visible = show_active_equip
		if show_active_equip:
			var is_v: bool = (csm.get_equipped_active_skill_id(2) == sdata.skill_id)
			_equip_v_btn.text = "Di [V] ✓" if is_v else "Pasang [V]"
			_equip_v_btn.disabled = is_v


func _refresh_socket_panel(csm: ClassSkillManager) -> void:
	for ch in _socket_list_vbox.get_children():
		ch.queue_free()

	var cdata := csm.get_class_data()
	if not cdata:
		return
	var nd := cdata.get_node_by_id(_selected_node_id)

	if nd and nd.is_customizable_socket:
		var unlocked: bool = csm.is_node_unlocked(nd.node_id)
		var cat_lbl: String = "Aktif" if nd.allowed_category != SkillData.SkillCategory.PASSIVE else "Pasif"
		_socket_header_label.text = "[SWAP] SOCKET %s — PILIH SKILL DARI BUKU" % cat_lbl.to_upper()
		var eff_sid: StringName = csm.get_node_effective_skill_id(nd.node_id)
		var options: Array[SkillData] = csm.get_compatible_socket_skills(nd.node_id)

		if not unlocked:
			var lock_lbl := _make_label("Buka node socket ini terlebih dahulu dengan SP untuk memasang / menukar Buku Skill.", _font_cmp, 8, Color(0.96, 0.78, 0.44))
			lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_socket_list_vbox.add_child(lock_lbl)
			return

		if options.is_empty():
			var empty_lbl := _make_label("Belum ada Buku Skill %s yang kompatibel. Pelajari Buku Skill di Tas [I]!" % cat_lbl, _font_cmp, 8, Color(0.76, 0.84, 0.94))
			empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_socket_list_vbox.add_child(empty_lbl)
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

			var src_tag: String = " (Default)" if opt.skill_id == nd.default_skill_id else " (Buku)"
			var lbl := _make_label(opt.skill_name + src_tag, _font_cmp, 8, Color(1.0, 0.92, 0.46) if opt.skill_id == eff_sid else Color(0.90, 0.95, 1.0))
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.clip_text = true
			row.add_child(lbl)

			var swap_btn := _make_compact_button("Aktif ✓" if opt.skill_id == eff_sid else "Pasang", Vector2(46.0, 17.0))
			swap_btn.disabled = (opt.skill_id == eff_sid)
			var opt_id: StringName = opt.skill_id
			var node_id_cap: StringName = nd.node_id
			swap_btn.pressed.connect(func() -> void: _on_swap_socket_pressed(node_id_cap, opt_id))
			row.add_child(swap_btn)
			_socket_list_vbox.add_child(row)

		# Allow resetting an empty-default passive socket back to empty if desired
		if nd.default_skill_id == &"" and eff_sid != &"":
			var clr_btn := _make_compact_button("Kosongkan Socket", Vector2(110.0, 17.0))
			var node_id_cap2: StringName = nd.node_id
			clr_btn.pressed.connect(func() -> void: _on_swap_socket_pressed(node_id_cap2, &""))
			_socket_list_vbox.add_child(clr_btn)

		if options.size() == 1 and options[0].skill_id == nd.default_skill_id:
			var tip := _make_label("Tip: Temukan & pelajari Buku Skill di Peti/Toko/Boss lalu tukar socket ini!", _font_cmp, 8, Color(0.68, 0.80, 0.92))
			tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_socket_list_vbox.add_child(tip)
	else:
		_socket_header_label.text = "PERPUSTAKAAN BUKU SKILL (%d/10 DIPELAJARI)" % csm.learned_book_skills.size()
		if csm.learned_book_skills.is_empty():
			var none_lbl := _make_label("Belum ada Buku Skill dipelajari. Temukan Grimoire di Toko, Peti Dungeon, atau Boss lalu pelajari lewat Tas [I]!", _font_cmp, 8, Color(0.76, 0.84, 0.94))
			none_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_socket_list_vbox.add_child(none_lbl)
			return
		for sid in csm.learned_book_skills:
			var sd := csm.get_skill_data(sid)
			if not sd:
				continue
			var compat: bool = sd.is_compatible_with(csm.active_class_id)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 4)
			var ic := TextureRect.new()
			ic.custom_minimum_size = Vector2(14.0, 14.0)
			ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture = sd.icon
			row.add_child(ic)

			var lbl := _make_label("%s (%s)" % [sd.skill_name, sd.get_compatible_classes_label()], _font_cmp, 8, Color(0.60, 0.98, 0.72) if compat else Color(0.62, 0.66, 0.76))
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.clip_text = true
			row.add_child(lbl)

			if compat and sd.is_active_skill():
				var eq_r := _make_compact_button("[R]", Vector2(24.0, 16.0))
				var sid_cap: StringName = sid
				eq_r.pressed.connect(func() -> void: _on_equip_book_active(1, sid_cap))
				row.add_child(eq_r)
				var eq_v := _make_compact_button("[V]", Vector2(24.0, 16.0))
				eq_v.pressed.connect(func() -> void: _on_equip_book_active(2, sid_cap))
				row.add_child(eq_v)
			_socket_list_vbox.add_child(row)


func _refresh_loadout(csm: ClassSkillManager) -> void:
	var s1: SkillData = csm.get_equipped_active_skill(1)
	var s2: SkillData = csm.get_equipped_active_skill(2)
	var avail_count: int = csm.get_available_active_skills().size()

	if _slot1_icon:
		_slot1_icon.texture = s1.icon if s1 else null
	if _slot1_name:
		_slot1_name.text = s1.skill_name if s1 else "-"
	if _slot1_cycle_btn:
		_slot1_cycle_btn.disabled = (avail_count <= 1)

	if _slot2_icon:
		_slot2_icon.texture = s2.icon if s2 else null
	if _slot2_name:
		_slot2_name.text = s2.skill_name if s2 else "-"
	if _slot2_cycle_btn:
		_slot2_cycle_btn.disabled = (avail_count <= 1)


func _on_class_tab_pressed(class_id: StringName) -> void:
	var csm := _get_csm()
	if not csm:
		return
	if not csm.is_class_unlocked(class_id):
		var cls := csm.get_class_data(class_id)
		var cname: String = cls.display_name if cls else String(class_id).capitalize()
		_set_status("Class %s masih terkunci! Dapatkan Emblem-nya dari Quest, Toko Guild, atau Peti Perpus." % cname, Color(1.0, 0.72, 0.42))
		_play_sfx(&"ui_cancel", 0.04)
		return
	if csm.active_class_id == class_id:
		return
	if csm.switch_class(class_id):
		_selected_node_id = &""
		_ensure_valid_selection()
		refresh_all()
		var cls := csm.get_class_data(class_id)
		_set_status("Class aktif berganti menjadi %s! Skill [R]/[V] & stat otomatis disesuaikan." % (cls.display_name if cls else String(class_id)), Color(0.55, 0.98, 0.68))
		_play_sfx(&"ui_confirm", 0.04)


func _on_node_selected(node_id: StringName) -> void:
	_selected_node_id = node_id
	refresh_all()
	_play_sfx(&"ui_confirm", 0.06)


func _on_unlock_selected_pressed() -> void:
	var csm := _get_csm()
	if not csm or _selected_node_id == &"":
		return
	if csm.unlock_tree_node(_selected_node_id):
		var eff_sid := csm.get_node_effective_skill_id(_selected_node_id)
		var sd := csm.get_skill_data(eff_sid)
		refresh_all()
		_set_status("Node terbuka: %s!" % (sd.skill_name if sd else String(_selected_node_id)), Color(0.50, 1.0, 0.62))
		_play_sfx(&"level_up", 0.04)
	else:
		_set_status("Tidak bisa membuka node (cek SP atau node prasyarat).", Color(1.0, 0.62, 0.48))
		_play_sfx(&"ui_cancel", 0.04)


func _on_swap_socket_pressed(node_id: StringName, new_skill_id: StringName) -> void:
	var csm := _get_csm()
	if not csm:
		return
	if csm.swap_socket_skill(node_id, new_skill_id):
		var sd := csm.get_skill_data(new_skill_id)
		refresh_all()
		if sd:
			_set_status("Socket berhasil ditukar ke %s!" % sd.skill_name, Color(1.0, 0.90, 0.36))
		else:
			_set_status("Socket dikembalikan ke default.", Color(0.76, 0.88, 1.0))
		_play_sfx(&"quest_complete", 0.04)
	else:
		_set_status("Skill tidak kompatibel atau sudah terpasang di socket lain!", Color(1.0, 0.60, 0.45))
		_play_sfx(&"ui_cancel", 0.04)


func _on_equip_selected_to_slot(slot_index: int) -> void:
	var csm := _get_csm()
	if not csm or _selected_node_id == &"":
		return
	var sid := csm.get_node_effective_skill_id(_selected_node_id)
	_on_equip_book_active(slot_index, sid)


func _on_equip_book_active(slot_index: int, skill_id: StringName) -> void:
	var csm := _get_csm()
	if not csm:
		return
	if csm.equip_active_skill(slot_index, skill_id):
		var sd := csm.get_skill_data(skill_id)
		var key_str: String = "[R]" if slot_index == 1 else "[V]"
		refresh_all()
		_set_status("%s dipasang ke tombol %s!" % [sd.skill_name if sd else String(skill_id), key_str], Color(0.56, 0.96, 1.0))
		_play_sfx(&"ui_confirm", 0.04)


func _on_cycle_active_slot(slot_index: int) -> void:
	var csm := _get_csm()
	if not csm:
		return
	var avail := csm.get_available_active_skills()
	if avail.size() <= 1:
		return
	var cur_id := csm.get_equipped_active_skill_id(slot_index)
	var cur_idx: int = 0
	for i in range(avail.size()):
		if avail[i].skill_id == cur_id:
			cur_idx = i
			break
	var next_skill: SkillData = avail[(cur_idx + 1) % avail.size()]
	if csm.equip_active_skill(slot_index, next_skill.skill_id):
		var key_str: String = "[R]" if slot_index == 1 else "[V]"
		refresh_all()
		_set_status("Slot %s diganti ke %s." % [key_str, next_skill.skill_name], Color(0.56, 0.96, 1.0))
		_play_sfx(&"ui_confirm", 0.05)


func _on_respec_pressed() -> void:
	var csm := _get_csm()
	if not csm:
		return
	if csm.respec_active_class(RESPEC_GOLD_COST, _get_stats()):
		refresh_all()
		_set_status("Respec berhasil (-%d Koin)! Semua SP dikembalikan & Buku Skill tetap tersimpan." % RESPEC_GOLD_COST, Color(1.0, 0.90, 0.36))
		_play_sfx(&"quest_complete", 0.03)
	else:
		_set_status("Respec butuh %d Koin & minimal 1 node terbuka." % RESPEC_GOLD_COST, Color(1.0, 0.62, 0.48))
		_play_sfx(&"ui_cancel", 0.04)


func _set_status(msg: String, col: Color) -> void:
	if _status_label:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", col)
