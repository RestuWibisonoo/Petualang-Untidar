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

var _target_player: Player = null
var _minimap_visible: bool = true


func _ready() -> void:
	layer = 12
	apply_safe_area_padding()

	if quick_potion_btn:
		quick_potion_btn.pressed.connect(_on_quick_potion_pressed)
	if pause_btn:
		pause_btn.pressed.connect(_on_pause_pressed)

	_connect_event_bus()
	refresh_from_player()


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
	if eb.has_signal("inventory_updated") and not eb.inventory_updated.is_connected(_on_inventory_updated):
		eb.inventory_updated.connect(_on_inventory_updated)


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("map"):
		toggle_minimap()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("skill_primary"):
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

	_refresh_potion_count()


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
