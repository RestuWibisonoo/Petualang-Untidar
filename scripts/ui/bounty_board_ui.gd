class_name BountyBoardUI
extends CanvasLayer

## BountyBoardUI.gd
## Classic Ragnarok Online Eden Group Repeating Bounty Hunting Board (640x360 pixel-crisp).
## Allows holding up to 2 repeatable hunting contracts across 3 tiers (E-D, C-B, A-S),
## tracking kills in real-time via DataManager/EventBus, claiming Gold/EXP/Items, and rerolling.

signal opened
signal closed

static var instance: BountyBoardUI = null

var _target_player: Player = null
var _active_filter: String = "board" # "board", "E-D", "C-B", "A-S"

var _font_bold: Font = null
var _font_cmp: Font = null
var _summary_label: Label = null
var _status_label: Label = null
var _active_row: HBoxContainer = null
var _cards_grid: GridContainer = null
var _filter_buttons: Dictionary = {}


static func is_any_open() -> bool:
	return instance != null and is_instance_valid(instance) and instance.visible


static func get_default() -> BountyBoardUI:
	return instance


static func open_default(player: Player = null) -> bool:
	if instance and is_instance_valid(instance):
		instance.open_board(player)
		return true
	return false


func _enter_tree() -> void:
	instance = self
	add_to_group(&"bounty_board_ui")


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	layer = 31
	visible = false
	_font_bold = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	_font_cmp = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	_build_ui()
	if is_inside_tree():
		var dm := get_node_or_null("/root/DataManager")
		if dm and dm.has_signal("bounties_changed") and not dm.bounties_changed.is_connected(_refresh_all):
			dm.bounties_changed.connect(_refresh_all)


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.03, 0.08, 0.74)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(cc)

	var panel := PanelContainer.new()
	panel.name = "BountyBoardPanel"
	panel.custom_minimum_size = Vector2(548.0, 312.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.075, 0.085, 0.145, 0.98)
	sb.border_color = Color(0.94, 0.76, 0.30, 0.96)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	panel.add_theme_stylebox_override("panel", sb)
	cc.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 5)
	panel.add_child(root_vb)

	# Header Row
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	root_vb.add_child(hdr)

	var title := Label.new()
	title.text = "PAPAN BOUNTY BERBURU"
	title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		title.add_theme_font_override("font", _font_bold)
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	hdr.add_child(title)

	_summary_label = Label.new()
	_summary_label.text = "Aktif: 0/2 | Selesai: 0"
	_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_summary_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_summary_label.add_theme_font_override("font", _font_cmp)
	_summary_label.add_theme_font_size_override("font_size", 8)
	_summary_label.add_theme_color_override("font_color", Color(0.76, 0.92, 1.0))
	hdr.add_child(_summary_label)

	var reroll_btn := _make_btn("Acak Ulang (20G)", Color(0.54, 0.84, 1.0), Vector2(100.0, 20.0))
	reroll_btn.name = "RerollBountyButton"
	reroll_btn.pressed.connect(_on_reroll_pressed)
	hdr.add_child(reroll_btn)

	var close_btn := _make_btn("X", Color(0.92, 0.46, 0.46), Vector2(24.0, 20.0))
	close_btn.name = "CloseBountyButton"
	close_btn.pressed.connect(close_board)
	hdr.add_child(close_btn)

	# Active Bounties Strip (up to 2)
	var active_box := PanelContainer.new()
	var asb := StyleBoxFlat.new()
	asb.bg_color = Color(0.05, 0.08, 0.14, 0.94)
	asb.border_color = Color(0.36, 0.56, 0.84, 0.72)
	asb.set_border_width_all(1)
	asb.content_margin_left = 6.0
	asb.content_margin_right = 6.0
	asb.content_margin_top = 4.0
	asb.content_margin_bottom = 4.0
	active_box.add_theme_stylebox_override("panel", asb)
	root_vb.add_child(active_box)

	_active_row = HBoxContainer.new()
	_active_row.add_theme_constant_override("separation", 6)
	active_box.add_child(_active_row)

	# Filter Tabs
	var tabs_row := HBoxContainer.new()
	tabs_row.add_theme_constant_override("separation", 4)
	root_vb.add_child(tabs_row)

	for fspec in [
		{"key": "board", "label": "Papan Pilihan"},
		{"key": "E-D", "label": "Tier E-D (Plains)"},
		{"key": "C-B", "label": "Tier C-B (Forest/Crypt)"},
		{"key": "A-S", "label": "Tier A-S (Ruins/MVP)"},
	]:
		var fkey: String = String(fspec["key"])
		var fb := _make_btn(String(fspec["label"]), Color(0.46, 0.62, 0.88), Vector2(0.0, 20.0))
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.pressed.connect(func() -> void:
			_active_filter = fkey
			_play_sfx(&"ui_click")
			_refresh_all()
		)
		tabs_row.add_child(fb)
		_filter_buttons[fkey] = fb

	# Scrollable Contract Cards
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scroll)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 2
	_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_grid.add_theme_constant_override("h_separation", 6)
	_cards_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_cards_grid)

	_status_label = Label.new()
	_status_label.text = "Ambil hingga 2 kontrak sekaligus — bisa diulang tanpa batas!"
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_status_label.add_theme_font_override("font", _font_cmp)
	_status_label.add_theme_font_size_override("font_size", 8)
	_status_label.add_theme_color_override("font_color", Color(0.76, 0.96, 0.78))
	root_vb.add_child(_status_label)


func _make_btn(txt: String, border_col: Color, min_sz: Vector2) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_sz
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		b.add_theme_font_override("font", _font_cmp)
	b.add_theme_font_size_override("font_size", 8)
	b.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.16, 0.28, 0.96)
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.18, 0.26, 0.44, 1.0)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("focus", sbh)
	return b


func open_board(player: Player = null) -> void:
	_target_player = player
	if not _target_player and is_inside_tree():
		var pls := get_tree().get_nodes_in_group(&"player")
		if not pls.is_empty():
			_target_player = pls[0] as Player
	visible = true
	if _target_player and is_instance_valid(_target_player):
		_target_player.lock_gameplay_input(true)
	if _status_label:
		_status_label.text = "Ambil hingga 2 kontrak sekaligus — bisa diulang tanpa batas!"
	_refresh_all()
	_play_sfx(&"ui_click")
	opened.emit()


func close_board() -> void:
	var was_open: bool = visible
	visible = false
	if was_open and _target_player and is_instance_valid(_target_player):
		_target_player.unlock_gameplay_input(0.12)
	if was_open:
		closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		close_board()
		get_viewport().set_input_as_handled()


func _refresh_all() -> void:
	if not is_inside_tree():
		return
	var dm := get_node_or_null("/root/DataManager")
	if not dm:
		return

	var active_dict: Dictionary = dm.get_active_bounties() if dm.has_method("get_active_bounties") else {}
	var done_cnt: int = int(dm.total_bounties_completed) if "total_bounties_completed" in dm else 0
	if _summary_label:
		_summary_label.text = "Aktif: %d/%d | Selesai: %d" % [active_dict.size(), DataManager.MAX_ACTIVE_BOUNTIES, done_cnt]

	# Highlight active filter tab
	for fk in _filter_buttons.keys():
		var btn := _filter_buttons[fk] as Button
		if btn:
			btn.modulate = Color(1.0, 0.94, 0.56) if String(fk) == _active_filter else Color(0.82, 0.88, 0.98)

	# Rebuild Active Strip
	if _active_row:
		for ch in _active_row.get_children():
			ch.queue_free()
		if active_dict.is_empty():
			var empty_lbl := Label.new()
			empty_lbl.text = "Belum ada kontrak aktif — pilih kontrak di bawah untuk mulai berburu!"
			empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			if _font_cmp:
				empty_lbl.add_theme_font_override("font", _font_cmp)
			empty_lbl.add_theme_font_size_override("font_size", 8)
			empty_lbl.add_theme_color_override("font_color", Color(0.68, 0.76, 0.88))
			_active_row.add_child(empty_lbl)
		else:
			for bid_v in active_dict.keys():
				var bid: StringName = bid_v as StringName
				var def: Dictionary = dm.get_bounty_definition(bid)
				if def.is_empty():
					continue
				var prog: int = int(active_dict[bid])
				var req: int = int(def.get("target_count", 1))
				var ready: bool = prog >= req
				var slot_box := HBoxContainer.new()
				slot_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				slot_box.add_theme_constant_override("separation", 4)
				var lbl := Label.new()
				lbl.text = "%s (%d/%d)" % [String(def["title"]), prog, req]
				lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				lbl.clip_text = true
				if _font_cmp:
					lbl.add_theme_font_override("font", _font_cmp)
				lbl.add_theme_font_size_override("font_size", 8)
				lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.34) if ready else Color(0.56, 0.92, 1.0))
				slot_box.add_child(lbl)
				if ready:
					var cbtn := _make_btn("Klaim!", Color(1.0, 0.86, 0.28), Vector2(54.0, 18.0))
					cbtn.pressed.connect(func() -> void: _on_claim_bounty(bid))
					slot_box.add_child(cbtn)
				else:
					var abtn := _make_btn("Batal", Color(0.76, 0.44, 0.44), Vector2(44.0, 18.0))
					abtn.pressed.connect(func() -> void: _on_abandon_bounty(bid))
					slot_box.add_child(abtn)
				_active_row.add_child(slot_box)

	# Rebuild Contract Cards Grid
	if _cards_grid:
		for ch in _cards_grid.get_children():
			ch.queue_free()
		var list_ids: Array[StringName] = []
		if _active_filter == "board":
			list_ids = dm.get_board_bounty_ids()
		else:
			for b in DataManager.BOUNTY_CATALOG:
				if String(b["tier"]) == _active_filter:
					list_ids.append(b["id"] as StringName)
		for bid in list_ids:
			var def: Dictionary = dm.get_bounty_definition(bid)
			if not def.is_empty():
				_cards_grid.add_child(_build_contract_card(dm, def))


func _build_contract_card(dm: Node, def: Dictionary) -> PanelContainer:
	var bid: StringName = def["id"] as StringName
	var tier: String = String(def.get("tier", "E-D"))
	var tier_col: Color = Color(0.46, 0.94, 0.62)
	if tier == "C-B":
		tier_col = Color(0.50, 0.82, 1.0)
	elif tier == "A-S":
		tier_col = Color(1.0, 0.72, 0.34)

	var is_act: bool = dm.is_bounty_active(bid)
	var ready: bool = dm.is_bounty_ready_to_claim(bid)
	var prog: int = dm.get_bounty_progress(bid)
	var req: int = int(def.get("target_count", 1))

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.11, 0.14, 0.22, 0.96) if not ready else Color(0.16, 0.15, 0.08, 0.98)
	csb.border_color = Color(1.0, 0.88, 0.32) if ready else (tier_col if is_act else Color(0.32, 0.40, 0.56, 0.84))
	csb.set_border_width_all(1)
	csb.content_margin_left = 7.0
	csb.content_margin_right = 7.0
	csb.content_margin_top = 5.0
	csb.content_margin_bottom = 5.0
	card.add_theme_stylebox_override("panel", csb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	card.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 4)
	vb.add_child(top)

	var t_lbl := Label.new()
	t_lbl.text = "[%s]" % tier
	if _font_bold:
		t_lbl.add_theme_font_override("font", _font_bold)
	t_lbl.add_theme_font_size_override("font_size", 8)
	t_lbl.add_theme_color_override("font_color", tier_col)
	top.add_child(t_lbl)

	var name_lbl := Label.new()
	name_lbl.text = String(def["title"])
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.clip_text = true
	if _font_bold:
		name_lbl.add_theme_font_override("font", _font_bold)
	name_lbl.add_theme_font_size_override("font_size", 8)
	name_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84))
	top.add_child(name_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = "%s (%s)" % [String(def["desc"]), String(def.get("zone_hint", ""))]
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _font_cmp:
		desc_lbl.add_theme_font_override("font", _font_cmp)
	desc_lbl.add_theme_font_size_override("font_size", 8)
	desc_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	vb.add_child(desc_lbl)

	var rew_parts: PackedStringArray = PackedStringArray([
		"%dG" % int(def.get("gold", 0)),
		"%d EXP" % int(def.get("exp", 0)),
	])
	for it in (def.get("items", []) as Array):
		var iid: StringName = it["id"] as StringName
		var res: ItemData = dm.resolve_item_resource(iid) as ItemData
		var iname: String = res.item_name if res else String(iid)
		rew_parts.append("%dx %s" % [int(it["qty"]), iname])
	var rew_lbl := Label.new()
	rew_lbl.text = "Hadiah: %s" % ", ".join(rew_parts)
	rew_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _font_cmp:
		rew_lbl.add_theme_font_override("font", _font_cmp)
	rew_lbl.add_theme_font_size_override("font_size", 8)
	rew_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46))
	vb.add_child(rew_lbl)

	var act_btn := _make_btn("Ambil Kontrak", tier_col, Vector2(0.0, 20.0))
	if ready:
		act_btn.text = "★ Klaim Hadiah! (%d/%d)" % [prog, req]
		act_btn.pressed.connect(func() -> void: _on_claim_bounty(bid))
	elif is_act:
		act_btn.text = "[Aktif: %d/%d]" % [prog, req]
		act_btn.disabled = true
	else:
		var full: bool = dm.get_active_bounty_count() >= DataManager.MAX_ACTIVE_BOUNTIES
		act_btn.text = "Slot Penuh (2/2)" if full else "Ambil Kontrak"
		act_btn.disabled = full
		act_btn.pressed.connect(func() -> void: _on_accept_bounty(bid))
	vb.add_child(act_btn)
	return card


func _on_accept_bounty(bounty_id: StringName) -> void:
	var dm := get_node_or_null("/root/DataManager")
	if dm and dm.accept_bounty(bounty_id):
		_play_sfx(&"ui_click")
		var def: Dictionary = dm.get_bounty_definition(bounty_id)
		if _status_label:
			_status_label.text = "Kontrak diambil: %s!" % String(def.get("title", String(bounty_id)))
		_refresh_all()


func _on_abandon_bounty(bounty_id: StringName) -> void:
	var dm := get_node_or_null("/root/DataManager")
	if dm and dm.abandon_bounty(bounty_id):
		_play_sfx(&"ui_click")
		if _status_label:
			_status_label.text = "Kontrak dibatalkan."
		_refresh_all()


func _on_claim_bounty(bounty_id: StringName) -> void:
	var dm := get_node_or_null("/root/DataManager")
	if not dm:
		return
	var res: Dictionary = dm.claim_bounty_reward(bounty_id, _target_player)
	if bool(res.get("ok", false)):
		if _status_label:
			_status_label.text = "★ Hadiah diklaim: +%dG & +%d EXP! Kontrak bisa diambil ulang!" % [int(res["gold"]), int(res["exp"])]
		_refresh_all()


func _on_reroll_pressed() -> void:
	var dm := get_node_or_null("/root/DataManager")
	if not dm:
		return
	if dm.reroll_bounty_board(_target_player, DataManager.BOUNTY_REROLL_COST):
		_play_sfx(&"ui_click")
		if _status_label:
			_status_label.text = "Daftar kontrak diacak ulang! (-%dG)" % DataManager.BOUNTY_REROLL_COST
		_refresh_all()
	else:
		if _status_label:
			_status_label.text = "Koin tidak cukup (butuh %dG untuk acak ulang)." % DataManager.BOUNTY_REROLL_COST


func _play_sfx(sfx_id: StringName) -> void:
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(sfx_id, 0.04)
