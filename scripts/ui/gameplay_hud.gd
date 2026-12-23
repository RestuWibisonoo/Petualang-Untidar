class_name GameplayHUD
extends CanvasLayer

## GameplayHUD.gd
## Sleek, compact pixel-crisp RPG HUD for 640x360 desktop and mobile:
## - Compact StatusPanel (Portrait + Lv + Rank + Gold + slim HP/STA/EXP bars)
## - Compact left-edge 22x22 Pixel-Art Icon Hotbar (K Potion, SPC Dash, L Heavy, F Guard, R Bolt)
## - Clean top-right Pause icon button + vibrant Minimap + collapsible slim Quest Tracker
## - Smart Proximity Auto-Fade: smoothly dims any HUD cluster to 0.22 alpha when Player nears it!

signal quick_potion_pressed
signal pause_button_pressed

@onready var root_margin: MarginContainer = $RootMargin
@onready var status_panel: PanelContainer = get_node_or_null("%StatusPanel") as PanelContainer
@onready var top_right_box: VBoxContainer = get_node_or_null("%TopRightBox") as VBoxContainer
@onready var left_action_dock: VBoxContainer = get_node_or_null("%LeftActionDock") as VBoxContainer
@onready var top_row: HBoxContainer = get_node_or_null("%TopRow") as HBoxContainer
@onready var level_badge: Label = %LevelBadge
@onready var hp_bar: ProgressBar = %HpBar
@onready var hp_value_label: Label = %HpValueLabel
@onready var stamina_bar: ProgressBar = %StaminaBar
@onready var stamina_value_label: Label = %StaminaValueLabel
@onready var exp_bar: ProgressBar = %ExpBar
@onready var exp_value_label: Label = %ExpValueLabel
@onready var quick_potion_btn: Button = %QuickPotionButton
@onready var potion_count_label: Label = %PotionCountLabel
@onready var pause_btn: Button = %PauseButton
@onready var minimap_panel: PanelContainer = %MinimapPanel
@onready var minimap_widget: MinimapWidget = %MinimapWidget
@onready var minimap_zone_label: Label = get_node_or_null("%MinimapZoneLabel") as Label
@onready var quest_tracker_panel: PanelContainer = get_node_or_null("%QuestTrackerPanel") as PanelContainer
@onready var quest_tracker_title: Label = get_node_or_null("%QuestTrackerTitle") as Label
@onready var quest_tracker_objectives: VBoxContainer = get_node_or_null("%QuestTrackerObjectives") as VBoxContainer

const QUEST_TARGET_LABELS: Dictionary = {
	&"dummy_slime": "Slime",
	&"spitter_slime": "Slime Peludah",
	&"wild_charger": "Babi Hutan Tidar",
	&"slime_jelly": "Slime Jelly",
	&"wild_fang": "Taring Liar",
	&"dungeon_sentinel": "Ksatria Labirin",
	&"boss_gorgon": "Boss Gorgon",
	&"npc_guide": "Prof. Untidar",
	&"npc_guild_scout": "Kael (Guild)",
	&"npc_nomad_merchant": "Bima (Lembah)",
	&"npc_kantin_sari": "Mbak Sari (Kantin)",
	&"npc_pak_jono": "Pak Jono (Kantin)",
	&"dungeon_key": "Kunci Labirin",
	&"breakable_any": "Peti/Kristal Kuno",
	&"dungeon_frontier": "Zona Dungeon",
	&"dungeon_floor_1": "Dungeon Lt. 1",
	&"dungeon_floor_2": "Dungeon Lt. 2",
	&"dungeon_room": "Ruang Boss Gorgon",
	&"meadow_poring": "Meadow Blob",
	&"fluffy_hopper": "Fluffy Hopper",
	&"silk_larva": "Silk Larva",
	&"bard_cricket": "Meadow Cricket",
	&"king_poring_mvp": "King Poring [MVP]",
	&"forest_shroom": "Shroomling",
	&"timber_wolf": "Timber Wolf",
	&"moss_treant": "Moss Treant",
	&"forest_grizzly": "Forest Grizzly",
	&"kitsune_mvp": "Moonlight Fox [MVP]",
	&"sand_strider": "Sand Strider",
	&"ember_scorpion": "Ember Scorpion",
	&"ruin_mummy": "Ruin Mummy",
	&"sand_golem": "Sand Golem",
	&"pharaoh_mvp": "Pharaoh Guardian [MVP]",
	&"clover_leaf": "Four-Leaf Clover",
	&"spore_cap": "Glowing Spore Cap",
	&"ancient_bandage": "Ancient Bandage",
	&"npc_kafra_plains": "Kafra Elena",
	&"npc_kafra_forest": "Kafra Mira",
	&"npc_kafra_ruins": "Kafra Nadia",
	&"npc_kafra_campus": "Kafra Clara",
	&"npc_kafra_crypt": "Kafra Seline",
	&"npc_kafra_pyramid": "Kafra Amara",
	&"crypt_zombie": "Crypt Zombie",
	&"bone_archer": "Bone Archer",
	&"phantom_wisp": "Phantom Wisp",
	&"ember_ninetail": "Ember Nine-Tail",
	&"empress_kitsune_mvp": "Empress Kitsune [MVP]",
	&"tomb_hound": "Tomb Hound",
	&"gilded_serpent": "Gilded Serpent",
	&"obsidian_minotaur": "Obsidian Minotaur",
	&"jackal_warden": "Jackal Warden",
	&"sovereign_osiris_mvp": "Sovereign Osiris [MVP]",
}

const PROXIMITY_FADE_MARGIN: float = 24.0
const PROXIMITY_FADE_ALPHA: float = 0.22
const PROXIMITY_FADE_SPEED: float = 10.5

var _target_player: Player = null
var _minimap_visible: bool = true
var _quest_tracker_collapsed: bool = false
var _combo_badge: PanelContainer = null
var _combo_label: Label = null
var _gold_value_label: Label = null
var _guild_rank_badge: Label = null
var _time_badge_box: HBoxContainer = null
var _time_badge_dot: ColorRect = null
var _time_badge_label: Label = null
var _weather_badge_dot: ColorRect = null
var _weather_badge_label: Label = null
var _is_outdoor_scene: bool = false
var _current_zone_id: StringName = &""
var _ach_toast_panel: PanelContainer = null
var _ach_toast_title: Label = null
var _ach_toast_desc: Label = null
var _ach_toast_queue: Array[Dictionary] = []
var _ach_toast_active: bool = false
var _ach_toast_tween: Tween = null
var _font_bold: Font = null
var _font_compact: Font = null
var _buff_pills_row: HBoxContainer = null
var _buff_pill_nodes: Dictionary = {} # StringName -> { "panel": PanelContainer, "label": Label }
var _last_buff_signature: String = ""
var _class_badge_panel: PanelContainer = null
var _class_badge_style: StyleBoxFlat = null
var _class_badge_icon: TextureRect = null
var _class_badge_label: Label = null
var _class_badge_sp_label: Label = null
var _bound_csm: ClassSkillManager = null
var _active_skill_bar: HBoxContainer = null
var _unified_dock_panel: PanelContainer = null
var _fly_wing_slot_panel: PanelContainer = null
var _fly_wing_count_label: Label = null
var _swap_slot_panel: PanelContainer = null
var _tonic_slot_panel: PanelContainer = null
var _target_bar_panel: PanelContainer = null
var _target_name_label: Label = null
var _target_elem_label: Label = null
var _target_hp_label: Label = null
var _target_hp_bar: ProgressBar = null
var _target_trail_bar: ProgressBar = null
var _target_enemy_ref: WeakRef = null
var _target_hide_timer: float = 0.0
var _compass_btn: Button = null
var _orbit_left_btn: Button = null
var _orbit_right_btn: Button = null
var _zoom_out_btn: Button = null
var _zoom_in_btn: Button = null
var _shortcut_strip: HBoxContainer = null

# Compact 22x22 skill icon slots: { "panel", "style", "icon_rect", "dim", "cd_label", "ready_col", "active_col" }
var _skill_slots: Dictionary = {}


func _ready() -> void:
	layer = 12
	_font_bold = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	_font_compact = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	apply_safe_area_padding()

	if quick_potion_btn:
		quick_potion_btn.pressed.connect(_on_quick_potion_pressed)
	if pause_btn:
		pause_btn.pressed.connect(_on_pause_pressed)
	if quest_tracker_panel:
		quest_tracker_panel.gui_input.connect(_on_quest_tracker_gui_input)

	_setup_status_badges()
	_setup_class_badge()
	_setup_target_enemy_bar()
	_setup_compact_skill_hotbar()
	_setup_buff_pills_bar()
	_setup_minimap_hotkey_badge()
	_setup_camera_compass_and_shortcuts()
	_setup_quest_tracker_style()
	_setup_achievement_toast()
	_connect_event_bus()
	refresh_from_player()
	refresh_quest_tracker()


func _process(delta: float) -> void:
	_refresh_combat_cooldowns()
	_refresh_buff_pills()
	_refresh_time_badge()
	_refresh_target_enemy_bar(delta)
	_refresh_camera_compass()
	_update_proximity_hud_fade(delta)


func _setup_status_badges() -> void:
	# Inline Guild Rank badge + compact Coin icon & count right inside StatusPanel TopRow!
	var row: HBoxContainer = top_row if top_row else (level_badge.get_parent() as HBoxContainer if level_badge else null)
	if not row:
		return

	_guild_rank_badge = Label.new()
	_guild_rank_badge.name = "GuildRankBadge"
	_guild_rank_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_guild_rank_badge.add_theme_font_override("font", _font_bold)
	_guild_rank_badge.add_theme_font_size_override("font_size", 8)
	_guild_rank_badge.add_theme_color_override("font_color", CharacterStats.get_rank_color(&"E"))
	_guild_rank_badge.text = "[E]"
	row.add_child(_guild_rank_badge)
	row.move_child(_guild_rank_badge, level_badge.get_index() + 1)

	var coin_tex := load("res://assets/ui/icon_coin.png") as Texture2D
	var insert_idx: int = _guild_rank_badge.get_index() + 1
	if coin_tex:
		var coin_rect := TextureRect.new()
		coin_rect.name = "CoinIcon"
		coin_rect.texture = coin_tex
		coin_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		coin_rect.custom_minimum_size = Vector2(9.0, 9.0)
		coin_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		coin_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		coin_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		coin_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(coin_rect)
		row.move_child(coin_rect, insert_idx)
		insert_idx += 1

	_gold_value_label = Label.new()
	_gold_value_label.name = "GoldValueLabel"
	_gold_value_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_compact:
		_gold_value_label.add_theme_font_override("font", _font_compact)
	_gold_value_label.add_theme_font_size_override("font_size", 8)
	_gold_value_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
	_gold_value_label.text = "0"
	row.add_child(_gold_value_label)
	row.move_child(_gold_value_label, insert_idx)


func _setup_class_badge() -> void:
	var layout_root := get_node_or_null("RootMargin/LayoutRoot") as Control
	if not layout_root:
		return

	_class_badge_panel = PanelContainer.new()
	_class_badge_panel.name = "ClassBadgePanel"
	_class_badge_panel.position = Vector2(170.0, 0.0)
	_class_badge_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_class_badge_panel.gui_input.connect(_on_class_badge_gui_input)

	_class_badge_style = StyleBoxFlat.new()
	_class_badge_style.bg_color = Color(0.05, 0.08, 0.15, 0.86)
	_class_badge_style.border_color = Color(0.56, 0.80, 1.0, 0.92)
	_class_badge_style.set_border_width_all(1)
	_class_badge_style.set_corner_radius_all(2)
	_class_badge_style.content_margin_left = 4.0
	_class_badge_style.content_margin_right = 5.0
	_class_badge_style.content_margin_top = 2.0
	_class_badge_style.content_margin_bottom = 2.0
	_class_badge_panel.add_theme_stylebox_override("panel", _class_badge_style)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 3)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_class_badge_panel.add_child(hb)

	_class_badge_icon = TextureRect.new()
	_class_badge_icon.name = "ClassBadgeIcon"
	_class_badge_icon.custom_minimum_size = Vector2(12.0, 12.0)
	_class_badge_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_class_badge_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_class_badge_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_class_badge_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_class_badge_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/ui/class_novice.png"):
		_class_badge_icon.texture = load("res://assets/ui/class_novice.png") as Texture2D
	hb.add_child(_class_badge_icon)

	_class_badge_label = Label.new()
	_class_badge_label.name = "ClassBadgeLabel"
	_class_badge_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_class_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_bold:
		_class_badge_label.add_theme_font_override("font", _font_bold)
	_class_badge_label.add_theme_font_size_override("font_size", 8)
	_class_badge_label.add_theme_color_override("font_color", Color(0.95, 0.97, 1.0))
	_class_badge_label.text = "Adventurer"
	hb.add_child(_class_badge_label)

	_class_badge_sp_label = Label.new()
	_class_badge_sp_label.name = "ClassBadgeSpLabel"
	_class_badge_sp_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_class_badge_sp_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_compact:
		_class_badge_sp_label.add_theme_font_override("font", _font_compact)
	_class_badge_sp_label.add_theme_font_size_override("font_size", 8)
	_class_badge_sp_label.add_theme_color_override("font_color", Color(0.74, 0.86, 0.98))
	_class_badge_sp_label.text = "[T]"
	hb.add_child(_class_badge_sp_label)

	layout_root.add_child(_class_badge_panel)


func _on_class_badge_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if is_inside_tree():
				var nodes := get_tree().get_nodes_in_group(&"skill_tree_ui")
				if not nodes.is_empty() and nodes[0].has_method("toggle_ui"):
					nodes[0].toggle_ui()
					get_viewport().set_input_as_handled()


func _bind_class_skill_manager(pl: Player) -> void:
	var csm: ClassSkillManager = pl.class_skill_manager if (pl and pl.class_skill_manager) else ClassSkillManager.get_default()
	if _bound_csm == csm:
		return
	if _bound_csm and is_instance_valid(_bound_csm):
		if _bound_csm.skill_tree_changed.is_connected(_on_class_skill_updated):
			_bound_csm.skill_tree_changed.disconnect(_on_class_skill_updated)
		if _bound_csm.class_changed.is_connected(_on_class_changed_hud):
			_bound_csm.class_changed.disconnect(_on_class_changed_hud)
	_bound_csm = csm
	if _bound_csm:
		if not _bound_csm.skill_tree_changed.is_connected(_on_class_skill_updated):
			_bound_csm.skill_tree_changed.connect(_on_class_skill_updated)
		if not _bound_csm.class_changed.is_connected(_on_class_changed_hud):
			_bound_csm.class_changed.connect(_on_class_changed_hud)


func _on_class_changed_hud(_new_class_id: StringName) -> void:
	_refresh_class_and_active_slots()


func _on_class_skill_updated() -> void:
	_refresh_class_and_active_slots()


func _refresh_class_and_active_slots() -> void:
	var pl := _resolve_player()
	if pl:
		_bind_class_skill_manager(pl)
	var csm: ClassSkillManager = pl.class_skill_manager if (pl and pl.class_skill_manager) else ClassSkillManager.get_default()
	if not csm:
		return

	var b_title: String = csm.get_dynamic_build_title()
	var b_col: Color = csm.get_dynamic_build_color()
	var b_icon: Texture2D = csm.get_dynamic_build_icon()
	if _class_badge_panel:
		if _class_badge_icon and b_icon:
			_class_badge_icon.texture = b_icon
		if _class_badge_label:
			var eqm_h: EquipmentManager = pl.equipment_manager if (pl and pl.equipment_manager) else EquipmentManager.get_default()
			var swap_tag: String = ""
			if eqm_h and eqm_h.get_secondary_weapon() != null:
				var ws: StringName = eqm_h.get_equipped_weapon_style()
				var w_short: String = "SWD"
				match ws:
					&"bow": w_short = "BOW"
					&"greatsword": w_short = "GS"
					&"staff": w_short = "STF"
					&"dagger": w_short = "DAG"
				swap_tag = " [%s ⇄Tab]" % w_short
			_class_badge_label.text = "%s%s" % [b_title, swap_tag]
			_class_badge_label.add_theme_color_override("font_color", b_col.lerp(Color.WHITE, 0.35))
		if _class_badge_style:
			_class_badge_style.border_color = Color(b_col.r, b_col.g, b_col.b, 0.94)
		if _class_badge_sp_label:
			var avail_sp: int = csm.get_available_skill_points()
			if avail_sp > 0:
				_class_badge_sp_label.text = "+%dSP" % avail_sp
				_class_badge_sp_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.32))
			else:
				_class_badge_sp_label.text = "[T]"
				_class_badge_sp_label.add_theme_color_override("font_color", Color(0.72, 0.84, 0.96))
		_class_badge_panel.reset_size()

	# Dynamically sync all 4 Bottom-Center Active Skill Slots: [R], [V], [1], [2]
	var slot_map := [
		{"idx": 1, "key": &"ranged", "fallback_icon": "res://assets/ui/icon_bolt_hud.png"},
		{"idx": 2, "key": &"aoe", "fallback_icon": "res://assets/ui/icon_whirlwind_hud.png"},
		{"idx": 3, "key": &"slot3", "fallback_icon": ""},
		{"idx": 4, "key": &"slot4", "fallback_icon": ""},
	]
	for sm in slot_map:
		var s_key: StringName = sm["key"] as StringName
		if not _skill_slots.has(s_key):
			continue
		var slot_d: Dictionary = _skill_slots[s_key]
		var ir := slot_d.get("icon_rect") as TextureRect
		var sd: SkillData = csm.get_equipped_active_skill(int(sm["idx"]))
		if ir:
			if sd and sd.icon:
				ir.texture = sd.icon
				ir.visible = true
			elif not String(sm["fallback_icon"]).is_empty() and ResourceLoader.exists(String(sm["fallback_icon"])):
				ir.texture = load(String(sm["fallback_icon"])) as Texture2D
				ir.visible = true
			else:
				ir.texture = null
				ir.visible = false
		if sd:
			slot_d["ready_col"] = Color(sd.accent_color.r, sd.accent_color.g, sd.accent_color.b, 0.94)
		else:
			slot_d["ready_col"] = Color(0.32, 0.38, 0.50, 0.70)


func _setup_compact_skill_hotbar() -> void:
	var layout_root := get_node_or_null("RootMargin/LayoutRoot") as Control
	if not layout_root:
		return

	# Clean Editorial StatusPanel framing (Eastward x Toram warm slate + ivory-gold 1px border)
	if status_panel:
		var st_sb := StyleBoxFlat.new()
		st_sb.bg_color = Color(0.078, 0.098, 0.149, 0.92)
		st_sb.border_color = Color(0.875, 0.816, 0.651, 0.78)
		st_sb.set_border_width_all(1)
		st_sb.set_corner_radius_all(3)
		st_sb.content_margin_left = 5.0
		st_sb.content_margin_right = 6.0
		st_sb.content_margin_top = 3.0
		st_sb.content_margin_bottom = 3.0
		status_panel.add_theme_stylebox_override("panel", st_sb)

	# Hide legacy left vertical stack; unify ALL combat actions into 1 sleek Bottom-Center Action Dock!
	if left_action_dock:
		left_action_dock.visible = false

	_unified_dock_panel = PanelContainer.new()
	_unified_dock_panel.name = "UnifiedBottomActionDock"
	_unified_dock_panel.anchor_left = 0.5
	_unified_dock_panel.anchor_right = 0.5
	_unified_dock_panel.anchor_top = 1.0
	_unified_dock_panel.anchor_bottom = 1.0
	_unified_dock_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_unified_dock_panel.offset_top = -30.0
	_unified_dock_panel.offset_bottom = -2.0
	_unified_dock_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dock_sb := StyleBoxFlat.new()
	dock_sb.bg_color = Color(0.078, 0.098, 0.149, 0.88)
	dock_sb.border_color = Color(0.875, 0.816, 0.651, 0.76)
	dock_sb.set_border_width_all(1)
	dock_sb.set_corner_radius_all(3)
	dock_sb.content_margin_left = 5.0
	dock_sb.content_margin_right = 5.0
	dock_sb.content_margin_top = 3.0
	dock_sb.content_margin_bottom = 3.0
	_unified_dock_panel.add_theme_stylebox_override("panel", dock_sb)
	layout_root.add_child(_unified_dock_panel)

	_active_skill_bar = HBoxContainer.new()
	_active_skill_bar.name = "BottomActiveSkillBar"
	_active_skill_bar.add_theme_constant_override("separation", 3)
	_active_skill_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_unified_dock_panel.add_child(_active_skill_bar)

	# Group 1: Core Action-RPG Defensives & Heavy ([L], [F], [SPC])
	for spec in [
		{
			"id": &"heavy",
			"key": "L",
			"icon": "res://assets/ui/icon_heavy_hud.png",
			"ready_col": Color(1.0, 0.80, 0.34, 0.88),
			"active_col": Color(1.0, 0.94, 0.56, 1.0),
		},
		{
			"id": &"guard",
			"key": "F",
			"icon": "res://assets/ui/icon_guard_hud.png",
			"ready_col": Color(0.46, 0.76, 1.0, 0.88),
			"active_col": Color(0.50, 0.98, 1.0, 1.0),
		},
		{
			"id": &"dash",
			"key": "SPC",
			"icon": "res://assets/ui/icon_dodge_hud.png",
			"ready_col": Color(0.36, 0.88, 1.0, 0.88),
			"active_col": Color(0.70, 0.98, 1.0, 1.0),
		},
	]:
		_create_hud_skill_slot(_active_skill_bar, spec)

	_add_dock_divider(_active_skill_bar)

	# Group 2: 4 Customizable Active Skill Slots ([R], [V], [1], [2])
	for spec in [
		{
			"id": &"ranged",
			"key": "R",
			"icon": "res://assets/ui/icon_bolt_hud.png",
			"ready_col": Color(0.76, 0.50, 1.0, 0.90),
			"active_col": Color(0.54, 0.96, 1.0, 1.0),
		},
		{
			"id": &"aoe",
			"key": "V",
			"icon": "res://assets/ui/icon_whirlwind_hud.png",
			"ready_col": Color(0.36, 0.92, 1.0, 0.92),
			"active_col": Color(1.0, 0.90, 0.36, 1.0),
		},
		{
			"id": &"slot3",
			"key": "1",
			"icon": "",
			"ready_col": Color(0.38, 0.44, 0.56, 0.72),
			"active_col": Color(1.0, 0.90, 0.36, 1.0),
		},
		{
			"id": &"slot4",
			"key": "2",
			"icon": "",
			"ready_col": Color(0.38, 0.44, 0.56, 0.72),
			"active_col": Color(1.0, 0.90, 0.36, 1.0),
		},
	]:
		_create_hud_skill_slot(_active_skill_bar, spec)

	_add_dock_divider(_active_skill_bar)

	# Group 3: Quick Consumables & Weapon Swap ([K] Pot, [G] Tonic, [3] Wing, [Tab] Swap)
	if quick_potion_btn and quick_potion_btn.get_parent():
		quick_potion_btn.reparent(_active_skill_bar, false)
		quick_potion_btn.custom_minimum_size = Vector2(22.0, 22.0)

	_tonic_slot_panel = _make_quick_mini_slot("G", "res://assets/items/stamina_tonic.png", Color(0.42, 0.86, 1.0, 0.86), func() -> void:
		var pl_t := _resolve_player()
		if pl_t and pl_t.has_method("use_quickslot_stamina_tonic"):
			pl_t.use_quickslot_stamina_tonic()
			_refresh_potion_count()
	)
	_active_skill_bar.add_child(_tonic_slot_panel)

	# Compact [3] Quick Fly Wing slot
	_fly_wing_slot_panel = PanelContainer.new()
	_fly_wing_slot_panel.name = "SkillSlot_fly_wing"
	_fly_wing_slot_panel.custom_minimum_size = Vector2(22.0, 22.0)
	_fly_wing_slot_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_fly_wing_slot_panel.visible = false
	var fwsb := StyleBoxFlat.new()
	fwsb.bg_color = Color(0.06, 0.12, 0.20, 0.88)
	fwsb.border_color = Color(0.42, 0.90, 1.0, 0.92)
	fwsb.set_border_width_all(1)
	fwsb.set_corner_radius_all(2)
	_fly_wing_slot_panel.add_theme_stylebox_override("panel", fwsb)
	var fw_box := Control.new()
	fw_box.custom_minimum_size = Vector2(20.0, 20.0)
	fw_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fly_wing_slot_panel.add_child(fw_box)
	var fw_ic := TextureRect.new()
	fw_ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	fw_ic.offset_left = 2.0
	fw_ic.offset_top = 2.0
	fw_ic.offset_right = -2.0
	fw_ic.offset_bottom = -2.0
	fw_ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	fw_ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fw_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/items/fly_wing.png"):
		fw_ic.texture = load("res://assets/items/fly_wing.png") as Texture2D
	fw_box.add_child(fw_ic)
	var fw_key := Label.new()
	fw_key.text = "3"
	fw_key.position = Vector2(1.0, -1.0)
	fw_key.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fw_key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_compact:
		fw_key.add_theme_font_override("font", _font_compact)
	fw_key.add_theme_font_size_override("font_size", 8)
	fw_key.add_theme_color_override("font_color", Color(0.76, 0.96, 1.0))
	fw_key.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12))
	fw_key.add_theme_constant_override("outline_size", 2)
	fw_box.add_child(fw_key)
	_fly_wing_count_label = Label.new()
	_fly_wing_count_label.text = "x0"
	_fly_wing_count_label.position = Vector2(4.0, 10.0)
	_fly_wing_count_label.custom_minimum_size = Vector2(16.0, 10.0)
	_fly_wing_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fly_wing_count_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fly_wing_count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_compact:
		_fly_wing_count_label.add_theme_font_override("font", _font_compact)
	_fly_wing_count_label.add_theme_font_size_override("font_size", 8)
	_fly_wing_count_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.56))
	_fly_wing_count_label.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12))
	_fly_wing_count_label.add_theme_constant_override("outline_size", 2)
	fw_box.add_child(_fly_wing_count_label)
	_fly_wing_slot_panel.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var pl_fw := _resolve_player()
			if pl_fw and pl_fw.has_method("use_quickslot_fly_wing"):
				pl_fw.use_quickslot_fly_wing()
				_refresh_potion_count()
				get_viewport().set_input_as_handled()
	)
	_active_skill_bar.add_child(_fly_wing_slot_panel)

	_swap_slot_panel = _make_quick_mini_slot("TAB", "res://assets/items/iron_sword.png", Color(0.95, 0.82, 0.44, 0.86), func() -> void:
		var pl_sw := _resolve_player()
		if pl_sw and pl_sw.has_method("swap_active_weapon"):
			pl_sw.swap_active_weapon()
	)
	_active_skill_bar.add_child(_swap_slot_panel)

	_combo_badge = PanelContainer.new()
	_combo_badge.name = "CombatComboBadge"
	_combo_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_badge.visible = false
	_combo_badge.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_combo_badge.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_combo_badge.offset_top = 42.0
	var cb_sb := StyleBoxFlat.new()
	cb_sb.bg_color = Color(0.14, 0.08, 0.06, 0.88)
	cb_sb.border_color = Color(1.0, 0.80, 0.28, 0.94)
	cb_sb.set_border_width_all(1)
	cb_sb.set_corner_radius_all(2)
	cb_sb.content_margin_left = 7.0
	cb_sb.content_margin_right = 7.0
	cb_sb.content_margin_top = 2.0
	cb_sb.content_margin_bottom = 2.0
	_combo_badge.add_theme_stylebox_override("panel", cb_sb)

	_combo_label = Label.new()
	_combo_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_combo_label.add_theme_font_override("font", _font_bold)
	_combo_label.add_theme_font_size_override("font_size", 8)
	_combo_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.42))
	_combo_badge.add_child(_combo_label)
	layout_root.add_child(_combo_badge)


func _add_dock_divider(parent: Control) -> void:
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(1.0, 18.0)
	sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sep.color = Color(0.875, 0.816, 0.651, 0.36)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(sep)


func _make_quick_mini_slot(key_txt: String, icon_path: String, border_col: Color, on_click: Callable) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(22.0, 22.0)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.88)
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	p.add_theme_stylebox_override("panel", sb)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(20.0, 20.0)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(holder)
	var ic := TextureRect.new()
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.offset_left = 2.0
	ic.offset_top = 2.0
	ic.offset_right = -2.0
	ic.offset_bottom = -2.0
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(icon_path):
		ic.texture = load(icon_path) as Texture2D
	holder.add_child(ic)
	var kl := Label.new()
	kl.text = key_txt
	kl.position = Vector2(1.0, -1.0)
	kl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_compact:
		kl.add_theme_font_override("font", _font_compact)
	kl.add_theme_font_size_override("font_size", 8)
	kl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
	kl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12))
	kl.add_theme_constant_override("outline_size", 2)
	holder.add_child(kl)
	p.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			on_click.call()
			get_viewport().set_input_as_handled()
	)
	return p


func _setup_target_enemy_bar() -> void:
	var layout_root := get_node_or_null("RootMargin/LayoutRoot") as Control
	if not layout_root:
		return
	_target_bar_panel = PanelContainer.new()
	_target_bar_panel.name = "TargetEnemyHPBar"
	_target_bar_panel.anchor_left = 0.5
	_target_bar_panel.anchor_right = 0.5
	_target_bar_panel.anchor_top = 0.0
	_target_bar_panel.anchor_bottom = 0.0
	_target_bar_panel.offset_left = -104.0
	_target_bar_panel.offset_right = 104.0
	_target_bar_panel.offset_top = 2.0
	_target_bar_panel.offset_bottom = 34.0
	_target_bar_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_bar_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.078, 0.092, 0.145, 0.92)
	sb.border_color = Color(0.94, 0.78, 0.42, 0.88)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 7.0
	sb.content_margin_right = 7.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 4.0
	_target_bar_panel.add_theme_stylebox_override("panel", sb)
	layout_root.add_child(_target_bar_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_bar_panel.add_child(vb)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 4)
	top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top_hb)

	_target_name_label = Label.new()
	_target_name_label.name = "TargetNameLabel"
	_target_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_target_name_label.clip_text = true
	_target_name_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_target_name_label.add_theme_font_override("font", _font_bold)
	_target_name_label.add_theme_font_size_override("font_size", 8)
	_target_name_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86))
	top_hb.add_child(_target_name_label)

	_target_elem_label = Label.new()
	_target_elem_label.name = "TargetElemLabel"
	_target_elem_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_compact:
		_target_elem_label.add_theme_font_override("font", _font_compact)
	_target_elem_label.add_theme_font_size_override("font_size", 8)
	_target_elem_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.44))
	top_hb.add_child(_target_elem_label)

	_target_hp_label = Label.new()
	_target_hp_label.name = "TargetHpLabel"
	_target_hp_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_compact:
		_target_hp_label.add_theme_font_override("font", _font_compact)
	_target_hp_label.add_theme_font_size_override("font_size", 8)
	_target_hp_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.98))
	top_hb.add_child(_target_hp_label)

	# Stacked White Trail Bar + Crimson HP Bar
	var bar_stack := Control.new()
	bar_stack.custom_minimum_size = Vector2(0.0, 7.0)
	bar_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(bar_stack)

	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.05, 0.05, 0.09, 0.96)
	bg_sb.set_corner_radius_all(2)
	var trail_sb := StyleBoxFlat.new()
	trail_sb.bg_color = Color(1.0, 0.95, 0.82, 0.88)
	trail_sb.set_corner_radius_all(2)
	var hp_sb := StyleBoxFlat.new()
	hp_sb.bg_color = Color(0.92, 0.28, 0.30, 1.0)
	hp_sb.set_corner_radius_all(2)
	var empty_sb := StyleBoxEmpty.new()

	_target_trail_bar = ProgressBar.new()
	_target_trail_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_target_trail_bar.show_percentage = false
	_target_trail_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_trail_bar.add_theme_stylebox_override("background", bg_sb)
	_target_trail_bar.add_theme_stylebox_override("fill", trail_sb)
	bar_stack.add_child(_target_trail_bar)

	_target_hp_bar = ProgressBar.new()
	_target_hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_target_hp_bar.show_percentage = false
	_target_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_hp_bar.add_theme_stylebox_override("background", empty_sb)
	_target_hp_bar.add_theme_stylebox_override("fill", hp_sb)
	bar_stack.add_child(_target_hp_bar)


func show_target_enemy(enemy: BaseEnemy) -> void:
	if not enemy or not is_instance_valid(enemy) or not _target_bar_panel:
		return
	var is_new: bool = (_target_enemy_ref == null or _target_enemy_ref.get_ref() != enemy)
	_target_enemy_ref = weakref(enemy)
	_target_hide_timer = 3.5
	_target_bar_panel.visible = true

	var prefix: String = "👑 MVP " if enemy.is_mvp_boss else ""
	if _target_name_label:
		_target_name_label.text = "%sLv.%d %s" % [prefix, enemy.monster_level, enemy.enemy_name]
		_target_name_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.34) if enemy.is_mvp_boss else Color(1.0, 0.96, 0.88))
	if _target_elem_label:
		var el: String = String(enemy.element_type).to_upper()
		_target_elem_label.text = "[%s]" % el if el != "NEUTRAL" else ""
	var cur_hp: int = enemy.health_component.current_health if enemy.health_component else 0
	var max_hp: int = maxi(1, enemy.health_component.max_health if enemy.health_component else enemy.max_health)
	if _target_hp_bar:
		_target_hp_bar.max_value = float(max_hp)
		_target_hp_bar.value = float(maxi(0, cur_hp))
	if _target_trail_bar:
		_target_trail_bar.max_value = float(max_hp)
		if is_new:
			_target_trail_bar.value = float(maxi(0, cur_hp))
	if _target_hp_label:
		_target_hp_label.text = "%d/%d" % [maxi(0, cur_hp), max_hp]


func is_target_bar_visible() -> bool:
	return _target_bar_panel != null and _target_bar_panel.visible


func get_target_bar_title() -> String:
	return _target_name_label.text if _target_name_label else ""


func _refresh_target_enemy_bar(delta: float) -> void:
	if not _target_bar_panel or not _target_bar_panel.visible:
		return
	var en: BaseEnemy = (_target_enemy_ref.get_ref() as BaseEnemy) if _target_enemy_ref else null
	if not en or not is_instance_valid(en):
		_target_hide_timer -= delta * 3.0
	else:
		var cur_hp: int = en.health_component.current_health if en.health_component else 0
		var max_hp: int = maxi(1, en.health_component.max_health if en.health_component else en.max_health)
		if _target_hp_bar:
			_target_hp_bar.max_value = float(max_hp)
			_target_hp_bar.value = float(maxi(0, cur_hp))
		if _target_trail_bar:
			_target_trail_bar.max_value = float(max_hp)
			_target_trail_bar.value = lerpf(_target_trail_bar.value, float(maxi(0, cur_hp)), clampf(delta * 6.0, 0.0, 1.0))
		if _target_hp_label:
			_target_hp_label.text = "%d/%d" % [maxi(0, cur_hp), max_hp]
		if en.is_dead or cur_hp <= 0:
			_target_hide_timer = minf(_target_hide_timer, 0.75)
		_target_hide_timer -= delta
	if _target_hide_timer <= 0.0:
		_target_bar_panel.visible = false
		_target_enemy_ref = null


func _setup_camera_compass_and_shortcuts() -> void:
	if not top_right_box:
		return

	# 360-degree Camera Orbit Controls + Live Compass N (above/beside Minimap!)
	var cam_row := HBoxContainer.new()
	cam_row.name = "CameraCompassBar"
	cam_row.alignment = BoxContainer.ALIGNMENT_END
	cam_row.add_theme_constant_override("separation", 2)

	_orbit_left_btn = _make_hud_micro_btn("⟲", "Putar Kamera Kiri ([)", Vector2(20.0, 16.0))
	_orbit_left_btn.name = "CameraOrbitLeftBtn"
	_orbit_left_btn.pressed.connect(func() -> void:
		var st := World25DStage.get_active()
		if st:
			st.rotate_orbit_yaw(-PI * 0.25)
	)
	_orbit_left_btn.button_down.connect(func() -> void:
		var st := World25DStage.get_active()
		if st:
			st.set_hud_spin_direction(-1.0)
	)
	_orbit_left_btn.button_up.connect(func() -> void:
		var st := World25DStage.get_active()
		if st:
			st.set_hud_spin_direction(0.0)
	)
	cam_row.add_child(_orbit_left_btn)

	_compass_btn = _make_hud_micro_btn("N 0°", "Reset Kamera ke Utara (Home)", Vector2(40.0, 16.0))
	_compass_btn.name = "CameraCompassBtn"
	_compass_btn.pressed.connect(func() -> void:
		var st := World25DStage.get_active()
		if st:
			st.reset_north(false)
	)
	cam_row.add_child(_compass_btn)

	_orbit_right_btn = _make_hud_micro_btn("⟳", "Putar Kamera Kanan (])", Vector2(20.0, 16.0))
	_orbit_right_btn.name = "CameraOrbitRightBtn"
	_orbit_right_btn.pressed.connect(func() -> void:
		var st := World25DStage.get_active()
		if st:
			st.rotate_orbit_yaw(PI * 0.25)
	)
	_orbit_right_btn.button_down.connect(func() -> void:
		var st := World25DStage.get_active()
		if st:
			st.set_hud_spin_direction(1.0)
	)
	_orbit_right_btn.button_up.connect(func() -> void:
		var st := World25DStage.get_active()
		if st:
			st.set_hud_spin_direction(0.0)
	)
	cam_row.add_child(_orbit_right_btn)

	_zoom_out_btn = _make_hud_micro_btn("-", "Zoom Out (- / Scroll)", Vector2(16.0, 16.0))
	_zoom_out_btn.name = "CameraZoomOutBtn"
	_zoom_out_btn.pressed.connect(func() -> void:
		var st := World25DStage.get_active()
		if st:
			st.adjust_zoom(4.0)
	)
	cam_row.add_child(_zoom_out_btn)

	_zoom_in_btn = _make_hud_micro_btn("+", "Zoom In (= / Scroll)", Vector2(16.0, 16.0))
	_zoom_in_btn.name = "CameraZoomInBtn"
	_zoom_in_btn.pressed.connect(func() -> void:
		var st := World25DStage.get_active()
		if st:
			st.adjust_zoom(-4.0)
	)
	cam_row.add_child(_zoom_in_btn)

	top_right_box.add_child(cam_row)
	if minimap_panel and minimap_panel.get_parent() == top_right_box:
		top_right_box.move_child(cam_row, minimap_panel.get_index() + 1)

	# Sleek 1-row clickable shortcut strip: [I] [T] [P] [B] [M]
	_shortcut_strip = HBoxContainer.new()
	_shortcut_strip.name = "MenuShortcutStrip"
	_shortcut_strip.alignment = BoxContainer.ALIGNMENT_END
	_shortcut_strip.add_theme_constant_override("separation", 2)
	for sspec in [
		["I", "Tas [I]"],
		["T", "Skill Tree [T]"],
		["P", "Pet & Rekan [P]"],
		["B", "Codex [B]"],
		["M", "Peta & Atlas [M]"],
	]:
		var skey: String = String(sspec[0])
		var b := _make_hud_micro_btn(skey, String(sspec[1]), Vector2(18.0, 15.0))
		b.pressed.connect(func() -> void: _on_shortcut_strip_pressed(skey))
		_shortcut_strip.add_child(b)
	top_right_box.add_child(_shortcut_strip)
	if cam_row.get_parent() == top_right_box:
		top_right_box.move_child(_shortcut_strip, cam_row.get_index() + 1)


func _on_shortcut_strip_pressed(skey: String) -> void:
	match skey:
		"I":
			if InventoryUI.instance:
				InventoryUI.instance.toggle_inventory()
		"T":
			SkillTreeUI.open_default()
		"P":
			PetUI.open_default()
		"B":
			CodexUI.open_default()
		"M":
			if FullMapOverlay.instance:
				FullMapOverlay.instance.toggle_map()


func _make_hud_micro_btn(txt: String, tip: String, min_sz: Vector2) -> Button:
	var b := Button.new()
	b.text = txt
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = min_sz
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_compact:
		b.add_theme_font_override("font", _font_compact)
	b.add_theme_font_size_override("font_size", 8)
	b.add_theme_color_override("font_color", Color(0.95, 0.92, 0.78))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.078, 0.098, 0.149, 0.88)
	sb.border_color = Color(0.875, 0.816, 0.651, 0.70)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 2.0
	sb.content_margin_right = 2.0
	sb.content_margin_top = 0.0
	sb.content_margin_bottom = 0.0
	b.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate() as StyleBoxFlat
	sbh.bg_color = Color(0.16, 0.21, 0.32, 0.96)
	sbh.border_color = Color(1.0, 0.88, 0.42, 0.96)
	b.add_theme_stylebox_override("hover", sbh)
	b.add_theme_stylebox_override("pressed", sbh)
	return b


func _refresh_camera_compass() -> void:
	if not _compass_btn:
		return
	var st := World25DStage.get_active()
	if not st:
		return
	var deg: int = int(round(rad_to_deg(st.get_camera_yaw()))) % 360
	if deg < 0:
		deg += 360
	var cardinals: Array[String] = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
	var c_idx: int = int(round(float(deg) / 45.0)) % 8
	_compass_btn.text = "%s %d°" % [cardinals[c_idx], deg]


func _create_hud_skill_slot(parent: Control, spec: Dictionary) -> void:
	var slot_id: StringName = spec["id"]
	var slot := PanelContainer.new()
	slot.name = "SkillSlot_%s" % String(slot_id)
	slot.custom_minimum_size = Vector2(22.0, 22.0)
	slot.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.15, 0.86)
	sb.border_color = spec["ready_col"]
	sb.set_border_width_all(1)
	sb.content_margin_left = 2.0
	sb.content_margin_right = 2.0
	sb.content_margin_top = 2.0
	sb.content_margin_bottom = 2.0
	slot.add_theme_stylebox_override("panel", sb)

	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(holder)

	var icon_rect := TextureRect.new()
	icon_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ipath: String = String(spec["icon"])
	if not ipath.is_empty() and ResourceLoader.exists(ipath):
		icon_rect.texture = load(ipath) as Texture2D
	holder.add_child(icon_rect)

	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.04, 0.08, 0.68)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.visible = false
	holder.add_child(dim)

	var key_lbl := Label.new()
	key_lbl.text = String(spec["key"])
	key_lbl.position = Vector2(0.0, -2.0)
	key_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	key_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_compact:
		key_lbl.add_theme_font_override("font", _font_compact)
	key_lbl.add_theme_font_size_override("font_size", 8)
	key_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
	key_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12))
	key_lbl.add_theme_constant_override("outline_size", 2)
	holder.add_child(key_lbl)

	var cd_lbl := Label.new()
	cd_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cd_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _font_bold:
		cd_lbl.add_theme_font_override("font", _font_bold)
	cd_lbl.add_theme_font_size_override("font_size", 8)
	cd_lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.86))
	cd_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.04, 0.10))
	cd_lbl.add_theme_constant_override("outline_size", 2)
	cd_lbl.visible = false
	holder.add_child(cd_lbl)

	parent.add_child(slot)
	_skill_slots[slot_id] = {
		"panel": slot,
		"style": sb,
		"icon_rect": icon_rect,
		"dim": dim,
		"cd_label": cd_lbl,
		"ready_col": spec["ready_col"],
		"active_col": spec["active_col"],
	}


func _setup_buff_pills_bar() -> void:
	var layout_root := get_node_or_null("RootMargin/LayoutRoot") as Control
	if not layout_root:
		return
	_buff_pills_row = HBoxContainer.new()
	_buff_pills_row.name = "ActiveBuffPillsRow"
	_buff_pills_row.position = Vector2(28.0, 45.0)
	_buff_pills_row.add_theme_constant_override("separation", 3)
	_buff_pills_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buff_pills_row.visible = false
	layout_root.add_child(_buff_pills_row)


func _refresh_buff_pills() -> void:
	if not _buff_pills_row:
		return
	var pl := _resolve_player()
	var stats: CharacterStats = pl.character_stats if (pl and pl.character_stats) else CharacterStats.get_default()
	if not stats:
		_buff_pills_row.visible = false
		return
	var buffs: Array[Dictionary] = stats.get_active_buffs().duplicate()
	var elem_id: StringName = stats.get_active_weapon_element() if stats.has_method("get_active_weapon_element") else &"neutral"
	var elem_rem: float = stats.get_weapon_element_time_left() if stats.has_method("get_weapon_element_time_left") else 0.0
	if elem_id != &"" and elem_id != &"neutral" and elem_rem > 0.05:
		var e_lbl: String = "FIRE"
		var e_col := Color(1.0, 0.54, 0.24)
		if elem_id == &"ice":
			e_lbl = "ICE"
			e_col = Color(0.44, 0.90, 1.0)
		elif elem_id == &"holy":
			e_lbl = "HOLY"
			e_col = Color(1.0, 0.90, 0.36)
		buffs.append({
			"id": StringName("endow_" + String(elem_id)),
			"label": e_lbl,
			"remaining": elem_rem,
			"color": e_col,
		})
	if buffs.is_empty():
		if _buff_pills_row.visible:
			_buff_pills_row.visible = false
			for ch in _buff_pills_row.get_children():
				ch.queue_free()
			_buff_pill_nodes.clear()
			_last_buff_signature = ""
		return

	_buff_pills_row.visible = true
	var sig_parts: PackedStringArray = PackedStringArray()
	for b in buffs:
		var bid: String = String(b.get("id", &""))
		var sec_left: int = maxi(1, int(ceilf(float(b.get("remaining", 0.0)))))
		sig_parts.append("%s:%d" % [bid, sec_left])
	var new_sig: String = "|".join(sig_parts)
	if new_sig == _last_buff_signature:
		return
	_last_buff_signature = new_sig

	# Rebuild pill nodes only if active buff ID set changed; otherwise just update label text!
	var current_ids: Dictionary = {}
	for b in buffs:
		current_ids[b.get("id", &"")] = true
	var need_rebuild: bool = (current_ids.size() != _buff_pill_nodes.size())
	if not need_rebuild:
		for bid in current_ids.keys():
			if not _buff_pill_nodes.has(bid):
				need_rebuild = true
				break

	if need_rebuild:
		for ch in _buff_pills_row.get_children():
			ch.queue_free()
		_buff_pill_nodes.clear()
		for b in buffs:
			var bid: StringName = b.get("id", &"") as StringName
			var col: Color = b.get("color", Color(1.0, 0.86, 0.36)) as Color
			var pill := PanelContainer.new()
			pill.name = "BuffPill_%s" % String(bid)
			pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var psb := StyleBoxFlat.new()
			psb.bg_color = Color(0.05, 0.08, 0.15, 0.86)
			psb.border_color = Color(col.r, col.g, col.b, 0.90)
			psb.set_border_width_all(1)
			psb.content_margin_left = 4.0
			psb.content_margin_right = 4.0
			psb.content_margin_top = 1.0
			psb.content_margin_bottom = 1.0
			pill.add_theme_stylebox_override("panel", psb)

			var lbl := Label.new()
			lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if _font_compact:
				lbl.add_theme_font_override("font", _font_compact)
			lbl.add_theme_font_size_override("font_size", 8)
			lbl.add_theme_color_override("font_color", col)
			pill.add_child(lbl)
			_buff_pills_row.add_child(pill)
			_buff_pill_nodes[bid] = {"panel": pill, "label": lbl}

	for b in buffs:
		var bid: StringName = b.get("id", &"") as StringName
		if not _buff_pill_nodes.has(bid):
			continue
		var sec_left: int = maxi(1, int(ceilf(float(b.get("remaining", 0.0)))))
		var mins: int = sec_left / 60
		var secs: int = sec_left % 60
		var t_str: String = "%d:%02d" % [mins, secs] if mins > 0 else "%ds" % secs
		var lbl := _buff_pill_nodes[bid]["label"] as Label
		if lbl:
			lbl.text = "%s %s" % [str(b.get("label", "")), t_str]


func _setup_minimap_hotkey_badge() -> void:
	if not minimap_widget:
		return
	var badge := Label.new()
	badge.name = "MapHotkeyBadge"
	badge.text = "[M]"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	badge.anchor_left = 1.0
	badge.anchor_right = 1.0
	badge.anchor_top = 1.0
	badge.anchor_bottom = 1.0
	badge.offset_left = -20.0
	badge.offset_right = -2.0
	badge.offset_top = -11.0
	badge.offset_bottom = -1.0
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if _font_compact:
		badge.add_theme_font_override("font", _font_compact)
	badge.add_theme_font_size_override("font_size", 8)
	badge.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44))
	badge.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12))
	badge.add_theme_constant_override("outline_size", 2)
	minimap_widget.add_child(badge)

	# Ultra-compact Time-of-Day indicator pill at top-left inside Minimap (zero extra HUD width!)
	_time_badge_box = HBoxContainer.new()
	_time_badge_box.name = "TimeOfDayBadge"
	_time_badge_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time_badge_box.position = Vector2(3.0, 2.0)
	_time_badge_box.add_theme_constant_override("separation", 3)
	_time_badge_box.visible = false

	_time_badge_dot = ColorRect.new()
	_time_badge_dot.name = "TimeDot"
	_time_badge_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time_badge_dot.custom_minimum_size = Vector2(5.0, 5.0)
	_time_badge_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_time_badge_dot.color = Color(1.0, 0.90, 0.42)
	_time_badge_box.add_child(_time_badge_dot)

	_time_badge_label = Label.new()
	_time_badge_label.name = "TimeLabel"
	_time_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time_badge_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_compact:
		_time_badge_label.add_theme_font_override("font", _font_compact)
	_time_badge_label.add_theme_font_size_override("font_size", 8)
	_time_badge_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
	_time_badge_label.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12))
	_time_badge_label.add_theme_constant_override("outline_size", 2)
	_time_badge_label.text = "Pagi"
	_time_badge_box.add_child(_time_badge_label)

	_weather_badge_dot = ColorRect.new()
	_weather_badge_dot.name = "WeatherDot"
	_weather_badge_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weather_badge_dot.custom_minimum_size = Vector2(4.0, 4.0)
	_weather_badge_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_weather_badge_dot.color = Color(1.0, 0.94, 0.56)
	_time_badge_box.add_child(_weather_badge_dot)

	_weather_badge_label = Label.new()
	_weather_badge_label.name = "WeatherLabel"
	_weather_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_weather_badge_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_compact:
		_weather_badge_label.add_theme_font_override("font", _font_compact)
	_weather_badge_label.add_theme_font_size_override("font_size", 8)
	_weather_badge_label.add_theme_color_override("font_color", Color(0.76, 0.94, 1.0))
	_weather_badge_label.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12))
	_weather_badge_label.add_theme_constant_override("outline_size", 2)
	_weather_badge_label.text = "Cerah"
	_time_badge_box.add_child(_weather_badge_label)

	minimap_widget.add_child(_time_badge_box)


func _refresh_time_badge() -> void:
	if not _time_badge_box:
		return
	if not _is_outdoor_scene:
		_time_badge_box.visible = false
		return
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if not dm or not dm.has_method("get_outdoor_lighting_state"):
		_time_badge_box.visible = false
		return
	var st: Dictionary = dm.get_outdoor_lighting_state()
	_time_badge_box.visible = true
	var col: Color = st["badge_color"] as Color
	if _time_badge_dot:
		_time_badge_dot.color = col
	if _time_badge_label:
		_time_badge_label.text = String(st["label"])
		_time_badge_label.add_theme_color_override("font_color", col)
	if _weather_badge_label and dm.has_method("get_effective_weather_for_zone"):
		var w_id: StringName = dm.get_effective_weather_for_zone(_current_zone_id)
		var wi: Dictionary = WeatherOverlay.get_weather_badge_info(w_id)
		var wcol: Color = wi["color"] as Color
		_weather_badge_label.text = String(wi["short"])
		_weather_badge_label.add_theme_color_override("font_color", wcol)
		if _weather_badge_dot:
			_weather_badge_dot.color = wcol


func _refresh_combat_cooldowns() -> void:
	var pl := _resolve_player()
	if not pl or _skill_slots.is_empty():
		return

	# Dash [SPC]
	var d_cost: float = pl._get_effective_dash_stamina_cost() if pl.has_method("_get_effective_dash_stamina_cost") else pl.roll_stamina_cost
	_update_skill_slot(&"dash", pl.dash_cooldown_timer, pl.current_stamina < d_cost, false)

	# Heavy Cleave [L]
	var h_cost: float = pl.combat_config.heavy_stamina_cost if pl.combat_config else 25.0
	_update_skill_slot(&"heavy", pl.heavy_cooldown_timer, pl.current_stamina < h_cost, false)

	# Guard / Parry [F]
	_update_skill_slot(&"guard", 0.0, pl.current_stamina < 4.0 and not pl.is_guarding, pl.is_guarding)

	# Active Skill Slot 1 [R]
	var csm: ClassSkillManager = pl.class_skill_manager if pl.class_skill_manager else ClassSkillManager.get_default()
	var s1: SkillData = csm.get_equipped_active_skill(1) if csm else null
	if not s1:
		_update_skill_slot(&"ranged", 0.0, true, false, "-")
	else:
		var r_cost: float = SkillExecutor.get_effective_stamina_cost(pl, s1)
		_update_skill_slot(&"ranged", pl.ranged_cooldown_timer, pl.current_stamina < r_cost, false)

	# Active Skill Slot 2 [V]
	var aoe_unlocked: bool = pl.is_whirlwind_unlocked()
	var s2: SkillData = csm.get_equipped_active_skill(2) if csm else null
	if not aoe_unlocked:
		_update_skill_slot(&"aoe", 0.0, true, false, "L2")
	elif not s2:
		_update_skill_slot(&"aoe", 0.0, true, false, "-")
	else:
		var a_cost: float = SkillExecutor.get_effective_stamina_cost(pl, s2)
		_update_skill_slot(&"aoe", pl.aoe_cooldown_timer, pl.current_stamina < a_cost, false)

	# Active Skill Slot 3 [1]
	var s3: SkillData = csm.get_equipped_active_skill(3) if csm else null
	if not s3:
		_update_skill_slot(&"slot3", 0.0, true, false, "-")
	else:
		var c3: float = SkillExecutor.get_effective_stamina_cost(pl, s3)
		_update_skill_slot(&"slot3", pl.skill_slot_3_cooldown_timer, pl.current_stamina < c3, false)

	# Active Skill Slot 4 [2]
	var s4: SkillData = csm.get_equipped_active_skill(4) if csm else null
	if not s4:
		_update_skill_slot(&"slot4", 0.0, true, false, "-")
	else:
		var c4: float = SkillExecutor.get_effective_stamina_cost(pl, s4)
		_update_skill_slot(&"slot4", pl.skill_slot_4_cooldown_timer, pl.current_stamina < c4, false)


func _update_skill_slot(slot_id: StringName, cd_remaining: float, low_stamina: bool, is_active: bool, locked_badge: String = "") -> void:
	if not _skill_slots.has(slot_id):
		return
	var s: Dictionary = _skill_slots[slot_id]
	var sb: StyleBoxFlat = s["style"]
	var dim: ColorRect = s["dim"]
	var cd_lbl: Label = s["cd_label"]

	if not locked_badge.is_empty():
		dim.visible = true
		cd_lbl.visible = true
		cd_lbl.text = locked_badge
		sb.border_color = Color(0.34, 0.38, 0.48, 0.72)
	elif cd_remaining > 0.04:
		dim.visible = true
		cd_lbl.visible = true
		cd_lbl.text = "%.1f" % cd_remaining
		sb.border_color = Color(0.36, 0.42, 0.54, 0.72)
	elif low_stamina:
		dim.visible = true
		cd_lbl.visible = false
		sb.border_color = Color(0.86, 0.46, 0.34, 0.85)
	elif is_active:
		dim.visible = false
		cd_lbl.visible = false
		sb.border_color = s["active_col"]
	else:
		dim.visible = false
		cd_lbl.visible = false
		sb.border_color = s["ready_col"]


func _update_proximity_hud_fade(delta: float) -> void:
	var pl := _resolve_player()
	if not pl or not is_inside_tree():
		return
	var vp := get_viewport()
	if not vp:
		return

	# Project world player position into screen/canvas viewport coordinates
	var screen_pos: Vector2 = vp.get_canvas_transform() * pl.global_position
	var blend: float = clampf(delta * PROXIMITY_FADE_SPEED, 0.0, 1.0)

	for cluster in [status_panel, _class_badge_panel, left_action_dock, _unified_dock_panel, top_right_box, _buff_pills_row]:
		if not cluster or not is_instance_valid(cluster) or not cluster.visible:
			continue
		var grect: Rect2 = cluster.get_global_rect().grow(PROXIMITY_FADE_MARGIN)
		var near: bool = grect.has_point(screen_pos)
		var desired: float = PROXIMITY_FADE_ALPHA if near else 1.0
		var cur: float = cluster.modulate.a
		if absf(cur - desired) <= 0.004:
			if cur != desired:
				cluster.modulate.a = desired
			continue
		cluster.modulate.a = lerpf(cur, desired, blend)


func get_panel_proximity_alpha(panel_key: StringName) -> float:
	match panel_key:
		&"status":
			return status_panel.modulate.a if status_panel else 1.0
		&"left_dock":
			if _unified_dock_panel and _unified_dock_panel.visible:
				return _unified_dock_panel.modulate.a
			return left_action_dock.modulate.a if left_action_dock else 1.0
		&"top_right":
			return top_right_box.modulate.a if top_right_box else 1.0
	return 1.0


func _on_combat_combo_updated(hit_count: int, total_damage: int, last_stage_label: String) -> void:
	if not _combo_badge or not _combo_label:
		return
	if hit_count <= 0:
		_combo_badge.visible = false
		return
	var suffix: String = " - %s" % last_stage_label if last_stage_label != "" else ""
	_combo_label.text = "%d HIT (%d DMG)%s" % [hit_count, total_damage, suffix]
	_combo_badge.visible = true
	_combo_badge.reset_size()


func bind_player(player: Player, world: Node2D = null) -> void:
	_target_player = player
	if minimap_widget:
		minimap_widget.target_player = player
		minimap_widget.target_world = world
	if minimap_zone_label and world and "level_name" in world:
		minimap_zone_label.text = _shorten_zone_title(str(world.get("level_name")))
	_is_outdoor_scene = false
	_current_zone_id = &""
	if world:
		var base: String = world.scene_file_path.get_file().get_basename().to_lower() if not world.scene_file_path.is_empty() else world.name.to_snake_case()
		_current_zone_id = StringName(base)
		_is_outdoor_scene = base in ["campus_tuguran", "untidar_wilds", "dungeon_frontier", "outdoor_test", "field_greenwind_plains", "field_moonshade_forest", "field_sunscorch_ruins"]
	_refresh_time_badge()
	refresh_from_player()


func _shorten_zone_title(raw: String) -> String:
	var s: String = raw.strip_edges()
	var dash_idx: int = s.find("—")
	if dash_idx > 0:
		s = s.substr(0, dash_idx).strip_edges()
	if s.length() > 16:
		s = s.substr(0, 15).strip_edges()
	return s


func apply_safe_area_padding() -> void:
	if not root_margin:
		return
	var left_pad: int = 6
	var top_pad: int = 6
	var right_pad: int = 6
	var bottom_pad: int = 6
	if OS.has_feature("mobile"):
		var cutouts: Array[Rect2] = DisplayServer.get_display_cutouts()
		if not cutouts.is_empty():
			left_pad = maxi(left_pad, 14)
			right_pad = maxi(right_pad, 14)
	root_margin.add_theme_constant_override("margin_left", left_pad)
	root_margin.add_theme_constant_override("margin_top", top_pad)
	root_margin.add_theme_constant_override("margin_right", right_pad)
	root_margin.add_theme_constant_override("margin_bottom", bottom_pad)


func _connect_event_bus() -> void:
	if not is_inside_tree():
		return
	var eb := get_node_or_null("/root/EventBus")
	if not eb:
		return
	if eb.has_signal("player_health_changed") and not eb.player_health_changed.is_connected(_on_health_changed):
		eb.player_health_changed.connect(_on_health_changed)
	if eb.has_signal("player_stamina_changed") and not eb.player_stamina_changed.is_connected(_on_stamina_changed):
		eb.player_stamina_changed.connect(_on_stamina_changed)
	if eb.has_signal("exp_gained") and not eb.exp_gained.is_connected(_on_exp_gained):
		eb.exp_gained.connect(_on_exp_gained)
	if eb.has_signal("player_leveled_up") and not eb.player_leveled_up.is_connected(_on_leveled_up):
		eb.player_leveled_up.connect(_on_leveled_up)
	if eb.has_signal("gold_changed") and not eb.gold_changed.is_connected(_on_gold_changed):
		eb.gold_changed.connect(_on_gold_changed)
	if eb.has_signal("guild_rank_changed") and not eb.guild_rank_changed.is_connected(_on_guild_rank_changed):
		eb.guild_rank_changed.connect(_on_guild_rank_changed)
	if eb.has_signal("inventory_updated") and not eb.inventory_updated.is_connected(_on_inventory_updated):
		eb.inventory_updated.connect(_on_inventory_updated)
	if eb.has_signal("equipment_changed") and not eb.equipment_changed.is_connected(_on_hud_equipment_changed):
		eb.equipment_changed.connect(_on_hud_equipment_changed)
	if eb.has_signal("combat_combo_updated") and not eb.combat_combo_updated.is_connected(_on_combat_combo_updated):
		eb.combat_combo_updated.connect(_on_combat_combo_updated)
	if eb.has_signal("quest_accepted") and not eb.quest_accepted.is_connected(_on_quest_event_1):
		eb.quest_accepted.connect(_on_quest_event_1)
	if eb.has_signal("quest_completed") and not eb.quest_completed.is_connected(_on_quest_event_1):
		eb.quest_completed.connect(_on_quest_event_1)
	if eb.has_signal("quest_reward_claimed") and not eb.quest_reward_claimed.is_connected(_on_quest_event_1):
		eb.quest_reward_claimed.connect(_on_quest_event_1)
	if eb.has_signal("quest_progress_updated") and not eb.quest_progress_updated.is_connected(_on_quest_progress_updated):
		eb.quest_progress_updated.connect(_on_quest_progress_updated)
	if eb.has_signal("achievement_unlocked") and not eb.achievement_unlocked.is_connected(_on_achievement_unlocked):
		eb.achievement_unlocked.connect(_on_achievement_unlocked)
	if eb.has_signal("damage_dealt") and not eb.damage_dealt.is_connected(_on_damage_dealt_target_bar):
		eb.damage_dealt.connect(_on_damage_dealt_target_bar)

	var qm := QuestManager.get_default()
	if qm:
		if not qm.quest_accepted.is_connected(_on_quest_event_1):
			qm.quest_accepted.connect(_on_quest_event_1)
		if not qm.quest_completed.is_connected(_on_quest_event_1):
			qm.quest_completed.connect(_on_quest_event_1)
		if not qm.quest_reward_claimed.is_connected(_on_quest_reward_claimed_qm):
			qm.quest_reward_claimed.connect(_on_quest_reward_claimed_qm)
		if not qm.quest_objective_updated.is_connected(_on_quest_objective_updated):
			qm.quest_objective_updated.connect(_on_quest_objective_updated)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active():
		return
	if ShopUI.is_any_open() or InventoryUI.is_any_open() or QuestUI.is_any_open() or VictoryUI.is_any_open():
		return
	if is_inside_tree():
		for grp in [&"forge_ui", &"bank_storage_ui", &"customizer_ui", &"fast_travel_ui", &"skill_tree_ui", &"intro_cutscene_ui", &"kafra_ui", &"pet_ui", &"fishing_ui", &"codex_ui", &"bounty_board_ui"]:
			for mn in get_tree().get_nodes_in_group(grp):
				if mn is CanvasLayer and (mn as CanvasLayer).visible:
					return
	var gm := get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if gm and "current_state" in gm and int(gm.current_state) != 2:
		return
	if event.is_action_pressed("map"):
		if FullMapOverlay.instance != null and is_instance_valid(FullMapOverlay.instance):
			FullMapOverlay.instance.toggle_map()
		else:
			toggle_minimap()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("skill_primary"):
		if FullMapOverlay.is_any_open():
			return
		_on_quick_potion_pressed()
		get_viewport().set_input_as_handled()
	elif (InputMap.has_action("skill_tonic") and event.is_action_pressed("skill_tonic")) or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).physical_keycode == KEY_G):
		if FullMapOverlay.is_any_open():
			return
		var pl_t := _resolve_player()
		if pl_t and pl_t.has_method("use_quickslot_stamina_tonic"):
			pl_t.use_quickslot_stamina_tonic()
			_refresh_potion_count()
		get_viewport().set_input_as_handled()
	elif (InputMap.has_action("quick_fly_wing") and event.is_action_pressed("quick_fly_wing")) or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).physical_keycode == KEY_3):
		if FullMapOverlay.is_any_open():
			return
		var pl_f := _resolve_player()
		if pl_f and pl_f.has_method("use_quickslot_fly_wing"):
			pl_f.use_quickslot_fly_wing()
			_refresh_potion_count()
		get_viewport().set_input_as_handled()
	elif (InputMap.has_action("weapon_swap") and event.is_action_pressed("weapon_swap")) or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).physical_keycode == KEY_TAB):
		if FullMapOverlay.is_any_open():
			return
		var pl_w := _resolve_player()
		if pl_w and pl_w.has_method("trigger_weapon_swap"):
			pl_w.trigger_weapon_swap()
			_refresh_class_and_active_slots()
		get_viewport().set_input_as_handled()


func _on_hud_equipment_changed(_slot_name: StringName, _item: Resource) -> void:
	_refresh_class_and_active_slots()


func toggle_minimap() -> void:
	_minimap_visible = not _minimap_visible
	if minimap_panel:
		minimap_panel.visible = _minimap_visible


func is_minimap_visible() -> bool:
	return _minimap_visible


func refresh_from_player() -> void:
	var pl := _resolve_player()
	if not pl:
		return

	if pl.health_component:
		_on_health_changed(pl.health_component.current_health, pl.health_component.max_health)
	elif pl.character_stats:
		_on_health_changed(pl.character_stats.current_health, pl.character_stats.max_health)

	if "current_stamina" in pl and "max_stamina" in pl:
		_on_stamina_changed(float(pl.current_stamina), float(pl.max_stamina))

	if pl.character_stats:
		_update_level_and_exp(pl.character_stats.level, pl.character_stats.current_exp, pl.character_stats.exp_to_next_level)
		_on_gold_changed(pl.character_stats.gold)
		_on_guild_rank_changed(pl.character_stats.guild_rank, pl.character_stats.guild_points)

	_refresh_potion_count()
	_refresh_class_and_active_slots()
	refresh_quest_tracker()


func _setup_achievement_toast() -> void:
	_ach_toast_panel = PanelContainer.new()
	_ach_toast_panel.name = "AchievementToastPanel"
	_ach_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ach_toast_panel.anchor_left = 0.5
	_ach_toast_panel.anchor_right = 0.5
	_ach_toast_panel.anchor_top = 0.0
	_ach_toast_panel.anchor_bottom = 0.0
	_ach_toast_panel.offset_left = -126.0
	_ach_toast_panel.offset_right = 126.0
	_ach_toast_panel.offset_top = 44.0
	_ach_toast_panel.offset_bottom = 78.0
	_ach_toast_panel.visible = false

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.09, 0.04, 0.94)
	sb.border_color = Color(1.0, 0.84, 0.28, 1.0)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	_ach_toast_panel.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 1)
	_ach_toast_panel.add_child(vb)

	_ach_toast_title = Label.new()
	_ach_toast_title.name = "AchievementToastTitle"
	_ach_toast_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ach_toast_title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_ach_toast_title.add_theme_font_override("font", _font_bold)
	_ach_toast_title.add_theme_font_size_override("font_size", 8)
	_ach_toast_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.36))
	vb.add_child(_ach_toast_title)

	_ach_toast_desc = Label.new()
	_ach_toast_desc.name = "AchievementToastDesc"
	_ach_toast_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ach_toast_desc.clip_text = true
	_ach_toast_desc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_compact:
		_ach_toast_desc.add_theme_font_override("font", _font_compact)
	_ach_toast_desc.add_theme_font_size_override("font_size", 8)
	_ach_toast_desc.add_theme_color_override("font_color", Color(0.96, 0.95, 0.88))
	vb.add_child(_ach_toast_desc)

	add_child(_ach_toast_panel)


func _on_achievement_unlocked(_achievement_id: StringName, title: String, desc: String) -> void:
	_ach_toast_queue.append({"title": title, "desc": desc})
	if not _ach_toast_active:
		_play_next_achievement_toast()


func _on_damage_dealt_target_bar(target: Node2D, _amount: int, _is_critical: bool) -> void:
	if target is BaseEnemy and is_instance_valid(target):
		show_target_enemy(target as BaseEnemy)


func _play_next_achievement_toast() -> void:
	if _ach_toast_queue.is_empty() or not _ach_toast_panel or not is_inside_tree():
		_ach_toast_active = false
		return
	_ach_toast_active = true
	var item: Dictionary = _ach_toast_queue.pop_front()
	if _ach_toast_title:
		_ach_toast_title.text = "TROFI TERBUKA: %s" % str(item.get("title", ""))
	if _ach_toast_desc:
		_ach_toast_desc.text = str(item.get("desc", ""))

	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"quest_complete", 0.04)

	_ach_toast_panel.visible = true
	_ach_toast_panel.modulate.a = 0.0
	if _ach_toast_tween and _ach_toast_tween.is_valid():
		_ach_toast_tween.kill()
	_ach_toast_tween = create_tween()
	_ach_toast_tween.tween_property(_ach_toast_panel, "modulate:a", 1.0, 0.22)
	_ach_toast_tween.tween_interval(2.75)
	_ach_toast_tween.tween_property(_ach_toast_panel, "modulate:a", 0.0, 0.35)
	_ach_toast_tween.tween_callback(func() -> void:
		if _ach_toast_panel and is_instance_valid(_ach_toast_panel):
			_ach_toast_panel.visible = false
		_play_next_achievement_toast()
	)


func _setup_quest_tracker_style() -> void:
	if not quest_tracker_panel:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.14, 0.72)
	sb.border_color = Color(0.76, 0.64, 0.32, 0.72)
	sb.set_border_width_all(1)
	sb.content_margin_left = 5.0
	sb.content_margin_right = 5.0
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	quest_tracker_panel.add_theme_stylebox_override("panel", sb)


func _on_quest_tracker_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			_quest_tracker_collapsed = not _quest_tracker_collapsed
			refresh_quest_tracker()
			get_viewport().set_input_as_handled()


func _on_quest_event_1(_quest_id: StringName) -> void:
	refresh_quest_tracker()


func _on_quest_reward_claimed_qm(_quest_id: StringName, _reward_exp: int, _reward_items: Array) -> void:
	refresh_quest_tracker()


func _on_quest_objective_updated(_quest_id: StringName, _objective_id: StringName, _cur: int, _req: int) -> void:
	refresh_quest_tracker()


func _on_quest_progress_updated(_quest_id: StringName, _cur: int, _total: int) -> void:
	refresh_quest_tracker()


func refresh_quest_tracker() -> void:
	if not quest_tracker_panel or not quest_tracker_title or not quest_tracker_objectives:
		return

	for child in quest_tracker_objectives.get_children():
		child.queue_free()

	var qm := QuestManager.get_default()
	if not qm:
		quest_tracker_panel.visible = false
		return

	var tracked_quest: QuestData = null
	var tracked_state: QuestRuntimeState = null
	for q in qm.get_all_quests():
		var st := qm.get_quest_state(q.quest_id)
		if not st:
			continue
		if st.status == QuestRuntimeState.QuestStatus.COMPLETED:
			tracked_quest = q
			tracked_state = st
			break
		if st.status == QuestRuntimeState.QuestStatus.ACTIVE and tracked_quest == null:
			tracked_quest = q
			tracked_state = st

	if not tracked_quest or not tracked_state:
		quest_tracker_panel.visible = false
		return

	quest_tracker_panel.visible = true
	var fold_icon: String = "[+]" if _quest_tracker_collapsed else "[-]"
	quest_tracker_title.text = "%s %s" % [fold_icon, tracked_quest.title]
	quest_tracker_objectives.visible = not _quest_tracker_collapsed
	if _quest_tracker_collapsed:
		return

	if tracked_state.status == QuestRuntimeState.QuestStatus.COMPLETED:
		var giver_name: String = str(QUEST_TARGET_LABELS.get(tracked_quest.quest_giver_id, "NPC Quest"))
		_add_tracker_line("✓ Klaim di %s!" % giver_name, Color(0.55, 1.0, 0.62))
		return

	var has_non_talk := false
	var all_non_talk_done := true
	for obj in tracked_quest.objectives:
		if obj.objective_type != QuestObjectiveData.ObjectiveType.TALK_TO_NPC:
			has_non_talk = true
			if tracked_state.get_progress(obj.objective_id) < obj.required_amount:
				all_non_talk_done = false

	for obj in tracked_quest.objectives:
		var cur: int = tracked_state.get_progress(obj.objective_id)
		var req: int = maxi(1, obj.required_amount)
		var done: bool = cur >= req
		var short_name: String = _format_objective_short_name(obj)
		if not done and has_non_talk and all_non_talk_done and obj.objective_type == QuestObjectiveData.ObjectiveType.TALK_TO_NPC:
			var npc_lbl: String = str(QUEST_TARGET_LABELS.get(obj.target_id, short_name))
			_add_tracker_line("• Lapor %s!" % npc_lbl, Color(1.0, 0.90, 0.36))
			continue
		var prefix: String = "✓ " if done else "• "
		var line_text: String = "%s%s: %d/%d" % [prefix, short_name, mini(cur, req), req]
		var line_col: Color = Color(0.52, 0.96, 0.62) if done else Color(0.92, 0.95, 1.0)
		_add_tracker_line(line_text, line_col)


func _format_objective_short_name(obj: QuestObjectiveData) -> String:
	var target_label: String = str(QUEST_TARGET_LABELS.get(obj.target_id, ""))
	if target_label.is_empty():
		target_label = String(obj.target_id).replace("_", " ").capitalize()
	match obj.objective_type:
		QuestObjectiveData.ObjectiveType.TALK_TO_NPC:
			return "Lapor %s" % target_label
		QuestObjectiveData.ObjectiveType.KILL_ENEMY:
			return target_label
		QuestObjectiveData.ObjectiveType.COLLECT_ITEM:
			return target_label
		QuestObjectiveData.ObjectiveType.EXPLORE_AREA:
			return "Masuk %s" % target_label
		QuestObjectiveData.ObjectiveType.BREAK_PROP:
			return "Pecahkan %s" % target_label
	return target_label


func _add_tracker_line(text_val: String, color_val: Color) -> void:
	var lbl := Label.new()
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _font_compact:
		lbl.add_theme_font_override("font", _font_compact)
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", color_val)
	lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12, 1.0))
	lbl.add_theme_constant_override("outline_size", 1)
	lbl.text = text_val
	quest_tracker_objectives.add_child(lbl)


func _resolve_player() -> Player:
	if _target_player and is_instance_valid(_target_player):
		return _target_player
	if is_inside_tree():
		var players := get_tree().get_nodes_in_group(&"player")
		if not players.is_empty():
			_target_player = players[0] as Player
			return _target_player
	return null


func _on_health_changed(current: int, max_val: int) -> void:
	if hp_bar:
		hp_bar.max_value = maxi(1, max_val)
		hp_bar.value = clampi(current, 0, max_val)
	if hp_value_label:
		hp_value_label.text = "HP %d/%d" % [maxi(0, current), maxi(1, max_val)]


func _on_stamina_changed(current: float, max_val: float) -> void:
	if stamina_bar:
		stamina_bar.max_value = maxf(1.0, max_val)
		stamina_bar.value = clampf(current, 0.0, max_val)
	if stamina_value_label:
		stamina_value_label.text = "STA %d/%d" % [int(round(current)), int(round(max_val))]


func _on_exp_gained(_amount: int, current_exp: int, required_exp: int) -> void:
	var pl := _resolve_player()
	var lvl: int = pl.character_stats.level if (pl and pl.character_stats) else 1
	_update_level_and_exp(lvl, current_exp, required_exp)


func _on_leveled_up(new_level: int, _stat_points: int) -> void:
	var pl := _resolve_player()
	var cur_exp: int = pl.character_stats.current_exp if (pl and pl.character_stats) else 0
	var req_exp: int = pl.character_stats.exp_to_next_level if (pl and pl.character_stats) else 100
	_update_level_and_exp(new_level, cur_exp, req_exp)
	_refresh_class_and_active_slots()


func _on_gold_changed(new_gold: int) -> void:
	if _gold_value_label:
		_gold_value_label.text = str(new_gold)


func _on_guild_rank_changed(new_rank: StringName, _guild_points: int) -> void:
	if _guild_rank_badge:
		_guild_rank_badge.text = "[%s]" % String(new_rank)
		_guild_rank_badge.add_theme_color_override("font_color", CharacterStats.get_rank_color(new_rank))


func _update_level_and_exp(lvl: int, current_exp: int, required_exp: int) -> void:
	if level_badge:
		level_badge.text = "Lv.%d" % lvl
	if exp_bar:
		exp_bar.max_value = maxi(1, required_exp)
		exp_bar.value = clampi(current_exp, 0, required_exp)
	if exp_value_label:
		exp_value_label.text = "EXP %d/%d" % [current_exp, required_exp]


func _on_inventory_updated() -> void:
	_refresh_potion_count()
	_refresh_class_and_active_slots()
	refresh_quest_tracker()


func _refresh_potion_count() -> void:
	var count: int = 0
	var fly_count: int = 0
	var pl := _resolve_player()
	var inv: InventoryManager = pl.inventory_manager if pl else InventoryManager.get_default()
	if inv:
		count = inv.get_item_count(&"health_potion")
		fly_count = inv.get_item_count(&"fly_wing")
	if potion_count_label:
		potion_count_label.text = "x%d" % count
	if quick_potion_btn:
		quick_potion_btn.disabled = (count <= 0)
	if _fly_wing_slot_panel:
		_fly_wing_slot_panel.visible = fly_count > 0
		if _fly_wing_count_label:
			_fly_wing_count_label.text = "x%d" % fly_count


func _on_quick_potion_pressed() -> void:
	var pl := _resolve_player()
	if pl:
		pl.use_quickslot_potion()
		_refresh_potion_count()
	quick_potion_pressed.emit()


func _on_pause_pressed() -> void:
	pause_button_pressed.emit()
	var gm := get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if gm and gm.has_method("toggle_pause"):
		gm.toggle_pause()
