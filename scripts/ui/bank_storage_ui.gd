class_name BankStorageUI
extends CanvasLayer

## BankStorageUI.gd
## Pixel-crisp 20-slot Bank Vault Storage UI for Petualang Untidar (640x360).
## Split dual-grid modal: Left = Player Inventory (20 slots), Right = Persistent Bank Vault (20 slots).
## Supports Deposit 1 / Deposit All and Withdraw 1 / Withdraw All while safely protecting Quest Items.

signal bank_opened
signal bank_closed
signal item_deposited(item_id: StringName, quantity: int)
signal item_withdrawn(item_id: StringName, quantity: int)

var _target_player: Player = null
var _selected_side: StringName = &"" # &"inv" or &"bank"
var _selected_slot: int = -1

var _font_bold: Font = null
var _font_cmp: Font = null
var _slot_style_normal: StyleBoxTexture = null
var _slot_style_selected: StyleBoxTexture = null

var _capacity_label: Label = null
var _inv_grid: GridContainer = null
var _bank_grid: GridContainer = null
var _inv_buttons: Array[Button] = []
var _bank_buttons: Array[Button] = []
var _detail_icon: TextureRect = null
var _detail_name: Label = null
var _detail_desc: Label = null
var _action_one_btn: Button = null
var _action_all_btn: Button = null
var _quick_stack_btn: Button = null
var _status_label: Label = null

static var instance: BankStorageUI = null


static func is_any_open() -> bool:
	return instance != null and is_instance_valid(instance) and instance.visible


static func get_default() -> BankStorageUI:
	return instance


static func open_default(player: Player = null) -> void:
	if instance and is_instance_valid(instance):
		instance.open_bank(player)


func _enter_tree() -> void:
	instance = self
	add_to_group(&"bank_storage_ui")


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	layer = 31
	visible = false
	_font_bold = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	_font_cmp = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	_load_slot_styles()
	_build_ui()


func _load_slot_styles() -> void:
	if ResourceLoader.exists("res://assets/ui/slot_frame.png"):
		_slot_style_normal = StyleBoxTexture.new()
		_slot_style_normal.texture = load("res://assets/ui/slot_frame.png") as Texture2D
		_slot_style_normal.texture_margin_left = 4.0
		_slot_style_normal.texture_margin_top = 4.0
		_slot_style_normal.texture_margin_right = 4.0
		_slot_style_normal.texture_margin_bottom = 4.0
	if ResourceLoader.exists("res://assets/ui/slot_frame_selected.png"):
		_slot_style_selected = StyleBoxTexture.new()
		_slot_style_selected.texture = load("res://assets/ui/slot_frame_selected.png") as Texture2D
		_slot_style_selected.texture_margin_left = 4.0
		_slot_style_selected.texture_margin_top = 4.0
		_slot_style_selected.texture_margin_right = 4.0
		_slot_style_selected.texture_margin_bottom = 4.0


func _build_ui() -> void:
	var theme_res := load("res://resources/ui/untidar_theme.tres") as Theme

	var catcher := Control.new()
	catcher.name = "ClickCatcher"
	catcher.set_anchors_preset(Control.PRESET_FULL_RECT)
	catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(catcher)

	var dimmer := ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.03, 0.04, 0.09, 0.62)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	catcher.add_child(dimmer)

	var panel := PanelContainer.new()
	panel.name = "BankPanel"
	if theme_res:
		panel.theme = theme_res
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.5
	panel.anchor_bottom = 0.5
	panel.offset_left = -266.0
	panel.offset_right = 266.0
	panel.offset_top = -146.0
	panel.offset_bottom = 146.0
	var psb := StyleBoxFlat.new()
	psb.bg_color = Color(0.07, 0.10, 0.18, 0.97)
	psb.border_color = Color(0.92, 0.76, 0.34, 0.96)
	psb.set_border_width_all(2)
	psb.content_margin_left = 10.0
	psb.content_margin_right = 10.0
	psb.content_margin_top = 8.0
	psb.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", psb)
	catcher.add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 6)
	panel.add_child(root_vbox)

	# --- HEADER ---
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root_vbox.add_child(header)

	var title_lbl := Label.new()
	title_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _font_bold:
		title_lbl.add_theme_font_override("font", _font_bold)
	title_lbl.add_theme_font_size_override("font_size", 8)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	title_lbl.text = "BRANKAS PENYIMPANAN — BANK KAMPUS UNTIDAR"
	header.add_child(title_lbl)

	_capacity_label = Label.new()
	_capacity_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_capacity_label.add_theme_font_override("font", _font_cmp)
	_capacity_label.add_theme_font_size_override("font_size", 8)
	_capacity_label.add_theme_color_override("font_color", Color(0.72, 0.90, 1.0))
	_capacity_label.text = "Tas 0/40 • Brankas 0/20"
	header.add_child(_capacity_label)

	_quick_stack_btn = Button.new()
	_quick_stack_btn.name = "QuickStackButton"
	_quick_stack_btn.focus_mode = Control.FOCUS_NONE
	_quick_stack_btn.custom_minimum_size = Vector2(82, 20)
	if _font_bold:
		_quick_stack_btn.add_theme_font_override("font", _font_bold)
	_quick_stack_btn.add_theme_font_size_override("font_size", 8)
	_quick_stack_btn.text = "Simpan Cepat"
	_quick_stack_btn.tooltip_text = "Tumpuk otomatis item non-★ dari Tas ke item serupa di Brankas."
	_quick_stack_btn.pressed.connect(quick_stack_to_bank)
	header.add_child(_quick_stack_btn)

	var close_btn := Button.new()
	close_btn.name = "CloseButton"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(54, 20)
	if _font_bold:
		close_btn.add_theme_font_override("font", _font_bold)
	close_btn.add_theme_font_size_override("font_size", 8)
	close_btn.text = "Tutup"
	close_btn.pressed.connect(close_bank)
	header.add_child(close_btn)

	# --- DUAL-PANE BODY (LEFT: BAG 5x4, RIGHT: BANK VAULT 5x4) ---
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	root_vbox.add_child(body)

	var left_pane := _make_storage_pane("TAS PETUALANG (Klik untuk Simpan)", &"inv")
	body.add_child(left_pane)
	var right_pane := _make_storage_pane("BRANKAS BANK — 20 SLOT (Klik untuk Ambil)", &"bank")
	body.add_child(right_pane)

	# --- FOOTER DETAIL & ACTION BAR ---
	var footer_panel := PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.10, 0.14, 0.24, 0.94)
	fsb.border_color = Color(0.34, 0.46, 0.68, 0.88)
	fsb.set_border_width_all(1)
	fsb.content_margin_left = 7.0
	fsb.content_margin_right = 7.0
	fsb.content_margin_top = 5.0
	fsb.content_margin_bottom = 5.0
	footer_panel.add_theme_stylebox_override("panel", fsb)
	root_vbox.add_child(footer_panel)

	var footer_row := HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 8)
	footer_panel.add_child(footer_row)

	_detail_icon = TextureRect.new()
	_detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_detail_icon.custom_minimum_size = Vector2(22, 22)
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	footer_row.add_child(_detail_icon)

	var det_vb := VBoxContainer.new()
	det_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	det_vb.add_theme_constant_override("separation", 1)
	footer_row.add_child(det_vb)

	_detail_name = Label.new()
	_detail_name.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_detail_name.add_theme_font_override("font", _font_bold)
	_detail_name.add_theme_font_size_override("font_size", 8)
	_detail_name.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
	_detail_name.text = "Pilih item di Tas atau Brankas"
	det_vb.add_child(_detail_name)

	_detail_desc = Label.new()
	_detail_desc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_detail_desc.clip_text = true
	if _font_cmp:
		_detail_desc.add_theme_font_override("font", _font_cmp)
	_detail_desc.add_theme_font_size_override("font_size", 8)
	_detail_desc.add_theme_color_override("font_color", Color(0.76, 0.84, 0.94))
	_detail_desc.text = "Simpan kelebihan bahan/equipment agar tas selalu lega!"
	det_vb.add_child(_detail_desc)

	_action_one_btn = Button.new()
	_action_one_btn.name = "TransferOneButton"
	_action_one_btn.focus_mode = Control.FOCUS_NONE
	_action_one_btn.custom_minimum_size = Vector2(68, 22)
	if _font_bold:
		_action_one_btn.add_theme_font_override("font", _font_bold)
	_action_one_btn.add_theme_font_size_override("font_size", 8)
	_action_one_btn.text = "Simpan 1"
	_action_one_btn.disabled = true
	_action_one_btn.pressed.connect(func() -> void: _perform_transfer(false))
	footer_row.add_child(_action_one_btn)

	_action_all_btn = Button.new()
	_action_all_btn.name = "TransferAllButton"
	_action_all_btn.focus_mode = Control.FOCUS_NONE
	_action_all_btn.custom_minimum_size = Vector2(82, 22)
	if _font_bold:
		_action_all_btn.add_theme_font_override("font", _font_bold)
	_action_all_btn.add_theme_font_size_override("font_size", 8)
	_action_all_btn.text = "Simpan Semua"
	_action_all_btn.disabled = true
	_action_all_btn.pressed.connect(func() -> void: _perform_transfer(true))
	footer_row.add_child(_action_all_btn)

	# --- STATUS LINE ---
	_status_label = Label.new()
	_status_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_status_label.add_theme_font_override("font", _font_cmp)
	_status_label.add_theme_font_size_override("font_size", 8)
	_status_label.add_theme_color_override("font_color", Color(0.76, 0.90, 1.0))
	_status_label.text = "Brankas tersimpan aman otomatis di Save Data (Item Quest tidak dapat dititipkan)."
	root_vbox.add_child(_status_label)


func _make_storage_pane(heading: String, side: StringName) -> PanelContainer:
	var pane := PanelContainer.new()
	pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.14, 0.92)
	sb.border_color = Color(0.32, 0.44, 0.66, 0.85) if side == &"inv" else Color(0.86, 0.72, 0.34, 0.88)
	sb.set_border_width_all(1)
	sb.content_margin_left = 7.0
	sb.content_margin_right = 7.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	pane.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	pane.add_child(vb)

	var lbl := Label.new()
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		lbl.add_theme_font_override("font", _font_bold)
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Color(0.78, 0.92, 1.0) if side == &"inv" else Color(1.0, 0.90, 0.46))
	lbl.text = heading
	vb.add_child(lbl)

	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)

	if side == &"inv":
		var scroll := ScrollContainer.new()
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		vb.add_child(scroll)

		var center := CenterContainer.new()
		center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(center)
		center.add_child(grid)
	else:
		var center := CenterContainer.new()
		center.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(center)
		center.add_child(grid)

	var initial_count: int = InventoryManager.DEFAULT_SLOT_CAPACITY if side == &"inv" else 20
	var buttons: Array[Button] = []
	for i in range(initial_count):
		var btn := _create_slot_button(side, i)
		grid.add_child(btn)
		buttons.append(btn)

	if side == &"inv":
		_inv_grid = grid
		_inv_buttons = buttons
	else:
		_bank_grid = grid
		_bank_buttons = buttons
	return pane


func _create_slot_button(side: StringName, slot_idx: int) -> Button:
	var btn := Button.new()
	btn.name = "%sSlot_%d" % [String(side), slot_idx]
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(36, 32)
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _slot_style_normal:
		btn.add_theme_stylebox_override("normal", _slot_style_normal)
	if _slot_style_selected:
		btn.add_theme_stylebox_override("hover", _slot_style_selected)
		btn.add_theme_stylebox_override("pressed", _slot_style_selected)

	var icon_rect := TextureRect.new()
	icon_rect.name = "Icon"
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon_rect.offset_left = 5.0
	icon_rect.offset_top = 4.0
	icon_rect.offset_right = -5.0
	icon_rect.offset_bottom = -4.0
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(icon_rect)

	var qty_lbl := Label.new()
	qty_lbl.name = "Qty"
	qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	qty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	qty_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	qty_lbl.offset_right = -2.0
	qty_lbl.offset_bottom = -1.0
	qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_cmp:
		qty_lbl.add_theme_font_override("font", _font_cmp)
	qty_lbl.add_theme_font_size_override("font_size", 8)
	qty_lbl.add_theme_constant_override("outline_size", 2)
	qty_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	btn.add_child(qty_lbl)

	var up_lbl := Label.new()
	up_lbl.name = "UpgradeBadge"
	up_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	up_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	up_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	up_lbl.offset_left = 2.0
	up_lbl.offset_top = 1.0
	up_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_cmp:
		up_lbl.add_theme_font_override("font", _font_cmp)
	up_lbl.add_theme_font_size_override("font_size", 8)
	up_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.32))
	up_lbl.add_theme_constant_override("outline_size", 2)
	up_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	btn.add_child(up_lbl)

	var cap_side: StringName = side
	var cap_idx: int = slot_idx
	btn.pressed.connect(func() -> void: _on_slot_selected(cap_side, cap_idx))
	return btn


func open_bank(player: Player = null) -> void:
	if InventoryUI.is_any_open() and InventoryUI.instance and is_instance_valid(InventoryUI.instance):
		InventoryUI.instance.close_ui()
	if QuestUI.is_any_open() and QuestUI.instance and is_instance_valid(QuestUI.instance):
		QuestUI.instance.close_ui()
	if ShopUI.is_any_open() and ShopUI.instance and is_instance_valid(ShopUI.instance):
		ShopUI.instance.close_shop()

	_target_player = player
	if not _target_player and is_inside_tree():
		var players := get_tree().get_nodes_in_group(&"player")
		if not players.is_empty():
			_target_player = players[0] as Player

	if _target_player and is_instance_valid(_target_player):
		_target_player.lock_gameplay_input(true)

	_selected_side = &""
	_selected_slot = -1
	visible = true
	_set_status("Pilih item di Tas untuk disimpan, atau di Brankas untuk diambil kembali.", Color(0.76, 0.90, 1.0))
	refresh_ui()
	bank_opened.emit()


func close_bank() -> void:
	if not visible:
		return
	visible = false
	if _target_player and is_instance_valid(_target_player):
		if not InventoryUI.is_any_open() and not QuestUI.is_any_open() and not ShopUI.is_any_open():
			var d_open: bool = DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active()
			if not d_open:
				_target_player.unlock_gameplay_input(0.14)
	bank_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close_bank()
		get_viewport().set_input_as_handled()


func _ensure_inv_slot_buttons(target_count: int) -> void:
	if not _inv_grid:
		return
	var cap: int = maxi(1, target_count)
	while _inv_buttons.size() < cap:
		var idx: int = _inv_buttons.size()
		var btn := _create_slot_button(&"inv", idx)
		_inv_grid.add_child(btn)
		_inv_buttons.append(btn)
	for i in range(_inv_buttons.size()):
		_inv_buttons[i].visible = i < cap


func refresh_ui() -> void:
	var inv := _get_inv()
	var dm := _get_dm()
	var eqm := _get_equip()

	var inv_cap_live: int = inv.get_slot_count() if inv else InventoryManager.DEFAULT_SLOT_CAPACITY
	_ensure_inv_slot_buttons(inv_cap_live)

	var inv_used: int = 0
	for i in range(inv_cap_live):
		var btn := _inv_buttons[i]
		var selected: bool = (_selected_side == &"inv" and _selected_slot == i)
		if _slot_style_normal and _slot_style_selected:
			btn.add_theme_stylebox_override("normal", _slot_style_selected if selected else _slot_style_normal)
		var data: Dictionary = inv.get_slot_data(i) if inv else {}
		if not data.is_empty() and not data.get("is_empty", true):
			inv_used += 1
			var is_fav: bool = bool(data.get("is_favorite", false))
			_render_slot_visual(btn, data.get("item_data") as ItemData, int(data.get("quantity", 1)), eqm, is_fav)
		else:
			_render_slot_visual(btn, null, 0, eqm, false)

	var bank_used: int = 0
	for i in range(_bank_buttons.size()):
		var btn := _bank_buttons[i]
		var selected: bool = (_selected_side == &"bank" and _selected_slot == i)
		if _slot_style_normal and _slot_style_selected:
			btn.add_theme_stylebox_override("normal", _slot_style_selected if selected else _slot_style_normal)
		var bdata: Dictionary = dm.get_bank_slot(i) if (dm and dm.has_method("get_bank_slot")) else {}
		if not bdata.is_empty() and not bdata.get("is_empty", true):
			bank_used += 1
			_render_slot_visual(btn, bdata.get("item_data") as ItemData, int(bdata.get("quantity", 1)), eqm, false)
		else:
			_render_slot_visual(btn, null, 0, eqm, false)

	if _capacity_label:
		var inv_cap: int = inv.slot_capacity if inv else InventoryManager.DEFAULT_SLOT_CAPACITY
		var bank_cap: int = dm.get_bank_capacity() if (dm and dm.has_method("get_bank_capacity")) else 20
		_capacity_label.text = "Tas %d/%d  •  Brankas %d/%d" % [inv_used, inv_cap, bank_used, bank_cap]

	_refresh_detail_bar()


func quick_stack_to_bank() -> int:
	var inv := _get_inv()
	var dm := _get_dm()
	if not inv or not dm or not dm.has_method("get_bank_slot") or not dm.has_method("deposit_to_bank"):
		return 0

	var bank_ids: Dictionary = {}
	var bank_cap: int = dm.get_bank_capacity() if dm.has_method("get_bank_capacity") else 20
	for b_idx in range(bank_cap):
		var bd: Dictionary = dm.get_bank_slot(b_idx)
		if not bd.is_empty() and not bd.get("is_empty", true):
			var biid: StringName = bd.get("item_id", &"") as StringName
			if biid != &"":
				bank_ids[biid] = true

	if bank_ids.is_empty():
		_set_status("Brankas masih kosong — simpan minimal 1 item dulu untuk Simpan Cepat.", Color(0.82, 0.88, 0.96))
		return 0

	var total_moved: int = 0
	for i in range(inv.get_slot_count()):
		if inv.is_slot_favorite(i):
			continue
		var sd := inv.get_slot_data(i)
		if sd.is_empty() or sd.get("is_empty", true):
			continue
		var item := sd.get("item_data") as ItemData
		if not item or not bank_ids.has(item.item_id):
			continue
		if dm.has_method("can_store_item_in_bank") and not dm.can_store_item_in_bank(item):
			continue
		var moved: int = dm.deposit_to_bank(inv, i, -1)
		if moved > 0:
			total_moved += moved
			item_deposited.emit(item.item_id, moved)

	if total_moved > 0:
		var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		if am and am.has_method("play_sfx_by_id"):
			am.play_sfx_by_id(&"equip_item", 0.05)
		_set_status("Simpan Cepat: %d item non-★ otomatis ditumpuk ke Brankas!" % total_moved, Color(0.46, 1.0, 0.64))
	else:
		_set_status("Tidak ada item serupa (non-★) di Tas yang bisa ditumpuk ke Brankas.", Color(0.84, 0.90, 0.98))

	refresh_ui()
	return total_moved


func _render_slot_visual(btn: Button, item: ItemData, qty: int, eqm: EquipmentManager, is_fav: bool = false) -> void:
	var icon_rect := btn.get_node_or_null("Icon") as TextureRect
	var qty_lbl := btn.get_node_or_null("Qty") as Label
	var up_lbl := btn.get_node_or_null("UpgradeBadge") as Label
	if item and qty > 0:
		if icon_rect:
			icon_rect.texture = item.icon
			icon_rect.visible = true
		if qty_lbl:
			qty_lbl.text = str(qty) if qty > 1 else ""
			qty_lbl.visible = true
		if up_lbl:
			var up_lv: int = eqm.get_item_upgrade_level(item.item_id) if (eqm and item is EquipmentData) else 0
			var badge_txt: String = ""
			if is_fav:
				badge_txt += "★"
			if up_lv > 0:
				badge_txt += "+%d" % up_lv
			up_lbl.text = badge_txt
			up_lbl.visible = not badge_txt.is_empty()
	else:
		if icon_rect:
			icon_rect.texture = null
			icon_rect.visible = false
		if qty_lbl:
			qty_lbl.text = ""
			qty_lbl.visible = false
		if up_lbl:
			up_lbl.text = ""
			up_lbl.visible = false


func _on_slot_selected(side: StringName, slot_idx: int) -> void:
	_selected_side = side
	_selected_slot = slot_idx
	refresh_ui()


func _refresh_detail_bar() -> void:
	var item: ItemData = null
	var qty: int = 0
	var dm := _get_dm()
	var inv := _get_inv()
	var eqm := _get_equip()

	if _selected_side == &"inv" and inv and inv.is_valid_slot(_selected_slot):
		var sd := inv.get_slot_data(_selected_slot)
		if not sd.is_empty() and not sd.get("is_empty", true):
			item = sd.get("item_data") as ItemData
			qty = int(sd.get("quantity", 0))
	elif _selected_side == &"bank" and dm and dm.has_method("get_bank_slot"):
		var bd: Dictionary = dm.get_bank_slot(_selected_slot)
		if not bd.is_empty() and not bd.get("is_empty", true):
			item = bd.get("item_data") as ItemData
			qty = int(bd.get("quantity", 0))

	if not item or qty <= 0:
		if _detail_icon:
			_detail_icon.texture = null
		if _detail_name:
			_detail_name.text = "Pilih item di Tas atau Brankas"
			_detail_name.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96))
		if _detail_desc:
			_detail_desc.text = "Klik slot terisi di kiri untuk menyimpan, atau di kanan untuk mengambil."
		if _action_one_btn:
			_action_one_btn.disabled = true
		if _action_all_btn:
			_action_all_btn.disabled = true
		return

	if _detail_icon:
		_detail_icon.texture = item.icon
	var up_lv: int = eqm.get_item_upgrade_level(item.item_id) if (eqm and item is EquipmentData) else 0
	var up_suffix: String = " +%d" % up_lv if up_lv > 0 else ""
	if _detail_name:
		_detail_name.text = "%s%s  (x%d)" % [item.item_name, up_suffix, qty]
		_detail_name.add_theme_color_override("font_color", item.get_rarity_color())
	if _detail_desc:
		_detail_desc.text = item.description

	if _selected_side == &"inv":
		var storable: bool = dm.can_store_item_in_bank(item) if (dm and dm.has_method("can_store_item_in_bank")) else true
		if _action_one_btn:
			_action_one_btn.text = "Simpan 1"
			_action_one_btn.disabled = not storable
		if _action_all_btn:
			_action_all_btn.text = "Simpan Semua"
			_action_all_btn.disabled = not storable
		if not storable:
			_set_status("Item Quest / Kunci Labirin tidak boleh dititipkan di brankas!", Color(1.0, 0.62, 0.44))
	else:
		if _action_one_btn:
			_action_one_btn.text = "Ambil 1"
			_action_one_btn.disabled = false
		if _action_all_btn:
			_action_all_btn.text = "Ambil Semua"
			_action_all_btn.disabled = false


func _perform_transfer(move_all: bool) -> void:
	var dm := _get_dm()
	var inv := _get_inv()
	if not dm or not inv or _selected_slot < 0:
		return
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null

	if _selected_side == &"inv":
		var sd := inv.get_slot_data(_selected_slot)
		var item := sd.get("item_data") as ItemData
		if not item:
			return
		var qty_req: int = -1 if move_all else 1
		var moved: int = dm.deposit_to_bank(inv, _selected_slot, qty_req)
		if moved > 0:
			if am and am.has_method("play_sfx_by_id"):
				am.play_sfx_by_id(&"equip_item", 0.04)
			_set_status("Tersimpan %dx %s ke Brankas Bank!" % [moved, item.item_name], Color(0.46, 1.0, 0.64))
			item_deposited.emit(item.item_id, moved)
		else:
			_set_status("Brankas penuh atau item tidak bisa disimpan!", Color(1.0, 0.46, 0.42))
	elif _selected_side == &"bank":
		var bd: Dictionary = dm.get_bank_slot(_selected_slot)
		var item := bd.get("item_data") as ItemData
		if not item:
			return
		var qty_req: int = -1 if move_all else 1
		var moved: int = dm.withdraw_from_bank(inv, _selected_slot, qty_req)
		if moved > 0:
			if am and am.has_method("play_sfx_by_id"):
				am.play_sfx_by_id(&"item_pickup", 0.04)
			_set_status("Mengambil %dx %s dari Brankas ke Tas!" % [moved, item.item_name], Color(0.56, 0.94, 1.0))
			item_withdrawn.emit(item.item_id, moved)
		else:
			_set_status("Tas penuh! Kosongkan slot inventaris terlebih dahulu.", Color(1.0, 0.46, 0.42))

	refresh_ui()


func _set_status(msg: String, col: Color) -> void:
	if _status_label:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", col)


func _get_inv() -> InventoryManager:
	if _target_player and _target_player.inventory_manager:
		return _target_player.inventory_manager
	return InventoryManager.get_default()


func _get_equip() -> EquipmentManager:
	if _target_player and _target_player.equipment_manager:
		return _target_player.equipment_manager
	return EquipmentManager.get_default()


func _get_dm() -> Node:
	return get_node_or_null("/root/DataManager") if is_inside_tree() else null
