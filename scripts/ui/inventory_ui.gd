class_name InventoryUI
extends CanvasLayer

## InventoryUI.gd
## Growtopia-style Expandable Bottom Drawer Inventory UI for Petualang Untidar (640x360).
## Keeps top viewport transparent so the player sprite is visible LIVE while changing gear.
## Supports 40->60 Backpack Upgrade, Category Filter Tabs, Auto-Sort, Favorite Lock (★),
## Double-Click fast equip/use, Secondary Weapon Swap [Tab], 3 Accessories, Monster Cards, & Armor Sets.

signal opened
signal closed

const DRAWER_NORMAL_HEIGHT: float = 206.0
const DRAWER_EXPANDED_HEIGHT: float = 324.0
const DOUBLE_CLICK_WINDOW_MS: int = 350

const FILTER_TABS: Array[Dictionary] = [
	{"id": &"all", "label": "Semua"},
	{"id": &"gear", "label": "Gear"},
	{"id": &"card", "label": "Kartu"},
	{"id": &"book", "label": "Buku"},
	{"id": &"consumable", "label": "Bekal"},
	{"id": &"material", "label": "Bahan"},
]

@export var inventory_manager: InventoryManager
@export var equipment_manager: EquipmentManager
@export var character_stats: CharacterStats

@onready var main_panel: Control = $MainPanel
@onready var drawer_panel: PanelContainer = $MainPanel/PanelContainer
@onready var title_label: Label = %TitleLabel
@onready var archetype_badge_label: Label = %ArchetypeBadgeLabel
@onready var upgrade_bag_btn: Button = %UpgradeBagBtn
@onready var sort_btn: Button = %SortBtn
@onready var expand_drawer_btn: Button = %ExpandDrawerBtn
@onready var filter_hbox: HBoxContainer = %FilterHBox
@onready var grid_container: GridContainer = %GridContainer

@onready var detail_equip_tab_btn: Button = %DetailEquipTabBtn
@onready var stats_tab_btn: Button = %StatsTabBtn
@onready var detail_equip_box: VBoxContainer = %DetailEquipBox
@onready var stats_section: VBoxContainer = %StatsSection

@onready var item_icon: TextureRect = %ItemIcon
@onready var item_name_label: Label = %ItemNameLabel
@onready var item_type_label: Label = %ItemTypeLabel
@onready var item_desc_label: Label = %ItemDescLabel
@onready var item_stats_label: Label = %ItemStatsLabel
@onready var equip_button: Button = %EquipButton
@onready var secondary_equip_btn: Button = %SecondaryEquipBtn
@onready var favorite_btn: Button = %FavoriteBtn
@onready var drop_button: Button = %DropButton

@onready var weapon_btn: Button = %WeaponSlotBtn
@onready var secondary_weapon_btn: Button = %SecondaryWeaponBtn
@onready var swap_weapon_btn: Button = %SwapWeaponBtn
@onready var body_btn: Button = %BodySlotBtn
@onready var head_btn: Button = %HeadSlotBtn
@onready var accessory_btn: Button = %AccessorySlotBtn
@onready var accessory_2_btn: Button = %Accessory2SlotBtn
@onready var accessory_3_btn: Button = %Accessory3SlotBtn
@onready var card_badges_grid: GridContainer = %CardBadgesGrid
@onready var set_bonus_label: Label = %SetBonusLabel

@onready var level_label: Label = %LevelLabel
@onready var exp_bar: ProgressBar = %ExpBar
@onready var exp_label: Label = %ExpLabel
@onready var hp_label: Label = %HpLabel
@onready var atk_label: Label = %AtkLabel
@onready var def_label: Label = %DefLabel
@onready var spd_label: Label = %SpdLabel
@onready var advanced_stats_label: Label = %AdvancedStatsLabel
@onready var stat_points_label: Label = %StatPointsLabel
@onready var stats_set_summary_label: Label = %StatsSetSummaryLabel

@onready var add_hp_btn: Button = %AddHpBtn
@onready var add_atk_btn: Button = %AddAtkBtn
@onready var add_def_btn: Button = %AddDefBtn
@onready var close_btn: Button = %CloseButton

var _selected_slot_index: int = -1
var _slot_buttons: Array[Button] = []
var _displayed_slot_indices: Array[int] = []
var _slot_style_normal: StyleBoxTexture = null
var _slot_style_selected: StyleBoxTexture = null
var _gold_rank_label: Label = null
var _skill_tree_btn: Button = null
var _pet_menu_btn: Button = null
var _codex_btn: Button = null
var _card_slot_buttons: Dictionary = {} # EquipmentData.EquipmentSlot -> Button
var _filter_buttons: Dictionary = {} # StringName -> Button
var _active_filter: StringName = &"all"
var _is_drawer_expanded: bool = false
var _drawer_tween: Tween = null
var _right_tab: StringName = &"detail" # &"detail" or &"stats"
var _last_click_slot: int = -1
var _last_click_time_ms: int = 0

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
	if upgrade_bag_btn:
		upgrade_bag_btn.pressed.connect(func() -> void: upgrade_backpack())
	if sort_btn:
		sort_btn.pressed.connect(_on_sort_pressed)
	if expand_drawer_btn:
		expand_drawer_btn.pressed.connect(toggle_drawer_expanded)

	if detail_equip_tab_btn:
		detail_equip_tab_btn.pressed.connect(func() -> void: _set_right_tab(&"detail"))
	if stats_tab_btn:
		stats_tab_btn.pressed.connect(func() -> void: _set_right_tab(&"stats"))

	if equip_button:
		equip_button.pressed.connect(_on_equip_pressed)
	if secondary_equip_btn:
		secondary_equip_btn.pressed.connect(_on_equip_secondary_pressed)
	if favorite_btn:
		favorite_btn.pressed.connect(_on_favorite_pressed)
	if drop_button:
		drop_button.pressed.connect(_on_drop_pressed)

	if weapon_btn:
		weapon_btn.pressed.connect(func() -> void: _on_unequip_slot(EquipmentData.EquipmentSlot.WEAPON))
	if secondary_weapon_btn:
		secondary_weapon_btn.pressed.connect(_on_unequip_secondary_weapon)
	if swap_weapon_btn:
		swap_weapon_btn.pressed.connect(_on_swap_weapon_pressed)
	if body_btn:
		body_btn.pressed.connect(func() -> void: _on_unequip_slot(EquipmentData.EquipmentSlot.BODY))
	if head_btn:
		head_btn.pressed.connect(func() -> void: _on_unequip_slot(EquipmentData.EquipmentSlot.HEAD))
	if accessory_btn:
		accessory_btn.pressed.connect(func() -> void: _on_unequip_slot(EquipmentData.EquipmentSlot.ACCESSORY))
	if accessory_2_btn:
		accessory_2_btn.pressed.connect(func() -> void: _on_unequip_extra_accessory(0))
	if accessory_3_btn:
		accessory_3_btn.pressed.connect(func() -> void: _on_unequip_extra_accessory(1))

	if add_hp_btn:
		add_hp_btn.pressed.connect(func() -> void: _on_allocate_point(&"health"))
	if add_atk_btn:
		add_atk_btn.pressed.connect(func() -> void: _on_allocate_point(&"attack"))
	if add_def_btn:
		add_def_btn.pressed.connect(func() -> void: _on_allocate_point(&"defense"))

	_load_slot_styles()
	_build_filter_tabs()
	_build_slot_grid()
	_setup_gold_rank_label()
	_setup_skill_tree_shortcut_button()
	_setup_card_slot_badges()
	_set_right_tab(&"detail")
	_apply_drawer_height(false, false)
	_connect_managers()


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


func _build_filter_tabs() -> void:
	if not filter_hbox:
		return
	for ch in filter_hbox.get_children():
		ch.queue_free()
	_filter_buttons.clear()
	var fcmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	for tab in FILTER_TABS:
		var fid: StringName = tab["id"] as StringName
		var btn := Button.new()
		btn.name = "Filter_%s" % String(fid)
		btn.text = String(tab["label"])
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 16)
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if fcmp:
			btn.add_theme_font_override("font", fcmp)
		btn.add_theme_font_size_override("font_size", 8)
		var cap_id: StringName = fid
		btn.pressed.connect(func() -> void: set_filter_category(cap_id))
		filter_hbox.add_child(btn)
		_filter_buttons[fid] = btn
	_refresh_filter_styles()


func _refresh_filter_styles() -> void:
	for fid in _filter_buttons.keys():
		var btn: Button = _filter_buttons[fid] as Button
		if not btn:
			continue
		var active: bool = (fid == _active_filter)
		btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.34) if active else Color(0.76, 0.84, 0.94))
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.20, 0.28, 0.44, 0.96) if active else Color(0.09, 0.12, 0.20, 0.88)
		sb.border_color = Color(0.96, 0.80, 0.34, 1.0) if active else Color(0.28, 0.38, 0.58, 0.72)
		sb.set_border_width_all(1)
		sb.content_margin_left = 3.0
		sb.content_margin_right = 3.0
		sb.content_margin_top = 1.0
		sb.content_margin_bottom = 1.0
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)


func set_filter_category(category_id: StringName) -> void:
	_active_filter = category_id
	_refresh_filter_styles()
	refresh_inventory()


func get_active_filter_category() -> StringName:
	return _active_filter


func get_displayed_slot_indices() -> Array[int]:
	return _displayed_slot_indices.duplicate()


func is_drawer_expanded() -> bool:
	return _is_drawer_expanded


func toggle_drawer_expanded() -> void:
	_apply_drawer_height(not _is_drawer_expanded, true)


func _apply_drawer_height(expanded: bool, animate: bool = true) -> void:
	_is_drawer_expanded = expanded
	if expand_drawer_btn:
		expand_drawer_btn.text = "▼ Laci" if _is_drawer_expanded else "▲ Penuh"
	if not drawer_panel:
		return
	var target_top: float = -(DRAWER_EXPANDED_HEIGHT + 2.0) if _is_drawer_expanded else -(DRAWER_NORMAL_HEIGHT + 2.0)
	if _drawer_tween and _drawer_tween.is_valid():
		_drawer_tween.kill()
	if animate and is_inside_tree():
		_drawer_tween = create_tween()
		_drawer_tween.set_trans(Tween.TRANS_CUBIC)
		_drawer_tween.set_ease(Tween.EASE_OUT)
		_drawer_tween.tween_property(drawer_panel, "offset_top", target_top, 0.16)
	else:
		drawer_panel.offset_top = target_top


func _set_right_tab(tab_id: StringName) -> void:
	_right_tab = tab_id
	if detail_equip_box:
		detail_equip_box.visible = (_right_tab == &"detail")
	if stats_section:
		stats_section.visible = (_right_tab == &"stats")
	if detail_equip_tab_btn:
		detail_equip_tab_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36) if _right_tab == &"detail" else Color(0.72, 0.80, 0.92))
	if stats_tab_btn:
		stats_tab_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36) if _right_tab == &"stats" else Color(0.72, 0.80, 0.92))


func _setup_skill_tree_shortcut_button() -> void:
	if not expand_drawer_btn or not expand_drawer_btn.get_parent():
		return
	_skill_tree_btn = Button.new()
	_skill_tree_btn.name = "OpenSkillTreeButton"
	_skill_tree_btn.text = "Skill [T]"
	_skill_tree_btn.focus_mode = Control.FOCUS_NONE
	_skill_tree_btn.custom_minimum_size = Vector2(46, 17)
	_skill_tree_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var fcmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	if fcmp:
		_skill_tree_btn.add_theme_font_override("font", fcmp)
	_skill_tree_btn.add_theme_font_size_override("font_size", 8)
	_skill_tree_btn.pressed.connect(func() -> void:
		close_ui()
		SkillTreeUI.open_default()
	)
	var parent := expand_drawer_btn.get_parent()
	parent.add_child(_skill_tree_btn)
	parent.move_child(_skill_tree_btn, expand_drawer_btn.get_index())

	_pet_menu_btn = Button.new()
	_pet_menu_btn.name = "OpenPetMenuButton"
	_pet_menu_btn.text = "Pet [P]"
	_pet_menu_btn.focus_mode = Control.FOCUS_NONE
	_pet_menu_btn.custom_minimum_size = Vector2(38, 17)
	_pet_menu_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if fcmp:
		_pet_menu_btn.add_theme_font_override("font", fcmp)
	_pet_menu_btn.add_theme_font_size_override("font_size", 8)
	_pet_menu_btn.pressed.connect(func() -> void:
		close_ui()
		PetUI.open_default()
	)
	parent.add_child(_pet_menu_btn)
	parent.move_child(_pet_menu_btn, expand_drawer_btn.get_index())

	_codex_btn = Button.new()
	_codex_btn.name = "OpenCodexButton"
	_codex_btn.text = "Codex [B]"
	_codex_btn.focus_mode = Control.FOCUS_NONE
	_codex_btn.custom_minimum_size = Vector2(46, 17)
	_codex_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if fcmp:
		_codex_btn.add_theme_font_override("font", fcmp)
	_codex_btn.add_theme_font_size_override("font_size", 8)
	_codex_btn.pressed.connect(func() -> void:
		close_ui()
		CodexUI.open_default()
	)
	parent.add_child(_codex_btn)
	parent.move_child(_codex_btn, expand_drawer_btn.get_index())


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
	_gold_rank_label.text = "Rank E | 0G"
	level_label.get_parent().add_child(_gold_rank_label)
	level_label.get_parent().move_child(_gold_rank_label, level_label.get_index() + 1)


func _setup_card_slot_badges() -> void:
	if not card_badges_grid:
		return
	for ch in card_badges_grid.get_children():
		ch.queue_free()
	_card_slot_buttons.clear()
	var fcmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	var slots_info: Array[Array] = [
		[EquipmentData.EquipmentSlot.WEAPON, "Wpn"],
		[EquipmentData.EquipmentSlot.HEAD, "Kpl"],
		[EquipmentData.EquipmentSlot.BODY, "Zrh"],
		[EquipmentData.EquipmentSlot.ACCESSORY, "Aks"],
	]
	for entry in slots_info:
		var slot_e: EquipmentData.EquipmentSlot = entry[0] as EquipmentData.EquipmentSlot
		var cbtn := Button.new()
		cbtn.name = "CardBadge_%d" % int(slot_e)
		cbtn.focus_mode = Control.FOCUS_NONE
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.custom_minimum_size = Vector2(0, 15)
		cbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cbtn.clip_text = true
		cbtn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if fcmp:
			cbtn.add_theme_font_override("font", fcmp)
		cbtn.add_theme_font_size_override("font_size", 8)
		cbtn.text = "◇ %s: Kosong" % String(entry[1])
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.11, 0.08, 0.18, 0.90)
		sb.border_color = Color(0.58, 0.36, 0.78, 0.72)
		sb.set_border_width_all(1)
		sb.content_margin_left = 4.0
		sb.content_margin_right = 3.0
		sb.content_margin_top = 1.0
		sb.content_margin_bottom = 1.0
		cbtn.add_theme_stylebox_override("normal", sb)
		cbtn.add_theme_stylebox_override("hover", sb)
		cbtn.add_theme_stylebox_override("pressed", sb)
		var captured_slot: EquipmentData.EquipmentSlot = slot_e
		cbtn.pressed.connect(func() -> void: _on_unsocket_card_slot(captured_slot))
		card_badges_grid.add_child(cbtn)
		_card_slot_buttons[slot_e] = cbtn


func _unhandled_input(event: InputEvent) -> void:
	if IntroCutsceneUI.is_any_open() or KafraServiceUI.is_any_open() or PetUI.is_any_open() or CodexUI.is_any_open():
		return
	if DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active():
		return
	if event.is_action_pressed("inventory") or event.is_action_pressed("character"):
		toggle_ui()
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("pause"):
		close_ui()
		get_viewport().set_input_as_handled()


func _on_unsocket_card_slot(slot_e: EquipmentData.EquipmentSlot) -> void:
	var equip := _get_equip()
	if not equip or not equip.has_socketed_card(slot_e):
		return
	var card := equip.get_socketed_card(slot_e)
	if equip.unsocket_card_to_inventory(slot_e):
		var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		if am and am.has_method("play_sfx_by_id"):
			am.play_sfx_by_id(&"ui_click", 0.05)
		var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
		if eb and eb.has_signal("show_floating_text") and card:
			eb.show_floating_text.emit("Kartu dilepas: %s" % card.item_name, Vector2(320.0, 120.0), Color(0.84, 0.90, 1.0))
		refresh_all()


func _format_card_bonus_summary(card: ItemData) -> String:
	if not card or card.card_bonuses.is_empty():
		return "Bonus Kartu Monster"
	var parts: Array[String] = []
	for k in card.card_bonuses.keys():
		var v: Variant = card.card_bonuses[k]
		match str(k):
			"hp": parts.append("+%d HP" % int(v))
			"atk": parts.append("+%d ATK" % int(v))
			"def": parts.append("+%d DEF" % int(v))
			"speed": parts.append("+%.0f SPD" % float(v))
			"crit_chance": parts.append("+%d%% Crit" % int(round(float(v) * 100.0)))
			"attack_speed_bonus": parts.append("+%d%% ASPD" % int(round(float(v) * 100.0)))
			"stamina": parts.append("+%.0f STA" % float(v))
			"stamina_regen_mult": parts.append("+%d%% Regen STA" % int(round(float(v) * 100.0)))
			"skill_power": parts.append("+%d Skill Pwr" % int(v))
			"skill_damage_mult": parts.append("+%d%% Skill DMG" % int(round(float(v) * 100.0)))
			"skill_cd_mult": parts.append("%d%% Skill CD" % int(round(float(v) * 100.0)))
			"skill_cost_mult": parts.append("%d%% Skill STA" % int(round(float(v) * 100.0)))
			"guard_damage_reduction_bonus": parts.append("+%d%% Guard" % int(round(float(v) * 100.0)))
			"lifesteal_on_crit_or_kill": parts.append("+%d Lifesteal" % int(v))
			"gold_mult": parts.append("+%d%% Koin" % int(round(float(v) * 100.0)))
			"drop_rate_bonus": parts.append("+%d%% Drop" % int(round(float(v) * 100.0)))
	return ", ".join(parts)


func _connect_managers() -> void:
	var inv := _get_inv()
	if inv and not inv.inventory_changed.is_connected(refresh_inventory):
		inv.inventory_changed.connect(refresh_inventory)

	var equip := _get_equip()
	if equip:
		if not equip.equipment_changed.is_connected(_on_equipment_changed):
			equip.equipment_changed.connect(_on_equipment_changed)
		if equip.has_signal("secondary_weapon_changed") and not equip.secondary_weapon_changed.is_connected(_on_secondary_or_extra_changed):
			equip.secondary_weapon_changed.connect(_on_secondary_or_extra_changed)
		if equip.has_signal("extra_accessory_changed") and not equip.extra_accessory_changed.is_connected(_on_extra_acc_changed):
			equip.extra_accessory_changed.connect(_on_extra_acc_changed)
		if equip.has_signal("card_changed") and not equip.card_changed.is_connected(_on_card_changed):
			equip.card_changed.connect(_on_card_changed)

	var stats := _get_stats()
	if stats:
		if not stats.stats_changed.is_connected(refresh_stats):
			stats.stats_changed.connect(refresh_stats)
		if not stats.exp_changed.is_connected(_on_exp_changed):
			stats.exp_changed.connect(_on_exp_changed)
		if not stats.health_changed.is_connected(_on_health_changed):
			stats.health_changed.connect(_on_health_changed)
		if stats.has_signal("gold_changed") and not stats.gold_changed.is_connected(_on_gold_changed):
			stats.gold_changed.connect(_on_gold_changed)
		if stats.has_signal("guild_rank_changed") and not stats.guild_rank_changed.is_connected(_on_guild_rank_changed):
			stats.guild_rank_changed.connect(_on_guild_rank_changed)


func _on_equipment_changed(_slot: EquipmentData.EquipmentSlot, _item: EquipmentData) -> void:
	refresh_equipment()
	refresh_stats()
	refresh_inventory()


func _on_secondary_or_extra_changed(_item: EquipmentData) -> void:
	refresh_equipment()
	refresh_stats()
	refresh_inventory()


func _on_extra_acc_changed(_idx: int, _item: EquipmentData) -> void:
	refresh_equipment()
	refresh_stats()
	refresh_inventory()


func _on_card_changed(_slot: EquipmentData.EquipmentSlot, _card: ItemData) -> void:
	refresh_equipment()
	refresh_stats()
	refresh_inventory()


func _on_exp_changed(_cur: int, _req: int) -> void:
	refresh_stats()


func _on_health_changed(_cur: int, _max: int) -> void:
	refresh_stats()


func _on_gold_changed(_new_gold: int) -> void:
	refresh_stats()
	_refresh_header_and_upgrade_btn()


func _on_guild_rank_changed(_new_rank: StringName, _pts: int) -> void:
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
	_connect_managers()
	var players := get_tree().get_nodes_in_group(&"player") if is_inside_tree() else []
	if not players.is_empty() and players[0] is Player:
		(players[0] as Player).lock_gameplay_input(true)
	visible = true
	refresh_all()
	opened.emit()


func close_ui() -> void:
	if not visible:
		return
	visible = false
	var players := get_tree().get_nodes_in_group(&"player") if is_inside_tree() else []
	if not players.is_empty() and players[0] is Player:
		if not QuestUI.is_any_open() and not SkillTreeUI.is_any_open():
			var d_open: bool = DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active()
			if not d_open:
				(players[0] as Player).unlock_gameplay_input(0.14)
	closed.emit()


func get_next_backpack_upgrade_cost() -> int:
	var inv := _get_inv()
	if not inv:
		return 0
	if inv.slot_capacity < 50:
		return 150
	if inv.slot_capacity < InventoryManager.MAX_SLOT_CAPACITY:
		return 300
	return 0


func upgrade_backpack() -> bool:
	var inv := _get_inv()
	var stats := _get_stats()
	if not inv or not stats:
		return false
	if inv.slot_capacity >= InventoryManager.MAX_SLOT_CAPACITY:
		return false
	var cost: int = get_next_backpack_upgrade_cost()
	if cost <= 0 or stats.gold < cost:
		_emit_toast("Butuh %d Koin untuk +10 Slot Tas!" % cost, Color(1.0, 0.50, 0.44))
		return false
	if not stats.spend_gold(cost):
		return false
	if not inv.expand_capacity(10):
		stats.add_gold(cost)
		return false
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"level_up", 0.04)
	_emit_toast("Tas Diperluas menjadi %d Slot! (-%dG)" % [inv.slot_capacity, cost], Color(0.46, 1.0, 0.66))
	refresh_all()
	return true


func _on_sort_pressed() -> void:
	var inv := _get_inv()
	if not inv:
		return
	inv.sort_inventory()
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"ui_click", 0.05)
	_selected_slot_index = -1
	refresh_all()


func _build_slot_grid() -> void:
	if not grid_container:
		return
	for child in grid_container.get_children():
		child.queue_free()
	_slot_buttons.clear()
	var inv := _get_inv()
	var cap: int = inv.get_slot_count() if inv else InventoryManager.DEFAULT_SLOT_CAPACITY
	_ensure_slot_buttons(maxi(cap, InventoryManager.DEFAULT_SLOT_CAPACITY))


func _ensure_slot_buttons(target_count: int) -> void:
	if not grid_container:
		return
	var fcmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	while _slot_buttons.size() < target_count:
		var btn_idx: int = _slot_buttons.size()
		var btn := Button.new()
		btn.name = "Slot_%d" % btn_idx
		btn.custom_minimum_size = Vector2(32, 30)
		btn.focus_mode = Control.FOCUS_NONE
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if _slot_style_normal:
			btn.add_theme_stylebox_override("normal", _slot_style_normal)
		if _slot_style_selected:
			btn.add_theme_stylebox_override("hover", _slot_style_selected)
			btn.add_theme_stylebox_override("pressed", _slot_style_selected)

		var icon_rect := TextureRect.new()
		icon_rect.name = "IconRect"
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		icon_rect.offset_left = 4.0
		icon_rect.offset_top = 4.0
		icon_rect.offset_right = -4.0
		icon_rect.offset_bottom = -4.0
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(icon_rect)

		var rarity_dot := ColorRect.new()
		rarity_dot.name = "RarityDot"
		rarity_dot.size = Vector2(4, 4)
		rarity_dot.position = Vector2(2, 24)
		rarity_dot.visible = false
		rarity_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(rarity_dot)

		var fav_lbl := Label.new()
		fav_lbl.name = "FavLabel"
		fav_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		fav_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		fav_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		fav_lbl.offset_left = 2.0
		fav_lbl.offset_top = 0.0
		fav_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.24))
		fav_lbl.add_theme_font_size_override("font_size", 8)
		fav_lbl.add_theme_constant_override("outline_size", 2)
		fav_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
		if fcmp:
			fav_lbl.add_theme_font_override("font", fcmp)
		fav_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(fav_lbl)

		var up_lbl := Label.new()
		up_lbl.name = "UpgradeLabel"
		up_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		up_lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		up_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		up_lbl.offset_right = -2.0
		up_lbl.offset_top = 0.0
		up_lbl.add_theme_color_override("font_color", Color(0.56, 0.94, 1.0))
		up_lbl.add_theme_font_size_override("font_size", 8)
		up_lbl.add_theme_constant_override("outline_size", 2)
		up_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
		if fcmp:
			up_lbl.add_theme_font_override("font", fcmp)
		up_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(up_lbl)

		var qty_lbl := Label.new()
		qty_lbl.name = "QtyLabel"
		qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		qty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		qty_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		qty_lbl.offset_right = -2.0
		qty_lbl.offset_bottom = -1.0
		qty_lbl.add_theme_font_size_override("font_size", 8)
		qty_lbl.add_theme_constant_override("outline_size", 2)
		qty_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
		if fcmp:
			qty_lbl.add_theme_font_override("font", fcmp)
		qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(qty_lbl)

		var cap_btn_idx: int = btn_idx
		btn.pressed.connect(func() -> void: _on_grid_button_pressed(cap_btn_idx))
		grid_container.add_child(btn)
		_slot_buttons.append(btn)


func _matches_filter(item: ItemData, filter_id: StringName) -> bool:
	if filter_id == &"all":
		return true
	if item == null:
		return false
	match filter_id:
		&"gear":
			return item is EquipmentData or item.item_type == ItemData.ItemType.WEAPON or item.item_type == ItemData.ItemType.ARMOR
		&"card":
			return item.item_type == ItemData.ItemType.MONSTER_CARD
		&"book":
			return item.item_type == ItemData.ItemType.CLASS_EMBLEM or item.item_type == ItemData.ItemType.SKILL_BOOK
		&"consumable":
			return item.item_type == ItemData.ItemType.CONSUMABLE
		&"material":
			return item.item_type == ItemData.ItemType.MATERIAL or item.item_type == ItemData.ItemType.QUEST_ITEM
		_:
			return true


func refresh_all() -> void:
	refresh_inventory()
	refresh_equipment()
	refresh_stats()
	_refresh_header_and_upgrade_btn()
	_update_detail_panel()


func _refresh_header_and_upgrade_btn() -> void:
	var inv := _get_inv()
	var stats := _get_stats()
	var equip := _get_equip()
	var csm := ClassSkillManager.get_default()

	if title_label and inv:
		title_label.text = "TAS %d/%d" % [inv.get_used_slot_count(), inv.slot_capacity]

	if archetype_badge_label:
		var bname: String = csm.get_dynamic_build_title() if csm else "Adventurer"
		var set_info: Dictionary = equip.get_active_armor_set_info() if equip else {}
		var set_txt: String = " • [%s 2/2]" % String(set_info.get("name", "")) if not set_info.is_empty() else ""
		var gold_val: int = stats.gold if stats else 0
		archetype_badge_label.text = "%s%s • %dG" % [bname, set_txt, gold_val]
		if not set_info.is_empty():
			archetype_badge_label.add_theme_color_override("font_color", set_info.get("color", Color(0.56, 0.92, 1.0)) as Color)
		else:
			archetype_badge_label.add_theme_color_override("font_color", Color(0.56, 0.92, 1.0))

	if upgrade_bag_btn and inv:
		var cost: int = get_next_backpack_upgrade_cost()
		if cost <= 0:
			upgrade_bag_btn.text = "Tas MAX (60)"
			upgrade_bag_btn.disabled = true
		else:
			upgrade_bag_btn.text = "+10 Slot (%dG)" % cost
			upgrade_bag_btn.disabled = (stats == null or stats.gold < cost)


func refresh_inventory() -> void:
	var inv := _get_inv()
	if not inv:
		return
	var equip := _get_equip()
	var cap: int = inv.get_slot_count()
	_ensure_slot_buttons(cap)

	_displayed_slot_indices.clear()
	if _active_filter == &"all":
		for i in range(cap):
			_displayed_slot_indices.append(i)
	else:
		for i in range(cap):
			var sd := inv.get_slot_data(i)
			if not sd.is_empty() and not sd.get("is_empty", true):
				var it := sd.get("item_data") as ItemData
				if _matches_filter(it, _active_filter):
					_displayed_slot_indices.append(i)

	for btn_idx in range(_slot_buttons.size()):
		var btn := _slot_buttons[btn_idx]
		if btn_idx >= _displayed_slot_indices.size():
			btn.visible = false
			continue
		btn.visible = true
		var real_slot_idx: int = _displayed_slot_indices[btn_idx]
		var data := inv.get_slot_data(real_slot_idx)
		var is_selected: bool = (real_slot_idx == _selected_slot_index)
		if _slot_style_normal and _slot_style_selected:
			btn.add_theme_stylebox_override("normal", _slot_style_selected if is_selected else _slot_style_normal)

		var icon_rect := btn.get_node_or_null("IconRect") as TextureRect
		var qty_lbl := btn.get_node_or_null("QtyLabel") as Label
		var fav_lbl := btn.get_node_or_null("FavLabel") as Label
		var up_lbl := btn.get_node_or_null("UpgradeLabel") as Label
		var rarity_dot := btn.get_node_or_null("RarityDot") as ColorRect

		if not data.is_empty() and not data.get("is_empty", true):
			var item: ItemData = data.get("item_data") as ItemData
			var qty: int = int(data.get("quantity", 1))
			var is_fav: bool = bool(data.get("is_favorite", false))
			if icon_rect:
				icon_rect.texture = item.icon if item else null
				icon_rect.visible = item != null
			if qty_lbl:
				qty_lbl.text = str(qty) if qty > 1 else ""
				qty_lbl.visible = qty > 1
			if fav_lbl:
				fav_lbl.text = "★" if is_fav else ""
				fav_lbl.visible = is_fav
			if up_lbl:
				var up_lv: int = equip.get_item_upgrade_level(item.item_id) if (equip and item is EquipmentData) else 0
				up_lbl.text = "+%d" % up_lv if up_lv > 0 else ""
				up_lbl.visible = up_lv > 0
			if rarity_dot and item:
				rarity_dot.color = item.get_rarity_color()
				rarity_dot.visible = item.rarity != ItemData.Rarity.COMMON
		else:
			if icon_rect:
				icon_rect.texture = null
				icon_rect.visible = false
			if qty_lbl:
				qty_lbl.text = ""
				qty_lbl.visible = false
			if fav_lbl:
				fav_lbl.text = ""
				fav_lbl.visible = false
			if up_lbl:
				up_lbl.text = ""
				up_lbl.visible = false
			if rarity_dot:
				rarity_dot.visible = false

	_refresh_header_and_upgrade_btn()


func refresh_equipment() -> void:
	var equip := _get_equip()
	if not equip:
		return

	_update_equip_slot_btn(weapon_btn, equip.get_equipped_item(EquipmentData.EquipmentSlot.WEAPON), "Wpn 1: Kosong", equip)
	_update_equip_slot_btn(secondary_weapon_btn, equip.get_secondary_weapon(), "Wpn 2 [Tab]: Kosong", equip)
	_update_equip_slot_btn(body_btn, equip.get_equipped_item(EquipmentData.EquipmentSlot.BODY), "Zirah: Kosong", equip)
	_update_equip_slot_btn(head_btn, equip.get_equipped_item(EquipmentData.EquipmentSlot.HEAD), "Kepala: Kosong", equip)
	_update_equip_slot_btn(accessory_btn, equip.get_equipped_item(EquipmentData.EquipmentSlot.ACCESSORY), "Aks 1: Kosong", equip)
	_update_equip_slot_btn(accessory_2_btn, equip.get_extra_accessory(0), "Aks 2: Kosong", equip)
	_update_equip_slot_btn(accessory_3_btn, equip.get_extra_accessory(1), "Aks 3: Kosong", equip)

	if swap_weapon_btn:
		swap_weapon_btn.disabled = (equip.get_secondary_weapon() == null)
		swap_weapon_btn.tooltip_text = "Tukar Senjata 1 ↔ Senjata 2 [Tab]"

	var slot_prefixes: Dictionary = {
		EquipmentData.EquipmentSlot.WEAPON: "Wpn",
		EquipmentData.EquipmentSlot.HEAD: "Kpl",
		EquipmentData.EquipmentSlot.BODY: "Zrh",
		EquipmentData.EquipmentSlot.ACCESSORY: "Aks",
	}
	for slot_e in _card_slot_buttons.keys():
		var cbtn: Button = _card_slot_buttons[slot_e] as Button
		if not cbtn or not is_instance_valid(cbtn):
			continue
		var card: ItemData = equip.get_socketed_card(slot_e as EquipmentData.EquipmentSlot)
		var pref: String = String(slot_prefixes.get(slot_e, "Slot"))
		if card:
			cbtn.text = "★ %s: %s" % [pref, card.item_name]
			cbtn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34) if card.is_mvp_card else Color(1.0, 0.72, 0.94))
			cbtn.disabled = false
			cbtn.tooltip_text = "%s\nKlik untuk melepas kartu kembali ke tas." % _format_card_bonus_summary(card)
		else:
			cbtn.text = "◇ %s: Kosong" % pref
			cbtn.add_theme_color_override("font_color", Color(0.56, 0.64, 0.76))
			cbtn.disabled = true
			cbtn.tooltip_text = "Pilih Monster Card di tas lalu klik Pasang Kartu."

	var set_info: Dictionary = equip.get_active_armor_set_info()
	if set_bonus_label:
		if not set_info.is_empty():
			set_bonus_label.text = "[SET AKTIF: %s 2/2] %s" % [String(set_info["name"]), String(set_info["summary"])]
			set_bonus_label.add_theme_color_override("font_color", set_info["color"] as Color)
		else:
			set_bonus_label.text = "Set Armor: Pasang Kepala + Zirah sejenis (2/2)"
			set_bonus_label.add_theme_color_override("font_color", Color(0.64, 0.74, 0.88))

	_refresh_header_and_upgrade_btn()


func _update_equip_slot_btn(btn: Button, item: EquipmentData, fallback: String, equip: EquipmentManager = null) -> void:
	if not btn:
		return
	if item:
		var display_n: String = equip.get_formatted_item_name(item) if equip else item.item_name
		btn.text = display_n
		btn.add_theme_color_override("font_color", item.get_rarity_color())
		btn.tooltip_text = "%s (+%d ATK, +%d DEF, +%d HP)\nKlik untuk melepas ke tas." % [display_n, item.attack_bonus, item.defense_bonus, item.health_bonus]
	else:
		btn.text = fallback
		btn.add_theme_color_override("font_color", Color(0.62, 0.70, 0.82))
		btn.tooltip_text = "Slot perlengkapan kosong."


func refresh_stats() -> void:
	var stats := _get_stats()
	if not stats:
		return
	var equip := _get_equip()
	var csm := ClassSkillManager.get_default()
	var bname: String = csm.get_dynamic_build_title() if csm else "Adventurer"

	if level_label:
		level_label.text = "Level %d" % stats.level
	if _gold_rank_label:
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
	if advanced_stats_label:
		advanced_stats_label.text = "Crit: %d%% (x%.2f) • ASPD: %d%% • Skill Pwr: +%d • STA: +%.0f" % [
			int(round(stats.crit_chance * 100.0)),
			stats.crit_damage_mult,
			int(round(stats.attack_speed_mult * 100.0)),
			stats.skill_power,
			stats.max_stamina_bonus,
		]
	if stat_points_label:
		stat_points_label.text = "Poin Tersedia: %d" % stats.available_stat_points
	if stats_set_summary_label:
		var set_info: Dictionary = equip.get_active_armor_set_info() if equip else {}
		if not set_info.is_empty():
			stats_set_summary_label.text = "Build: %s • Set: %s (%s)" % [bname, String(set_info["name"]), String(set_info["summary"])]
		else:
			stats_set_summary_label.text = "Build: %s • Set: Belum Aktif" % bname

	var can_alloc := stats.available_stat_points > 0
	if add_hp_btn:
		add_hp_btn.disabled = not can_alloc
	if add_atk_btn:
		add_atk_btn.disabled = not can_alloc
	if add_def_btn:
		add_def_btn.disabled = not can_alloc

	_refresh_header_and_upgrade_btn()


func _on_grid_button_pressed(btn_idx: int) -> void:
	if btn_idx < 0 or btn_idx >= _displayed_slot_indices.size():
		return
	var real_slot_index: int = _displayed_slot_indices[btn_idx]
	var now_ms: int = Time.get_ticks_msec()
	var is_double_click: bool = (real_slot_index == _last_click_slot and (now_ms - _last_click_time_ms) <= DOUBLE_CLICK_WINDOW_MS)
	_last_click_slot = real_slot_index
	_last_click_time_ms = now_ms

	_on_slot_clicked(real_slot_index)
	if is_double_click and equip_button and equip_button.visible and not equip_button.disabled:
		_last_click_slot = -1
		_on_equip_pressed()


func _on_slot_clicked(slot_index: int) -> void:
	_selected_slot_index = slot_index
	_set_right_tab(&"detail")
	refresh_inventory()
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

	var equip_mgr := _get_equip()
	var is_fav: bool = bool(slot_data.get("is_favorite", false))

	if item_icon:
		item_icon.texture = item.icon
		item_icon.visible = true
	if item_name_label:
		var title_n: String = equip_mgr.get_formatted_item_name(item as EquipmentData) if (equip_mgr and item is EquipmentData) else item.item_name
		item_name_label.text = ("%s%s" % ["★ " if is_fav else "", title_n])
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
					&"bow":
						w_lbl = "Busur"
					&"greatsword":
						w_lbl = "Pedang Besar"
				stat_txt += "[%s] " % w_lbl
			elif eq.armor_set_id != &"" and EquipmentManager.ARMOR_SET_DEFINITIONS.has(eq.armor_set_id):
				var sname: String = String((EquipmentManager.ARMOR_SET_DEFINITIONS[eq.armor_set_id] as Dictionary).get("name", ""))
				stat_txt += "[Set %s] " % sname
			if eq.attack_bonus > 0: stat_txt += "+%d ATK " % eq.attack_bonus
			if eq.defense_bonus > 0: stat_txt += "+%d DEF " % eq.defense_bonus
			if eq.health_bonus > 0: stat_txt += "+%d HP " % eq.health_bonus
			if eq.movement_speed_bonus > 0.0: stat_txt += "+%.0f SPD " % eq.movement_speed_bonus
			if eq.bonus_crit_chance > 0.001: stat_txt += "+%d%% Crit " % int(round(eq.bonus_crit_chance * 100.0))
			if eq.attack_speed_bonus > 0.001: stat_txt += "+%d%% ASPD " % int(round(eq.attack_speed_bonus * 100.0))
			if eq.bonus_skill_power > 0: stat_txt += "+%d SkPwr " % eq.bonus_skill_power
			if eq.bonus_stamina > 0.0: stat_txt += "+%.0f STA " % eq.bonus_stamina
			item_stats_label.text = stat_txt.strip_edges()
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
					item_stats_label.text = "Lapisi senjata Elemen API 90d (1.5x vs Earth & Undead)!"
				&"converter_frost":
					item_stats_label.text = "Lapisi senjata Elemen ES 90d (1.5x vs Fire)!"
				&"converter_holy":
					item_stats_label.text = "Lapisi senjata Elemen HOLY 90d (1.35x vs Undead & Water)!"
				&"kupat_tahu":
					item_stats_label.text = "Pulihkan 60 HP + Buff +5 ATK (90 detik)."
				&"es_kopi_susu":
					item_stats_label.text = "Pulihkan 100% STA + Buff +20% SPD & +50% Regen STA (90d)."
				&"nasi_rames_untidar":
					item_stats_label.text = "Pulihkan 100% HP + Buff +4 ATK & +4 DEF (120 detik)."
				&"pet_food":
					item_stats_label.text = "Makanan Pet: +15 Loyalty untuk Pet aktif (atau buka Pet [P])."
				&"taming_treat":
					item_stats_label.text = "Jinakkan monster jinak terdekat (<=120px) menjadi Pet Companion!"
				&"river_carp":
					item_stats_label.text = "Makan: +35 HP • Atau berikan ke Pet di [P] (+25 Loyalty!)."
				&"crystal_trout":
					item_stats_label.text = "Makan: +80 HP & +40 STA • Atau berikan ke Pet di [P] (+25 Loyalty!)."
				&"sunken_pouch":
					item_stats_label.text = "Buka untuk mendapat 50-120 Koin + peluang Ore / Fly Wing!"
				_:
					if PetManager.is_pet_egg_item(item.item_id):
						var pid_e: StringName = PetManager.get_pet_id_for_egg(item.item_id)
						var pdef_e := PetManager.get_pet_definition(pid_e)
						item_stats_label.text = "Tetaskan Pet: %s — %s" % [String(pdef_e.get("name", "")), String(pdef_e.get("aura_desc", ""))]
					elif MercenaryManager.is_contract_item(item.item_id):
						var mid_e: StringName = MercenaryManager.get_merc_id_for_contract(item.item_id)
						var mdef_e := MercenaryManager.get_merc_definition(mid_e)
						item_stats_label.text = "Rekrut AI: %s — %s" % [String(mdef_e.get("name", "")), String(mdef_e.get("aura_desc", ""))]
					else:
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
			var is_food: bool = item.item_id in [&"kupat_tahu", &"es_kopi_susu", &"nasi_rames_untidar", &"river_carp", &"crystal_trout"]
			var is_conv: bool = item.item_id in [&"converter_fire", &"converter_frost", &"converter_holy"]
			if PetManager.is_pet_egg_item(item.item_id):
				equip_button.text = "Tetaskan"
			elif MercenaryManager.is_contract_item(item.item_id):
				equip_button.text = "Rekrut Rekan"
			elif item.item_id == &"taming_treat":
				equip_button.text = "Jinakkan"
			elif item.item_id == &"pet_food":
				equip_button.text = "Beri Makan Pet"
			elif item.item_id == &"sunken_pouch":
				equip_button.text = "Buka Kantung"
			else:
				equip_button.text = "Lapisi Senjata" if is_conv else ("Makan" if is_food else "Gunakan")
			equip_button.disabled = false
		else:
			equip_button.text = "Gunakan"
			equip_button.disabled = true

	if secondary_equip_btn:
		var is_wep: bool = (item is EquipmentData and (item as EquipmentData).equipment_slot == EquipmentData.EquipmentSlot.WEAPON)
		secondary_equip_btn.visible = is_wep
		secondary_equip_btn.disabled = not is_wep

	if favorite_btn:
		favorite_btn.visible = true
		favorite_btn.text = "★ Buka" if is_fav else "★ Kunci"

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
		item_type_label.text = "Klik 2x di tas untuk pasang/pakai cepat."
	if item_desc_label:
		item_desc_label.text = ""
	if item_stats_label:
		item_stats_label.text = ""
	if equip_button:
		equip_button.visible = false
	if secondary_equip_btn:
		secondary_equip_btn.visible = false
	if favorite_btn:
		favorite_btn.visible = false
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
			_emit_toast("★ Kartu Terpasang: %s!" % item.item_name, Color(1.0, 0.88, 0.34))
	elif item.item_type == ItemData.ItemType.CLASS_EMBLEM:
		var csm := ClassSkillManager.get_default()
		var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		if csm and item.unlocks_class_id != &"":
			var tid: StringName = csm.resolve_tome_id(item.unlocks_class_id)
			var tdata := csm.get_tree_data(tid)
			var tname: String = tdata.display_name if tdata else String(tid).capitalize()
			if csm.is_tome_unlocked(tid):
				_emit_toast("Tome %s sudah terbuka! Pasang di Skill Tree [T]" % tname, Color(0.56, 0.96, 1.0))
			elif csm.unlock_tome(tid, true):
				inv.remove_item_from_slot(_selected_slot_index, 1)
				if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
					audio_mgr.play_sfx_by_id(&"level_up", 0.03)
				_emit_toast("TOME BARU: %s! (+1 SP) Pasang di [T]" % tname, Color(1.0, 0.90, 0.34))
	elif item.item_type == ItemData.ItemType.SKILL_BOOK:
		var csm_b := ClassSkillManager.get_default()
		var audio_mgr_b := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		if csm_b and item.teaches_skill_id != &"":
			var sdata := csm_b.get_skill_data(item.teaches_skill_id)
			var sname: String = sdata.skill_name if sdata else String(item.teaches_skill_id)
			if csm_b.is_skill_learned(item.teaches_skill_id):
				_emit_toast("Skill %s sudah dipelajari!" % sname, Color(1.0, 0.78, 0.42))
			elif csm_b.learn_skill_from_book(item.teaches_skill_id):
				inv.remove_item_from_slot(_selected_slot_index, 1)
				if audio_mgr_b and audio_mgr_b.has_method("play_sfx_by_id"):
					audio_mgr_b.play_sfx_by_id(&"quest_complete", 0.04)
				_emit_toast("Skill Dipelajari: %s! Pasang di [T]" % sname, Color(0.56, 1.0, 0.72))
	elif item.item_type == ItemData.ItemType.CONSUMABLE:
		var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		var players := get_tree().get_nodes_in_group(&"player") if is_inside_tree() else []
		var pl := players[0] as Player if not players.is_empty() else null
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
				_emit_toast("Kupat Tahu! +60 HP • +5 ATK (90d)", Color(1.0, 0.84, 0.36))
			&"es_kopi_susu":
				if pl and "current_stamina" in pl and "max_stamina" in pl:
					pl.current_stamina = pl.max_stamina
					var eb_st := get_node_or_null("/root/EventBus") if is_inside_tree() else null
					if eb_st and eb_st.has_signal("player_stamina_changed"):
						eb_st.player_stamina_changed.emit(pl.current_stamina, pl.max_stamina)
				if stats:
					stats.apply_timed_buff(
						&"buff_es_kopi_susu", "SPD +20%", 90.0,
						0, 0, 0.20, 0.50, Color(0.42, 0.92, 1.0)
					)
				inv.remove_item_from_slot(_selected_slot_index, 1)
				if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
					audio_mgr.play_sfx_by_id(&"potion_heal", 0.07)
				_emit_toast("Es Kopi Susu! 100% STA • +20% SPD (90d)", Color(0.46, 0.94, 1.0))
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
				_emit_toast("Nasi Rames! 100% HP • +4 ATK/DEF (120d)", Color(0.54, 1.0, 0.62))
			&"pet_food":
				var pm_f := pl.pet_manager if (pl and pl.pet_manager) else PetManager.get_default()
				if not pm_f or pm_f.get_active_pet_id() == &"":
					_emit_toast("Panggil Pet terlebih dahulu di menu Pet [P]!", Color(1.0, 0.72, 0.44))
					return
				var fres := pm_f.feed_pet(pm_f.get_active_pet_id(), &"pet_food", inv)
				if bool(fres.get("ok", false)):
					if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
						audio_mgr.play_sfx_by_id(&"potion_heal", 0.08)
					_emit_toast("♥ %s Loyalty +%d (%d/100)" % [pm_f.get_pet_nickname(pm_f.get_active_pet_id()), int(fres["gain"]), int(fres["loyalty"])], Color(1.0, 0.72, 0.88))
			&"taming_treat":
				var pm_t := pl.pet_manager if (pl and pl.pet_manager) else PetManager.get_default()
				if not pm_t or not pl:
					return
				var tres := pm_t.attempt_tame_nearby(pl, inv, _selected_slot_index, false)
				if not bool(tres.get("consumed", false)):
					_emit_toast("Dekati monster yang bisa dijinakkan (<=120px) dulu!", Color(1.0, 0.76, 0.44))
					return
				if bool(tres.get("ok", false)):
					var tpid: StringName = tres["pet_id"] as StringName
					if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
						audio_mgr.play_sfx_by_id(&"level_up", 0.04)
					_emit_toast("♥ BERHASIL! %s bergabung menjadi Pet!" % pm_t.get_pet_nickname(tpid), Color(1.0, 0.74, 0.90))
				else:
					if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
						audio_mgr.play_sfx_by_id(&"ui_click", 0.10)
					_emit_toast("Monster meloloskan diri! Kurangi HP <60% agar peluang lebih besar.", Color(1.0, 0.62, 0.46))
			&"river_carp":
				if stats:
					stats.heal(35)
				inv.remove_item_from_slot(_selected_slot_index, 1)
				if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
					audio_mgr.play_sfx_by_id(&"potion_heal", 0.05)
				_emit_toast("River Carp! +35 HP", Color(0.56, 0.96, 1.0))
			&"crystal_trout":
				if stats:
					stats.heal(80)
				if pl and "current_stamina" in pl and "max_stamina" in pl:
					pl.current_stamina = minf(pl.max_stamina, pl.current_stamina + 40.0)
				inv.remove_item_from_slot(_selected_slot_index, 1)
				if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
					audio_mgr.play_sfx_by_id(&"potion_heal", 0.06)
				_emit_toast("Crystal Trout! +80 HP & +40 STA", Color(0.46, 0.96, 1.0))
			&"sunken_pouch":
				inv.remove_item_from_slot(_selected_slot_index, 1)
				var coin_gain: int = randi_range(50, 120)
				if stats:
					stats.add_gold(coin_gain)
				var bonus_txt: String = ""
				var dm_p := get_node_or_null("/root/DataManager") if is_inside_tree() else null
				if dm_p and dm_p.has_method("resolve_item_resource"):
					var roll: float = randf()
					var bonus_id: StringName = &"oridecon_shard" if roll < 0.30 else (&"elunium_shard" if roll < 0.60 else &"fly_wing")
					var b_item: ItemData = dm_p.resolve_item_resource(bonus_id) as ItemData
					if b_item and inv.can_fit_item(b_item, 1):
						inv.add_item(b_item, 1)
						bonus_txt = " + %s!" % b_item.item_name
				if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
					audio_mgr.play_sfx_by_id(&"level_up", 0.05)
				_emit_toast("Kantung Harta: +%dG%s" % [coin_gain, bonus_txt], Color(1.0, 0.88, 0.32))
			_:
				if PetManager.is_pet_egg_item(item.item_id):
					var pm_h := pl.pet_manager if (pl and pl.pet_manager) else PetManager.get_default()
					if pm_h:
						var hres := pm_h.hatch_egg_from_inventory(inv, _selected_slot_index)
						if bool(hres.get("ok", false)):
							var hpid: StringName = hres["pet_id"] as StringName
							if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
								audio_mgr.play_sfx_by_id(&"level_up", 0.04)
							if bool(hres.get("already_owned", false)):
								_emit_toast("♥ %s makin akrab! Loyalty -> %d/100" % [pm_h.get_pet_nickname(hpid), int(hres["loyalty"])], Color(1.0, 0.78, 0.90))
							else:
								_emit_toast("★ PET BARU MENETAS: %s! Tekan [P]" % pm_h.get_pet_nickname(hpid), Color(1.0, 0.88, 0.36))
				elif MercenaryManager.is_contract_item(item.item_id):
					var mm_r := pl.mercenary_manager if (pl and pl.mercenary_manager) else MercenaryManager.get_default()
					if mm_r:
						var mres := mm_r.recruit_from_inventory(inv, _selected_slot_index)
						if bool(mres.get("ok", false)):
							var mdef_r := MercenaryManager.get_merc_definition(mres["merc_id"] as StringName)
							if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
								audio_mgr.play_sfx_by_id(&"quest_complete", 0.04)
							_emit_toast("★ REKAN AI BERGABUNG: %s! Kelola di [P]" % String(mdef_r.get("name", "Mercenary")), Color(0.56, 0.96, 1.0))
				else:
					if stats and stats.current_health >= stats.max_health:
						_emit_toast("HP sudah penuh!", Color(0.8, 0.9, 1.0))
						return
					if stats:
						stats.heal(30)
					inv.remove_item_from_slot(_selected_slot_index, 1)
					if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
						audio_mgr.play_sfx_by_id(&"potion_heal", 0.04)

	refresh_all()


func _on_equip_secondary_pressed() -> void:
	var equip := _get_equip()
	if not equip or _selected_slot_index < 0:
		return
	if equip.equip_secondary_weapon_from_inventory(_selected_slot_index):
		var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		if am and am.has_method("play_sfx_by_id"):
			am.play_sfx_by_id(&"equip_item", 0.05)
		_emit_toast("Senjata Cadangan [Tab] terpasang!", Color(0.56, 0.94, 1.0))
		refresh_all()


func _on_favorite_pressed() -> void:
	var inv := _get_inv()
	if not inv or not inv.is_valid_slot(_selected_slot_index):
		return
	var locked: bool = inv.toggle_slot_favorite(_selected_slot_index)
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"ui_click", 0.06)
	_emit_toast("★ Item Dikunci (Aman dari Jual/Buang)" if locked else "Kunci ★ item dibuka.", Color(1.0, 0.88, 0.34))
	refresh_all()


func _on_drop_pressed() -> void:
	var inv := _get_inv()
	if not inv or not inv.is_valid_slot(_selected_slot_index):
		return
	if inv.is_slot_favorite(_selected_slot_index):
		_emit_toast("Item terkunci ★! Buka kunci dulu untuk membuang.", Color(1.0, 0.78, 0.34))
		return
	inv.remove_item_from_slot(_selected_slot_index, 1)
	refresh_all()


func _on_unequip_slot(slot_type: EquipmentData.EquipmentSlot) -> void:
	var equip := _get_equip()
	if equip:
		equip.unequip_to_inventory(slot_type)
		refresh_all()


func _on_unequip_secondary_weapon() -> void:
	var equip := _get_equip()
	if equip and equip.unequip_secondary_weapon_to_inventory():
		refresh_all()


func _on_swap_weapon_pressed() -> void:
	var equip := _get_equip()
	if equip and equip.swap_active_weapon():
		var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		if am and am.has_method("play_sfx_by_id"):
			am.play_sfx_by_id(&"equip_item", 0.05)
		refresh_all()


func _on_unequip_extra_accessory(extra_idx: int) -> void:
	var equip := _get_equip()
	if equip and equip.unequip_extra_accessory_to_inventory(extra_idx):
		refresh_all()


func _on_allocate_point(stat_name: StringName) -> void:
	var stats := _get_stats()
	if stats:
		stats.allocate_stat_point(stat_name, 1)
		refresh_stats()


func _emit_toast(msg: String, color: Color) -> void:
	if not is_inside_tree():
		return
	var eb := get_node_or_null("/root/EventBus")
	if not eb or not eb.has_signal("show_floating_text"):
		return
	var players := get_tree().get_nodes_in_group(&"player")
	var pl := players[0] as Player if not players.is_empty() else null
	var pos: Vector2 = pl.global_position + Vector2(0.0, -28.0) if pl else Vector2(320.0, 120.0)
	eb.show_floating_text.emit(msg, pos, color)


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
