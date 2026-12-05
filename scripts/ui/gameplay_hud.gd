class_name GameplayHUD
extends CanvasLayer

## GameplayHUD.gd
## Persistent RPG HUD displaying Player HP bar, Stamina bar, EXP & Level bar,
## Quickslot Potion button with live stock counter, Minimap radar, and Pause button.
## Responsive for 640x360 desktop and mobile (including display cutout safe-area padding).

signal quick_potion_pressed
signal pause_button_pressed

@onready var root_margin: MarginContainer = $RootMargin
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
@onready var quest_tracker_panel: PanelContainer = get_node_or_null("%QuestTrackerPanel") as PanelContainer
@onready var quest_tracker_title: Label = get_node_or_null("%QuestTrackerTitle") as Label
@onready var quest_tracker_objectives: VBoxContainer = get_node_or_null("%QuestTrackerObjectives") as VBoxContainer

const QUEST_TARGET_LABELS: Dictionary = {
	&"dummy_slime": "Slime",
	&"spitter_slime": "Slime Peludah",
	&"slime_jelly": "Slime Jelly",
	&"boss_gorgon": "Boss Gorgon",
	&"npc_guide": "Prof. Untidar",
	&"npc_guild_scout": "Kael (Guild)",
	&"dungeon_key": "Kunci Labirin",
	&"breakable_any": "Peti/Kristal Kuno",
	&"dungeon_frontier": "Zona Dungeon",
	&"dungeon_floor_1": "Dungeon Lt. 1",
	&"dungeon_room": "Ruang Boss Gorgon",
}

var _target_player: Player = null
var _minimap_visible: bool = true
var _combo_badge: PanelContainer = null
var _combo_label: Label = null
var _combat_cd_panel: PanelContainer = null
var _dash_cd_label: Label = null
var _heavy_cd_label: Label = null
var _guard_cd_label: Label = null
var _ranged_cd_label: Label = null
var _gold_value_label: Label = null
var _guild_rank_badge: Label = null
var _font_compact: Font = null


func _ready() -> void:
	layer = 12
	apply_safe_area_padding()

	if quick_potion_btn:
		quick_potion_btn.pressed.connect(_on_quick_potion_pressed)
	if pause_btn:
		pause_btn.pressed.connect(_on_pause_pressed)

	_setup_combat_hud_widgets()
	_setup_minimap_hotkey_badge()
	_setup_quest_tracker_style()
	_connect_event_bus()
	refresh_from_player()
	refresh_quest_tracker()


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
	var fcmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	if fcmp:
		badge.add_theme_font_override("font", fcmp)
	badge.add_theme_font_size_override("font_size", 8)
	badge.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44))
	badge.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12))
	badge.add_theme_constant_override("outline_size", 2)
	minimap_widget.add_child(badge)


func _process(_delta: float) -> void:
	_refresh_combat_cooldowns()


func _setup_combat_hud_widgets() -> void:
	var layout_root := get_node_or_null("RootMargin/LayoutRoot") as Control
	var left_dock := get_node_or_null("%LeftActionDock") as VBoxContainer
	if not left_dock and layout_root:
		left_dock = layout_root.get_node_or_null("LeftActionDock") as VBoxContainer
	if not left_dock:
		return
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font

	# 0a. Compact Guild Rank Badge inside StatusPanel TopRow (right beside Lv.1)
	if level_badge and level_badge.get_parent():
		_guild_rank_badge = Label.new()
		_guild_rank_badge.name = "GuildRankBadge"
		_guild_rank_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if font_bold:
			_guild_rank_badge.add_theme_font_override("font", font_bold)
		_guild_rank_badge.add_theme_font_size_override("font_size", 8)
		_guild_rank_badge.add_theme_color_override("font_color", CharacterStats.get_rank_color(&"E"))
		_guild_rank_badge.text = "[E]"
		level_badge.get_parent().add_child(_guild_rank_badge)
		level_badge.get_parent().move_child(_guild_rank_badge, level_badge.get_index() + 1)

	# 0b. Compact Gold Counter inside QuickslotHBox (zero extra vertical HUD height!)
	if quick_potion_btn and quick_potion_btn.get_parent():
		var q_hbox := quick_potion_btn.get_parent()
		var sep := ColorRect.new()
		sep.custom_minimum_size = Vector2(1, 12)
		sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sep.color = Color(0.45, 0.56, 0.76, 0.65)
		q_hbox.add_child(sep)

		var coin_tex := load("res://assets/ui/icon_coin.png") as Texture2D
		if coin_tex:
			var coin_rect := TextureRect.new()
			coin_rect.texture = coin_tex
			coin_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			coin_rect.custom_minimum_size = Vector2(12, 12)
			coin_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			coin_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			coin_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			q_hbox.add_child(coin_rect)

		_gold_value_label = Label.new()
		_gold_value_label.name = "GoldValueLabel"
		_gold_value_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if font_bold:
			_gold_value_label.add_theme_font_override("font", font_bold)
		_gold_value_label.add_theme_font_size_override("font_size", 8)
		_gold_value_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.30))
		_gold_value_label.text = "0"
		q_hbox.add_child(_gold_value_label)

	# 1. Compact Left-Side Combat Action Readiness Panel (directly under QuickslotPanel, safely above VirtualJoystick)
	_combat_cd_panel = PanelContainer.new()
	_combat_cd_panel.name = "CombatCooldownPanel"
	_combat_cd_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combat_cd_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var cd_sb := StyleBoxFlat.new()
	cd_sb.bg_color = Color(0.08, 0.12, 0.20, 0.84)
	cd_sb.border_color = Color(0.42, 0.56, 0.78, 0.85)
	cd_sb.set_border_width_all(1)
	cd_sb.content_margin_left = 6
	cd_sb.content_margin_right = 6
	cd_sb.content_margin_top = 3
	cd_sb.content_margin_bottom = 3
	_combat_cd_panel.add_theme_stylebox_override("panel", cd_sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	_combat_cd_panel.add_child(vbox)

	_dash_cd_label = Label.new()
	_dash_cd_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		_dash_cd_label.add_theme_font_override("font", font_cmp)
	_dash_cd_label.add_theme_font_size_override("font_size", 8)
	_dash_cd_label.text = "[SPC] DASH"
	vbox.add_child(_dash_cd_label)

	_heavy_cd_label = Label.new()
	_heavy_cd_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		_heavy_cd_label.add_theme_font_override("font", font_cmp)
	_heavy_cd_label.add_theme_font_size_override("font_size", 8)
	_heavy_cd_label.text = "[RMB/L] HEAVY"
	vbox.add_child(_heavy_cd_label)

	_guard_cd_label = Label.new()
	_guard_cd_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		_guard_cd_label.add_theme_font_override("font", font_cmp)
	_guard_cd_label.add_theme_font_size_override("font_size", 8)
	_guard_cd_label.text = "[F] GUARD/PARRY"
	vbox.add_child(_guard_cd_label)

	_ranged_cd_label = Label.new()
	_ranged_cd_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		_ranged_cd_label.add_theme_font_override("font", font_cmp)
	_ranged_cd_label.add_theme_font_size_override("font_size", 8)
	_ranged_cd_label.text = "[R] ARCANE BOLT"
	vbox.add_child(_ranged_cd_label)

	left_dock.add_child(_combat_cd_panel)

	# 2. Live Combo Counter Pill (stacks cleanly below CombatCooldownPanel only during active combo!)
	_combo_badge = PanelContainer.new()
	_combo_badge.name = "ComboBadge"
	_combo_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_combo_badge.visible = false
	var c_sb := StyleBoxFlat.new()
	c_sb.bg_color = Color(0.08, 0.12, 0.22, 0.88)
	c_sb.border_color = Color(0.96, 0.78, 0.24, 0.96)
	c_sb.set_border_width_all(1)
	c_sb.content_margin_left = 6
	c_sb.content_margin_right = 6
	c_sb.content_margin_top = 3
	c_sb.content_margin_bottom = 3
	_combo_badge.add_theme_stylebox_override("panel", c_sb)

	_combo_label = Label.new()
	_combo_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		_combo_label.add_theme_font_override("font", font_bold)
	_combo_label.add_theme_font_size_override("font_size", 8)
	_combo_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.38))
	_combo_label.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.12))
	_combo_label.add_theme_constant_override("outline_size", 1)
	_combo_badge.add_child(_combo_label)
	left_dock.add_child(_combo_badge)


func _refresh_combat_cooldowns() -> void:
	if not _dash_cd_label or not _heavy_cd_label:
		return
	var pl := _resolve_player()
	if not pl:
		return
	if pl.dash_cooldown_timer > 0.01:
		_dash_cd_label.text = "[SPC] %.1fs" % pl.dash_cooldown_timer
		_dash_cd_label.add_theme_color_override("font_color", Color(0.55, 0.62, 0.72))
	elif pl.current_stamina < pl.roll_stamina_cost:
		_dash_cd_label.text = "[SPC] LOW STA"
		_dash_cd_label.add_theme_color_override("font_color", Color(0.86, 0.56, 0.44))
	else:
		_dash_cd_label.text = "[SPC] DASH"
		_dash_cd_label.add_theme_color_override("font_color", Color(0.56, 0.94, 1.0))

	var heavy_cost: float = pl.combat_config.heavy_stamina_cost if pl.combat_config else 25.0
	if pl.heavy_cooldown_timer > 0.01:
		_heavy_cd_label.text = "[RMB/L] %.1fs" % pl.heavy_cooldown_timer
		_heavy_cd_label.add_theme_color_override("font_color", Color(0.55, 0.62, 0.72))
	elif pl.current_stamina < heavy_cost:
		_heavy_cd_label.text = "[RMB/L] LOW STA"
		_heavy_cd_label.add_theme_color_override("font_color", Color(0.86, 0.56, 0.44))
	else:
		_heavy_cd_label.text = "[RMB/L] HEAVY"
		_heavy_cd_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))

	if _guard_cd_label:
		if pl.is_guarding and pl.parry_window_timer > 0.0:
			_guard_cd_label.text = "[F] PARRY!"
			_guard_cd_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.34))
		elif pl.is_guarding:
			_guard_cd_label.text = "[F] GUARDING"
			_guard_cd_label.add_theme_color_override("font_color", Color(0.45, 0.94, 1.0))
		elif pl.is_sprinting:
			_guard_cd_label.text = "[SHF] SPRINT"
			_guard_cd_label.add_theme_color_override("font_color", Color(0.48, 1.0, 0.68))
		else:
			_guard_cd_label.text = "[F] GUARD"
			_guard_cd_label.add_theme_color_override("font_color", Color(0.72, 0.86, 1.0))

	if _ranged_cd_label:
		var r_cost: float = pl.combat_config.ranged_stamina_cost if pl.combat_config else 18.0
		if pl.ranged_cooldown_timer > 0.01:
			_ranged_cd_label.text = "[R] %.1fs" % pl.ranged_cooldown_timer
			_ranged_cd_label.add_theme_color_override("font_color", Color(0.55, 0.62, 0.72))
		elif pl.current_stamina < r_cost:
			_ranged_cd_label.text = "[R] LOW STA"
			_ranged_cd_label.add_theme_color_override("font_color", Color(0.86, 0.56, 0.44))
		else:
			_ranged_cd_label.text = "[R] BOLT"
			_ranged_cd_label.add_theme_color_override("font_color", Color(0.78, 0.64, 1.0))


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
	refresh_from_player()


func apply_safe_area_padding() -> void:
	if not root_margin:
		return
	var left_pad: int = 8
	var top_pad: int = 8
	var right_pad: int = 8
	var bottom_pad: int = 8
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
	if ShopUI.is_any_open() or InventoryUI.is_any_open() or QuestUI.is_any_open():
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
	refresh_quest_tracker()


func _setup_quest_tracker_style() -> void:
	_font_compact = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	if not quest_tracker_panel:
		return
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.09, 0.16, 0.86)
	sb.border_color = Color(0.84, 0.70, 0.32, 0.88)
	sb.set_border_width_all(1)
	sb.content_margin_left = 6.0
	sb.content_margin_right = 6.0
	sb.content_margin_top = 4.0
	sb.content_margin_bottom = 4.0
	quest_tracker_panel.add_theme_stylebox_override("panel", sb)


func _on_quest_event_1(_quest_id: StringName) -> void:
	refresh_quest_tracker()


func _on_quest_reward_claimed_qm(_quest_id: StringName, _reward_exp: int, _reward_items: Array) -> void:
	refresh_quest_tracker()


func _on_quest_progress_updated(_quest_id: StringName, _cur: int, _req: int) -> void:
	refresh_quest_tracker()


func _on_quest_objective_updated(_quest_id: StringName, _obj_id: StringName, _cur: int, _req: int) -> void:
	refresh_quest_tracker()


func refresh_quest_tracker() -> void:
	if not quest_tracker_panel or not quest_tracker_title or not quest_tracker_objectives:
		return

	var qm := QuestManager.get_default()
	if not qm:
		quest_tracker_panel.visible = false
		return

	var tracked_quest: QuestData = null
	var tracked_state: QuestRuntimeState = null
	var is_turnin_ready: bool = false

	# Prefer active quest first; fall back to any completed quest whose reward hasn't been claimed yet
	var active_list := qm.get_active_quests()
	if not active_list.is_empty():
		tracked_quest = active_list[0]
		tracked_state = qm.get_quest_state(tracked_quest.quest_id)
		if tracked_state and tracked_state.are_all_objectives_completed(tracked_quest):
			is_turnin_ready = true
	else:
		for cq in qm.get_completed_quests():
			var cst := qm.get_quest_state(cq.quest_id)
			if cst and not cst.is_reward_claimed:
				tracked_quest = cq
				tracked_state = cst
				is_turnin_ready = true
				break

	if not tracked_quest or not tracked_state:
		quest_tracker_panel.visible = false
		return

	quest_tracker_panel.visible = true
	quest_tracker_title.text = tracked_quest.title

	for ch in quest_tracker_objectives.get_children():
		ch.queue_free()

	if is_turnin_ready:
		var giver_name: String = str(QUEST_TARGET_LABELS.get(tracked_quest.quest_giver_id, "Pemberi Quest"))
		_add_tracker_line("✓ Siap lapor ke %s!" % giver_name, Color(0.50, 1.0, 0.65))
		return

	# Check if all non-talk objectives are complete so we highlight final turn-in cleanly
	var has_non_talk: bool = false
	var all_non_talk_done: bool = true
	for obj in tracked_quest.objectives:
		if obj and obj.objective_type != QuestObjectiveData.ObjectiveType.TALK_TO_NPC:
			has_non_talk = true
			if tracked_state.get_progress(obj.objective_id) < maxi(1, obj.required_amount):
				all_non_talk_done = false

	for obj in tracked_quest.objectives:
		if not obj:
			continue
		var cur: int = tracked_state.get_progress(obj.objective_id)
		var req: int = maxi(1, obj.required_amount)
		var done: bool = cur >= req
		var short_name: String = _format_objective_short_name(obj)
		if not done and has_non_talk and all_non_talk_done and obj.objective_type == QuestObjectiveData.ObjectiveType.TALK_TO_NPC:
			var npc_lbl: String = str(QUEST_TARGET_LABELS.get(obj.target_id, short_name))
			_add_tracker_line("• Siap lapor ke %s!" % npc_lbl, Color(1.0, 0.90, 0.36))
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
			return "Jelajahi %s" % target_label
		QuestObjectiveData.ObjectiveType.BREAK_PROP:
			return "Hancurkan %s" % target_label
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
	refresh_quest_tracker()


func _refresh_potion_count() -> void:
	var count: int = 0
	var pl := _resolve_player()
	var inv: InventoryManager = pl.inventory_manager if pl else InventoryManager.get_default()
	if inv:
		count = inv.get_item_count(&"health_potion")
	if potion_count_label:
		potion_count_label.text = "x%d" % count
	if quick_potion_btn:
		quick_potion_btn.disabled = (count <= 0)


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
