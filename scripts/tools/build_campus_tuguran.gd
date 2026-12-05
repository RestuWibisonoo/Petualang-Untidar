extends SceneTree

## build_campus_tuguran.gd
## Builds the unified, lively, varied Kampus Tuguran UNTIDAR map (scenes/world/campus_tuguran.tscn):
## - 14 monumental varied-proportion 3/4 top-down Untidar buildings (wide Ekonomi & Teknik 2/3,
##   deep back-extending Teknik 1 & Perpus, towering GKU Suparsono & 5-story Rektorat)
## - Precise front-threshold colliders (zero clipping at doors, crisp 2.5D Y-sort behind roofs)
## - Unified Blueprint v4 parking courtyards populated with parked motorcycles, cars & Campus Bus
## - 4 varied tree species (Banyan, Palm, Flamboyan, Pine) + Gazebos, Fountain, Flagpoles,
##   Bus Shelter, Kantin umbrella tables, ATM booth, Planters, 3-bin recycling, and friendly NPCs!

const OUT_PATH := "res://scenes/world/campus_tuguran.tscn"
const TILESET_PATH := "res://resources/tilesets/campus_tileset.tres"
const PLAYER_SCENE := "res://scenes/player/player.tscn"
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

const T_PARK_TURF := Vector2i(1, 1)
const T_PLAZA := Vector2i(2, 1)
const T_FLOWERBED := Vector2i(3, 1)
const T_HEDGE := Vector2i(4, 1)
const T_ROUNDABOUT := Vector2i(5, 1)
const T_EMBLEM := Vector2i(7, 1)

const MAP_W_TILES := 108
const MAP_H_TILES := 88
const MAP_W_PX := MAP_W_TILES * 16.0  # 1728
const MAP_H_PX := MAP_H_TILES * 16.0  # 1408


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
	col_w: float,
	col_h: float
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
	var th: float = float(tex.get_height()) if tex else 160.0
	# Anchor bottom of front facade/stairs strictly at local y = 0.0 for exact Y-sort & door collision!
	spr.offset = Vector2(0.0, -th * 0.5)
	body.add_child(spr)
	spr.owner = root

	# Footprint collider bottom edge at local y = +4.0 so Player (feet collider y=+2..+14) stops
	# crisply ON the front steps (player.y = base_pos.y + 2.0) — ZERO door clipping AND guaranteed
	# in-front Y-sort at the front, while upper roof eaves remain smoothly walkable behind!
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(col_w, col_h)
	col.shape = shape
	col.position = Vector2(0.0, 4.0 - col_h * 0.5)
	body.add_child(col)
	col.owner = root

	var lbl := Label.new()
	lbl.name = "Nameplate"
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size = Vector2(240.0, 14.0)
	lbl.position = Vector2(-120.0, -th - 10.0)
	lbl.z_index = 9
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.65, 0.96))
	lbl.add_theme_color_override("font_shadow_color", Color(0.05, 0.07, 0.14, 0.96))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	body.add_child(lbl)
	lbl.owner = root

	return body


func _add_solid_prop(
	parent: Node2D,
	root: Node,
	prop_name: String,
	tex_path: String,
	base_pos: Vector2,
	col_size: Vector2,
	col_offset_y: float = -4.0
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = prop_name
	body.position = base_pos
	body.y_sort_enabled = true
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	body.owner = root

	var tex: Texture2D = load(tex_path) as Texture2D
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var th: float = float(tex.get_height()) if tex else 32.0
	spr.offset = Vector2(0.0, -th * 0.5 + 3.0)
	body.add_child(spr)
	spr.owner = root

	if col_size.x > 0.0 and col_size.y > 0.0:
		var col := CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var shape := RectangleShape2D.new()
		shape.size = col_size
		col.shape = shape
		col.position = Vector2(0.0, col_offset_y)
		body.add_child(col)
		col.owner = root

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


func _add_campus_npc(
	parent: Node2D,
	root: Node,
	node_name: String,
	id: StringName,
	display_name: String,
	pos: Vector2,
	tex_path: String,
	lines: Array[String],
	quest_res: Resource = null
) -> CharacterBody2D:
	var npc_scene: PackedScene = load(NPC_SCENE)
	var n := npc_scene.instantiate() as CharacterBody2D
	n.name = node_name
	n.position = pos
	n.set("npc_id", id)
	n.set("npc_name", display_name)
	if tex_path != "":
		n.set("sprite_texture", load(tex_path))
	if quest_res != null:
		n.set("quest_to_offer", quest_res)
	if not lines.is_empty():
		var diag := DialogueData.new()
		diag.dialogue_id = StringName("%s_talk" % id)
		diag.speaker_name = display_name
		diag.lines = lines
		n.set("default_dialogue", diag)
	parent.add_child(n)
	n.owner = root
	return n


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

	# Base campus grass + organic scattered wildflowers (proper 2D hash, no vertical stripes!)
	for y in range(MAP_H_TILES):
		for x in range(MAP_W_TILES):
			var h: int = (x * 37 + y * 91 + (x * y) * 17) & 0x7fffffff
			var is_flw: bool = (h % 23 == 0)
			ground.set_cell(Vector2i(x, y), 0, T_FLOWER if is_flw else T_GRASS)

	# --- UNIFIED PARKING COURTYARDS (Blueprint v4 final, zero green strips!) ---
	# 1: Unified Parkiran Utara & Halaman FKIP 1 (L-shape)
	_fill_parking(ground, 33, 3, 48, 15, false)
	_fill_parking(ground, 49, 12, 69, 15, false)

	# 2-3: Unified Parkiran GKU + Halaman Barat + Parkir Perpus (C-shape)
	_fill_parking(ground, 2, 21, 15, 39, false)
	_fill_parking(ground, 2, 40, 32, 46, false)
	_fill_parking(ground, 2, 47, 14, 59, false)

	# 4: Unified Parkir Teknik + Halaman antara Teknik 1 & 2 (L-shape)
	_fill_parking(ground, 72, 21, 86, 40, false)
	_fill_parking(ground, 72, 41, 105, 46, false)

	# 5: Parkiran / Halaman Tenggara
	_fill_parking(ground, 72, 61, 105, 66, false)

	# 19: Parkiran Utama (Menaruh Kendaraan — warm plaza)
	_fill_parking(ground, 51, 42, 66, 47, true)

	# 20: Unified Parkir Depan FKIP 2 + Halaman Selatan (L-shape warm plaza)
	_fill_parking(ground, 30, 66, 64, 70, true)
	_fill_parking(ground, 47, 71, 64, 84, true)

	# --- WARM STONE ENTRANCE PLAZAS & PROMENADES ---
	# Pos Masuk (6) & Fakultas Ekonomi (7)
	_fill_rect(ground, 3, 14, 31, 15, T_PLAZA)
	# GKU Suparsono (15) grand lobby apron meeting Parking 2-3
	_fill_rect(ground, 19, 38, 34, 40, T_PLAZA)
	# Rektorat / Guild (16) grand ceremonial plaza + Untidar Emblem
	_fill_rect(ground, 42, 38, 56, 41, T_PLAZA)
	_fill_rect(ground, 48, 40, 49, 40, T_EMBLEM)
	# Perpustakaan (14) & Teknik 3 (13) front aprons connecting to South Road
	_fill_rect(ground, 18, 59, 28, 61, T_PLAZA)
	_fill_rect(ground, 42, 59, 55, 61, T_PLAZA)
	# Teknik 1 (11) & Teknik 2 (12) entrance aprons meeting Parking 4 & 5
	_fill_rect(ground, 89, 39, 102, 40, T_PLAZA)
	_fill_rect(ground, 84, 59, 98, 60, T_PLAZA)
	# Bank (18) + ATM + Kantin (17) lively outdoor promenade
	_fill_rect(ground, 3, 82, 28, 84, T_PLAZA)
	_fill_rect(ground, 15, 70, 28, 73, T_PLAZA) # Kantin outdoor dining patio!
	# FKIP 2 (10), Tempat Doa / Masjid (21), and FKIP 3 (9) front plazas
	_fill_rect(ground, 31, 82, 44, 84, T_PLAZA)
	_fill_rect(ground, 67, 82, 80, 85, T_PLAZA)
	_fill_rect(ground, 87, 82, 101, 84, T_PLAZA)

	# --- TAMAN UTARA, TAMAN TENGAH & NE BOTANICAL PARK ---
	_fill_rect(ground, 38, 19, 59, 24, T_ROUNDABOUT)
	_fill_rect(ground, 40, 20, 57, 23, T_PARK_TURF)
	_fill_rect(ground, 37, 42, 49, 47, T_PARK_TURF)
	# Cozy NE Park Turf pocket around NE Gazebo
	_fill_rect(ground, 76, 5, 92, 12, T_PARK_TURF)

	# --- JALAN RAYA / BESAR (Asphalt + Black-White Kanstin Curb) ---
	# North Main Road (y = 16..18, x = 1..106)
	_fill_rect(ground, 1, 16, 106, 16, T_CURB)
	_fill_rect(ground, 1, 17, 106, 17, T_ROAD_H)
	_fill_rect(ground, 1, 18, 106, 18, T_ASPHALT)

	# East Vertical Spine (x = 68..70, y = 18..64)
	_fill_rect(ground, 68, 18, 70, 64, T_ASPHALT)
	_fill_rect(ground, 69, 19, 69, 62, T_ROAD_V)

	# South Horizontal Main Road (y = 62..64, x = 1..70)
	_fill_rect(ground, 1, 62, 67, 62, T_CURB)
	_fill_rect(ground, 1, 63, 68, 63, T_ROAD_H)
	_fill_rect(ground, 1, 64, 70, 64, T_ASPHALT)
	_fill_rect(ground, 68, 62, 70, 64, T_ASPHALT)

	# 2. WallDecorationLayer (Crisp garden flowerbeds)
	var wall_deco := TileMapLayer.new()
	wall_deco.name = "WallDecorationLayer"
	wall_deco.tile_set = tileset
	wall_deco.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(wall_deco)
	wall_deco.owner = root

	for x in [42, 43, 54, 55]:
		wall_deco.set_cell(Vector2i(x, 21), 0, T_FLOWERBED)
	for x in [39, 40, 46, 47]:
		wall_deco.set_cell(Vector2i(x, 43), 0, T_FLOWERBED)
	for x in [52, 53, 58, 59]:
		wall_deco.set_cell(Vector2i(x, 75), 0, T_FLOWERBED)
	for x in [78, 79, 89, 90]:
		wall_deco.set_cell(Vector2i(x, 11), 0, T_FLOWERBED)

	# 3. YSortEntities
	var y_sort := Node2D.new()
	y_sort.name = "YSortEntities"
	y_sort.y_sort_enabled = true
	root.add_child(y_sort)
	y_sort.owner = root

	# SolidObjectsLayer (Perimeter Hedges)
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
		if y >= 16 and y <= 18:
			continue
		if y >= 62 and y <= 64:
			continue
		solid.set_cell(Vector2i(0, y), 0, T_HEDGE)
		solid.set_cell(Vector2i(MAP_W_TILES - 1, y), 0, T_HEDGE)

	# Player (spawns cleanly at Pos Masuk 6!)
	var player_scene: PackedScene = load(PLAYER_SCENE)
	var player := player_scene.instantiate() as CharacterBody2D
	player.name = "Player"
	player.position = Vector2(104.0, 260.0)
	y_sort.add_child(player)
	player.owner = root

	# Buildings container (All 14 varied monumental Untidar buildings!)
	var buildings := Node2D.new()
	buildings.name = "Buildings"
	buildings.y_sort_enabled = true
	y_sort.add_child(buildings)
	buildings.owner = root

	# North Row
	_add_building(buildings, root, "PosMasuk_6", "res://assets/buildings/bldg_pos_masuk.png", Vector2(100, 236), "Pos Masuk (6)", 108.0, 52.0)
	_add_building(buildings, root, "GedungEkonomi_7", "res://assets/buildings/bldg_ekonomi.png", Vector2(352, 236), "Fakultas Ekonomi (7)", 280.0, 88.0)
	_add_building(buildings, root, "GedungFKIP1_8", "res://assets/buildings/bldg_fkip.png", Vector2(944, 198), "Gedung FKIP 1 (8)", 224.0, 82.0)

	# Center-West & Center
	_add_building(buildings, root, "GKU_Suparsono_15", "res://assets/buildings/bldg_gku_suparsono.png", Vector2(420, 624), "GKU dr. H. R. Suparsono (15)", 246.0, 108.0)
	_add_building(buildings, root, "Rektorat_16", "res://assets/buildings/bldg_rektorat.png", Vector2(784, 624), "Rektorat — Ruang Guild (16)", 236.0, 108.0)
	_add_building(buildings, root, "Perpustakaan_14", "res://assets/buildings/bldg_perpus.png", Vector2(368, 960), "Perpustakaan (14)", 196.0, 82.0)
	_add_building(buildings, root, "GedungTeknik3_13", "res://assets/buildings/bldg_teknik_3.png", Vector2(784, 964), "Gedung Teknik 3 (13)", 284.0, 94.0)

	# East Column
	_add_building(buildings, root, "GedungTeknik1_11", "res://assets/buildings/bldg_teknik_1.png", Vector2(1528, 636), "Gedung Teknik 1 (11)", 178.0, 124.0)
	_add_building(buildings, root, "GedungTeknik2_12", "res://assets/buildings/bldg_teknik_2.png", Vector2(1460, 956), "Gedung Teknik 2 (12)", 264.0, 88.0)

	# South Row
	_add_building(buildings, root, "Bank_18", "res://assets/buildings/bldg_bank.png", Vector2(112, 1320), "Bank Kampus (18)", 120.0, 68.0)
	_add_building(buildings, root, "Kantin_17", "res://assets/buildings/bldg_kantin.png", Vector2(348, 1320), "Kantin — Shop (17)", 176.0, 70.0)
	_add_building(buildings, root, "GedungFKIP2_10", "res://assets/buildings/bldg_fkip.png", Vector2(608, 1328), "Gedung FKIP 2 (10)", 224.0, 82.0)
	_add_building(buildings, root, "TempatDoa_21", "res://assets/buildings/bldg_masjid.png", Vector2(1176, 1328), "Tempat Doa / Masjid (21)", 184.0, 82.0)
	_add_building(buildings, root, "GedungFKIP3_9", "res://assets/buildings/bldg_fkip.png", Vector2(1504, 1328), "Gedung FKIP 3 (9)", 224.0, 82.0)

	# Interactables container
	var interactables := Node2D.new()
	interactables.name = "Interactables"
	interactables.y_sort_enabled = true
	y_sort.add_child(interactables)
	interactables.owner = root

	# 1. Prof. Untidar (Quest Giver) on Rektorat / Guild Plaza!
	_add_campus_npc(
		interactables, root, "GuideNPC", &"npc_guide", "Prof. Untidar",
		Vector2(784.0, 648.0), "", [], load(QUEST1_RES)
	)

	# 2. Friendly Campus NPCs bringing Kampus Tuguran to life!
	_add_campus_npc(
		interactables, root, "SatpamPosNPC", &"npc_satpam_pos", "Pak Budi (Satpam)",
		Vector2(148.0, 246.0), "res://assets/characters/npc/npc_satpam.png",
		[
			"Selamat pagi, Mahasiswa! Selamat datang di Kampus Tuguran Universitas Tidar.",
			"Parkiran motor ada di sebelah Fakultas Ekonomi, Barat GKU, dan Kompleks Teknik. Hati-hati saat menyeberang jalan kampus!"
		]
	)
	_add_campus_npc(
		interactables, root, "MahasiswaTamanNPC", &"npc_mhs_taman", "Raka (Mahasiswa FE)",
		Vector2(692.0, 738.0), "res://assets/characters/npc/npc_student_yellow.png",
		[
			"Enak banget nongkrong di Gazebo Taman Tengah sini sambil nunggu jam kuliah berikutnya.",
			"Kalau HP atau Stamina menipis, kamu bisa mampir beristirahat di Tempat Doa / Masjid di sisi tenggara kampus!"
		]
	)
	_add_campus_npc(
		interactables, root, "MahasiswaTeknikNPC", &"npc_mhs_teknik", "Dimas (Mahasiswa FT)",
		Vector2(1388.0, 728.0), "res://assets/characters/npc/npc_student_casual.png",
		[
			"Halo! Ini area Kompleks Fakultas Teknik — Gedung Teknik 1 yang panjang di utara, Teknik 2 di selatan, dan Teknik 3 di seberang jalan.",
			"Parkiran di tengah sini selalu ramai motor kalau jam praktikum laboratorium!"
		]
	)
	_add_campus_npc(
		interactables, root, "PenjagaKantinNPC", &"npc_kantin", "Mbak Sari (Kantin)",
		Vector2(316.0, 1146.0), "res://assets/characters/npc/npc_student_casual.png",
		[
			"Mari mampir ke Kantin Kampus! Ada meja payung di halaman depan kalau mau makan bareng teman-teman.",
			"Sebentar lagi menu Potion & jajanan kampus sudah bisa dibeli langsung di sini!"
		]
	)
	_add_campus_npc(
		interactables, root, "PustakawanNPC", &"npc_perpus", "Nadia (Mahasiswa FKIP)",
		Vector2(342.0, 976.0), "res://assets/characters/npc/npc_student_yellow.png",
		[
			"Perpustakaan UNTIDAR tenang banget buat baca referensi dan menyusun strategi petualangan.",
			"Di seberangnya juga langsung akses ke Kantin dan Bank Kampus kalau butuh istirahat."
		]
	)

	# RecoverShrine at Tempat Doa / Masjid (21) front steps (clear of door collider!)
	var shrine := Node2D.new()
	shrine.name = "TempatDoaRecover"
	shrine.set_script(load("res://scripts/objects/recover_shrine.gd"))
	shrine.position = Vector2(1176.0, 1340.0)
	interactables.add_child(shrine)
	shrine.owner = root

	# Interactive Door at GKU Suparsono -> dedicated GKU interior hall (clear of collider!)
	var door_scene: PackedScene = load(DOOR_SCENE)
	var gku_door := door_scene.instantiate() as Node2D
	gku_door.name = "GKUDoor"
	gku_door.position = Vector2(420.0, 634.0)
	gku_door.set("target_scene_path", "res://scenes/world/gku_interior.tscn")
	gku_door.set("target_spawn_id", &"from_outdoor")
	gku_door.set("door_label", "Masuk GKU dr. H. R. Suparsono")
	gku_door.set("hide_visual_sprite", true)
	interactables.add_child(gku_door)
	gku_door.owner = root

	# Campus Information Boards at key hubs!
	_add_info_board(
		interactables, root, "BoardPosMasuk", Vector2(182.0, 236.0),
		"Selamat Datang di Kampus Tuguran UNTIDAR!",
		"Peta Kampus Utama:\n• Utara: Fakultas Ekonomi (7), Parkir Utara (1), FKIP 1 (8), Taman Timur Laut\n• Tengah: GKU Suparsono (15), Rektorat / Guild (16), Taman Tengah, Parkir Utama (19), Perpustakaan (14)\n• Timur: Kompleks Fakultas Teknik (11, 12, 13)\n• Selatan: Bank & ATM (18), Kantin/Shop (17), FKIP 2 & 3 (10, 9), Tempat Doa / Recover (21)"
	)
	_add_info_board(
		interactables, root, "BoardRektorat", Vector2(704.0, 646.0),
		"Gedung Rektorat — Ruang Guild (16)",
		"Pusat pendaftaran misi petualang dan informasi akademik Universitas Tidar. Bicaralah dengan Prof. Untidar di depan lobi untuk menerima misi!"
	)
	_add_info_board(
		interactables, root, "BoardKantin", Vector2(236.0, 1326.0),
		"Kantin Kampus (17) & Bank (18)",
		"Area peristirahatan mahasiswa lengkap dengan ATM Center dan patio meja payung!"
	)
	_add_info_board(
		interactables, root, "BoardParkirUtama", Vector2(968.0, 756.0),
		"Parkiran Utama & Halte Bus Kampus (19)",
		"Area khusus menaruh kendaraan mahasiswa, tamu, dan halte Bus Kampus UNTIDAR."
	)

	# Starter Treasure Chest in Taman Tengah
	var chest_scene: PackedScene = load(CHEST_SCENE)
	var chest := chest_scene.instantiate() as StaticBody2D
	chest.name = "CampusWelcomeChest"
	chest.position = Vector2(736.0, 726.0)
	chest.y_sort_enabled = true
	chest.collision_mask = 0
	chest.set("chest_id", &"campus_tuguran_welcome_chest")
	chest.set("reward_text", "Menemukan Peta Saku Kampus Tuguran!")
	interactables.add_child(chest)
	chest.owner = root

	# Campus Props (Varied Trees, Vehicles, Gazebos, Fountain, Flagpoles, Shelter, Tables, Planters, Bins, Lamps)
	var props := Node2D.new()
	props.name = "CampusProps"
	props.y_sort_enabled = true
	y_sort.add_child(props)
	props.owner = root

	# --- FOCAL ARCHITECTURAL LANDMARK PROPS ---
	# Grand Fountain centered in Taman Utara roundabout!
	_add_solid_prop(props, root, "TamanUtaraFountain", "res://assets/objects/campus/prop_fountain.png", Vector2(784, 366), Vector2(44, 24), -8.0)
	# Untidar welcome monument beside Taman Utara west entrance
	_add_solid_prop(props, root, "UntidarMonument", "res://assets/objects/campus_gate_sign.png", Vector2(616, 366), Vector2(36, 12), -4.0)

	# Tall Flagpoles (Bendera Merah Putih) in front of GKU Suparsono & Rektorat (just like real photos!)
	_add_solid_prop(props, root, "FlagpoleGKU", "res://assets/objects/campus/prop_flagpole.png", Vector2(548, 636), Vector2(12, 10), -3.0)
	_add_solid_prop(props, root, "FlagpoleRektorat", "res://assets/objects/campus/prop_flagpole.png", Vector2(674, 646), Vector2(12, 10), -3.0)

	# Javanese Pendopo Gazebos (Taman Tengah, Halaman Selatan 20, & NE Botanical Grove!)
	_add_solid_prop(props, root, "GazeboTamanTengah", "res://assets/objects/campus/prop_gazebo.png", Vector2(648, 738), Vector2(50, 22), -8.0)
	_add_solid_prop(props, root, "GazeboSelatan", "res://assets/objects/campus/prop_gazebo.png", Vector2(900, 1272), Vector2(50, 22), -8.0)
	_add_solid_prop(props, root, "GazeboTimurLaut", "res://assets/objects/campus/prop_gazebo.png", Vector2(1344, 152), Vector2(50, 22), -8.0)

	# Halte Bus Kampus along the East Main Avenue & North Avenue!
	_add_solid_prop(props, root, "BusShelterUtama", "res://assets/objects/campus/prop_bus_shelter.png", Vector2(1042, 718), Vector2(52, 18), -6.0)
	_add_solid_prop(props, root, "BusShelterUtara", "res://assets/objects/campus/prop_bus_shelter.png", Vector2(1248, 246), Vector2(52, 18), -6.0)

	# ATM Booth right beside Bank Kampus (18)!
	_add_solid_prop(props, root, "ATMBoothBank", "res://assets/objects/campus/prop_atm_booth.png", Vector2(204, 1320), Vector2(24, 18), -6.0)

	# Outdoor Kantin Parasol Tables (Lively food-court courtyard north of Kantin 17!)
	var kantin_tables := [Vector2(280, 1160), Vector2(354, 1160), Vector2(424, 1160)]
	for i in range(kantin_tables.size()):
		_add_solid_prop(props, root, "KantinTable_%d" % i, "res://assets/objects/campus/prop_kantin_table.png", kantin_tables[i], Vector2(28, 16), -5.0)

	# Ornamental Planter Boxes framing major lobbies (GKU, Ekonomi, Rektorat, Masjid)
	var planters := [
		Vector2(262, 242), Vector2(442, 242),
		Vector2(342, 634), Vector2(498, 634),
		Vector2(736, 634), Vector2(832, 634),
		Vector2(1112, 1336), Vector2(1240, 1336),
	]
	for i in range(planters.size()):
		_add_solid_prop(props, root, "Planter_%d" % i, "res://assets/objects/campus/prop_planter_box.png", planters[i], Vector2(28, 10), -4.0)

	# 3-Color Sorted Campus Trash Bins (Organic/Anorganic/B3) near entrances & Taman
	var bins := [
		Vector2(304, 634), Vector2(886, 634), Vector2(248, 1166),
		Vector2(666, 756), Vector2(860, 974), Vector2(1284, 1336),
	]
	for i in range(bins.size()):
		_add_solid_prop(props, root, "TrashBin_%d" % i, "res://assets/objects/campus/prop_trash_bins.png", bins[i], Vector2(22, 10), -3.0)

	# Blue "P" Parking Signs marking every unified parking courtyard!
	var park_signs := [
		Vector2(544, 242), Vector2(244, 356), Vector2(1168, 356),
		Vector2(836, 752), Vector2(1168, 1052), Vector2(496, 1084),
	]
	for i in range(park_signs.size()):
		_add_solid_prop(props, root, "ParkSign_%d" % i, "res://assets/objects/campus/prop_parking_sign.png", park_signs[i], Vector2(10, 8), -2.0)

	# --- PARKED VEHICLES BRINGING ALL PARKING COURTYARDS TO LIFE! ---
	# Parkiran Utara (1): student motor rows + lecturer cars
	_add_solid_prop(props, root, "MotorU_1", "res://assets/objects/campus/veh_motor_row_h.png", Vector2(616, 104), Vector2(54, 16), -6.0)
	_add_solid_prop(props, root, "MotorU_2", "res://assets/objects/campus/veh_motor_row_h.png", Vector2(708, 104), Vector2(54, 16), -6.0)
	_add_solid_prop(props, root, "MotorU_3", "res://assets/objects/campus/veh_motor_row_h.png", Vector2(616, 152), Vector2(54, 16), -6.0)
	_add_solid_prop(props, root, "CarU_1", "res://assets/objects/campus/veh_car_silver.png", Vector2(716, 198), Vector2(36, 16), -6.0)
	_add_solid_prop(props, root, "CarU_2", "res://assets/objects/campus/veh_car_navy.png", Vector2(640, 198), Vector2(36, 16), -6.0)

	# Parkiran GKU + Barat + Perpus (2-3)
	_add_solid_prop(props, root, "MotorB_1", "res://assets/objects/campus/veh_motor_row_v.png", Vector2(78, 420), Vector2(22, 46), -14.0)
	_add_solid_prop(props, root, "MotorB_2", "res://assets/objects/campus/veh_motor_row_v.png", Vector2(78, 520), Vector2(22, 46), -14.0)
	_add_solid_prop(props, root, "CarB_1", "res://assets/objects/campus/veh_car_navy.png", Vector2(182, 424), Vector2(36, 16), -6.0)
	_add_solid_prop(props, root, "CarB_2", "res://assets/objects/campus/veh_car_silver.png", Vector2(182, 524), Vector2(36, 16), -6.0)
	_add_solid_prop(props, root, "MotorB_3", "res://assets/objects/campus/veh_motor_row_h.png", Vector2(144, 704), Vector2(54, 16), -6.0)
	_add_solid_prop(props, root, "MotorB_4", "res://assets/objects/campus/veh_motor_row_v.png", Vector2(80, 868), Vector2(22, 46), -14.0)

	# Parkiran Utama (19): Iconic UNTIDAR Campus Bus + Sedan!
	_add_solid_prop(props, root, "UntidarBus", "res://assets/objects/campus/veh_campus_bus.png", Vector2(932, 712), Vector2(74, 22), -8.0)
	_add_solid_prop(props, root, "CarUtama_1", "res://assets/objects/campus/veh_car_silver.png", Vector2(856, 714), Vector2(36, 16), -6.0)

	# Parkir Teknik (4) & Parkiran Tenggara (5)
	_add_solid_prop(props, root, "MotorT_1", "res://assets/objects/campus/veh_motor_row_v.png", Vector2(1212, 432), Vector2(22, 46), -14.0)
	_add_solid_prop(props, root, "MotorT_2", "res://assets/objects/campus/veh_motor_row_v.png", Vector2(1212, 536), Vector2(22, 46), -14.0)
	_add_solid_prop(props, root, "CarT_1", "res://assets/objects/campus/veh_car_navy.png", Vector2(1324, 464), Vector2(36, 16), -6.0)
	_add_solid_prop(props, root, "MotorT_3", "res://assets/objects/campus/veh_motor_row_h.png", Vector2(1264, 706), Vector2(54, 16), -6.0)
	_add_solid_prop(props, root, "MotorT_4", "res://assets/objects/campus/veh_motor_row_h.png", Vector2(1564, 706), Vector2(54, 16), -6.0)
	_add_solid_prop(props, root, "CarSE_1", "res://assets/objects/campus/veh_car_silver.png", Vector2(1272, 1032), Vector2(36, 16), -6.0)
	_add_solid_prop(props, root, "MotorSE_1", "res://assets/objects/campus/veh_motor_row_h.png", Vector2(1588, 1032), Vector2(54, 16), -6.0)

	# Parkir Depan FKIP 2 (20): neatly parked student bikes
	_add_solid_prop(props, root, "MotorS_1", "res://assets/objects/campus/veh_motor_row_h.png", Vector2(584, 1104), Vector2(54, 16), -6.0)
	_add_solid_prop(props, root, "MotorS_2", "res://assets/objects/campus/veh_motor_row_h.png", Vector2(684, 1104), Vector2(54, 16), -6.0)

	# --- CAMPUS STREET LAMPS & BENCHES ---
	var lamp_positions := [
		Vector2(196, 250), Vector2(516, 250), Vector2(796, 250), Vector2(1078, 250),
		Vector2(1072, 444), Vector2(1072, 664), Vector2(1072, 924),
		Vector2(246, 984), Vector2(564, 984), Vector2(980, 984),
		Vector2(596, 704), Vector2(796, 704), Vector2(1062, 1344), Vector2(1290, 1344),
	]
	for i in range(lamp_positions.size()):
		_add_prop(props, root, "Lamp_%d" % i, "res://assets/objects/lamp_post.png", lamp_positions[i], -16.0)

	var bench_positions := [
		Vector2(716, 368), Vector2(852, 368),
		Vector2(716, 756), Vector2(820, 1244), Vector2(972, 1244),
		Vector2(1284, 174), Vector2(1408, 174),
	]
	for i in range(bench_positions.size()):
		_add_solid_prop(props, root, "Bench_%d" % i, "res://assets/objects/campus_bench.png", bench_positions[i], Vector2(24, 10), -3.0)

	# --- 4 VARIED TREE SPECIES (Banyan, Palm, Flamboyan, Pine) FOR LUSH VARIETY! ---
	var banyan_pos := [
		Vector2(1188, 134), Vector2(1504, 152), Vector2(604, 520),
		Vector2(1004, 520), Vector2(552, 876), Vector2(1012, 876),
		Vector2(1224, 876), Vector2(1660, 876), Vector2(1332, 1248),
	]
	for i in range(banyan_pos.size()):
		_add_solid_prop(props, root, "Banyan_%d" % i, "res://assets/objects/campus/tree_banyan.png", banyan_pos[i], Vector2(22, 14), -5.0)

	var palm_pos := [
		Vector2(666, 362), Vector2(902, 362),
		Vector2(274, 520), Vector2(944, 520),
		Vector2(1046, 1280), Vector2(1306, 1280),
		Vector2(1124, 212), Vector2(1624, 212),
	]
	for i in range(palm_pos.size()):
		_add_solid_prop(props, root, "Palm_%d" % i, "res://assets/objects/campus/tree_palm.png", palm_pos[i], Vector2(12, 10), -4.0)

	var flamboyan_pos := [
		Vector2(1264, 96), Vector2(1442, 92), Vector2(1596, 128),
		Vector2(604, 694), Vector2(772, 752),
		Vector2(820, 1180), Vector2(980, 1180), Vector2(1664, 1244),
	]
	for i in range(flamboyan_pos.size()):
		_add_solid_prop(props, root, "Flamboyan_%d" % i, "res://assets/objects/campus/tree_flamboyan.png", flamboyan_pos[i], Vector2(16, 12), -4.0)

	var pine_pos := [
		Vector2(520, 156), Vector2(1152, 72), Vector2(1352, 64), Vector2(1662, 74),
		Vector2(246, 868), Vector2(1668, 488), Vector2(468, 1244), Vector2(1044, 1152),
	]
	for i in range(pine_pos.size()):
		_add_solid_prop(props, root, "Pine_%d" % i, "res://assets/objects/campus/tree_pine.png", pine_pos[i], Vector2(12, 10), -4.0)

	# 4. OverheadLayer
	var overhead := TileMapLayer.new()
	overhead.name = "OverheadLayer"
	overhead.z_index = 5
	overhead.tile_set = tileset
	root.add_child(overhead)
	overhead.owner = root

	# 5. WorldBoundaries (clean rectangular enclosure matching 1728 x 1408)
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
		["default", Vector2(104.0, 260.0)],          # Depan Pos Masuk (6)
		["from_building", Vector2(420.0, 650.0)],    # Depan GKU Suparsono (15)
		["from_rektorat", Vector2(784.0, 670.0)],    # Depan Rektorat / Guild (16)
		["from_masjid", Vector2(1176.0, 1358.0)],    # Depan Tempat Doa (21)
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

	# 8. HUD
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
