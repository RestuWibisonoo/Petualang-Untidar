class_name DungeonRoom
extends WorldBase

## DungeonRoom.gd
## Level controller for the Underground Dungeon Chamber.
## Contains the Boss Gorgon encounter, epic pixel-art Boss Health Bar (with Phase 2 Enraged state),
## exit portal back to campus, and reward chest.

@onready var boss_enemy: BossEnemy = get_node_or_null("YSortEntities/Enemies/BossEnemy") as BossEnemy

var boss_hp_panel: PanelContainer = null
var boss_name_label: Label = null
var boss_phase_badge: Label = null
var boss_hp_value_label: Label = null
var boss_hp_bar: ProgressBar = null
var _boss_panel_style: StyleBoxFlat = null
var _boss_fill_style: StyleBoxFlat = null
var _hp_tween: Tween = null
var _brazier_glows: Array[Sprite2D] = []
var _flicker_time: float = 0.0


func _ready() -> void:
	level_name = "Labirin Bawah Tanah Untidar"
	super._ready()
	_setup_boss_health_bar()
	_bind_boss_encounter()
	if zone_label and boss_hp_panel and boss_hp_panel.visible:
		zone_label.offset_top = 42.0
		zone_label.offset_bottom = 58.0
	_cache_brazier_glows()
	_sync_campus_return_portal()


func _sync_campus_return_portal() -> void:
	var portal := get_node_or_null("YSortEntities/Interactables/CampusReturnPortal") as Node2D
	if not portal:
		return
	var dm := get_node_or_null("/root/DataManager")
	var boss_gone: bool = (
		(not boss_enemy or not is_instance_valid(boss_enemy) or boss_enemy.is_dead)
		or (dm != null and dm.has_method("is_boss_defeated") and dm.is_boss_defeated(&"boss_gorgon"))
	)
	_set_portal_active(portal, boss_gone)


func _set_portal_active(portal: Node2D, active: bool) -> void:
	portal.visible = active
	var inter := portal.get_node_or_null("Interactable") as Area2D
	if inter:
		inter.set_deferred("monitoring", active)
		inter.set_deferred("monitorable", active)


func _cache_brazier_glows() -> void:
	var props := get_node_or_null("YSortEntities/DungeonProps")
	if not props:
		return
	for ch in props.get_children():
		var g := ch.get_node_or_null("Glow") as Sprite2D
		if g:
			_brazier_glows.append(g)


func _process(delta: float) -> void:
	super._process(delta)
	_flicker_time += delta * 4.4
	for i in range(_brazier_glows.size()):
		var g := _brazier_glows[i]
		if g and is_instance_valid(g):
			var wave: float = sin(_flicker_time + float(i) * 1.7) * 0.09
			g.scale = Vector2(1.48 + wave, 1.48 + wave)
			g.modulate.a = 0.56 + wave * 0.9


func _setup_boss_health_bar() -> void:
	var hud_node := get_node_or_null("HUD")
	if not hud_node:
		return

	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font

	boss_hp_panel = PanelContainer.new()
	boss_hp_panel.name = "BossHealthPanel"
	boss_hp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_hp_panel.anchor_left = 0.5
	boss_hp_panel.anchor_right = 0.5
	boss_hp_panel.anchor_top = 0.0
	boss_hp_panel.anchor_bottom = 0.0
	boss_hp_panel.offset_left = -104.0
	boss_hp_panel.offset_right = 104.0
	boss_hp_panel.offset_top = 6.0
	boss_hp_panel.offset_bottom = 36.0
	boss_hp_panel.visible = false

	_boss_panel_style = StyleBoxFlat.new()
	_boss_panel_style.bg_color = Color(0.08, 0.06, 0.14, 0.90)
	_boss_panel_style.border_color = Color(0.76, 0.44, 0.94, 0.95)
	_boss_panel_style.set_border_width_all(1)
	_boss_panel_style.content_margin_left = 7.0
	_boss_panel_style.content_margin_right = 7.0
	_boss_panel_style.content_margin_top = 4.0
	_boss_panel_style.content_margin_bottom = 4.0
	boss_hp_panel.add_theme_stylebox_override("panel", _boss_panel_style)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 3)
	boss_hp_panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_constant_override("separation", 4)
	vbox.add_child(header)

	boss_name_label = Label.new()
	boss_name_label.name = "BossNameLabel"
	boss_name_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	boss_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if font_bold:
		boss_name_label.add_theme_font_override("font", font_bold)
	boss_name_label.add_theme_font_size_override("font_size", 8)
	boss_name_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.70))
	boss_name_label.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.10))
	boss_name_label.add_theme_constant_override("outline_size", 1)
	boss_name_label.text = "Gorgon Penjaga Labirin"
	header.add_child(boss_name_label)

	boss_phase_badge = Label.new()
	boss_phase_badge.name = "BossPhaseBadge"
	boss_phase_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		boss_phase_badge.add_theme_font_override("font", font_bold)
	boss_phase_badge.add_theme_font_size_override("font_size", 8)
	boss_phase_badge.add_theme_color_override("font_color", Color(1.0, 0.36, 0.22))
	boss_phase_badge.text = "ENRAGED!"
	boss_phase_badge.visible = false
	header.add_child(boss_phase_badge)

	boss_hp_value_label = Label.new()
	boss_hp_value_label.name = "BossHpValueLabel"
	boss_hp_value_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		boss_hp_value_label.add_theme_font_override("font", font_cmp)
	boss_hp_value_label.add_theme_font_size_override("font_size", 8)
	boss_hp_value_label.add_theme_color_override("font_color", Color(0.92, 0.86, 1.0))
	boss_hp_value_label.text = "200/200"
	header.add_child(boss_hp_value_label)

	boss_hp_bar = ProgressBar.new()
	boss_hp_bar.name = "BossHpBar"
	boss_hp_bar.custom_minimum_size = Vector2(0.0, 8.0)
	boss_hp_bar.show_percentage = false
	boss_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.14, 0.08, 0.18, 1.0)
	bg_sb.border_color = Color(0.36, 0.24, 0.46, 1.0)
	bg_sb.set_border_width_all(1)
	boss_hp_bar.add_theme_stylebox_override("background", bg_sb)

	_boss_fill_style = StyleBoxFlat.new()
	_boss_fill_style.bg_color = Color(0.74, 0.18, 0.46, 1.0)
	boss_hp_bar.add_theme_stylebox_override("fill", _boss_fill_style)
	vbox.add_child(boss_hp_bar)

	hud_node.add_child(boss_hp_panel)


func _bind_boss_encounter() -> void:
	if not boss_enemy or not is_instance_valid(boss_enemy) or boss_enemy.is_dead:
		if boss_hp_panel:
			boss_hp_panel.visible = false
		return

	if boss_name_label:
		boss_name_label.text = boss_enemy.enemy_name
	if boss_hp_panel:
		boss_hp_panel.visible = true
		boss_hp_panel.modulate.a = 1.0

	if boss_enemy.health_component:
		var hc := boss_enemy.health_component
		_refresh_boss_hp(hc.current_health, hc.max_health, false)
		if not hc.health_changed.is_connected(_on_boss_health_changed):
			hc.health_changed.connect(_on_boss_health_changed)

	if not boss_enemy.enraged.is_connected(_on_boss_enraged):
		boss_enemy.enraged.connect(_on_boss_enraged)
	if not boss_enemy.defeated.is_connected(_on_boss_defeated):
		boss_enemy.defeated.connect(_on_boss_defeated)

	if boss_enemy.is_enraged:
		_apply_enraged_bar_style()


func _refresh_boss_hp(cur_hp: int, max_hp: int, animate: bool = true) -> void:
	var safe_max: int = maxi(1, max_hp)
	var safe_cur: int = clampi(cur_hp, 0, safe_max)
	if boss_hp_value_label:
		boss_hp_value_label.text = "%d/%d" % [safe_cur, safe_max]
	if boss_hp_bar:
		boss_hp_bar.max_value = float(safe_max)
		if animate and is_inside_tree():
			if _hp_tween and _hp_tween.is_valid():
				_hp_tween.kill()
			_hp_tween = create_tween()
			_hp_tween.tween_property(boss_hp_bar, "value", float(safe_cur), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		else:
			boss_hp_bar.value = float(safe_cur)


func _on_boss_health_changed(cur_hp: int, max_hp: int) -> void:
	_refresh_boss_hp(cur_hp, max_hp, true)


func _on_boss_enraged() -> void:
	_apply_enraged_bar_style()


func _apply_enraged_bar_style() -> void:
	if boss_phase_badge:
		boss_phase_badge.visible = true
	if _boss_panel_style:
		_boss_panel_style.border_color = Color(1.0, 0.36, 0.18, 1.0)
	if _boss_fill_style:
		_boss_fill_style.bg_color = Color(0.98, 0.24, 0.16, 1.0)
	if boss_name_label:
		boss_name_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.36))


func _on_boss_defeated(_enemy_id: StringName, _pos: Vector2) -> void:
	_refresh_boss_hp(0, boss_enemy.max_health if boss_enemy else 200, true)
	var stats: CharacterStats = player.character_stats if (player and player.character_stats) else CharacterStats.get_default()
	if stats:
		stats.add_guild_points(150, false)
		stats.promote_guild_rank_to(&"B", true)
	var portal := get_node_or_null("YSortEntities/Interactables/CampusReturnPortal") as Node2D
	if portal:
		_set_portal_active(portal, true)
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("Portal Cepat ke Kampus Terbuka!", portal.global_position + Vector2(0.0, -24.0), Color(0.46, 0.96, 1.0))
	if boss_hp_panel and is_inside_tree():
		var tw := create_tween()
		tw.tween_property(boss_hp_panel, "modulate:a", 0.0, 0.45)
		tw.tween_callback(func():
			if boss_hp_panel and is_instance_valid(boss_hp_panel):
				boss_hp_panel.visible = false
		)


func _on_interaction_target_changed(target: Interactable) -> void:
	super._on_interaction_target_changed(target)
	# Keep PromptLabel cleanly below the Boss Health Bar when Boss bar is visible!
	if prompt_label and prompt_label.visible and boss_hp_panel and boss_hp_panel.visible:
		var min_sz := prompt_label.get_combined_minimum_size()
		prompt_label.offset_top = 42.0
		prompt_label.offset_bottom = 42.0 + ceilf(min_sz.y)
