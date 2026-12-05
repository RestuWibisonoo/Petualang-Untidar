extends SceneTree

## build_campus_tuguran.gd
## Builds the unified 1-map playable Kampus Tuguran UNTIDAR scene (scenes/world/campus_tuguran.tscn)
## faithfully following Blueprint v4 (1-21, unified parking yards, Taman Utara & Taman Tengah,
## connected pedestrian paths, and 12 custom Untidar pixel-art front-facing buildings).

const OUT_PATH := "res://scenes/world/campus_tuguran.tscn"
const TILESET_PATH := "res://resources/tilesets/campus_tileset.tres"
const PLAYER_SCENE := "res://scenes/player/player.tscn"
const TREE_SCENE := "res://scenes/objects/tree.tscn"
const NPC_SCENE := "res://scenes/entities/npc.tscn"
const BOARD_SCENE := "res://scenes/objects/information_board.tscn"
const CHEST_SCENE := "res://scenes/objects/treasure_chest.tscn"
const DOOR_SCENE := "res://scenes/objects/door.tscn"
const TOUCH_SCENE := "res://scenes/ui/touch_controls.tscn"
const QUEST1_RES := "res://resources/quests/quest_first_steps.tres"

# Atlas coordinates in campus_tileset.tres (source_id = 0)
const T_GRASS := Vector2i(0, 0)
const T_FLOWER := Vector2i(1, 0)
const T_ASPHALT := Vector2i(2, 0)
const T_ROAD_H := Vector2i(3, 0)
const T_ROAD_V := Vector2i(4, 0)
const T_CURB := Vector2i(5, 0)
const T_PAVING := Vector2i(6, 0)
const T_PAVING_LINE := Vector2i(7, 0)

const T_PEDESTRIAN := Vector2i(0, 1)
const T_PARK_TURF := Vector2i(1, 1)
const T_PLAZA := Vector2i(2, 1)
const T_FLOWERBED := Vector2i(3, 1)
const T_HEDGE := Vector2i(4, 1)
const T_ROUNDABOUT := Vector2i(5, 1)
const T_FENCE := Vector2i(6, 1)
const T_EMBLEM := Vector2i(7, 1)

const MAP_W_TILES := 90
const MAP_H_TILES := 76
const MAP_W_PX := MAP_W_TILES * 16.0  # 1440
const MAP_H_PX := MAP_H_TILES * 16.0  # 1216


func _init() -> void:
	_build_scene()
	quit(0)


func _fill_rect(layer: TileMapLayer, x0: int, y0: int, x1: int, y1: int, tile: Vector2i) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			layer.set_cell(Vector2i(x, y), 0, tile)


func _fill_parking(layer: TileMapLayer, x0: int, y0: int, x1: int, y1: int, warm: bool = false) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			if warm:
				layer.set_cell(Vector2i(x, y), 0, T_PLAZA)
			else:
				var is_stripe := ((y - y0) % 3 == 1 and x > x0 and x < x1)
				layer.set_cell(Vector2i(x, y), 0, T_PAVING_LINE if is_stripe else T_PAVING)


func _add_building(
	parent: Node2D,
	root: Node,
	node_name: String,
	tex_path: String,
	base_pos: Vector2,
	label_text: String,
	col_w: float = -1.0,
	col_h: float = 44.0
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = base_pos
	body.y_sort_enabled = true
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group(&"landmark", true)
	parent.add_child(body)
	body.owner = root

	var tex: Texture2D = load(tex_path) as Texture2D
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tw: float = float(tex.get_width()) if tex else 128.0
	var th: float = float(tex.get_height()) if tex else 96.0
	# Anchor bottom of building facade cleanly at local y = 0 for authentic 2.5D Y-Sort
	spr.offset = Vector2(0.0, -th * 0.5 + 4.0)
	body.add_child(spr)
	spr.owner = root

	# Footprint collider covers lower wall/foundation so Player can walk behind upper roof eaves!
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	var cw: float = col_w if col_w > 0.0 else maxf(48.0, tw - 22.0)
	shape.size = Vector2(cw, col_h)
	col.shape = shape
	col.position = Vector2(0.0, -col_h * 0.5 - 4.0)
	body.add_child(col)
	col.owner = root

	# Subtle crisp campus nameplate floating neatly at building eaves
	var lbl := Label.new()
	lbl.name = "Nameplate"
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size = Vector2(160.0, 14.0)
	lbl.position = Vector2(-80.0, -th - 10.0)
	lbl.z_index = 9
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.65, 0.95))
	lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.07, 0.14, 0.95))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	body.add_child(lbl)
	lbl.owner = root

	return body


func _add_prop(parent: Node2D, root: Node, prop_name: String, tex_path: String, pos: Vector2, off_y: float) -> void:
	var spr := Sprite2D.new()
	spr.name = prop_name
	spr.texture = load(tex_path) as Texture2D
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = pos
	spr.offset = Vector2(0.0, off_y)
	spr.y_sort_enabled = true
	parent.add_child(spr)
	spr.owner = root


func _add_info_board(parent: Node2D, root: Node, b_name: String, pos: Vector2, title: String, content: String) -> void:
	var board_scene: PackedScene = load(BOARD_SCENE)
	var b := board_scene.instantiate() as StaticBody2D
	b.name = b_name
	b.position = pos
	b.y_sort_enabled = true
	b.collision_mask = 0
	b.set("board_title", title)
	b.set("board_content", content)
	parent.add_child(b)
	b.owner = root


func _build_scene() -> void:
	var root := Node2D.new()
	root.name = "CampusTuguran"
	root.set_script(load("res://scripts/world/world_base.gd"))
	root.set("level_name", "Kampus Tuguran UNTIDAR")
	root.set("bgm_track_id", &"campus")
	root.set("map_bounds", Rect2(0.0, 0.0, MAP_W_PX, MAP_H_PX))
	root.set("clamp_camera_to_bounds", true)

	var tileset: TileSet = load(TILESET_PATH) as TileSet

	# 1. GroundLayer
	var ground := TileMapLayer.new()
	ground.name = "GroundLayer"
	ground.tile_set = tileset
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(ground)
	ground.owner = root

	# Base campus grass + natural wildflowers
	for y in range(MAP_H_TILES):
		for x in range(MAP_W_TILES):
			var is_flw: bool = ((x * 7 + y * 13) % 11 == 0)
			ground.set_cell(Vector2i(x, y), 0, T_FLOWER if is_flw else T_GRASS)

	# --- UNIFIED PARKING & COURTYARDS (Blueprint v4 final!) ---
	# 1: Unified Parkiran Utara & Halaman FKIP 1 (L-shape!)
	_fill_parking(ground, 22, 3, 36, 13, false)
	_fill_parking(ground, 37, 9, 55, 13, false)

	# 2-3: Unified Parkiran GKU + Halaman Barat + Parkir Perpus
	_fill_parking(ground, 3, 20, 14, 36, false)
	_fill_parking(ground, 3, 37, 22, 42, false)
	_fill_parking(ground, 3, 43, 10, 52, false)

	# 4: Unified Parkir Teknik + Halaman antara Teknik 1 & 2 (L-shape!)
	_fill_parking(ground, 63, 19, 71, 34, false)
	_fill_parking(ground, 63, 35, 85, 40, false)

	# 5: Parkiran / Halaman Tenggara
	_fill_parking(ground, 63, 54, 85, 59, false)

	# 19: Parkiran Utama (Menaruh Kendaraan — warm plaza)
	_fill_parking(ground, 42, 35, 56, 40, true)

	# 20: Unified Parkir Depan FKIP 2 + Halaman Selatan (L-shape warm plaza!)
	_fill_parking(ground, 24, 59, 53, 62, true)
	_fill_parking(ground, 39, 63, 53, 71, true)

	# Warm stone welcome plaza in front of Rektorat (16) & GKU (15) & Masjid (21)
	_fill_rect(ground, 34, 31, 43, 33, T_PLAZA)
	_fill_rect(ground, 38, 32, 39, 32, T_EMBLEM)
	_fill_rect(ground, 18, 35, 24, 36, T_PLAZA)
	_fill_rect(ground, 56, 70, 63, 72, T_PLAZA)

	# --- TAMAN UTARA & TAMAN TENGAH ---
	# Taman Utara roundabout drive (cobble loop) + inner manicured park turf
	_fill_rect(ground, 27, 17, 45, 22, T_ROUNDABOUT)
	_fill_rect(ground, 29, 18, 43, 20, T_PARK_TURF)
	# Taman Tengah manicured green courtyard
	_fill_rect(ground, 31, 35, 40, 41, T_PARK_TURF)

	# --- CONNECTED GREEN PEDESTRIAN PATHS (Jalur Hijau Pedestrian) ---
	# Down from Taman Utara beside GKU -> around Taman Tengah -> behind Teknik 3 -> East Main Road
	_fill_rect(ground, 29, 22, 30, 42, T_PEDESTRIAN)
	_fill_rect(ground, 30, 33, 43, 34, T_PEDESTRIAN)
	_fill_rect(ground, 23, 42, 58, 43, T_PEDESTRIAN)
	# Connected beside Perpustakaan (14) down to South Main Road
	_fill_rect(ground, 23, 43, 24, 54, T_PEDESTRIAN)
	# Between Bank (18) and Kantin (17)
	_fill_rect(ground, 11, 58, 12, 73, T_PEDESTRIAN)
	# Southeast pedestrian from road bend to Parkiran 5 & Tempat Doa 21
	_fill_rect(ground, 58, 58, 62, 60, T_PEDESTRIAN)
	_fill_rect(ground, 59, 60, 60, 69, T_PEDESTRIAN)

	# --- JALAN RAYA / BESAR (Asphalt + Untidar Black-White Kanstin Curb) ---
	# North Main Road (y = 14..16, x = 1..88)
	_fill_rect(ground, 1, 14, 88, 14, T_CURB)
	_fill_rect(ground, 1, 15, 88, 15, T_ROAD_H)
	_fill_rect(ground, 1, 16, 88, 16, T_ASPHALT)

	# East Vertical Spine (x = 59..61, y = 16..56)
	_fill_rect(ground, 59, 16, 61, 56, T_ASPHALT)
	_fill_rect(ground, 60, 17, 60, 55, T_ROAD_V)

	# South Horizontal Main Road (y = 55..57, x = 1..60)
	_fill_rect(ground, 1, 55, 59, 55, T_CURB)
	_fill_rect(ground, 1, 56, 60, 56, T_ROAD_H)
	_fill_rect(ground, 1, 57, 60, 57, T_ASPHALT)
	# Clean asphalt corner join at (59..61, 55..57)
	_fill_rect(ground, 59, 55, 61, 57, T_ASPHALT)

	# 2. WallDecorationLayer (Flowerbeds in Taman Utara, Taman Tengah, & plazas)
	var wall_deco := TileMapLayer.new()
	wall_deco.name = "WallDecorationLayer"
	wall_deco.tile_set = tileset
	wall_deco.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(wall_deco)
	wall_deco.owner = root

	for x in [31, 32, 40, 41]:
		wall_deco.set_cell(Vector2i(x, 19), 0, T_FLOWERBED)
	for x in [33, 34, 37, 38]:
		wall_deco.set_cell(Vector2i(x, 36), 0, T_FLOWERBED)
	for x in [44, 45, 48, 49]:
		wall_deco.set_cell(Vector2i(x, 65), 0, T_FLOWERBED)

	# 3. YSortEntities
	var y_sort := Node2D.new()
	y_sort.name = "YSortEntities"
	y_sort.y_sort_enabled = true
	root.add_child(y_sort)
	y_sort.owner = root

	# SolidObjectsLayer (Perimeter Hedges framing the entire campus cleanly!)
	var solid := TileMapLayer.new()
	solid.name = "SolidObjectsLayer"
	solid.y_sort_enabled = true
	solid.tile_set = tileset
	solid.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	y_sort.add_child(solid)
	solid.owner = root

	for x in range(MAP_W_TILES):
		solid.set_cell(Vector2i(x, 0), 0, T_HEDGE)
		solid.set_cell(Vector2i(x, MAP_H_TILES - 1), 0, T_HEDGE)
	for y in range(1, MAP_H_TILES - 1):
		if y >= 14 and y <= 16:
			continue # Road entry gap (protected by WorldBoundaries)
		if y >= 55 and y <= 57:
			continue
		solid.set_cell(Vector2i(0, y), 0, T_HEDGE)
		solid.set_cell(Vector2i(MAP_W_TILES - 1, y), 0, T_HEDGE)

	# Player (spawns at Pos Masuk 6!)
	var player_scene: PackedScene = load(PLAYER_SCENE)
	var player := player_scene.instantiate() as CharacterBody2D
	player.name = "Player"
	player.position = Vector2(112.0, 232.0)
	y_sort.add_child(player)
	player.owner = root

	# Buildings container (All 14 Untidar buildings facing South!)
	var buildings := Node2D.new()
	buildings.name = "Buildings"
	buildings.y_sort_enabled = true
	y_sort.add_child(buildings)
	buildings.owner = root

	# North Row
	_add_building(buildings, root, "PosMasuk_6", "res://assets/buildings/bldg_pos_masuk.png", Vector2(96, 208), "Pos Masuk (6)", 76.0, 32.0)
	_add_building(buildings, root, "GedungEkonomi_7", "res://assets/buildings/bldg_ekonomi.png", Vector2(248, 208), "Fakultas Ekonomi (7)", 140.0, 48.0)
	_add_building(buildings, root, "GedungFKIP1_8", "res://assets/buildings/bldg_fkip.png", Vector2(736, 144), "Gedung FKIP 1 (8)", 140.0, 44.0)

	# Center-West & Center
	_add_building(buildings, root, "GKU_Suparsono_15", "res://assets/buildings/bldg_gku_suparsono.png", Vector2(344, 576), "GKU dr. H. R. Suparsono (15)", 156.0, 64.0)
	_add_building(buildings, root, "Rektorat_16", "res://assets/buildings/bldg_rektorat.png", Vector2(624, 516), "Rektorat — Ruang Guild (16)", 152.0, 56.0)
	_add_building(buildings, root, "Perpustakaan_14", "res://assets/buildings/bldg_perpus.png", Vector2(268, 836), "Perpustakaan (14)", 124.0, 44.0)
	_add_building(buildings, root, "GedungTeknik3_13", "res://assets/buildings/bldg_teknik_3.png", Vector2(584, 844), "Gedung Teknik 3 (13)", 172.0, 56.0)

	# East Column
	_add_building(buildings, root, "GedungTeknik1_11", "res://assets/buildings/bldg_teknik_1.png", Vector2(1264, 552), "Gedung Teknik 1 (11)", 108.0, 56.0)
	_add_building(buildings, root, "GedungTeknik2_12", "res://assets/buildings/bldg_teknik_2.png", Vector2(1192, 824), "Gedung Teknik 2 (12)", 156.0, 52.0)

	# South Row
	_add_building(buildings, root, "Bank_18", "res://assets/buildings/bldg_bank.png", Vector2(104, 1128), "Bank Kampus (18)", 76.0, 40.0)
	_add_building(buildings, root, "Kantin_17", "res://assets/buildings/bldg_kantin.png", Vector2(280, 1128), "Kantin — Shop (17)", 108.0, 40.0)
	_add_building(buildings, root, "GedungFKIP2_10", "res://assets/buildings/bldg_fkip.png", Vector2(488, 1136), "Gedung FKIP 2 (10)", 140.0, 46.0)
	_add_building(buildings, root, "TempatDoa_21", "res://assets/buildings/bldg_masjid.png", Vector2(960, 1136), "Tempat Doa / Masjid (21)", 104.0, 44.0)
	_add_building(buildings, root, "GedungFKIP3_9", "res://assets/buildings/bldg_fkip.png", Vector2(1200, 1136), "Gedung FKIP 3 (9)", 140.0, 46.0)

	# Interactables container
	var interactables := Node2D.new()
	interactables.name = "Interactables"
	interactables.y_sort_enabled = true
	y_sort.add_child(interactables)
	interactables.owner = root

	# Prof. Untidar NPC right on the Guild plaza in front of Rektorat (16)!
	var npc_scene: PackedScene = load(NPC_SCENE)
	var guide_npc := npc_scene.instantiate() as CharacterBody2D
	guide_npc.name = "GuideNPC"
	guide_npc.position = Vector2(624.0, 534.0)
	guide_npc.set("npc_id", &"npc_guide")
	guide_npc.set("npc_name", "Prof. Untidar")
	guide_npc.set("quest_to_offer", load(QUEST1_RES))
	interactables.add_child(guide_npc)
	guide_npc.owner = root

	# RecoverShrine at Tempat Doa / Masjid (21) entrance!
	var shrine := Node2D.new()
	shrine.name = "TempatDoaRecover"
	shrine.set_script(load("res://scripts/objects/recover_shrine.gd"))
	shrine.position = Vector2(960.0, 1148.0)
	interactables.add_child(shrine)
	shrine.owner = root

	# Interactive Door at GKU Suparsono -> existing GKB indoor hall (hide duplicate wooden sprite so GKU's glass lobby shows cleanly!)
	var door_scene: PackedScene = load(DOOR_SCENE)
	var gku_door := door_scene.instantiate() as Node2D
	gku_door.name = "GKUDoor"
	gku_door.position = Vector2(344.0, 584.0)
	gku_door.set("target_scene_path", "res://scenes/world/building_test.tscn")
	gku_door.set("target_spawn_id", &"from_outdoor")
	gku_door.set("door_label", "Masuk GKU dr. H. R. Suparsono")
	gku_door.set("hide_visual_sprite", true)
	interactables.add_child(gku_door)
	gku_door.owner = root

	# Campus Information Boards at key hubs!
	_add_info_board(
		interactables, root, "BoardPosMasuk", Vector2(154.0, 214.0),
		"Selamat Datang di Kampus Tuguran UNTIDAR!",
		"Peta Kampus Utama:\n• Utara: Fakultas Ekonomi (7), Parkir Utara (1), FKIP 1 (8)\n• Tengah: GKU Suparsono (15), Rektorat / Guild (16), Parkir Utama (19), Perpustakaan (14)\n• Timur: Kompleks Fakultas Teknik (11, 12, 13)\n• Selatan: Bank (18), Kantin/Shop (17), FKIP 2 & 3 (10, 9), Tempat Doa / Recover (21)"
	)
	_add_info_board(
		interactables, root, "BoardRektorat", Vector2(544.0, 532.0),
		"Gedung Rektorat — Ruang Guild (16)",
		"Pusat pendaftaran misi petualang dan informasi akademik Universitas Tidar. Bicaralah dengan Prof. Untidar di depan lobi untuk menerima misi!"
	)
	_add_info_board(
		interactables, root, "BoardKantin", Vector2(214.0, 1134.0),
		"Kantin Kampus (17) & Bank (18)",
		"Area peristirahatan mahasiswa! Segera hadir layanan Shop makanan/ramuan di Kantin dan penyimpanan Gold di Bank Kampus."
	)
	_add_info_board(
		interactables, root, "BoardParkirUtama", Vector2(784.0, 654.0),
		"Parkiran Utama Kendaraan (19)",
		"Area khusus menaruh kendaraan mahasiswa & petualang di tengah taman kampus."
	)

	# Starter Treasure Chest in Taman Tengah
	var chest_scene: PackedScene = load(CHEST_SCENE)
	var chest := chest_scene.instantiate() as StaticBody2D
	chest.name = "CampusWelcomeChest"
	chest.position = Vector2(576.0, 620.0)
	chest.y_sort_enabled = true
	chest.collision_mask = 0
	chest.set("chest_id", &"campus_tuguran_welcome_chest")
	chest.set("reward_text", "Menemukan Peta Saku Kampus Tuguran!")
	interactables.add_child(chest)
	chest.owner = root

	# Campus Props (Trees, Lamps, Benches, Untidar Monument)
	var props := Node2D.new()
	props.name = "CampusProps"
	props.y_sort_enabled = true
	y_sort.add_child(props)
	props.owner = root

	# Untidar welcome monument near Taman Utara
	_add_prop(props, root, "UntidarMonument", "res://assets/objects/campus_gate_sign.png", Vector2(584.0, 316.0), -12.0)

	# Campus street lamps lining main avenues & Taman
	var lamp_positions := [
		Vector2(176, 222), Vector2(368, 222), Vector2(504, 222), Vector2(736, 222), Vector2(920, 222),
		Vector2(928, 420), Vector2(928, 660), Vector2(928, 860),
		Vector2(368, 874), Vector2(584, 874), Vector2(760, 874),
		Vector2(504, 660), Vector2(720, 660), Vector2(888, 1138), Vector2(1032, 1138),
	]
	for i in range(lamp_positions.size()):
		_add_prop(props, root, "Lamp_%d" % i, "res://assets/objects/lamp_post.png", lamp_positions[i], -16.0)

	# Campus benches in Taman Utara, Taman Tengah & Halaman Selatan
	var bench_positions := [
		Vector2(536, 312), Vector2(632, 312),
		Vector2(544, 600), Vector2(616, 600),
		Vector2(704, 1080), Vector2(784, 1080),
	]
	for i in range(bench_positions.size()):
		_add_prop(props, root, "Bench_%d" % i, "res://assets/objects/campus_bench.png", bench_positions[i], -4.0)

	# Lush campus shade trees (NE grove, Taman Utara, Taman Tengah, campus fringes)
	var tree_scene: PackedScene = load(TREE_SCENE)
	var tree_positions := [
		# NE Green Grove
		Vector2(960, 128), Vector2(1040, 116), Vector2(1124, 144), Vector2(1216, 112), Vector2(1308, 152), Vector2(1364, 108),
		# Taman Utara
		Vector2(486, 312), Vector2(680, 312),
		# Taman Tengah
		Vector2(524, 646), Vector2(632, 648),
		# Lawn accents (safely clear of roads & building entrances!)
		Vector2(440, 760), Vector2(752, 760), Vector2(1360, 340), Vector2(1360, 760),
		Vector2(660, 1136), Vector2(832, 1136), Vector2(1344, 1120),
	]
	for i in range(tree_positions.size()):
		var t := tree_scene.instantiate() as StaticBody2D
		t.name = "Tree_%d" % i
		t.position = tree_positions[i]
		t.y_sort_enabled = true
		t.collision_mask = 0
		props.add_child(t)
		t.owner = root

	# 4. OverheadLayer
	var overhead := TileMapLayer.new()
	overhead.name = "OverheadLayer"
	overhead.z_index = 5
	overhead.tile_set = tileset
	root.add_child(overhead)
	overhead.owner = root

	# 5. WorldBoundaries (clean rectangular enclosure matching 1440 x 1216)
	var bounds := StaticBody2D.new()
	bounds.name = "WorldBoundaries"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	root.add_child(bounds)
	bounds.owner = root

	var walls_spec := [
		["Top", Vector2(MAP_W_PX * 0.5, 8.0), Vector2(MAP_W_PX, 16.0)],
		["Bottom", Vector2(MAP_W_PX * 0.5, MAP_H_PX - 8.0), Vector2(MAP_W_PX, 16.0)],
		["Left", Vector2(8.0, MAP_H_PX * 0.5), Vector2(16.0, MAP_H_PX)],
		["Right", Vector2(MAP_W_PX - 8.0, MAP_H_PX * 0.5), Vector2(16.0, MAP_H_PX)],
	]
	for spec in walls_spec:
		var c := CollisionShape2D.new()
		c.name = spec[0]
		c.position = spec[1]
		var s := RectangleShape2D.new()
		s.size = spec[2]
		c.shape = s
		bounds.add_child(c)
		c.owner = root

	# 6. SpawnPoints
	var spawns := Node2D.new()
	spawns.name = "SpawnPoints"
	root.add_child(spawns)
	spawns.owner = root

	var spawn_specs := [
		["default", Vector2(112.0, 232.0)],          # Depan Pos Masuk (6)
		["from_building", Vector2(344.0, 608.0)],    # Depan GKU Suparsono (15)
		["from_rektorat", Vector2(624.0, 548.0)],    # Depan Rektorat / Guild (16)
		["from_masjid", Vector2(960.0, 1160.0)],     # Depan Tempat Doa (21)
	]
	for sp in spawn_specs:
		var m := Marker2D.new()
		m.name = sp[0]
		m.position = sp[1]
		spawns.add_child(m)
		m.owner = root

	# 7. TouchControls
	var touch_scene: PackedScene = load(TOUCH_SCENE)
	var touch := touch_scene.instantiate() as CanvasLayer
	touch.name = "TouchControls"
	root.add_child(touch)
	touch.owner = root

	# 8. HUD (PromptLabel + ZoneLabel; WorldBase automatically instantiates GameplayHUD, InventoryUI, DialogueUI, QuestUI, Pause/Settings/Main/GameOver UI)
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	hud.layer = 5
	root.add_child(hud)
	hud.owner = root

	var prompt := Label.new()
	prompt.name = "PromptLabel"
	prompt.visible = false
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.offset_left = -160.0
	prompt.offset_top = -60.0
	prompt.offset_right = 160.0
	prompt.offset_bottom = -40.0
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 11)
	prompt.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3, 1.0))
	hud.add_child(prompt)
	prompt.owner = root

	var zone := Label.new()
	zone.name = "ZoneLabel"
	zone.position = Vector2(10.0, 70.0)
	zone.size = Vector2(260.0, 18.0)
	zone.text = "Kampus Tuguran UNTIDAR"
	zone.add_theme_font_size_override("font_size", 10)
	zone.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55, 0.95))
	hud.add_child(zone)
	zone.owner = root

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, OUT_PATH)
	root.free()
	print("[CampusBuilder] Saved %s -> err=%d" % [OUT_PATH, err])
