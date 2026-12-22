class_name InventoryUI
extends CanvasLayer

## InventoryUI.gd
## Unified UI for Inventory Grid, Item Details, Equipment Slots, and Character Progression.
## Designed for 640x360 base viewport with pixel-art styling, keyboard shortcuts, and touch controls.

signal opened
signal closed

@export var inventory_manager: InventoryManager
@export var equipment_manager: EquipmentManager
@export var character_stats: CharacterStats

@onready var main_panel: Control = $MainPanel
@onready var grid_container: GridContainer = %GridContainer
@onready var item_icon: TextureRect = %ItemIcon
@onready var item_name_label: Label = %ItemNameLabel
@onready var item_type_label: Label = %ItemTypeLabel
@onready var item_desc_label: Label = %ItemDescLabel
@onready var item_stats_label: Label = %ItemStatsLabel
@onready var equip_button: Button = %EquipButton
@onready var drop_button: Button = %DropButton

@onready var weapon_btn: Button = %WeaponSlotBtn
@onready var body_btn: Button = %BodySlotBtn
@onready var head_btn: Button = %HeadSlotBtn
@onready var accessory_btn: Button = %AccessorySlotBtn

@onready var level_label: Label = %LevelLabel
@onready var exp_bar: ProgressBar = %ExpBar
@onready var exp_label: Label = %ExpLabel
@onready var hp_label: Label = %HpLabel
@onready var atk_label: Label = %AtkLabel
@onready var def_label: Label = %DefLabel
@onready var spd_label: Label = %SpdLabel
@onready var stat_points_label: Label = %StatPointsLabel

@onready var add_hp_btn: Button = %AddHpBtn
@onready var add_atk_btn: Button = %AddAtkBtn
@onready var add_def_btn: Button = %AddDefBtn
@onready var close_btn: Button = %CloseButton

var _selected_slot_index: int = -1
var _slot_buttons: Array[Button] = []
var _slot_style_normal: StyleBoxTexture = null
var _slot_style_selected: StyleBoxTexture = null
var _gold_rank_label: Label = null
var _skill_tree_btn: Button = null
var _card_slot_buttons: Dictionary = {} # EquipmentData.EquipmentSlot -> Button

static var instance: InventoryUI = null


static func is_any_open() -> bool:
	return instance != null and is_instance_valid(instance) and instance.visible


func _enter_tree() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	layer = 25
	visible = false

	if close_btn:
		close_btn.pressed.connect(close_ui)

	if equip_button:
		equip_button.pressed.connect(_on_equip_pressed)
	if drop_button:
		drop_button.pressed.connect(_on_drop_pressed)

	if weapon_btn:
		weapon_btn.pressed.connect(func(): _on_unequip_slot(EquipmentData.EquipmentSlot.WEAPON))
	if body_btn:
		body_btn.pressed.connect(func(): _on_unequip_slot(EquipmentData.EquipmentSlot.BODY))
	if head_btn:
		head_btn.pressed.connect(func(): _on_unequip_slot(EquipmentData.EquipmentSlot.HEAD))
	if accessory_btn:
		accessory_btn.pressed.connect(func(): _on_unequip_slot(EquipmentData.EquipmentSlot.ACCESSORY))

	if add_hp_btn:
		add_hp_btn.pressed.connect(func(): _on_allocate_point(&"health"))
	if add_atk_btn:
		add_atk_btn.pressed.connect(func(): _on_allocate_point(&"attack"))
	if add_def_btn:
		add_def_btn.pressed.connect(func(): _on_allocate_point(&"defense"))

	_build_slot_grid()
	_setup_gold_rank_label()
	_setup_skill_tree_shortcut_button()
	_setup_card_slot_badges()
	_connect_managers()


func _setup_skill_tree_shortcut_button() -> void:
	if not close_btn or not close_btn.get_parent():
		return
	_skill_tree_btn = Button.new()
	_skill_tree_btn.name = "OpenSkillTreeButton"
	_skill_tree_btn.text = "Skill [T]"
	_skill_tree_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var fcmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	if fcmp:
		_skill_tree_btn.add_theme_font_override("font", fcmp)
	_skill_tree_btn.add_theme_font_size_override("font_size", 8)
	_skill_tree_btn.pressed.connect(func() -> void:
		close_ui()
		SkillTreeUI.open_default()
	)
	var parent := close_btn.get_parent()
	parent.add_child(_skill_tree_btn)
	parent.move_child(_skill_tree_btn, close_btn.get_index())


func _setup_gold_rank_label() -> void:
	if not level_label or not level_label.get_parent():
		return
	_gold_rank_label = Label.new()
	_gold_rank_label.name = "GoldRankLabel"
	_gold_rank_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var fbold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	if fbold:
		_gold_rank_label.add_theme_font_override("font", fbold)
	_gold_rank_label.add_theme_font_size_override("font_size", 8)
	_gold_rank_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
	_gold_rank_label.text = "Rank E  |  0 Koin"
	level_label.get_parent().add_child(_gold_rank_label)
	level_label.get_parent().move_child(_gold_rank_label, level_label.get_index() + 1)


func _unhandled_input(event: InputEvent) -> void:
	if IntroCutsceneUI.is_any_open() or KafraServiceUI.is_any_open():
		return
	if DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active():
		return
	if event.is_action_pressed("inventory") or event.is_action_pressed("character"):
		toggle_ui()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("pause"):
		close_ui()
		get_viewport().set_input_as_handled()


func _setup_card_slot_badges() -> void:
	var fcmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	var pairs: Array[Array] = [
		[weapon_btn, EquipmentData.EquipmentSlot.WEAPON],
		[body_btn, EquipmentData.EquipmentSlot.BODY],
		[head_btn, EquipmentData.EquipmentSlot.HEAD],
		[accessory_btn, EquipmentData.EquipmentSlot.ACCESSORY],
	]
	for pair in pairs:
		var eq_btn: Button = pair[0] as Button
		var slot_e: EquipmentData.EquipmentSlot = pair[1] as EquipmentData.EquipmentSlot
		if not eq_btn or not eq_btn.get_parent():
			continue
		var cbtn := Button.new()
		cbtn.name = "CardBadge_%d" % int(slot_e)
		cbtn.text = "[Kartu: Kosong]"
		cbtn.custom_minimum_size = Vector2(0.0, 15.0)
		cbtn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cbtn.clip_text = true
		if fcmp:
			cbtn.add_theme_font_override("font", fcmp)
		cbtn.add_theme_font_size_override("font_size", 8)
		cbtn.add_theme_color_override("font_color", Color(0.70, 0.78, 0.90))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.05, 0.08, 0.14, 0.92)
		sb.border_color = Color(0.32, 0.42, 0.62, 0.85)
		sb.set_border_width_all(1)
		sb.content_margin_left = 4.0
		sb.content_margin_right = 4.0
		sb.content_margin_top = 0.0
		sb.content_margin_bottom = 0.0
		cbtn.add_theme_stylebox_override("normal", sb)
		var slot_cap: EquipmentData.EquipmentSlot = slot_e
		cbtn.pressed.connect(func() -> void: _on_unsocket_card_slot(slot_cap))
		var p := eq_btn.get_parent()
		p.add_child(cbtn)
		p.move_child(cbtn, eq_btn.get_index() + 1)
		_card_slot_buttons[slot_e] = cbtn


func _on_unsocket_card_slot(slot_type: EquipmentData.EquipmentSlot) -> void:
	var equip := _get_equip()
	if equip and equip.has_socketed_card(slot_type):
		if equip.unsocket_card_to_inventory(slot_type):
			var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
			if am and am.has_method("play_sfx_by_id"):
				am.play_sfx_by_id(&"ui_click", 0.05)
			refresh_all()


func _format_card_bonus_summary(card: ItemData) -> String:
	if not card or card.card_bonuses.is_empty():
		return ""
	var parts: PackedStringArray = PackedStringArray()
	var b := card.card_bonuses
	if int(b.get("hp", 0)) != 0: parts.append("+%d HP" % int(b["hp"]))
	if int(b.get("atk", 0)) != 0: parts.append("+%d ATK" % int(b["atk"]))
	if int(b.get("def", 0)) != 0: parts.append("+%d DEF" % int(b["def"]))
	if float(b.get("speed", 0.0)) > 0.01: parts.append("+%.0f SPD" % float(b["speed"]))
	if float(b.get("crit_chance", 0.0)) > 0.001: parts.append("+%d%% Crit" % int(round(float(b["crit_chance"]) * 100.0)))
	if float(b.get("attack_speed_bonus", 0.0)) > 0.001: parts.append("+%d%% ASPD" % int(round(float(b["attack_speed_bonus"]) * 100.0)))
	if float(b.get("stamina", 0.0)) > 0.01: parts.append("+%.0f STA" % float(b["stamina"]))
	if float(b.get("stamina_regen_mult", 0.0)) > 0.001: parts.append("+%d%% Regen STA" % int(round(float(b["stamina_regen_mult"]) * 100.0)))
	if int(b.get("skill_power", 0)) != 0: parts.append("+%d SPow" % int(b["skill_power"]))
	if float(b.get("skill_damage_mult", 0.0)) > 0.001: parts.append("+%d%% Skill DMG" % int(round(float(b["skill_damage_mult"]) * 100.0)))
	if float(b.get("skill_cd_mult", 0.0)) < -0.001: parts.append("%d%% Skill CD" % int(round(float(b["skill_cd_mult"]) * 100.0)))
	if float(b.get("skill_cost_mult", 0.0)) < -0.001: parts.append("%d%% Biaya Skill" % int(round(float(b["skill_cost_mult"]) * 100.0)))
	if float(b.get("guard_damage_reduction_bonus", 0.0)) > 0.001: parts.append("+%d%% Guard" % int(round(float(b["guard_damage_reduction_bonus"]) * 100.0)))
	if int(b.get("lifesteal_on_crit_or_kill", 0)) > 0: parts.append("+%d Lifesteal" % int(b["lifesteal_on_crit_or_kill"]))
	if float(b.get("gold_mult", 0.0)) > 0.001: parts.append("+%d%% Koin" % int(round(float(b["gold_mult"]) * 100.0)))
	if float(b.get("drop_rate_bonus", 0.0)) > 0.001: parts.append("+%d%% Drop" % int(round(float(b["drop_rate_bonus"]) * 100.0)))
	return " • ".join(parts)


func _connect_managers() -> void:
	var inv := _get_inv()
	if inv:
		if not inv.inventory_changed.is_connected(refresh_all):
			inv.inventory_changed.connect(refresh_all)

	var equip := _get_equip()
	if equip:
		if not equip.equipment_changed.is_connected(_on_manager_equipment_changed):
			equip.equipment_changed.connect(_on_manager_equipment_changed)
		if equip.has_signal("card_changed") and not equip.card_changed.is_connected(_on_manager_card_changed):
			equip.card_changed.connect(_on_manager_card_changed)

	var stats := _get_stats()
	if stats:
		if not stats.stats_changed.is_connected(refresh_stats):
			stats.stats_changed.connect(refresh_stats)
		if not stats.health_changed.is_connected(_on_manager_health_changed):
			stats.health_changed.connect(_on_manager_health_changed)
		if not stats.exp_changed.is_connected(_on_manager_exp_changed):
			stats.exp_changed.connect(_on_manager_exp_changed)
		if not stats.gold_changed.is_connected(_on_manager_gold_changed):
			stats.gold_changed.connect(_on_manager_gold_changed)
		if not stats.guild_rank_changed.is_connected(_on_manager_rank_changed):
			stats.guild_rank_changed.connect(_on_manager_rank_changed)


func _on_manager_equipment_changed(_slot: EquipmentData.EquipmentSlot, _item: EquipmentData) -> void:
	refresh_all()


func _on_manager_card_changed(_slot: EquipmentData.EquipmentSlot, _card: ItemData) -> void:
	refresh_all()


func _on_manager_health_changed(_cur: int, _max_val: int) -> void:
	refresh_stats()


func _on_manager_exp_changed(_cur_exp: int, _req_exp: int) -> void:
	refresh_stats()


func _on_manager_gold_changed(_new_gold: int) -> void:
	refresh_stats()


func _on_manager_rank_changed(_new_rank: StringName, _gp: int) -> void:
	refresh_stats()


func toggle_ui() -> void:
	if visible:
		close_ui()
	else:
		open_ui()


func open_ui() -> void:
	if QuestUI.is_any_open() and QuestUI.instance and is_instance_valid(QuestUI.instance):
		QuestUI.instance.close_ui()
	if SkillTreeUI.is_any_open() and SkillTreeUI.instance and is_instance_valid(SkillTreeUI.instance):
		SkillTreeUI.instance.close_ui()
	visible = true
	_connect_managers()
	refresh_all()
	_set_player_input_locked(true)
	opened.emit()


func close_ui() -> void:
	var was_open: bool = visible
	visible = false
	if was_open:
		_set_player_input_locked(false)
	closed.emit()


func _set_player_input_locked(locked: bool) -> void:
	if not is_inside_tree():
		return
	var players := get_tree().get_nodes_in_group(&"player")
	if players.is_empty():
		return
	var pl := players[0] as Player
	if not pl or not is_instance_valid(pl):
		return
	if locked:
		pl.lock_gameplay_input(true)
	elif not QuestUI.is_any_open() and not SkillTreeUI.is_any_open() and not (DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active()):
		pl.unlock_gameplay_input(0.14)


func _build_slot_grid() -> void:
	if not grid_container:
		return

	for child in grid_container.get_children():
		child.queue_free()
	_slot_buttons.clear()

	var inv := _get_inv()
	var cap: int = inv.slot_capacity if inv else 20

	if not _slot_style_normal and ResourceLoader.exists("res://assets/ui/slot_frame.png"):
		_slot_style_normal = StyleBoxTexture.new()
		_slot_style_normal.texture = load("res://assets/ui/slot_frame.png") as Texture2D
		_slot_style_normal.texture_margin_left = 4.0
		_slot_style_normal.texture_margin_top = 4.0
		_slot_style_normal.texture_margin_right = 4.0
		_slot_style_normal.texture_margin_bottom = 4.0
	if not _slot_style_selected and ResourceLoader.exists("res://assets/ui/slot_frame_selected.png"):
		_slot_style_selected = StyleBoxTexture.new()
		_slot_style_selected.texture = load("res://assets/ui/slot_frame_selected.png") as Texture2D
		_slot_style_selected.texture_margin_left = 4.0
		_slot_style_selected.texture_margin_top = 4.0
		_slot_style_selected.texture_margin_right = 4.0
		_slot_style_selected.texture_margin_bottom = 4.0

	for i in range(cap):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(34, 34)
		btn.clip_text = true
		btn.alignment = HORIZONTAL_ALIGNMENT_RIGHT
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if _slot_style_normal:
			btn.add_theme_stylebox_override("normal", _slot_style_normal)
		if _slot_style_selected:
			btn.add_theme_stylebox_override("hover", _slot_style_selected)
			btn.add_theme_stylebox_override("pressed", _slot_style_selected)
			btn.add_theme_stylebox_override("focus", _slot_style_selected)

		var icon_rect := TextureRect.new()
		icon_rect.name = "Icon"
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon_rect.offset_left = 5.0
		icon_rect.offset_top = 5.0
		icon_rect.offset_right = -5.0
		icon_rect.offset_bottom = -5.0
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(icon_rect)

		var qty_lbl := Label.new()
		qty_lbl.name = "Qty"
		qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		qty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		qty_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		qty_lbl.position = Vector2(-24, -17)
		qty_lbl.size = Vector2(20, 12)
		qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var font_cmp: Font = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
		if font_cmp:
			qty_lbl.add_theme_font_override("font", font_cmp)
		qty_lbl.add_theme_font_size_override("font_size", 8)
		qty_lbl.add_theme_constant_override("outline_size", 2)
		qty_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.07, 0.14, 1.0))
		qty_lbl.add_theme_color_override("font_shadow_color", Color.BLACK)
		qty_lbl.add_theme_constant_override("shadow_offset_x", 1)
		qty_lbl.add_theme_constant_override("shadow_offset_y", 1)
		btn.add_child(qty_lbl)

		var slot_idx := i
		btn.pressed.connect(func(): _on_slot_clicked(slot_idx))

		grid_container.add_child(btn)
		_slot_buttons.append(btn)


func refresh_all() -> void:
	refresh_grid()
	refresh_equipment()
	refresh_stats()
	_update_detail_panel()


func refresh_grid() -> void:
	var inv := _get_inv()
	if not inv:
		return

	for i in range(_slot_buttons.size()):
		var btn := _slot_buttons[i]
		if _slot_style_normal and _slot_style_selected:
			btn.add_theme_stylebox_override("normal", _slot_style_selected if i == _selected_slot_index else _slot_style_normal)
		var icon_rect := btn.get_node_or_null("Icon") as TextureRect
		var qty_lbl := btn.get_node_or_null("Qty") as Label

		var data := inv.get_slot_data(i)
		if not data.is_empty() and not data.get("is_empty", true):
			var item: ItemData = data.get("item_data") as ItemData
			var qty: int = int(data.get("quantity", 1))
			if icon_rect:
				icon_rect.texture = item.icon if item else null
				icon_rect.visible = item != null
			if qty_lbl:
				qty_lbl.text = str(qty) if qty > 1 else ""
				qty_lbl.visible = true
		else:
			if icon_rect:
				icon_rect.texture = null
				icon_rect.visible = false
			if qty_lbl:
				qty_lbl.text = ""
				qty_lbl.visible = false


func refresh_equipment() -> void:
	var equip := _get_equip()
	if not equip:
		return

	_update_equip_slot_btn(weapon_btn, equip.get_equipped_item(EquipmentData.EquipmentSlot.WEAPON), "Senjata: Kosong")
	_update_equip_slot_btn(body_btn, equip.get_equipped_item(EquipmentData.EquipmentSlot.BODY), "Zirah: Kosong")
	_update_equip_slot_btn(head_btn, equip.get_equipped_item(EquipmentData.EquipmentSlot.HEAD), "Kepala: Kosong")
	_update_equip_slot_btn(accessory_btn, equip.get_equipped_item(EquipmentData.EquipmentSlot.ACCESSORY), "Aksesoris: Kosong")

	for slot_e in _card_slot_buttons.keys():
		var cbtn: Button = _card_slot_buttons[slot_e] as Button
		if not cbtn or not is_instance_valid(cbtn):
			continue
		var card: ItemData = equip.get_socketed_card(slot_e as EquipmentData.EquipmentSlot)
		if card:
			cbtn.text = "★ %s [Lepas]" % card.item_name
			cbtn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34) if card.is_mvp_card else Color(1.0, 0.72, 0.94))
			cbtn.disabled = false
			cbtn.tooltip_text = "%s\nKlik untuk melepas kartu kembali ke tas." % _format_card_bonus_summary(card)
		else:
			cbtn.text = "◇ Slot Kartu Kosong"
			cbtn.add_theme_color_override("font_color", Color(0.56, 0.64, 0.76))
			cbtn.disabled = true
			cbtn.tooltip_text = "Pilih Monster Card di tas lalu klik Pasang Kartu."


func _update_equip_slot_btn(btn: Button, item: EquipmentData, fallback: String) -> void:
	if not btn:
		return
	if item:
		btn.text = item.item_name
		btn.tooltip_text = "%s (+%d ATK, +%d DEF, +%d HP)" % [item.item_name, item.attack_bonus, item.defense_bonus, item.health_bonus]
	else:
		btn.text = fallback
		btn.tooltip_text = "Klik untuk melepas perlengkapan."


func refresh_stats() -> void:
	var stats := _get_stats()
	if not stats:
		return

	if level_label:
		level_label.text = "Level %d" % stats.level
	if _gold_rank_label:
		var csm := ClassSkillManager.get_default()
		var bname: String = csm.get_dynamic_build_title() if csm else "Adventurer"
		_gold_rank_label.text = "%s | Rank %s | %dG" % [bname, String(stats.guild_rank), stats.gold]
	if exp_bar:
		exp_bar.max_value = stats.exp_to_next_level
		exp_bar.value = stats.current_exp
	if exp_label:
		exp_label.text = "%d / %d EXP" % [stats.current_exp, stats.exp_to_next_level]

	if hp_label:
		hp_label.text = "HP: %d / %d" % [stats.current_health, stats.max_health]
	if atk_label:
		atk_label.text = "Serangan: %d" % stats.attack
	if def_label:
		def_label.text = "Pertahanan: %d" % stats.defense
	if spd_label:
		spd_label.text = "Kecepatan: %.0f" % stats.movement_speed
	if stat_points_label:
		stat_points_label.text = "Poin Tersedia: %d" % stats.available_stat_points

	var can_alloc := stats.available_stat_points > 0
	if add_hp_btn:
		add_hp_btn.disabled = not can_alloc
	if add_atk_btn:
		add_atk_btn.disabled = not can_alloc
	if add_def_btn:
		add_def_btn.disabled = not can_alloc


func _on_slot_clicked(slot_index: int) -> void:
	_selected_slot_index = slot_index
	_update_detail_panel()


func _update_detail_panel() -> void:
	var inv := _get_inv()
	if not inv or not inv.is_valid_slot(_selected_slot_index):
		_clear_detail_panel()
		return

	var slot_data := inv.get_slot_data(_selected_slot_index)
	if slot_data.is_empty() or slot_data.get("is_empty", true):
		_clear_detail_panel()
		return

	var item := slot_data.get("item_data") as ItemData
	if not item:
		_clear_detail_panel()
		return
	if item_icon:
		item_icon.texture = item.icon
		item_icon.visible = true
	if item_name_label:
		item_name_label.text = item.item_name
		item_name_label.modulate = item.get_rarity_color()
	if item_type_label:
		item_type_label.text = "%s | %s" % [item.get_type_name(), item.get_rarity_name()]
	if item_desc_label:
		item_desc_label.text = item.description

	if item_stats_label:
		if item is EquipmentData:
			var eq := item as EquipmentData
			var stat_txt := ""
			if eq.equipment_slot == EquipmentData.EquipmentSlot.WEAPON:
				var w_lbl: String = "Pedang"
				match eq.weapon_style:
					&"dagger":
						w_lbl = "Belati"
					&"staff":
						w_lbl = "Tongkat"
				stat_txt += "[%s] " % w_lbl
			if eq.attack_bonus > 0: stat_txt += "+%d ATK  " % eq.attack_bonus
			if eq.defense_bonus > 0: stat_txt += "+%d DEF  " % eq.defense_bonus
			if eq.health_bonus > 0: stat_txt += "+%d HP  " % eq.health_bonus
			if eq.movement_speed_bonus > 0.0: stat_txt += "+%.0f SPD  " % eq.movement_speed_bonus
			if eq.bonus_crit_chance > 0.001: stat_txt += "+%d%% Crit  " % int(round(eq.bonus_crit_chance * 100.0))
			if eq.attack_speed_bonus > 0.001: stat_txt += "+%d%% ASPD  " % int(round(eq.attack_speed_bonus * 100.0))
			item_stats_label.text = stat_txt
		elif item.item_type == ItemData.ItemType.CLASS_EMBLEM:
			var csm := ClassSkillManager.get_default()
			var tid: StringName = csm.resolve_tome_id(item.unlocks_class_id) if csm else item.unlocks_class_id
			var tdata: ClassData = csm.get_tree_data(tid) if csm else null
			if tdata:
				var st_flag: String = "Tome Terbuka (Pasang di [T])" if (csm and csm.is_tome_unlocked(tid)) else "Membuka Pohon Rahasia +1 SP!"
				item_stats_label.text = "%s [%s] — %s" % [tdata.display_name, tdata.short_tag, st_flag]
			else:
				item_stats_label.text = "Membuka Tome Pohon Skill Rahasia (+1 SP)."
		elif item.item_type == ItemData.ItemType.SKILL_BOOK:
			var csm_b := ClassSkillManager.get_default()
			var sdata: SkillData = csm_b.get_skill_data(item.teaches_skill_id) if csm_b else null
			if sdata:
				var learned_txt: String = " • Sudah Dipelajari" if (csm_b and csm_b.is_skill_learned(sdata.skill_id)) else ""
				item_stats_label.text = "%s (Bebas Lintas Pohon)%s" % [sdata.get_category_label(), learned_txt]
			else:
				item_stats_label.text = "Buku Skill untuk dipasang di Socket [SWAP] Skill Tree [T]."
		elif item.item_type == ItemData.ItemType.MONSTER_CARD:
			var card_summary: String = _format_card_bonus_summary(item)
			item_stats_label.text = "[Kartu %s] %s" % [item.get_card_slot_name(), card_summary]
		elif item.item_type == ItemData.ItemType.CONSUMABLE:
			match item.item_id:
				&"stamina_tonic":
					item_stats_label.text = "Pulihkan 100% Stamina + Regen Cepat 6d."
				&"fly_wing":
					item_stats_label.text = "Teleport instan ke titik aman acak di Field/RO Dungeon! Shortcut: [3]"
				&"butterfly_wing":
					item_stats_label.text = "Teleport pulang instan ke Gerbang Kampus Tuguran!"
				&"converter_fire":
					item_stats_label.text = "Lapisi senjata dengan Elemen API 90d (1.5x vs Earth & Undead)!"
				&"converter_frost":
					item_stats_label.text = "Lapisi senjata dengan Elemen ES 90d (1.5x vs Fire)!"
				&"converter_holy":
					item_stats_label.text = "Lapisi senjata dengan Elemen HOLY 90d (1.35x vs Undead & Water)!"
				&"kupat_tahu":
					item_stats_label.text = "Pulihkan 60 HP + Buff +5 ATK (90 detik)."
				&"es_kopi_susu":
					item_stats_label.text = "Pulihkan 100% STA + Buff +20% SPD & +50% Regen STA (90d)."
				&"nasi_rames_untidar":
					item_stats_label.text = "Pulihkan 100% HP + Buff +4 ATK & +4 DEF (120 detik)."
				_:
					item_stats_label.text = "Memulihkan 30 HP saat digunakan."
		else:
			item_stats_label.text = "Nilai Jual: %d Koin" % item.sell_value

	if equip_button:
		equip_button.visible = true
		if item is EquipmentData:
			equip_button.text = "Pasang"
			equip_button.disabled = false
		elif item.item_type == ItemData.ItemType.MONSTER_CARD:
			equip_button.text = "Pasang Kartu"
			equip_button.disabled = false
		elif item.item_type == ItemData.ItemType.CLASS_EMBLEM:
			var csm_e := ClassSkillManager.get_default()
			var already_u: bool = csm_e != null and csm_e.is_tome_unlocked(item.unlocks_class_id)
			equip_button.text = "Tome Terbuka" if already_u else "Pelajari Tome"
			equip_button.disabled = already_u
		elif item.item_type == ItemData.ItemType.SKILL_BOOK:
			var csm_s := ClassSkillManager.get_default()
			var already_l: bool = csm_s != null and csm_s.is_skill_learned(item.teaches_skill_id)
			equip_button.text = "Sudah Dipelajari" if already_l else "Pelajari Buku"
			equip_button.disabled = already_l
		elif item.item_type == ItemData.ItemType.CONSUMABLE:
			var is_food: bool = item.item_id in [&"kupat_tahu", &"es_kopi_susu", &"nasi_rames_untidar"]
			var is_conv: bool = item.item_id in [&"converter_fire", &"converter_frost", &"converter_holy"]
			equip_button.text = "Lapisi Senjata" if is_conv else ("Makan" if is_food else "Gunakan")
			equip_button.disabled = false
		else:
			equip_button.text = "Gunakan"
			equip_button.disabled = true

	if drop_button:
		drop_button.visible = true


func _clear_detail_panel() -> void:
	if item_icon:
		item_icon.texture = null
		item_icon.visible = false
	if item_name_label:
		item_name_label.text = "Pilih Barang"
		item_name_label.modulate = Color.WHITE
	if item_type_label:
		item_type_label.text = "Pilih slot di inventaris untuk melihat info."
	if item_desc_label:
		item_desc_label.text = ""
	if item_stats_label:
		item_stats_label.text = ""
	if equip_button:
		equip_button.visible = false
	if drop_button:
		drop_button.visible = false


func _on_equip_pressed() -> void:
	var inv := _get_inv()
	if not inv or not inv.is_valid_slot(_selected_slot_index):
		return

	var slot_data := inv.get_slot_data(_selected_slot_index)
	if slot_data.is_empty() or slot_data.get("is_empty", true):
		return

	var item := slot_data.get("item_data") as ItemData
	if not item:
		return

	if item is EquipmentData:
		var equip := _get_equip()
		if equip:
			equip.equip_from_inventory(_selected_slot_index)
	elif item.item_type == ItemData.ItemType.MONSTER_CARD:
		var equip_c := _get_equip()
		if equip_c and equip_c.socket_card_from_inventory(_selected_slot_index):
			var am_c := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
			if am_c and am_c.has_method("play_sfx_by_id"):
				am_c.play_sfx_by_id(&"equip_item", 0.06)
			var eb_c := get_node_or_null("/root/EventBus") if is_inside_tree() else null
			var pls_c := get_tree().get_nodes_in_group(&"player") if is_inside_tree() else []
			var pl_c := pls_c[0] as Player if not pls_c.is_empty() else null
			var pos_c: Vector2 = pl_c.global_position + Vector2(0.0, -28.0) if pl_c else Vector2(320.0, 120.0)
			if eb_c and eb_c.has_signal("show_floating_text"):
				eb_c.show_floating_text.emit("★ Kartu Terpasang: %s!" % item.item_name, pos_c, Color(1.0, 0.88, 0.34))
	elif item.item_type == ItemData.ItemType.CLASS_EMBLEM:
		var csm := ClassSkillManager.get_default()
		var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
		var players := get_tree().get_nodes_in_group(&"player") if is_inside_tree() else []
		var pl := players[0] as Player if not players.is_empty() else null
		var toast_pos: Vector2 = pl.global_position + Vector2(0.0, -28.0) if pl else Vector2(320.0, 120.0)
		if csm and item.unlocks_class_id != &"":
			var tid: StringName = csm.resolve_tome_id(item.unlocks_class_id)
			var tdata := csm.get_tree_data(tid)
			var tname: String = tdata.display_name if tdata else String(tid).capitalize()
			if csm.is_tome_unlocked(tid):
				if eb and eb.has_signal("show_floating_text"):
					eb.show_floating_text.emit("Tome %s sudah terbuka! Pasang di Skill Tree [T]" % tname, toast_pos, Color(0.56, 0.96, 1.0))
			elif csm.unlock_tome(tid, true):
				inv.remove_item_from_slot(_selected_slot_index, 1)
				if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
					audio_mgr.play_sfx_by_id(&"level_up", 0.03)
				if eb and eb.has_signal("show_floating_text"):
					eb.show_floating_text.emit("TOME BARU: %s! (+1 SP) Pasang di [T]" % tname, toast_pos, Color(1.0, 0.90, 0.34))
	elif item.item_type == ItemData.ItemType.SKILL_BOOK:
		var csm_b := ClassSkillManager.get_default()
		var audio_mgr_b := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		var eb_b := get_node_or_null("/root/EventBus") if is_inside_tree() else null
		var players_b := get_tree().get_nodes_in_group(&"player") if is_inside_tree() else []
		var pl_b := players_b[0] as Player if not players_b.is_empty() else null
		var toast_pos_b: Vector2 = pl_b.global_position + Vector2(0.0, -28.0) if pl_b else Vector2(320.0, 120.0)
		if csm_b and item.teaches_skill_id != &"":
			var sdata := csm_b.get_skill_data(item.teaches_skill_id)
			var sname: String = sdata.skill_name if sdata else String(item.teaches_skill_id)
			if csm_b.is_skill_learned(item.teaches_skill_id):
				if eb_b and eb_b.has_signal("show_floating_text"):
					eb_b.show_floating_text.emit("Skill %s sudah dipelajari!" % sname, toast_pos_b, Color(1.0, 0.78, 0.42))
			elif csm_b.learn_skill_from_book(item.teaches_skill_id):
				inv.remove_item_from_slot(_selected_slot_index, 1)
				if audio_mgr_b and audio_mgr_b.has_method("play_sfx_by_id"):
					audio_mgr_b.play_sfx_by_id(&"quest_complete", 0.04)
				if eb_b and eb_b.has_signal("show_floating_text"):
					eb_b.show_floating_text.emit("Skill Dipelajari: %s! Pasang di [T]" % sname, toast_pos_b, Color(0.56, 1.0, 0.72))
	elif item.item_type == ItemData.ItemType.CONSUMABLE:
		var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
		var players := get_tree().get_nodes_in_group(&"player") if is_inside_tree() else []
		var pl := players[0] as Player if not players.is_empty() else null
		var toast_pos: Vector2 = pl.global_position + Vector2(0.0, -26.0) if pl else Vector2(320.0, 120.0)
		var stats := _get_stats()

		match item.item_id:
			&"fly_wing":
				if pl and pl.has_method("use_fly_wing") and pl.use_fly_wing():
					inv.remove_item_from_slot(_selected_slot_index, 1)
					close_ui()
					return
				return
			&"butterfly_wing":
				if pl and pl.has_method("use_butterfly_wing") and pl.use_butterfly_wing():
					inv.remove_item_from_slot(_selected_slot_index, 1)
					close_ui()
					return
				return
			&"converter_fire":
				if pl and pl.apply_elemental_converter(&"fire", 90.0):
					inv.remove_item_from_slot(_selected_slot_index, 1)
			&"converter_frost":
				if pl and pl.apply_elemental_converter(&"ice", 90.0):
					inv.remove_item_from_slot(_selected_slot_index, 1)
			&"converter_holy":
				if pl and pl.apply_elemental_converter(&"holy", 90.0):
					inv.remove_item_from_slot(_selected_slot_index, 1)
			&"stamina_tonic":
				if pl:
					pl.apply_stamina_boost(6.0)
				inv.remove_item_from_slot(_selected_slot_index, 1)
				if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
					audio_mgr.play_sfx_by_id(&"potion_heal", 0.08)
			&"kupat_tahu":
				if stats:
					stats.heal(60)
					stats.apply_timed_buff(
						&"buff_kupat_tahu", "ATK +5", 90.0,
						5, 0, 0.0, 0.0, Color(1.0, 0.76, 0.30)
					)
				inv.remove_item_from_slot(_selected_slot_index, 1)
				if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
					audio_mgr.play_sfx_by_id(&"potion_heal", 0.04)
				if eb and eb.has_signal("show_floating_text"):
					eb.show_floating_text.emit("Kupat Tahu! +60 HP • +5 ATK (90d)", toast_pos, Color(1.0, 0.84, 0.36))
			&"es_kopi_susu":
				if pl and "current_stamina" in pl and "max_stamina" in pl:
					pl.current_stamina = pl.max_stamina
					if eb and eb.has_signal("player_stamina_changed"):
						eb.player_stamina_changed.emit(pl.current_stamina, pl.max_stamina)
				if stats:
					stats.apply_timed_buff(
						&"buff_es_kopi_susu", "SPD +20%", 90.0,
						0, 0, 0.20, 0.50, Color(0.42, 0.92, 1.0)
					)
				inv.remove_item_from_slot(_selected_slot_index, 1)
				if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
					audio_mgr.play_sfx_by_id(&"potion_heal", 0.07)
				if eb and eb.has_signal("show_floating_text"):
					eb.show_floating_text.emit("Es Kopi Susu! 100% STA • +20% SPD (90d)", toast_pos, Color(0.46, 0.94, 1.0))
			&"nasi_rames_untidar":
				if stats:
					stats.heal(stats.max_health)
					stats.apply_timed_buff(
						&"buff_nasi_rames", "A/D +4", 120.0,
						4, 4, 0.0, 0.0, Color(0.50, 0.98, 0.56)
					)
				inv.remove_item_from_slot(_selected_slot_index, 1)
				if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
					audio_mgr.play_sfx_by_id(&"potion_heal", 0.03)
				if eb and eb.has_signal("show_floating_text"):
					eb.show_floating_text.emit("Nasi Rames! 100% HP • +4 ATK/DEF (120d)", toast_pos, Color(0.54, 1.0, 0.62))
			_:
				# Use health potion (do not consume if HP is already full)
				if stats and stats.current_health >= stats.max_health:
					if eb and eb.has_signal("show_floating_text"):
						eb.show_floating_text.emit("HP sudah penuh!", Vector2(320, 120), Color(0.8, 0.9, 1.0))
					return
				if stats:
					stats.heal(30)
				inv.remove_item_from_slot(_selected_slot_index, 1)
				if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
					audio_mgr.play_sfx_by_id(&"potion_heal", 0.04)

	refresh_all()


func _on_drop_pressed() -> void:
	var inv := _get_inv()
	if inv and inv.is_valid_slot(_selected_slot_index):
		inv.remove_item_from_slot(_selected_slot_index, 1)
		refresh_all()


func _on_unequip_slot(slot_type: EquipmentData.EquipmentSlot) -> void:
	var equip := _get_equip()
	if equip:
		equip.unequip_to_inventory(slot_type)
		refresh_all()


func _on_allocate_point(stat_name: StringName) -> void:
	var stats := _get_stats()
	if stats:
		stats.allocate_stat_point(stat_name, 1)
		refresh_stats()


func _get_inv() -> InventoryManager:
	if inventory_manager:
		return inventory_manager
	return InventoryManager.get_default()


func _get_equip() -> EquipmentManager:
	if equipment_manager:
		return equipment_manager
	return EquipmentManager.get_default()


func _get_stats() -> CharacterStats:
	if character_stats:
		return character_stats
	return CharacterStats.get_default()
