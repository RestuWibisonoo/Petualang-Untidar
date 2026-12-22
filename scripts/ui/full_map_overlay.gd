class_name FullMapOverlay
extends CanvasLayer

## FullMapOverlay.gd
## Interactive Full Map & RO Classic World Atlas modal opened/closed with [M] (and closed with [ESC]).
## Tab 0 ("Peta Zona"): Large zoomed vibrant view of the active zone using MinimapWidget.
## Tab 1 ("Atlas Dunia"): Interactive 10-zone RO World Atlas graph showing all interconnected regions,
## level ranges, MVP crowns, pulsing current-location highlight, and one-click "Warp ke Sini" fast travel!

signal map_opened
signal map_closed
signal tab_changed(tab_index: int)
signal atlas_warp_requested(waypoint_id: StringName)

static var instance: FullMapOverlay = null

const ATLAS_ZONES: Array[Dictionary] = [
	{
		"id": &"dungeon_frontier",
		"name": "Zona Dungeon",
		"level": "Lv.3-6",
		"pos": Vector2(120.0, 26.0),
		"color": Color(0.56, 0.36, 0.86),
		"mvp": "",
		"waypoint_id": &"dungeon_frontier",
		"scene_matches": ["dungeon_frontier"],
		"desc": "Pos Ekspedisi Guild & Gerbang Rift menuju Labirin bawah tanah.",
	},
	{
		"id": &"dungeon_room",
		"name": "Labirin Gorgon",
		"level": "Lv.5-10",
		"pos": Vector2(236.0, 26.0),
		"color": Color(0.76, 0.28, 0.46),
		"mvp": "Boss Gorgon",
		"waypoint_id": &"",
		"scene_matches": ["dungeon_floor_1", "dungeon_floor_2", "dungeon_room"],
		"desc": "Labirin 2 Lantai + Ruang Boss Gorgon & Altar Rematch.",
	},
	{
		"id": &"arena_dojo",
		"name": "Dojo & Arena",
		"level": "Lv.1-6",
		"pos": Vector2(10.0, 26.0),
		"color": Color(0.84, 0.56, 0.24),
		"mvp": "",
		"waypoint_id": &"campus_gate",
		"scene_matches": ["training_arena", "combat_arena"],
		"desc": "Arena Latihan Dummy & Tantangan 3 Gelombang berulang.",
	},
	{
		"id": &"campus_tuguran",
		"name": "Kampus Tuguran",
		"level": "Hub",
		"pos": Vector2(10.0, 114.0),
		"color": Color(0.28, 0.62, 0.94),
		"mvp": "",
		"waypoint_id": &"campus_gate",
		"scene_matches": ["campus_tuguran", "rektorat_guild_interior", "gku_interior", "perpustakaan_interior", "kantin_interior", "bank_interior", "masjid_interior"],
		"desc": "Pusat Kampus UNTIDAR: Guild, Kantin, Bank, Bengkel FT & Pos Kafra.",
	},
	{
		"id": &"untidar_wilds",
		"name": "Lembah Tidar",
		"level": "Lv.2-6",
		"pos": Vector2(10.0, 200.0),
		"color": Color(0.32, 0.72, 0.36),
		"mvp": "",
		"waypoint_id": &"untidar_wilds",
		"scene_matches": ["untidar_wilds"],
		"desc": "Open World pengantar di tenggara kampus dengan Warp Portal ke Medan RO.",
	},
	{
		"id": &"field_greenwind_plains",
		"name": "Greenwind Plains",
		"level": "Lv.1-5",
		"pos": Vector2(124.0, 200.0),
		"color": Color(0.34, 0.80, 0.42),
		"mvp": "King Poring",
		"waypoint_id": &"field_greenwind_plains",
		"scene_matches": ["field_greenwind_plains"],
		"desc": "Padang rumput luas 96x64, Pos Kafra, kincir angin & MVP King Poring.",
	},
	{
		"id": &"field_moonshade_forest",
		"name": "Moonshade Forest",
		"level": "Lv.5-10",
		"pos": Vector2(124.0, 114.0),
		"color": Color(0.24, 0.70, 0.58),
		"mvp": "Moonlight Fox",
		"waypoint_id": &"field_moonshade_forest",
		"scene_matches": ["field_moonshade_forest"],
		"desc": "Hutan rimba bambu, serigala Pack-Assist, Pos Kafra & MVP Moonlight Fox.",
	},
	{
		"id": &"ro_dungeon_payon_crypt",
		"name": "Moonshade Crypt",
		"level": "Lv.8-15",
		"pos": Vector2(256.0, 114.0),
		"color": Color(0.46, 0.48, 0.88),
		"mvp": "Empress Kitsune",
		"waypoint_id": &"ro_dungeon_payon_crypt",
		"scene_matches": ["ro_dungeon_payon_crypt"],
		"desc": "RO Field Dungeon roh & undead: drop Oridecon/Elunium & MVP Empress Kitsune!",
	},
	{
		"id": &"field_sunscorch_ruins",
		"name": "Sunscorch Ruins",
		"level": "Lv.9-15",
		"pos": Vector2(256.0, 200.0),
		"color": Color(0.92, 0.68, 0.28),
		"mvp": "Pharaoh Guardian",
		"waypoint_id": &"field_sunscorch_ruins",
		"scene_matches": ["field_sunscorch_ruins"],
		"desc": "Gurun reruntuhan emas, Oasis, Pos Kafra & MVP Pharaoh Guardian.",
	},
	{
		"id": &"ro_dungeon_pyramid_vault",
		"name": "Sunscorch Pyramid",
		"level": "Lv.13-20",
		"pos": Vector2(256.0, 158.0),
		"color": Color(0.96, 0.48, 0.24),
		"mvp": "Sovereign Osiris",
		"waypoint_id": &"ro_dungeon_pyramid_vault",
		"scene_matches": ["ro_dungeon_pyramid_vault"],
		"desc": "Endgame RO Dungeon piramida: Oridecon/Elunium & Endgame MVP Sovereign Osiris!",
	},
	{
		"id": &"endless_tower",
		"name": "Endless Spire",
		"level": "10F MVP",
		"pos": Vector2(256.0, 68.0),
		"color": Color(1.0, 0.86, 0.34),
		"mvp": "Valkyrie Sovereign",
		"waypoint_id": &"endless_tower",
		"scene_matches": ["endless_tower"],
		"desc": "Menara Endgame 10 Lantai! Boss tiap F3/F6/F9 & Final MVP Valkyrie Sovereign di F10!",
	},
]

const ATLAS_LINKS: Array[Array] = [
	[&"campus_tuguran", &"arena_dojo"],
	[&"campus_tuguran", &"dungeon_frontier"],
	[&"dungeon_frontier", &"dungeon_room"],
	[&"dungeon_frontier", &"endless_tower"],
	[&"campus_tuguran", &"untidar_wilds"],
	[&"untidar_wilds", &"field_greenwind_plains"],
	[&"field_greenwind_plains", &"field_moonshade_forest"],
	[&"field_greenwind_plains", &"field_sunscorch_ruins"],
	[&"field_moonshade_forest", &"field_sunscorch_ruins"],
	[&"field_moonshade_forest", &"ro_dungeon_payon_crypt"],
	[&"field_sunscorch_ruins", &"ro_dungeon_pyramid_vault"],
]

var target_world: Node2D = null
var target_player: Player = null
var zone_title: String = "Peta Wilayah"

var map_widget: MinimapWidget = null
var _title_label: Label = null
var _coords_label: Label = null
var _tip_label: Label = null
var _close_btn: Button = null
var _tab_zone_btn: Button = null
var _tab_atlas_btn: Button = null
var _active_tab: int = 0 # 0 = Peta Zona, 1 = Atlas Dunia

var _zone_legend_box: VBoxContainer = null
var _atlas_canvas: Control = null
var _atlas_lines_host: Control = null
var _atlas_info_box: VBoxContainer = null
var _atlas_zone_name_lbl: Label = null
var _atlas_zone_meta_lbl: Label = null
var _atlas_zone_desc_lbl: Label = null
var _atlas_warp_btn: Button = null
var _atlas_status_lbl: Label = null
var _atlas_buttons: Dictionary = {} # StringName -> Button
var _selected_atlas_zone_id: StringName = &"campus_tuguran"
var _current_atlas_zone_id: StringName = &"campus_tuguran"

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

	var backdrop := ColorRect.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.03, 0.05, 0.10, 0.78)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var frame := PanelContainer.new()
	frame.name = "MapFrame"
	frame.mouse_filter = Control.MOUSE_FILTER_STOP
	if theme_res:
		frame.theme = theme_res
	frame.anchor_left = 0.5
	frame.anchor_right = 0.5
	frame.anchor_top = 0.5
	frame.anchor_bottom = 0.5
	frame.offset_left = -296.0
	frame.offset_right = 296.0
	frame.offset_top = -160.0
	frame.offset_bottom = 160.0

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

	# --- HEADER ROW WITH TAB SWITCHER ---
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root_vbox.add_child(header)

	_title_label = Label.new()
	_title_label.name = "MapTitleLabel"
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.clip_text = true
	_title_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_title_label.add_theme_font_override("font", _font_bold)
	_title_label.add_theme_font_size_override("font_size", 9)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	_title_label.text = "PETA WILAYAH"
	header.add_child(_title_label)

	_tab_zone_btn = _make_header_tab("Peta Zona", 0)
	header.add_child(_tab_zone_btn)
	_tab_atlas_btn = _make_header_tab("Atlas Dunia", 1)
	header.add_child(_tab_atlas_btn)

	_close_btn = Button.new()
	_close_btn.name = "CloseMapButton"
	_close_btn.text = "Tutup [M/ESC]"
	_close_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_close_btn.add_theme_font_override("font", _font_cmp)
	_close_btn.add_theme_font_size_override("font_size", 8)
	_close_btn.custom_minimum_size = Vector2(82.0, 20.0)
	_close_btn.pressed.connect(close_map)
	header.add_child(_close_btn)

	# --- BODY ROW (MAP/ATLAS CANVAS + RIGHT SIDEBAR) ---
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

	var canvas_stack := Control.new()
	canvas_stack.name = "CanvasStack"
	canvas_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas_stack.custom_minimum_size = Vector2(382.0, 260.0)
	map_border.add_child(canvas_stack)

	# Tab 0: Zoomed Zone Minimap
	map_widget = MinimapWidget.new()
	map_widget.name = "FullMapWidget"
	map_widget.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_widget.show_landmark_labels = true
	map_widget.blink_player = true
	map_widget.marker_scale = 1.45
	map_widget.border_color = Color(0.32, 0.42, 0.60, 0.85)
	canvas_stack.add_child(map_widget)

	# Tab 1: Interactive 10-Zone RO Classic World Atlas
	_atlas_canvas = Control.new()
	_atlas_canvas.name = "WorldAtlasCanvas"
	_atlas_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_atlas_canvas.visible = false
	canvas_stack.add_child(_atlas_canvas)
	_build_world_atlas_canvas()

	# Right Sidebar
	var sidebar := PanelContainer.new()
	sidebar.name = "LegendSidebar"
	sidebar.custom_minimum_size = Vector2(174.0, 0.0)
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

	var side_root := Control.new()
	side_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	side_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar.add_child(side_root)

	# Sidebar Tab 0: Zone Legend
	_zone_legend_box = VBoxContainer.new()
	_zone_legend_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_zone_legend_box.add_theme_constant_override("separation", 5)
	side_root.add_child(_zone_legend_box)
	_build_zone_legend_sidebar()

	# Sidebar Tab 1: Atlas Inspector & Direct Warp
	_atlas_info_box = VBoxContainer.new()
	_atlas_info_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	_atlas_info_box.add_theme_constant_override("separation", 6)
	_atlas_info_box.visible = false
	side_root.add_child(_atlas_info_box)
	_build_atlas_sidebar()

	_update_tab_styles()


func _make_header_tab(txt: String, idx: int) -> Button:
	var b := Button.new()
	b.name = "TabBtn_%d" % idx
	b.text = txt
	b.custom_minimum_size = Vector2(74.0, 20.0)
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		b.add_theme_font_override("font", _font_bold)
	b.add_theme_font_size_override("font_size", 8)
	b.pressed.connect(func() -> void:
		switch_tab(idx)
	)
	return b


func _build_zone_legend_sidebar() -> void:
	var leg_title := Label.new()
	leg_title.text = "LEGENDA PETA"
	leg_title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		leg_title.add_theme_font_override("font", _font_bold)
	leg_title.add_theme_font_size_override("font_size", 8)
	leg_title.add_theme_color_override("font_color", Color(0.98, 0.88, 0.44))
	_zone_legend_box.add_child(leg_title)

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
		_zone_legend_box.add_child(_make_legend_row(entry[0], entry[1]))

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0.0, 1.0)
	div.color = Color(0.34, 0.46, 0.66, 0.65)
	_zone_legend_box.add_child(div)

	_coords_label = Label.new()
	_coords_label.name = "PlayerCoordsLabel"
	_coords_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_coords_label.add_theme_font_override("font", _font_cmp)
	_coords_label.add_theme_font_size_override("font_size", 8)
	_coords_label.add_theme_color_override("font_color", Color(0.78, 0.92, 1.0))
	_coords_label.text = "Posisi: (0, 0)"
	_zone_legend_box.add_child(_coords_label)

	_tip_label = Label.new()
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_tip_label.add_theme_font_override("font", _font_cmp)
	_tip_label.add_theme_font_size_override("font_size", 8)
	_tip_label.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88))
	_tip_label.text = "Tips: Gerbang Dungeon di Timur Laut; jalan ke Lembah Tidar & Medan RO di Tenggara!"
	_zone_legend_box.add_child(_tip_label)


func _build_world_atlas_canvas() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.08, 0.14, 1.0)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atlas_canvas.add_child(bg)

	# Connector lines layer (using Line2D behind zone nodes)
	_atlas_lines_host = Control.new()
	_atlas_lines_host.name = "AtlasConnectors"
	_atlas_lines_host.set_anchors_preset(Control.PRESET_FULL_RECT)
	_atlas_lines_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_atlas_canvas.add_child(_atlas_lines_host)

	var zone_centers: Dictionary = {}
	var node_w: float = 104.0
	var node_h: float = 34.0
	for z in ATLAS_ZONES:
		var zid: StringName = z["id"] as StringName
		var zpos: Vector2 = z["pos"] as Vector2
		zone_centers[zid] = zpos + Vector2(node_w * 0.5, node_h * 0.5)

	for link in ATLAS_LINKS:
		var a_id: StringName = link[0] as StringName
		var b_id: StringName = link[1] as StringName
		if zone_centers.has(a_id) and zone_centers.has(b_id):
			var line := Line2D.new()
			line.points = PackedVector2Array([zone_centers[a_id] as Vector2, zone_centers[b_id] as Vector2])
			line.width = 2.0
			line.default_color = Color(0.42, 0.72, 0.94, 0.65)
			_atlas_lines_host.add_child(line)

	# 10 Clickable Zone Nodes
	_atlas_buttons.clear()
	for z in ATLAS_ZONES:
		var zid: StringName = z["id"] as StringName
		var zpos: Vector2 = z["pos"] as Vector2
		var mvp_str: String = String(z["mvp"])
		var crown: String = "★ " if not mvp_str.is_empty() else ""
		var btn := Button.new()
		btn.name = "AtlasNode_%s" % String(zid)
		btn.position = zpos
		btn.size = Vector2(node_w, node_h)
		btn.text = "%s%s\n%s" % [crown, String(z["name"]), String(z["level"])]
		btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if _font_cmp:
			btn.add_theme_font_override("font", _font_cmp)
		btn.add_theme_font_size_override("font_size", 8)
		var zid_cap := zid
		btn.pressed.connect(func() -> void:
			select_atlas_zone(zid_cap)
		)
		_atlas_canvas.add_child(btn)
		_atlas_buttons[zid] = btn


func _build_atlas_sidebar() -> void:
	var hdr := Label.new()
	hdr.text = "ATLAS DUNIA (10 ZONA)"
	hdr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		hdr.add_theme_font_override("font", _font_bold)
	hdr.add_theme_font_size_override("font_size", 8)
	hdr.add_theme_color_override("font_color", Color(0.54, 0.94, 1.0))
	_atlas_info_box.add_child(hdr)

	_atlas_zone_name_lbl = Label.new()
	_atlas_zone_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_atlas_zone_name_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_atlas_zone_name_lbl.add_theme_font_override("font", _font_bold)
	_atlas_zone_name_lbl.add_theme_font_size_override("font_size", 9)
	_atlas_zone_name_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.48))
	_atlas_info_box.add_child(_atlas_zone_name_lbl)

	_atlas_zone_meta_lbl = Label.new()
	_atlas_zone_meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_atlas_zone_meta_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_atlas_zone_meta_lbl.add_theme_font_override("font", _font_cmp)
	_atlas_zone_meta_lbl.add_theme_font_size_override("font_size", 8)
	_atlas_zone_meta_lbl.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0))
	_atlas_info_box.add_child(_atlas_zone_meta_lbl)

	_atlas_zone_desc_lbl = Label.new()
	_atlas_zone_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_atlas_zone_desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_atlas_zone_desc_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_atlas_zone_desc_lbl.add_theme_font_override("font", _font_cmp)
	_atlas_zone_desc_lbl.add_theme_font_size_override("font_size", 8)
	_atlas_zone_desc_lbl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98))
	_atlas_info_box.add_child(_atlas_zone_desc_lbl)

	_atlas_warp_btn = Button.new()
	_atlas_warp_btn.name = "AtlasWarpButton"
	_atlas_warp_btn.text = "Warp ke Sini"
	_atlas_warp_btn.custom_minimum_size = Vector2(0.0, 26.0)
	_atlas_warp_btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_bold:
		_atlas_warp_btn.add_theme_font_override("font", _font_bold)
	_atlas_warp_btn.add_theme_font_size_override("font_size", 8)
	_atlas_warp_btn.pressed.connect(_on_atlas_warp_pressed)
	_atlas_info_box.add_child(_atlas_warp_btn)

	_atlas_status_lbl = Label.new()
	_atlas_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_atlas_status_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _font_cmp:
		_atlas_status_lbl.add_theme_font_override("font", _font_cmp)
	_atlas_status_lbl.add_theme_font_size_override("font_size", 8)
	_atlas_status_lbl.add_theme_color_override("font_color", Color(0.70, 0.80, 0.92))
	_atlas_status_lbl.text = "★ = Zona Boss / MVP\nKlik zona lalu Warp!"
	_atlas_info_box.add_child(_atlas_status_lbl)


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


func get_active_tab() -> int:
	return _active_tab


func get_atlas_zone_count() -> int:
	return ATLAS_ZONES.size()


func get_atlas_zone_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for z in ATLAS_ZONES:
		ids.append(z["id"] as StringName)
	return ids


func switch_tab(tab_idx: int) -> void:
	_active_tab = clampi(tab_idx, 0, 1)
	if map_widget:
		map_widget.visible = (_active_tab == 0)
	if _atlas_canvas:
		_atlas_canvas.visible = (_active_tab == 1)
	if _zone_legend_box:
		_zone_legend_box.visible = (_active_tab == 0)
	if _atlas_info_box:
		_atlas_info_box.visible = (_active_tab == 1)
	_update_tab_styles()
	if _active_tab == 1:
		_refresh_atlas_view()
	tab_changed.emit(_active_tab)


func _update_tab_styles() -> void:
	for pair in [[_tab_zone_btn, _active_tab == 0], [_tab_atlas_btn, _active_tab == 1]]:
		var b := pair[0] as Button
		var active: bool = bool(pair[1])
		if not b:
			continue
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.18, 0.34, 0.56, 1.0) if active else Color(0.09, 0.12, 0.20, 1.0)
		sb.border_color = Color(0.96, 0.82, 0.36, 1.0) if active else Color(0.32, 0.42, 0.58, 0.85)
		sb.set_border_width_all(2 if active else 1)
		sb.set_corner_radius_all(2)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("focus", sb)


func _get_atlas_zone_def(zid: StringName) -> Dictionary:
	for z in ATLAS_ZONES:
		if z["id"] == zid:
			return z
	return {}


func select_atlas_zone(zone_id: StringName) -> void:
	var z := _get_atlas_zone_def(zone_id)
	if z.is_empty():
		return
	_selected_atlas_zone_id = zone_id
	_refresh_atlas_view()


func _refresh_atlas_view() -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.008)

	for z in ATLAS_ZONES:
		var zid: StringName = z["id"] as StringName
		var btn: Button = _atlas_buttons.get(zid, null) as Button
		if not btn:
			continue
		var wp_id: StringName = z["waypoint_id"] as StringName
		var unlocked: bool = (wp_id == &"") or (dm != null and dm.has_method("is_waypoint_discovered") and dm.is_waypoint_discovered(wp_id))
		var is_cur: bool = (zid == _current_atlas_zone_id)
		var is_sel: bool = (zid == _selected_atlas_zone_id)
		var bcol: Color = z["color"] as Color

		var sb := StyleBoxFlat.new()
		sb.bg_color = bcol.darkened(0.45) if unlocked else Color(0.11, 0.13, 0.18, 0.92)
		if is_cur:
			sb.border_color = Color(0.32, 0.96, 1.0).lerp(Color(1.0, 0.92, 0.36), pulse)
			sb.set_border_width_all(2)
		elif is_sel:
			sb.border_color = Color(1.0, 0.88, 0.36, 1.0)
			sb.set_border_width_all(2)
		else:
			sb.border_color = bcol.lightened(0.15) if unlocked else Color(0.28, 0.32, 0.42, 0.85)
			sb.set_border_width_all(1)
		sb.set_corner_radius_all(3)
		btn.add_theme_stylebox_override("normal", sb)
		var sbh := sb.duplicate() as StyleBoxFlat
		sbh.bg_color = sb.bg_color.lightened(0.14)
		btn.add_theme_stylebox_override("hover", sbh)
		btn.add_theme_stylebox_override("focus", sbh)
		btn.add_theme_color_override("font_color", Color(1.0, 0.98, 0.86) if unlocked else Color(0.62, 0.66, 0.74))

	var sel := _get_atlas_zone_def(_selected_atlas_zone_id)
	if sel.is_empty():
		return
	var is_here: bool = (_selected_atlas_zone_id == _current_atlas_zone_id)
	if _atlas_zone_name_lbl:
		_atlas_zone_name_lbl.text = String(sel["name"]) + (" [KAMU DI SINI]" if is_here else "")
	if _atlas_zone_meta_lbl:
		var mvp_s: String = String(sel["mvp"])
		_atlas_zone_meta_lbl.text = "Level: %s%s" % [String(sel["level"]), (" | ★ MVP: " + mvp_s) if not mvp_s.is_empty() else ""]
	if _atlas_zone_desc_lbl:
		_atlas_zone_desc_lbl.text = String(sel["desc"])

	if _atlas_warp_btn:
		var wp_id: StringName = sel["waypoint_id"] as StringName
		if wp_id == &"":
			_atlas_warp_btn.text = "Masuk Lewat Portal"
			_atlas_warp_btn.disabled = true
		elif is_here:
			_atlas_warp_btn.text = "Lokasi Saat Ini"
			_atlas_warp_btn.disabled = true
		elif dm and dm.has_method("is_waypoint_discovered") and dm.is_waypoint_discovered(wp_id):
			_atlas_warp_btn.text = "Warp ke Sini"
			_atlas_warp_btn.disabled = false
		else:
			_atlas_warp_btn.text = "Belum Ditemukan"
			_atlas_warp_btn.disabled = true


func _on_atlas_warp_pressed() -> void:
	var sel := _get_atlas_zone_def(_selected_atlas_zone_id)
	if sel.is_empty():
		return
	var wp_id: StringName = sel["waypoint_id"] as StringName
	if wp_id == &"":
		return
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if not dm or not dm.has_method("is_waypoint_discovered") or not dm.is_waypoint_discovered(wp_id):
		return
	var info: Dictionary = dm.get_waypoint_info(wp_id)
	if info.is_empty():
		return

	if dm.has_method("capture_session_from_world") and target_world is WorldBase:
		dm.capture_session_from_world(target_world as WorldBase)
	atlas_warp_requested.emit(wp_id)
	close_map()
	var sm := get_node_or_null("/root/SceneManager") if is_inside_tree() else null
	if sm and sm.has_method("transition_to_scene"):
		sm.transition_to_scene(String(info["scene_path"]), info["spawn_id"] as StringName)


func _detect_current_atlas_zone(world: Node2D) -> StringName:
	if not world:
		return &"campus_tuguran"
	var base: String = world.scene_file_path.get_file().get_basename().to_lower() if not world.scene_file_path.is_empty() else world.name.to_snake_case()
	for z in ATLAS_ZONES:
		var matches: Array = z["scene_matches"]
		if base in matches:
			return z["id"] as StringName
	return &"campus_tuguran"


func bind_world(world: Node2D, player: Player, bounds: Rect2, title: String) -> void:
	target_world = world
	target_player = player
	zone_title = title if not title.is_empty() else "Peta Wilayah"
	_current_atlas_zone_id = _detect_current_atlas_zone(world)
	_selected_atlas_zone_id = _current_atlas_zone_id
	if _title_label:
		_title_label.text = "PETA — %s" % zone_title.to_upper()
	if _tip_label:
		var low_t: String = zone_title.to_lower()
		if low_t.contains("crypt") or low_t.contains("pyramid"):
			_tip_label.text = "Tips RO Dungeon: Bawa Elemental Converter & tekan [3] untuk Fly Wing darurat! Cek tab Atlas Dunia untuk Warp."
		elif low_t.contains("dungeon") or low_t.contains("labirin"):
			_tip_label.text = "Tips: Aktifkan Kristal ungu ([E]/pedang/[R] Arcane Bolt) untuk membuka Gerbang Besi."
		elif low_t.contains("greenwind") or low_t.contains("moonshade") or low_t.contains("sunscorch"):
			_tip_label.text = "Tips RO Field: [X] Duduk regen cepat, [3] Fly Wing! Cek tab Atlas Dunia untuk jaringan semua zona."
		elif low_t.contains("rektorat") or low_t.contains("perpus") or low_t.contains("gku"):
			_tip_label.text = "Tips: Periksa Papan Guild / Bestiary & peti harta, lalu keluar lewat pintu selatan."
		else:
			_tip_label.text = "Tips: Buka tab 'Atlas Dunia' di atas untuk melihat seluruh 10 zona & Warp instan!"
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
	if _active_tab == 1:
		_refresh_atlas_view()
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
		if _active_tab == 0:
			_refresh_coords()
		else:
			_refresh_atlas_view()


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
