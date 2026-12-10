class_name FastTravelUI
extends CanvasLayer

## FastTravelUI.gd
## Halte Bus Kampus & Expedition Fast Travel Route Selector for Petualang Untidar.
## Lets players jump between Kampus Tuguran (Gerbang Utama / Rektorat), Zona Gerbang Dungeon,
## and Lembah & Hutan Tidar once discovered, preserving full cross-scene session state.

signal fast_travel_closed
signal travel_executed(waypoint_id: StringName)

static var instance: FastTravelUI = null

var _target_player: Player = null
var _current_waypoint_id: StringName = &""
var _list_container: VBoxContainer = null
var _status_label: Label = null
var _close_btn: Button = null


func _enter_tree() -> void:
	instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


static func get_default() -> FastTravelUI:
	return instance


static func open_default(player: Player = null, current_wp_id: StringName = &"") -> void:
	if instance:
		instance.open_fast_travel(player, current_wp_id)


func _ready() -> void:
	layer = 31
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"fast_travel_ui")
	_build_ui()
	visible = false


func is_open() -> bool:
	return visible


func open_fast_travel(player: Player = null, current_wp_id: StringName = &"") -> void:
	_target_player = player if player else _resolve_player()
	_current_waypoint_id = current_wp_id
	visible = true
	if _target_player and is_instance_valid(_target_player):
		_target_player.lock_gameplay_input(true)
	_refresh_routes()
	if _close_btn:
		_close_btn.call_deferred("grab_focus")


func close_fast_travel() -> void:
	if not visible:
		return
	visible = false
	var pl := _target_player if (_target_player and is_instance_valid(_target_player)) else _resolve_player()
	if pl and not pl.is_dead:
		pl.unlock_gameplay_input(0.18)
	fast_travel_closed.emit()


func _build_ui() -> void:
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font

	var scrim := ColorRect.new()
	scrim.name = "Scrim"
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.03, 0.05, 0.10, 0.78)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "FastTravelPanel"
	panel.custom_minimum_size = Vector2(512.0, 272.0)
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.10, 0.17, 0.98)
	sb.border_color = Color(0.38, 0.86, 1.0, 0.96)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 8)
	panel.add_child(root_vb)

	var hdr_hb := HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 8)
	root_vb.add_child(hdr_hb)

	var title := Label.new()
	title.text = "BUS KAMPUS UNTIDAR — FAST TRAVEL"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_bold:
		title.add_theme_font_override("font", font_bold)
	title.add_theme_font_size_override("font_size", 10)
	title.add_theme_color_override("font_color", Color(0.56, 0.94, 1.0))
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
		close_fast_travel()
	)
	hdr_hb.add_child(_close_btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scroll)

	_list_container = VBoxContainer.new()
	_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_container.add_theme_constant_override("separation", 5)
	scroll.add_child(_list_container)

	_status_label = Label.new()
	_status_label.text = "Pilih tujuan yang sudah ditemukan untuk langsung berangkat."
	_status_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if font_cmp:
		_status_label.add_theme_font_override("font", font_cmp)
	_status_label.add_theme_font_size_override("font_size", 8)
	_status_label.add_theme_color_override("font_color", Color(0.76, 0.88, 1.0))
	root_vb.add_child(_status_label)


func _refresh_routes() -> void:
	if not _list_container:
		return
	for ch in _list_container.get_children():
		ch.queue_free()

	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if not dm:
		return

	for wp in dm.WAYPOINT_REGISTRY:
		var wid: StringName = wp["id"] as StringName
		var discovered: bool = dm.is_waypoint_discovered(wid)
		var is_here: bool = (wid == _current_waypoint_id)

		var card := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.09, 0.16, 0.24, 0.96) if discovered else Color(0.08, 0.09, 0.13, 0.85)
		sb.border_color = Color(1.0, 0.86, 0.36, 0.95) if is_here else (Color(0.36, 0.68, 0.88, 0.85) if discovered else Color(0.24, 0.28, 0.36, 0.70))
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(2)
		sb.content_margin_left = 8.0
		sb.content_margin_right = 8.0
		sb.content_margin_top = 5.0
		sb.content_margin_bottom = 5.0
		card.add_theme_stylebox_override("panel", sb)
		_list_container.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		hb.add_child(info_vb)

		var t_lbl := Label.new()
		t_lbl.text = String(wp["title"]) + (" (Saat Ini)" if is_here else "")
		t_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if font_bold:
			t_lbl.add_theme_font_override("font", font_bold)
		t_lbl.add_theme_font_size_override("font_size", 9)
		t_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.52) if is_here else (Color(0.92, 0.97, 1.0) if discovered else Color(0.56, 0.60, 0.68)))
		info_vb.add_child(t_lbl)

		var s_lbl := Label.new()
		s_lbl.text = String(wp["subtitle"]) if discovered else "Terkunci — Kunjungi area ini dulu untuk membuka rute Bus Kampus."
		s_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if font_cmp:
			s_lbl.add_theme_font_override("font", font_cmp)
		s_lbl.add_theme_font_size_override("font_size", 8)
		s_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 0.98) if discovered else Color(0.52, 0.56, 0.64))
		info_vb.add_child(s_lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(90.0, 24.0)
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if font_bold:
			btn.add_theme_font_override("font", font_bold)
		btn.add_theme_font_size_override("font_size", 8)
		if is_here:
			btn.text = "Di Sini"
			btn.disabled = true
		elif discovered:
			btn.text = "Berangkat"
			var wid_cap: StringName = wid
			btn.pressed.connect(func() -> void:
				travel_to_waypoint(wid_cap)
			)
		else:
			btn.text = "Terkunci"
			btn.disabled = true
		hb.add_child(btn)


func travel_to_waypoint(wp_id: StringName) -> bool:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if not dm or not dm.is_waypoint_discovered(wp_id):
		_play_sfx(&"door_locked")
		return false

	var info: Dictionary = dm.get_waypoint_info(wp_id)
	if info.is_empty():
		return false

	var target_scene: String = String(info["scene_path"])
	var target_spawn: StringName = info["spawn_id"] as StringName
	var title_str: String = String(info["title"])
	var world := _resolve_world()
	var pl := _resolve_player()

	_play_sfx(&"door_open")
	travel_executed.emit(wp_id)

	# Same-scene instant bus drop-off (e.g., Kampus Gerbang <-> Kampus Rektorat!)
	if world and world.scene_file_path == target_scene and pl:
		var sp_node := world.get_node_or_null("SpawnPoints")
		var target_marker: Marker2D = null
		if sp_node:
			for ch in sp_node.get_children():
				if ch is Marker2D and ch.name.to_lower() == String(target_spawn).to_lower():
					target_marker = ch as Marker2D
					break
		close_fast_travel()
		if target_marker:
			pl.global_position = target_marker.global_position
			if pl.velocity_component:
				pl.velocity_component.stop()
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("Bus Kampus: Tiba di %s!" % title_str, pl.global_position + Vector2(0.0, -26.0), Color(0.56, 0.94, 1.0))
		return true

	# Cross-scene transition with full session state persistence
	if dm.has_method("capture_session_state"):
		dm.capture_session_state(world)
	close_fast_travel()
	var sm := get_node_or_null("/root/SceneManager")
	if sm and sm.has_method("change_scene_with_spawn"):
		sm.change_scene_with_spawn(target_scene, target_spawn)
		return true
	return false


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		_play_sfx(&"ui_click")
		close_fast_travel()
		get_viewport().set_input_as_handled()


func _play_sfx(sfx_id: StringName) -> void:
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(sfx_id, 0.04)


func _resolve_player() -> Player:
	if _target_player and is_instance_valid(_target_player):
		return _target_player
	if not is_inside_tree():
		return null
	var players := get_tree().get_nodes_in_group(&"player")
	if not players.is_empty():
		return players[0] as Player
	return null


func _resolve_world() -> WorldBase:
	var n: Node = get_parent()
	while n:
		if n is WorldBase:
			return n as WorldBase
		n = n.get_parent()
	return null
