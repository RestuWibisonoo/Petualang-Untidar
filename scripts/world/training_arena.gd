class_name TrainingArena
extends WorldBase

## TrainingArena.gd
## Dedicated Combat Training Dojo for testing & tuning Player combat feel:
## - Static auto-resetting TrainingDummy (DPS, Last Hit, Combo, Knockback)
## - Telegraphed SparringEnemy AI (3 modes: PASIF, 1V1 AKTIF, DUO AGRESIF)
## - Practical controls via both 3 in-world interactive pedestals ([E]) AND F1/F2/F3 hotkeys
## - Auto-recovery on KO (no Game Over interruption during practice)

enum ArenaDrillMode {
	PASSIVE = 0,
	ACTIVE_SINGLE = 1,
	ACTIVE_DUO = 2
}

const SPARRING_SPAWN_A: Vector2 = Vector2(436.0, 224.0)
const SPARRING_SPAWN_B: Vector2 = Vector2(436.0, 168.0)

var drill_mode: ArenaDrillMode = ArenaDrillMode.ACTIVE_SINGLE
var training_dummy: TrainingDummy = null
var sparring_bots: Array[SparringEnemy] = []

var _training_hud_panel: PanelContainer = null
var _training_mode_label: Label = null


func _ready() -> void:
	level_name = "Arena Training Combat"
	bgm_track_id = &"combat_arena"
	super._ready()

	if player:
		player.training_no_gameover = true
		if player.camera:
			player.camera.limit_left = 0
			player.camera.limit_top = 0
			player.camera.limit_right = 640
			player.camera.limit_bottom = 416

	training_dummy = find_child("TrainingDummy", true, false) as TrainingDummy
	_connect_pedestals()
	_setup_training_overlay()
	respawn_sparring_bots(false)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if player and player.is_gameplay_input_blocked():
		return

	match ke.physical_keycode:
		KEY_F1:
			action_reset_player_and_dummy()
			get_viewport().set_input_as_handled()
		KEY_F2:
			respawn_sparring_bots(true)
			get_viewport().set_input_as_handled()
		KEY_F3:
			cycle_drill_mode()
			get_viewport().set_input_as_handled()


func _connect_pedestals() -> void:
	var p_heal := find_child("PedestalHeal", true, false)
	if p_heal:
		var inter := p_heal.get_node_or_null("Interactable") as Interactable
		if inter and not inter.interacted.is_connected(_on_pedestal_heal):
			inter.interacted.connect(_on_pedestal_heal)

	var p_respawn := find_child("PedestalRespawn", true, false)
	if p_respawn:
		var inter := p_respawn.get_node_or_null("Interactable") as Interactable
		if inter and not inter.interacted.is_connected(_on_pedestal_respawn):
			inter.interacted.connect(_on_pedestal_respawn)

	var p_mode := find_child("PedestalMode", true, false)
	if p_mode:
		var inter := p_mode.get_node_or_null("Interactable") as Interactable
		if inter and not inter.interacted.is_connected(_on_pedestal_mode):
			inter.interacted.connect(_on_pedestal_mode)


func _on_pedestal_heal(_actor: Node) -> void:
	action_reset_player_and_dummy()


func _on_pedestal_respawn(_actor: Node) -> void:
	respawn_sparring_bots(true)


func _on_pedestal_mode(_actor: Node) -> void:
	cycle_drill_mode()


func action_reset_player_and_dummy() -> void:
	if player:
		player.revive_full()
		player.reset_combo_counter()
	if training_dummy and is_instance_valid(training_dummy):
		training_dummy.reset_dummy()
	_emit_toast("HP, Stamina & Dummy Direset!", player.global_position + Vector2(0, -24) if player else Vector2(320, 200), Color(0.45, 1.0, 0.62))


func cycle_drill_mode() -> void:
	drill_mode = ((int(drill_mode) + 1) % 3) as ArenaDrillMode
	respawn_sparring_bots(false)
	_refresh_training_overlay()
	_emit_toast("Mode: %s" % get_drill_mode_name(), player.global_position + Vector2(0, -24) if player else Vector2(320, 200), Color(0.86, 0.72, 1.0))


func respawn_sparring_bots(show_feedback: bool = true) -> void:
	for bot in sparring_bots:
		if bot and is_instance_valid(bot):
			bot.queue_free()
	sparring_bots.clear()

	var y_sort := get_node_or_null("YSortEntities") as Node2D
	if not y_sort:
		return

	var spawn_list: Array[Vector2] = [SPARRING_SPAWN_A]
	if drill_mode == ArenaDrillMode.ACTIVE_DUO:
		spawn_list.append(SPARRING_SPAWN_B)

	var bot_mode: SparringEnemy.TrainingMode = SparringEnemy.TrainingMode.ACTIVE_TELEGRAPH
	if drill_mode == ArenaDrillMode.PASSIVE:
		bot_mode = SparringEnemy.TrainingMode.PASSIVE
	elif drill_mode == ArenaDrillMode.ACTIVE_DUO:
		bot_mode = SparringEnemy.TrainingMode.AGGRESSIVE

	for i in range(spawn_list.size()):
		var bot := SparringEnemy.new()
		bot.name = "SparringBot_%d" % (i + 1)
		bot.position = spawn_list[i]
		bot.training_mode = bot_mode
		y_sort.add_child(bot)
		sparring_bots.append(bot)

	_refresh_training_overlay()
	if show_feedback:
		_emit_toast("Sparring Bot Di-Respawn!", SPARRING_SPAWN_A + Vector2(0, -28), Color(1.0, 0.85, 0.36))


func get_drill_mode_name() -> String:
	match drill_mode:
		ArenaDrillMode.PASSIVE:
			return "PASIF (Uji Combo)"
		ArenaDrillMode.ACTIVE_SINGLE:
			return "1V1 AKTIF (Telegraph)"
		ArenaDrillMode.ACTIVE_DUO:
			return "DUO AGRESIF (2 Bot)"
	return "1V1 AKTIF"


func _setup_training_overlay() -> void:
	var hud_node := get_node_or_null("HUD")
	if not hud_node:
		return
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font

	_training_hud_panel = PanelContainer.new()
	_training_hud_panel.name = "TrainingGuidePanel"
	_training_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_training_hud_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_training_hud_panel.offset_right = -8
	_training_hud_panel.offset_bottom = -8
	_training_hud_panel.offset_left = -210
	_training_hud_panel.offset_top = -54

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.10, 0.18, 0.86)
	sb.border_color = Color(0.95, 0.76, 0.25, 0.90)
	sb.set_border_width_all(1)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	_training_hud_panel.add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	_training_hud_panel.add_child(vbox)

	_training_mode_label = Label.new()
	_training_mode_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		_training_mode_label.add_theme_font_override("font", font_bold)
	_training_mode_label.add_theme_font_size_override("font_size", 8)
	_training_mode_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	vbox.add_child(_training_mode_label)

	var controls_lbl := Label.new()
	controls_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		controls_lbl.add_theme_font_override("font", font_cmp)
	controls_lbl.add_theme_font_size_override("font_size", 8)
	controls_lbl.add_theme_color_override("font_color", Color(0.86, 0.92, 0.98))
	controls_lbl.text = "F1:Reset | F2:Respawn | F3:Mode | T:SkillTree\nJ:Combo | L:Heavy | SPC:Dash | F:Parry | R/V:Skills"
	vbox.add_child(controls_lbl)

	hud_node.add_child(_training_hud_panel)
	_refresh_training_overlay()


func _refresh_training_overlay() -> void:
	if _training_mode_label:
		_training_mode_label.text = "DOJO MODE: %s" % get_drill_mode_name()
	if _training_hud_panel and touch_controls:
		_training_hud_panel.visible = not touch_controls.visible


func _process(delta: float) -> void:
	super._process(delta)
	if _training_hud_panel and touch_controls:
		var should_show: bool = not touch_controls.visible
		if _training_hud_panel.visible != should_show:
			_training_hud_panel.visible = should_show


func _emit_toast(text: String, pos: Vector2, col: Color) -> void:
	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb and eb.has_signal("show_floating_text"):
		eb.show_floating_text.emit(text, pos, col)
