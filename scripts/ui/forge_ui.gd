class_name ForgeUI
extends CanvasLayer

## ForgeUI.gd
## Bengkel Crafting & Equipment Upgrade UI for Fakultas Teknik UNTIDAR.
## - Tab 1 (Upgrade): Enhance equipped Weapon/Armor/Accessory from +0 -> +1 -> +2 -> +3
##   using Gold + monster drops (Lendir Slime, Taring Liar, Inti Kristal).
## - Tab 2 (Craft): Forge special gear (Pedang Kristal Tidar, Cincin Pemburu Tidar, Tonik Stamina).

signal forge_closed
signal item_upgraded(item_id: StringName, new_level: int)
signal item_crafted(item_id: StringName, quantity: int)

static var instance: ForgeUI = null

const UPGRADE_TIERS: Array[Dictionary] = [
	{"target_level": 1, "gold": 45, "mat_id": &"slime_jelly", "mat_name": "Lendir Slime", "mat_qty": 2},
	{"target_level": 2, "gold": 95, "mat_id": &"wild_fang", "mat_name": "Taring Liar", "mat_qty": 2},
	{"target_level": 3, "gold": 165, "mat_id": &"crystal_core", "mat_name": "Inti Kristal", "mat_qty": 2},
]

const CRAFT_RECIPES: Array[Dictionary] = [
	{
		"recipe_id": &"craft_crystal_blade",
		"result_id": &"crystal_tidar_blade",
		"result_qty": 1,
		"title": "Pedang Kristal Tidar",
		"subtitle": "Senjata Epic: +16 ATK, +10 SPD, +15 HP",
		"gold": 140,
		"materials": [
			{"id": &"crystal_core", "name": "Inti Kristal", "qty": 2},
			{"id": &"wild_fang", "name": "Taring Liar", "qty": 2},
		],
	},
	{
		"recipe_id": &"craft_hunter_ring",
		"result_id": &"hunter_ring",
		"result_qty": 1,
		"title": "Cincin Pemburu Tidar",
		"subtitle": "Aksesoris Rare: +4 ATK, +12 SPD, +20 HP",
		"gold": 110,
		"materials": [
			{"id": &"wild_fang", "name": "Taring Liar", "qty": 3},
			{"id": &"slime_jelly", "name": "Lendir Slime", "qty": 2},
		],
	},
	{
		"recipe_id": &"craft_stamina_tonic",
		"result_id": &"stamina_tonic",
		"result_qty": 2,
		"title": "Tonik Stamina (x2)",
		"subtitle": "Pulih Stamina 100% + Turbo Regen 6 dtk",
		"gold": 35,
		"materials": [
			{"id": &"slime_jelly", "name": "Lendir Slime", "qty": 2},
		],
	},
	{
		"recipe_id": &"craft_shadow_fang",
		"result_id": &"shadow_fang",
		"result_qty": 1,
		"title": "Shadow Fang (Belati Assassin)",
		"subtitle": "[Belati] +15 ATK, +18% Crit, +25% ASPD, +12 SPD",
		"gold": 160,
		"materials": [
			{"id": &"wild_fang", "name": "Taring Liar", "qty": 3},
			{"id": &"crystal_core", "name": "Inti Kristal", "qty": 2},
		],
	},
	{
		"recipe_id": &"craft_astral_grimoire",
		"result_id": &"astral_grimoire",
		"result_qty": 1,
		"title": "Astral Grimoire (Tongkat Mage)",
		"subtitle": "[Tongkat] +16 ATK, +15% Crit, +20 HP • Tembak Jarak Jauh",
		"gold": 160,
		"materials": [
			{"id": &"slime_jelly", "name": "Lendir Slime", "qty": 4},
			{"id": &"crystal_core", "name": "Inti Kristal", "qty": 2},
		],
	},
]

var _target_player: Player = null
var _active_tab: int = 0 # 0 = Upgrade, 1 = Craft

var _resources_label: Label = null
var _status_label: Label = null
var _tab_upgrade_btn: Button = null
var _tab_craft_btn: Button = null
var _list_container: VBoxContainer = null
var _close_btn: Button = null


func _enter_tree() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


static func get_default() -> ForgeUI:
	return instance


static func open_default(player: Player = null) -> void:
	if instance:
		instance.open_forge(player)


func _ready() -> void:
	layer = 31
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"forge_ui")
	_build_ui()
	visible = false


func is_open() -> bool:
	return visible


func open_forge(player: Player = null) -> void:
	_target_player = player if player else _resolve_player()
	_active_tab = 0
	visible = true
	if _target_player and is_instance_valid(_target_player):
		_target_player.lock_gameplay_input(true)
	_set_status("Pilih perlengkapan untuk ditempa atau resep crafting Bengkel FT.", Color(0.76, 0.88, 1.0))
	_refresh_view()
	if _tab_upgrade_btn:
		_tab_upgrade_btn.call_deferred("grab_focus")


func close_forge() -> void:
	if not visible:
		return
	visible = false
	var pl := _target_player if (_target_player and is_instance_valid(_target_player)) else _resolve_player()
	if pl and not pl.is_dead:
		pl.unlock_gameplay_input(0.18)
	forge_closed.emit()


func _build_ui() -> void:
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font

	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.03, 0.04, 0.09, 0.78)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "ForgePanel"
	panel.custom_minimum_size = Vector2(548.0, 304.0)
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.09, 0.15, 0.98)
	sb.border_color = Color(0.96, 0.64, 0.22, 0.98)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 7)
	panel.add_child(root_vb)

	# Title + Live Resources Strip
	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 8)
	root_vb.add_child(hdr_hb)

	var title := Label.new()
	title.text = "BENGKEL TEMPA & CRAFTING — FAKULTAS TEKNIK"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		title.add_theme_font_override("font", font_bold)
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", Color(1.0, 0.80, 0.36))
	hdr_hb.add_child(title)

	_close_btn = Button.new()
	_close_btn.text = "Tutup [ESC]"
	_close_btn.custom_minimum_size = Vector2(82.0, 22.0)
	_close_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		_close_btn.add_theme_font_override("font", font_cmp)
	_close_btn.add_theme_font_size_override("font_size", 8)
	_close_btn.pressed.connect(func() -> void:
		_play_sfx(&"ui_click")
		close_forge()
	)
	hdr_hb.add_child(_close_btn)

	# Live inventory resource counter strip
	var res_panel := PanelContainer.new()
	var rsb := StyleBoxFlat.new()
	rsb.bg_color = Color(0.05, 0.07, 0.12, 0.96)
	rsb.border_color = Color(0.28, 0.36, 0.52, 0.85)
	rsb.set_border_width_all(1)
	rsb.content_margin_left = 8.0
	rsb.content_margin_right = 8.0
	rsb.content_margin_top = 4.0
	rsb.content_margin_bottom = 4.0
	res_panel.add_theme_stylebox_override("panel", rsb)
	root_vb.add_child(res_panel)

	_resources_label = Label.new()
	_resources_label.text = "Koin: 0 | Lendir Slime: 0 | Taring Liar: 0 | Inti Kristal: 0"
	_resources_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		_resources_label.add_theme_font_override("font", font_cmp)
	_resources_label.add_theme_font_size_override("font_size", 8)
	_resources_label.add_theme_color_override("font_color", Color(0.98, 0.92, 0.62))
	res_panel.add_child(_resources_label)

	# Tab selector bar
	var tab_hb := HBoxContainer.new()
	tab_hb.add_theme_constant_override("separation", 6)
	root_vb.add_child(tab_hb)

	_tab_upgrade_btn = _make_tab_button("Tempa Upgrade (+1 -> +3)", font_bold)
	_tab_upgrade_btn.pressed.connect(func() -> void:
		_play_sfx(&"ui_click")
		_active_tab = 0
		_refresh_view()
	)
	tab_hb.add_child(_tab_upgrade_btn)

	_tab_craft_btn = _make_tab_button("Craft Equipment & Item", font_bold)
	_tab_craft_btn.pressed.connect(func() -> void:
		_play_sfx(&"ui_click")
		_active_tab = 1
		_refresh_view()
	)
	tab_hb.add_child(_tab_craft_btn)

	# Scrollable content area
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scroll)

	_list_container = VBoxContainer.new()
	_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_container.add_theme_constant_override("separation", 6)
	scroll.add_child(_list_container)

	# Status feedback footer
	_status_label = Label.new()
	_status_label.text = ""
	_status_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		_status_label.add_theme_font_override("font", font_cmp)
	_status_label.add_theme_font_size_override("font_size", 8)
	_status_label.add_theme_color_override("font_color", Color(0.76, 0.88, 1.0))
	root_vb.add_child(_status_label)


func _make_tab_button(txt: String, f: Font) -> Button:
	var b := Button.new()
	b.text = txt
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size = Vector2(0.0, 24.0)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if f:
		b.add_theme_font_override("font", f)
	b.add_theme_font_size_override("font_size", 9)
	return b


func _style_tab_button(b: Button, active: bool) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.28, 0.18, 0.10, 1.0) if active else Color(0.10, 0.13, 0.20, 1.0)
	sb.border_color = Color(1.0, 0.74, 0.26, 1.0) if active else Color(0.30, 0.38, 0.52, 0.85)
	sb.set_border_width_all(2 if active else 1)
	sb.set_corner_radius_all(2)
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = sb.bg_color.lightened(0.14)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("focus", sbh)


func _refresh_view() -> void:
	if not _list_container:
		return
	for ch in _list_container.get_children():
		ch.queue_free()

	_style_tab_button(_tab_upgrade_btn, _active_tab == 0)
	_style_tab_button(_tab_craft_btn, _active_tab == 1)

	var pl := _resolve_player()
	var stats := pl.character_stats if (pl and pl.character_stats) else CharacterStats.get_default()
	var inv := pl.inventory_manager if (pl and pl.inventory_manager) else InventoryManager.get_default()
	var eqm := pl.equipment_manager if (pl and pl.equipment_manager) else EquipmentManager.get_default()

	var gold_val: int = stats.gold if stats else 0
	var jelly_cnt: int = inv.get_item_count(&"slime_jelly") if inv else 0
	var fang_cnt: int = inv.get_item_count(&"wild_fang") if inv else 0
	var core_cnt: int = inv.get_item_count(&"crystal_core") if inv else 0
	if _resources_label:
		_resources_label.text = "Koin: %d   |   Lendir Slime: %d   |   Taring Liar: %d   |   Inti Kristal: %d" % [
			gold_val, jelly_cnt, fang_cnt, core_cnt
		]

	if _active_tab == 0:
		_populate_upgrade_rows(eqm, stats, inv)
	else:
		_populate_craft_rows(stats, inv)


func _populate_upgrade_rows(eqm: EquipmentManager, stats: CharacterStats, inv: InventoryManager) -> void:
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font

	var slots_to_show: Array[Dictionary] = [
		{"slot": EquipmentData.EquipmentSlot.WEAPON, "label": "SENJATA"},
		{"slot": EquipmentData.EquipmentSlot.BODY, "label": "ARMOR"},
		{"slot": EquipmentData.EquipmentSlot.HEAD, "label": "KEPALA"},
		{"slot": EquipmentData.EquipmentSlot.ACCESSORY, "label": "AKSESORIS"},
	]

	var any_equipped := false
	for sp in slots_to_show:
		var slot_enum: EquipmentData.EquipmentSlot = sp["slot"]
		var item: EquipmentData = eqm.get_equipped_item(slot_enum) if eqm else null
		if item == null:
			continue
		any_equipped = true
		var cur_lv: int = eqm.get_item_upgrade_level(item.item_id)
		var is_max: bool = cur_lv >= EquipmentManager.MAX_UPGRADE_LEVEL

		var card := _make_row_card()
		_list_container.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		if item.icon:
			var ic := TextureRect.new()
			ic.texture = item.icon
			ic.custom_minimum_size = Vector2(22.0, 22.0)
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			hb.add_child(ic)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		hb.add_child(info_vb)

		var lv_tag: String = " +%d" % cur_lv if cur_lv > 0 else ""
		var name_lbl := Label.new()
		name_lbl.text = "[%s] %s%s" % [String(sp["label"]), item.item_name, lv_tag]
		name_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if font_bold:
			name_lbl.add_theme_font_override("font", font_bold)
		name_lbl.add_theme_font_size_override("font_size", 9)
		name_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56) if cur_lv > 0 else Color(0.95, 0.97, 1.0))
		info_vb.add_child(name_lbl)

		var detail_lbl := Label.new()
		detail_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if font_cmp:
			detail_lbl.add_theme_font_override("font", font_cmp)
		detail_lbl.add_theme_font_size_override("font_size", 8)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96.0, 26.0)
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if font_bold:
			btn.add_theme_font_override("font", font_bold)
		btn.add_theme_font_size_override("font_size", 8)

		if is_max:
			detail_lbl.text = "Tingkat Tempa MAKSIMAL (+3)! Bonus penuh aktif."
			detail_lbl.add_theme_color_override("font_color", Color(0.54, 0.96, 0.68))
			btn.text = "MAX +3"
			btn.disabled = true
		else:
			var tier: Dictionary = UPGRADE_TIERS[cur_lv]
			var next_lv: int = int(tier["target_level"])
			var req_gold: int = int(tier["gold"])
			var req_mat_id: StringName = tier["mat_id"] as StringName
			var req_mat_qty: int = int(tier["mat_qty"])
			var req_mat_name: String = String(tier["mat_name"])
			var next_bonus := eqm.get_upgrade_stat_bonus(item, next_lv)
			var gain_txt := _format_bonus_summary(next_bonus)
			detail_lbl.text = "-> +%d (%s) | Biaya: %d Koin + %dx %s" % [next_lv, gain_txt, req_gold, req_mat_qty, req_mat_name]
			var can_afford: bool = (
				stats != null and stats.gold >= req_gold
				and inv != null and inv.has_item(req_mat_id, req_mat_qty)
			)
			detail_lbl.add_theme_color_override("font_color", Color(0.82, 0.92, 1.0) if can_afford else Color(0.86, 0.58, 0.56))
			btn.text = "Tempa +%d" % next_lv
			btn.disabled = not can_afford
			var slot_cap := slot_enum
			btn.pressed.connect(func() -> void:
				try_upgrade_slot(slot_cap)
			)

		info_vb.add_child(detail_lbl)
		hb.add_child(btn)

	if not any_equipped:
		var empty := Label.new()
		empty.text = "Belum ada senjata atau armor yang terpasang!\nPasang equipment dulu lewat Inventaris [C]/[I], lalu tempa di sini."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if font_cmp:
			empty.add_theme_font_override("font", font_cmp)
		empty.add_theme_font_size_override("font_size", 8)
		empty.add_theme_color_override("font_color", Color(0.76, 0.82, 0.92))
		_list_container.add_child(empty)


func _populate_craft_rows(stats: CharacterStats, inv: InventoryManager) -> void:
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null

	for rec in CRAFT_RECIPES:
		var res_id: StringName = rec["result_id"] as StringName
		var item_res: ItemData = dm.resolve_item_resource(res_id) if (dm and dm.has_method("resolve_item_resource")) else null
		var req_gold: int = int(rec["gold"])
		var mats: Array = rec["materials"]

		var can_craft: bool = stats != null and stats.gold >= req_gold and inv != null
		var cost_parts: Array[String] = ["%d Koin" % req_gold]
		for m in mats:
			var md: Dictionary = m as Dictionary
			var mid: StringName = md["id"] as StringName
			var mqty: int = int(md["qty"])
			var have: int = inv.get_item_count(mid) if inv else 0
			if have < mqty:
				can_craft = false
			cost_parts.append("%dx %s (%d)" % [mqty, String(md["name"]), have])

		var card := _make_row_card()
		_list_container.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		if item_res and item_res.icon:
			var ic := TextureRect.new()
			ic.texture = item_res.icon
			ic.custom_minimum_size = Vector2(22.0, 22.0)
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			hb.add_child(ic)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		hb.add_child(info_vb)

		var t_lbl := Label.new()
		t_lbl.text = "%s — %s" % [String(rec["title"]), String(rec["subtitle"])]
		t_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if font_bold:
			t_lbl.add_theme_font_override("font", font_bold)
		t_lbl.add_theme_font_size_override("font_size", 8)
		t_lbl.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
		info_vb.add_child(t_lbl)

		var c_lbl := Label.new()
		c_lbl.text = "Bahan: " + " + ".join(cost_parts)
		c_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if font_cmp:
			c_lbl.add_theme_font_override("font", font_cmp)
		c_lbl.add_theme_font_size_override("font_size", 8)
		c_lbl.add_theme_color_override("font_color", Color(0.84, 0.94, 0.86) if can_craft else Color(0.88, 0.60, 0.56))
		info_vb.add_child(c_lbl)

		var btn := Button.new()
		btn.text = "Buat!"
		btn.custom_minimum_size = Vector2(76.0, 26.0)
		btn.disabled = not can_craft
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if font_bold:
			btn.add_theme_font_override("font", font_bold)
		btn.add_theme_font_size_override("font_size", 8)
		var rid_cap: StringName = rec["recipe_id"] as StringName
		btn.pressed.connect(func() -> void:
			try_craft_recipe(rid_cap)
		)
		hb.add_child(btn)


func _make_row_card() -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.13, 0.21, 0.96)
	sb.border_color = Color(0.32, 0.42, 0.58, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 5.0
	sb.content_margin_bottom = 5.0
	pc.add_theme_stylebox_override("panel", sb)
	return pc


func _format_bonus_summary(bonus: Dictionary) -> String:
	var parts: Array[String] = []
	if int(bonus.get("attack", 0)) > 0:
		parts.append("+%d ATK" % int(bonus["attack"]))
	if int(bonus.get("defense", 0)) > 0:
		parts.append("+%d DEF" % int(bonus["defense"]))
	if int(bonus.get("health", 0)) > 0:
		parts.append("+%d HP" % int(bonus["health"]))
	if float(bonus.get("movement_speed", 0.0)) > 0.0:
		parts.append("+%d SPD" % int(bonus["movement_speed"]))
	return ", ".join(parts)


## Atomically upgrades an equipped slot (+0 -> +1 -> +2 -> +3).
func try_upgrade_slot(slot: EquipmentData.EquipmentSlot) -> bool:
	var pl := _resolve_player()
	var stats := pl.character_stats if (pl and pl.character_stats) else CharacterStats.get_default()
	var inv := pl.inventory_manager if (pl and pl.inventory_manager) else InventoryManager.get_default()
	var eqm := pl.equipment_manager if (pl and pl.equipment_manager) else EquipmentManager.get_default()
	if not stats or not inv or not eqm:
		return false

	var item := eqm.get_equipped_item(slot)
	if not item:
		_set_status("Slot tidak memiliki equipment terpasang.", Color(1.0, 0.56, 0.48))
		return false

	var cur_lv: int = eqm.get_item_upgrade_level(item.item_id)
	if cur_lv >= EquipmentManager.MAX_UPGRADE_LEVEL:
		_set_status("%s sudah maksimal (+3)!" % item.item_name, Color(1.0, 0.86, 0.42))
		return false

	var tier: Dictionary = UPGRADE_TIERS[cur_lv]
	var req_gold: int = int(tier["gold"])
	var req_mat_id: StringName = tier["mat_id"] as StringName
	var req_mat_qty: int = int(tier["mat_qty"])

	if stats.gold < req_gold or not inv.has_item(req_mat_id, req_mat_qty):
		_play_sfx(&"door_locked")
		_set_status("Koin atau bahan tempa belum mencukupi!", Color(1.0, 0.52, 0.48))
		return false

	# Atomic deduction & upgrade
	if not stats.spend_gold(req_gold):
		return false
	inv.remove_item(req_mat_id, req_mat_qty)
	var new_lv: int = cur_lv + 1
	eqm.set_item_upgrade_level(item.item_id, new_lv)

	_play_sfx(&"parry_clang")
	_set_status("Tempa Berhasil! %s kini +%d!" % [item.item_name, new_lv], Color(0.56, 1.0, 0.66))
	if pl and is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("TEMPA +%d BERHASIL!" % new_lv, pl.global_position + Vector2(0.0, -26.0), Color(1.0, 0.88, 0.36))
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("record_forge_action"):
		dm.record_forge_action()
	item_upgraded.emit(item.item_id, new_lv)
	_refresh_view()
	return true


## Atomically crafts a Bengkel FT recipe into Player inventory.
func try_craft_recipe(recipe_id: StringName) -> bool:
	var rec: Dictionary = {}
	for r in CRAFT_RECIPES:
		if r["recipe_id"] == recipe_id:
			rec = r
			break
	if rec.is_empty():
		return false

	var pl := _resolve_player()
	var stats := pl.character_stats if (pl and pl.character_stats) else CharacterStats.get_default()
	var inv := pl.inventory_manager if (pl and pl.inventory_manager) else InventoryManager.get_default()
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if not stats or not inv or not dm or not dm.has_method("resolve_item_resource"):
		return false

	var result_id: StringName = rec["result_id"] as StringName
	var result_qty: int = int(rec["result_qty"])
	var item_res: ItemData = dm.resolve_item_resource(result_id)
	if not item_res:
		return false

	var req_gold: int = int(rec["gold"])
	if stats.gold < req_gold:
		_play_sfx(&"door_locked")
		_set_status("Koin belum cukup untuk crafting!", Color(1.0, 0.52, 0.48))
		return false

	var mats: Array = rec["materials"]
	for m in mats:
		var md: Dictionary = m as Dictionary
		if not inv.has_item(md["id"] as StringName, int(md["qty"])):
			_play_sfx(&"door_locked")
			_set_status("Bahan %s masih kurang!" % String(md["name"]), Color(1.0, 0.52, 0.48))
			return false

	if not inv.can_fit_item(item_res, result_qty):
		_play_sfx(&"door_locked")
		_set_status("Tas Inventaris penuh! Kosongkan 1 slot terlebih dahulu.", Color(1.0, 0.52, 0.48))
		return false

	# Atomic deduction & grant
	if not stats.spend_gold(req_gold):
		return false
	for m in mats:
		var md: Dictionary = m as Dictionary
		inv.remove_item(md["id"] as StringName, int(md["qty"]))
	inv.add_item(item_res, result_qty)

	_play_sfx(&"quest_complete")
	_set_status("Berhasil membuat %dx %s! Cek Inventaris [C]/[I]." % [result_qty, item_res.item_name], Color(0.56, 1.0, 0.66))
	if pl and is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("CRAFT: %s!" % item_res.item_name, pl.global_position + Vector2(0.0, -26.0), Color(0.52, 0.94, 1.0))
	if dm and dm.has_method("record_forge_action"):
		dm.record_forge_action()
	item_crafted.emit(result_id, result_qty)
	_refresh_view()
	return true


func _set_status(msg: String, col: Color) -> void:
	if _status_label:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", col)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_play_sfx(&"ui_click")
		close_forge()
		get_viewport().set_input_as_handled()


func _play_sfx(sfx_id: StringName) -> void:
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(sfx_id, 0.05)


func _resolve_player() -> Player:
	if _target_player and is_instance_valid(_target_player):
		return _target_player
	if not is_inside_tree():
		return null
	var players := get_tree().get_nodes_in_group(&"player")
	if not players.is_empty():
		return players[0] as Player
	return null
