class_name FullMapOverlay
extends CanvasLayer

## FullMapOverlay.gd
## Interactive Full Map modal opened/closed with [M] (and closed with [ESC]).
## Renders a large zoomed vibrant view of the active zone using MinimapWidget
## with crisp building/zone nameplates, pulsing player locator, live coordinates,
## and a compact color legend while cleanly locking gameplay input.

signal map_opened
signal map_closed

static var instance: FullMapOverlay = null

var target_world: Node2D = null
var target_player: Player = null
var zone_title: String = "Peta Wilayah"

var map_widget: MinimapWidget = null
var _title_label: Label = null
var _coords_label: Label = null
var _tip_label: Label = null
var _close_btn: Button = null
var _font_bold: Font = null
var _font_cmp: Font = null


static func is_any_open() -> bool:
	return instance != null and is_instance_valid(instance) and instance.visible


func _enter_tree() -> void:
	instance = self
	add_to_group(&"full_map_ui")


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	layer = 25
	visible = false
	_font_bold = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	_font_cmp = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	_build_ui()


func _build_ui() -> void:
	var theme_res := load("res://resources/ui/untidar_theme.tres") as Theme

	# Full-screen click-blocking dark translucent backdrop
	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.05, 0.10, 0.76)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	# Centered RPG Map Modal Frame (584x316 inside 640x360)
	var frame := PanelContainer.new()
	frame.name = "MapFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	if theme_res:
		frame.theme = theme_res
	frame.anchor_left = 0.5
	frame.anchor_right = 0.5
	frame.anchor_top = 0.5
	frame.anchor_bottom = 0.5
	frame.offset_left = -292.0
	frame.offset_right = 292.0
	frame.offset_top = -158.0
	frame.offset_bottom = 158.0

	var frame_sb := StyleBoxFlat.new()
	frame_sb.bg_color = Color(0.07, 0.10, 0.17, 0.97)
	frame_sb.border_color = Color(0.90, 0.76, 0.36, 0.96)
	frame_sb.set_border_width_all(2)
	frame_sb.content_margin_left = 10.0
	frame_sb.content_margin_right = 10.0
	frame_sb.content_margin_top = 8.0
	frame_sb.content_margin_bottom = 8.0
	frame.add_theme_stylebox_override("panel", frame_sb)
	backdrop.add_child(frame)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 6)
	frame.add_child(root_vbox)

	# --- HEADER ROW ---
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root_vbox.add_child(header)

	_title_label = Label.new()
	_title_label.name = "MapTitleLabel"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_title_label.add_theme_font_override("font", _font_bold)
	_title_label.add_theme_font_size_override("font_size", 10)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	_title_label.text = "PETA WILAYAH"
	header.add_child(_title_label)

	_close_btn = Button.new()
	_close_btn.name = "CloseMapButton"
	_close_btn.text = "Tutup [M/ESC]"
	_close_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_close_btn.add_theme_font_override("font", _font_cmp)
	_close_btn.add_theme_font_size_override("font_size", 8)
	_close_btn.custom_minimum_size = Vector2(88.0, 20.0)
	_close_btn.pressed.connect(close_map)
	header.add_child(_close_btn)

	# --- BODY ROW (LARGE ZOOMED MAP + COMPACT LEGEND SIDEBAR) ---
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	root_vbox.add_child(body)

	var map_border := PanelContainer.new()
	map_border.name = "MapCanvasBorder"
	map_border.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_border.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var mb_sb := StyleBoxFlat.new()
	mb_sb.bg_color = Color(0.04, 0.06, 0.10, 1.0)
	mb_sb.border_color = Color(0.56, 0.66, 0.84, 0.85)
	mb_sb.set_border_width_all(1)
	mb_sb.content_margin_left = 2.0
	mb_sb.content_margin_right = 2.0
	mb_sb.content_margin_top = 2.0
	mb_sb.content_margin_bottom = 2.0
	map_border.add_theme_stylebox_override("panel", mb_sb)
	body.add_child(map_border)

	map_widget = MinimapWidget.new()
	map_widget.name = "FullMapWidget"
	map_widget.custom_minimum_size = Vector2(382.0, 260.0)
	map_widget.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_widget.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_widget.show_landmark_labels = true
	map_widget.blink_player = true
	map_widget.marker_scale = 1.45
	map_widget.border_color = Color(0.32, 0.42, 0.60, 0.85)
	map_border.add_child(map_widget)

	# Right Sidebar: Coordinates + Color Legend + Tips
	var sidebar := PanelContainer.new()
	sidebar.name = "LegendSidebar"
	sidebar.custom_minimum_size = Vector2(166.0, 0.0)
	sidebar.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sb_style := StyleBoxFlat.new()
	sb_style.bg_color = Color(0.05, 0.08, 0.14, 0.94)
	sb_style.border_color = Color(0.36, 0.48, 0.68, 0.85)
	sb_style.set_border_width_all(1)
	sb_style.content_margin_left = 8.0
	sb_style.content_margin_right = 8.0
	sb_style.content_margin_top = 7.0
	sb_style.content_margin_bottom = 7.0
	sidebar.add_theme_stylebox_override("panel", sb_style)
	body.add_child(sidebar)

	var side_vbox := VBoxContainer.new()
	side_vbox.add_theme_constant_override("separation", 5)
	sidebar.add_child(side_vbox)

	var leg_title := Label.new()
	leg_title.text = "LEGENDA PETA"
	leg_title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		leg_title.add_theme_font_override("font", _font_bold)
	leg_title.add_theme_font_size_override("font_size", 8)
	leg_title.add_theme_color_override("font_color", Color(0.98, 0.88, 0.44))
	side_vbox.add_child(leg_title)

	var legend_items := [
		[Color(0.20, 0.96, 1.0), "Posisi Kamu (Berkedip)"],
		[Color(1.0, 0.86, 0.32), "Pintu / Jalan Keluar"],
		[Color(0.88, 0.36, 1.0), "Gerbang Dungeon / Rift"],
		[Color(0.32, 0.98, 0.48), "NPC / Quest (Halo Emas)"],
		[Color(0.98, 0.24, 0.26), "Musuh Biasa"],
		[Color(1.0, 0.42, 0.12), "Mini-Boss / Boss / MVP"],
		[Color(0.32, 0.92, 1.0), "Warp Portal Antar-Field"],
		[Color(1.0, 0.88, 0.22), "Peti Harta Belum Dibuka"],
		[Color(0.24, 0.98, 0.88), "Shrine / Api Unggun (+)"],
		[Color(0.76, 0.42, 0.98), "Kristal Saklar Labirin"],
	]
	for entry in legend_items:
		side_vbox.add_child(_make_legend_row(entry[0], entry[1]))

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0.0, 1.0)
	div.color = Color(0.34, 0.46, 0.66, 0.65)
	side_vbox.add_child(div)

	_coords_label = Label.new()
	_coords_label.name = "PlayerCoordsLabel"
	_coords_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_coords_label.add_theme_font_override("font", _font_cmp)
	_coords_label.add_theme_font_size_override("font_size", 8)
	_coords_label.add_theme_color_override("font_color", Color(0.78, 0.92, 1.0))
	_coords_label.text = "Posisi: (0, 0)"
	side_vbox.add_child(_coords_label)

	_tip_label = Label.new()
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_tip_label.add_theme_font_override("font", _font_cmp)
	_tip_label.add_theme_font_size_override("font_size", 8)
	_tip_label.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88))
	_tip_label.text = "Tips: Gerbang Dungeon berada di sisi Timur Laut (kanan-atas) Kampus Tuguran."
	side_vbox.add_child(_tip_label)


func _make_legend_row(swatch_color: Color, label_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var box := ColorRect.new()
	box.custom_minimum_size = Vector2(8.0, 8.0)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.color = swatch_color
	row.add_child(box)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		lbl.add_theme_font_override("font", _font_cmp)
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Color(0.92, 0.95, 1.0))
	row.add_child(lbl)
	return row


func bind_world(world: Node2D, player: Player, bounds: Rect2, title: String) -> void:
	target_world = world
	target_player = player
	zone_title = title if not title.is_empty() else "Peta Wilayah"
	if _title_label:
		_title_label.text = "PETA WILAYAH — %s" % zone_title.to_upper()
	if _tip_label:
		var low_t: String = zone_title.to_lower()
		if low_t.contains("dungeon") or low_t.contains("labirin"):
			_tip_label.text = "Tips: Aktifkan Kristal ungu ([E]/pedang/[R] Arcane Bolt) untuk membuka Gerbang Besi."
		elif low_t.contains("greenwind") or low_t.contains("moonshade") or low_t.contains("sunscorch"):
			_tip_label.text = "Tips RO Field: [X] Duduk istirahat regen cepat! Kunjungi Pos Kafra untuk Heal/Storage/Warp & buru Field MVP emas!"
		elif low_t.contains("rektorat") or low_t.contains("perpus") or low_t.contains("gku"):
			_tip_label.text = "Tips: Periksa Papan Guild / Bestiary & peti harta, lalu keluar lewat pintu selatan."
		else:
			_tip_label.text = "Tips: Gerbang Dungeon di Timur Laut; jalan ke Lembah Tidar & Greenwind Plains di Tenggara!"
	if map_widget:
		map_widget.target_world = world
		map_widget.target_player = player
		map_widget.world_bounds = bounds
		map_widget.invalidate_static_cache()


func open_map() -> void:
	if visible:
		return
	visible = true
	if map_widget:
		map_widget.invalidate_static_cache()
	var pl := _resolve_player()
	if pl:
		pl.lock_gameplay_input(true)
	_refresh_coords()
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"ui_confirm", 0.04)
	map_opened.emit()


func close_map() -> void:
	if not visible:
		return
	visible = false
	var pl := _resolve_player()
	if pl:
		pl.unlock_gameplay_input(0.14)
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"ui_cancel", 0.04)
	map_closed.emit()


func toggle_map() -> void:
	if visible:
		close_map()
	else:
		open_map()


func _process(_delta: float) -> void:
	if visible:
		_refresh_coords()


func _refresh_coords() -> void:
	if not _coords_label:
		return
	var pl := _resolve_player()
	if pl:
		var tx: int = int(floor(pl.global_position.x / 16.0))
		var ty: int = int(floor(pl.global_position.y / 16.0))
		_coords_label.text = "Posisi Kamu: Tile (%d, %d)" % [tx, ty]


func _resolve_player() -> Player:
	if target_player and is_instance_valid(target_player):
		return target_player
	if is_inside_tree():
		var players := get_tree().get_nodes_in_group(&"player")
		if not players.is_empty():
			target_player = players[0] as Player
			return target_player
	return null


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("map") or event.is_action_pressed("pause"):
		close_map()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey:
		var kev := event as InputEventKey
		if kev.pressed and not kev.echo and (kev.keycode == KEY_ESCAPE or kev.keycode == KEY_M):
			close_map()
			get_viewport().set_input_as_handled()
