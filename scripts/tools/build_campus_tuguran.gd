extends SceneTree

## build_campus_tuguran.gd
## Builds the unified, lively, varied Kampus Tuguran UNTIDAR map (scenes/world/campus_tuguran.tscn):
## - 64-tile Minish-Cap quality tileset with automatic 8-way border transitions (conblock parking,
##   warm sandstone plazas, manicured park lawns), 6 organic grass variants, fallen Flamboyan petals,
##   shaded grass, stepping stones, dual-sided Untidar kanstin curbs, storm drains, 6 zebra crossings,
##   and authentic batu candi + wrought-iron + gold-capped pillar campus perimeter fences.
## - 14 monumental varied-proportion 3/4 top-down Untidar buildings with exact door threshold collision.
## - Populated parking courtyards, 4 tree species, gazebos, fountain, flagpoles, shelter, ATM, & NPCs.

const OUT_PATH := "res://scenes/world/campus_tuguran.tscn"
const TILESET_PATH := "res://resources/tilesets/campus_tileset.tres"
const PLAYER_SCENE := "res://scenes/player/player.tscn"
const NPC_SCENE := "res://scenes/entities/npc.tscn"
const BOARD_SCENE := "res://scenes/objects/information_board.tscn"
const CHEST_SCENE := "res://scenes/objects/treasure_chest.tscn"
const DOOR_SCENE := "res://scenes/objects/door.tscn"
const DUNGEON_DOOR_SCENE := "res://scenes/objects/dungeon_door.tscn"
const TOUCH_SCENE := "res://scenes/ui/touch_controls.tscn"
const QUEST1_RES := "res://resources/quests/quest_first_steps.tres"

# Atlas coordinates in 16x4 campus_tileset.tres (source_id = 0)
# Row 0: Grass variants, Asphalt & Conblock
const T_GRASS_0 := Vector2i(0, 0)
const T_GRASS_FLW_1 := Vector2i(1, 0)
const T_ASPHALT := Vector2i(2, 0)
const T_ROAD_H := Vector2i(3, 0)
const T_ROAD_V := Vector2i(4, 0)
const T_CURB_N := Vector2i(5, 0)
const T_PAVING := Vector2i(6, 0)
const T_PAVING_LINE := Vector2i(7, 0)
const T_GRASS_1 := Vector2i(8, 0)
const T_GRASS_2 := Vector2i(9, 0)
const T_GRASS_3 := Vector2i(10, 0)
const T_GRASS_FLW_2 := Vector2i(11, 0)
const T_GRASS_SHADE := Vector2i(12, 0)
const T_GRASS_TUFTS := Vector2i(13, 0)
const T_ASPHALT_CRACK := Vector2i(14, 0)
const T_DRAIN_H := Vector2i(15, 0)

# Row 1: Plazas, Parks, Curbs, Zebra Crossings, Fences
const T_PARK_TURF := Vector2i(1, 1)
const T_PLAZA := Vector2i(2, 1)
const T_FLOWERBED_1 := Vector2i(3, 1)
const T_HEDGE := Vector2i(4, 1)
const T_ROUNDABOUT := Vector2i(5, 1)
const T_FENCE_H := Vector2i(6, 1)
const T_EMBLEM := Vector2i(7, 1)
const T_CURB_S := Vector2i(8, 1)
const T_CURB_W := Vector2i(9, 1)
const T_CURB_E := Vector2i(10, 1)
const T_ZEBRA_H := Vector2i(11, 1)
const T_ZEBRA_V := Vector2i(12, 1)
const T_FLOWERBED_2 := Vector2i(13, 1)
const T_FENCE_V := Vector2i(14, 1)
const T_FENCE_PILLAR := Vector2i(15, 1)

# Row 2: 8-Way Border Transitions for Conblock Paving & Warm Sandstone Plaza
const T_PAV_N := Vector2i(0, 2)
const T_PAV_S := Vector2i(1, 2)
const T_PAV_W := Vector2i(2, 2)
const T_PAV_E := Vector2i(3, 2)
const T_PAV_NW := Vector2i(4, 2)
const T_PAV_NE := Vector2i(5, 2)
const T_PAV_SW := Vector2i(6, 2)
const T_PAV_SE := Vector2i(7, 2)
const T_PLZ_N := Vector2i(8, 2)
const T_PLZ_S := Vector2i(9, 2)
const T_PLZ_W := Vector2i(10, 2)
const T_PLZ_E := Vector2i(11, 2)
const T_PLZ_NW := Vector2i(12, 2)
const T_PLZ_NE := Vector2i(13, 2)
const T_PLZ_SW := Vector2i(14, 2)
const T_PLZ_SE := Vector2i(15, 2)

# Row 3: Park Stone Borders, Stepping Stones, Petals, Drains & Accents
const T_PARK_N := Vector2i(0, 3)
const T_PARK_S := Vector2i(1, 3)
const T_PARK_W := Vector2i(2, 3)
const T_PARK_E := Vector2i(3, 3)
const T_PARK_NW := Vector2i(4, 3)
const T_PARK_NE := Vector2i(5, 3)
const T_PARK_SW := Vector2i(6, 3)
const T_PARK_SE := Vector2i(7, 3)
const T_STEPPING := Vector2i(8, 3)
const T_PLAZA_ALT := Vector2i(9, 3)
const T_PAVING_ALT := Vector2i(10, 3)
const T_PETAL_1 := Vector2i(11, 3)
const T_PETAL_2 := Vector2i(12, 3)
const T_DRAIN_V := Vector2i(14, 3)
const T_CURB_CORNER_SE := Vector2i(15, 3)

const MAP_W_TILES := 108
const MAP_H_TILES := 88
const MAP_W_PX := MAP_W_TILES * 16.0  # 1728
const MAP_H_PX := MAP_H_TILES * 16.0  # 1408


func _init() -> void:
	_build_scene()
	quit(0)


func _h2d(x: int, y: int, seed: int = 0) -> int:
	var n: int = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return n ^ (n >> 16)


func _mark_zone(grid: Array, x0: int, y0: int, x1: int, y1: int, tag: String) -> void:
	for y in range(maxi(0, y0), mini(MAP_H_TILES - 1, y1) + 1):
		for x in range(maxi(0, x0), mini(MAP_W_TILES - 1, x1) + 1):
			grid[y][x] = tag


func _get_zone(grid: Array, x: int, y: int) -> String:
	if x < 0 or x >= MAP_W_TILES or y < 0 or y >= MAP_H_TILES:
		return "grass"
	return str(grid[y][x])


func _pick_grass_tile(x: int, y: int) -> Vector2i:
	var r: int = _h2d(x, y, 7) % 100
	if r < 24:
		return T_GRASS_0
	if r < 46:
		return T_GRASS_1
	if r < 66:
		return T_GRASS_2
	if r < 82:
		return T_GRASS_3
	if r < 91:
		return T_GRASS_TUFTS
	if r < 96:
		return T_GRASS_FLW_1
	return T_GRASS_FLW_2


func _pick_bordered_tile(
	is_n: bool, is_s: bool, is_w: bool, is_e: bool,
	t_nw: Vector2i, t_ne: Vector2i, t_sw: Vector2i, t_se: Vector2i,
	t_n: Vector2i, t_s: Vector2i, t_w: Vector2i, t_e: Vector2i,
	t_inner: Vector2i
) -> Vector2i:
	if is_n and is_w:
		return t_nw
	if is_n and is_e:
		return t_ne
	if is_s and is_w:
		return t_sw
	if is_s and is_e:
		return t_se
	if is_n:
		return t_n
	if is_s:
		return t_s
	if is_w:
		return t_w
	if is_e:
		return t_e
	return t_inner


func _paint_stepping_path(ground: TileMapLayer, grid: Array, pts: Array) -> void:
	for pt in pts:
		var v: Vector2i = pt
		if _get_zone(grid, v.x, v.y) == "grass":
			ground.set_cell(v, 0, T_STEPPING)


func _paint_petals_around(ground: TileMapLayer, grid: Array, world_pos: Vector2) -> void:
	var cx: int = int(world_pos.x / 16.0)
	var cy: int = int(world_pos.y / 16.0)
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			var dist2: int = dx * dx + dy * dy
			if dist2 > 5:
				continue
			var tx: int = cx + dx
			var ty: int = cy + dy
			if _get_zone(grid, tx, ty) == "grass":
				if dist2 <= 2:
					ground.set_cell(Vector2i(tx, ty), 0, T_PETAL_2)
				elif (_h2d(tx, ty, 33) % 3) != 0:
					ground.set_cell(Vector2i(tx, ty), 0, T_PETAL_1)


func _paint_shade_around(ground: TileMapLayer, grid: Array, world_pos: Vector2) -> void:
	var cx: int = int(world_pos.x / 16.0)
	var cy: int = int(world_pos.y / 16.0)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if abs(dx) + abs(dy) > 2:
				continue
			var tx: int = cx + dx
			var ty: int = cy + dy
			if _get_zone(grid, tx, ty) == "grass":
				ground.set_cell(Vector2i(tx, ty), 0, T_GRASS_SHADE)


func _add_building(
	parent: Node2D,
	root: Node,
	node_name: String,
	tex_path: String,
	base_pos: Vector2,
	label_text: String,
	col_w: float,
	col_h: float,
	col_offset_x: float = 0.0
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = node_name
	body.position = base_pos
	body.y_sort_enabled = true
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group(&"landmark", true)
	body.add_to_group(&"occluder", true)
	parent.add_child(body)
	body.owner = root

	var tex: Texture2D = load(tex_path) as Texture2D
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var th: float = float(tex.get_height()) if tex else 160.0
	spr.offset = Vector2(0.0, -th * 0.5)
	body.add_child(spr)
	spr.owner = root

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(col_w, col_h)
	col.shape = shape
	# Lower bottom edge to building.y + 7.0 so approaching player (top collider at player.y + 2)
	# stops cleanly at player.y >= building.y + 5.0 -> NEVER Y-Sort clips into the front facade!
	col.position = Vector2(col_offset_x, 7.0 - col_h * 0.5)
	body.add_child(col)
	col.owner = root

	var lbl := Label.new()
	lbl.name = "Nameplate"
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl.size = Vector2(240.0, 12.0)
	lbl.position = Vector2(-120.0, -th - 9.0)
	lbl.z_index = 9
	var font_cmp: Font = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	if font_cmp:
		lbl.add_theme_font_override("font", font_cmp)
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80, 1.0))
	lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.15, 1.0))
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.add_theme_color_override("font_shadow_color", Color(0.03, 0.05, 0.10, 0.90))
	lbl.add_theme_constant_override("shadow_offset_x", 1)
	lbl.add_theme_constant_override("shadow_offset_y", 1)
	body.add_child(lbl)
	lbl.owner = root

	return body


func _measure_solid_bot_from_center(tex: Texture2D, hframes_count: int = 1) -> float:
	if not tex:
		return 10.0
	var img: Image = tex.get_image()
	var fh: int = tex.get_height()
	if not img or fh <= 0:
		return float(fh) * 0.5 - 3.0
	var fw: int = maxi(1, tex.get_width() / maxi(1, hframes_count))
	var solid_y_bot: int = fh - 3
	var found: bool = false
	for y in range(fh - 1, -1, -1):
		for x in range(fw):
			if img.get_pixel(x, y).a >= 0.70:
				solid_y_bot = y
				found = true
				break
		if found:
			break
	return float(solid_y_bot) - float(fh) * 0.5


func _add_solid_prop(
	parent: Node2D,
	root: Node,
	prop_name: String,
	tex_path: String,
	base_pos: Vector2,
	col_size: Vector2,
	col_offset_y: float = -4.0,
	hframes_count: int = 1,
	col_offset_x: float = 0.0,
	preserve_custom_col_y: bool = false
) -> StaticBody2D:
	var tex: Texture2D = load(tex_path) as Texture2D
	var th: float = float(tex.get_height()) if tex else 32.0
	var orig_off_y: float = -th * 0.5 + 3.0
	var pivot_shift: float = 0.0
	var final_off_y: float = orig_off_y

	if not preserve_custom_col_y:
		# Align prop's Y-Sort pivot so its solid visual base sits at body.y + 10.0
		# (matching Player's boots at player.y + 11.0) while keeping world sprite pixels IDENTICAL!
		var local_bot: float = _measure_solid_bot_from_center(tex, hframes_count)
		var orig_solid_base_y: float = orig_off_y + local_bot
		pivot_shift = 10.0 - orig_solid_base_y
		final_off_y = orig_off_y + pivot_shift

	var body := StaticBody2D.new()
	body.name = prop_name
	body.position = Vector2(base_pos.x, base_pos.y - pivot_shift)
	body.y_sort_enabled = true
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	body.owner = root

	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = tex
	spr.hframes = hframes_count
	spr.frame = 0
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.offset = Vector2(0.0, final_off_y)
	if th >= 56.0:
		body.add_to_group(&"occluder", true)
	body.add_child(spr)
	spr.owner = root

	if col_size.x > 0.0 and col_size.y > 0.0:
		var col := CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var shape := RectangleShape2D.new()
		shape.size = col_size
		col.shape = shape
		if preserve_custom_col_y:
			col.position = Vector2(col_offset_x, col_offset_y)
		else:
			# Collider bottom at body.y + 4.5 -> approaching Player (collider top at player.y + 2)
			# strictly stops at player.y >= body.y + 2.5 (> body.y): ZERO head/body Y-Sort clip!
			col.position = Vector2(col_offset_x, 4.5 - col_size.y * 0.5)
		body.add_child(col)
		col.owner = root

	return body


func _add_ground_accent(parent: Node2D, root: Node, acc_name: String, tex_path: String, pos: Vector2, off_y: float = 0.0) -> void:
	var spr := Sprite2D.new()
	spr.name = acc_name
	spr.texture = load(tex_path) as Texture2D
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = pos
	spr.offset = Vector2(0.0, off_y)
	parent.add_child(spr)
	spr.owner = root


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

	# ------------------------------------------------------------------
	# 1. GroundLayer with Automatic 8-Way Border Transitions!
	# ------------------------------------------------------------------
	var ground := TileMapLayer.new()
	ground.name = "GroundLayer"
	ground.tile_set = tileset
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(ground)
	ground.owner = root

	# Build semantic 2D zone grid first so every edge & corner transitions cleanly!
	var grid: Array = []
	for y in range(MAP_H_TILES):
		var row: Array = []
		row.resize(MAP_W_TILES)
		row.fill("grass")
		grid.append(row)

	# Unified Conblock Parking Courtyards (Blueprint v5: aligned with expanded markup buildings!)
	_mark_zone(grid, 37, 3, 47, 15, "paving")     # 1: Parkiran Utara
	_mark_zone(grid, 48, 12, 71, 15, "paving")    # 1: Halaman FKIP 1 (expanded 356px)
	_mark_zone(grid, 2, 21, 14, 39, "paving")     # 2: Parkiran GKU Barat
	_mark_zone(grid, 2, 40, 32, 46, "paving")     # 2-3: Halaman Barat / Courtyard
	_mark_zone(grid, 2, 47, 13, 59, "paving")     # 3: Parkir Perpus
	_mark_zone(grid, 72, 21, 85, 40, "paving")    # 4: Parkir Teknik Utara
	_mark_zone(grid, 72, 41, 105, 46, "paving")   # 4: Halaman antara Teknik 1 & 2
	_mark_zone(grid, 72, 61, 105, 66, "paving")   # 5: Parkiran Tenggara

	# Warm Sandstone Plazas & Building Entrance Aprons (aligned to expanded v5 footprints!)
	_mark_zone(grid, 51, 42, 66, 47, "plaza")     # 19: Parkiran Utama & Halte
	_mark_zone(grid, 31, 66, 65, 69, "plaza")     # 20: Parkir Depan FKIP 2
	_mark_zone(grid, 54, 70, 65, 84, "plaza")     # 20: Halaman Selatan (clean clearance from 364px FKIP 2)
	_mark_zone(grid, 2, 14, 35, 15, "plaza")      # Pos Masuk & Ekonomi apron
	_mark_zone(grid, 16, 38, 37, 40, "plaza")     # GKU Suparsono grand apron (340px)
	_mark_zone(grid, 40, 38, 59, 41, "plaza")     # Rektorat Guild ceremonial plaza
	_mark_zone(grid, 16, 59, 32, 61, "plaza")     # Perpustakaan apron
	_mark_zone(grid, 38, 59, 66, 61, "plaza")     # Teknik 3 apron (expanded 444px)
	_mark_zone(grid, 88, 39, 104, 40, "plaza")    # Teknik 1 apron (expanded 256x342)
	_mark_zone(grid, 72, 59, 105, 60, "plaza")    # Teknik 2 full-block apron (expanded 528px)
	_mark_zone(grid, 2, 82, 30, 84, "plaza")      # Bank + ATM + Kantin promenade
	_mark_zone(grid, 15, 67, 29, 70, "plaza")     # Kantin umbrella dining patio
	_mark_zone(grid, 31, 82, 54, 84, "plaza")     # FKIP 2 apron (expanded 364px)
	_mark_zone(grid, 66, 82, 82, 85, "plaza")     # Tempat Doa / Masjid plaza
	_mark_zone(grid, 86, 82, 104, 84, "plaza")    # FKIP 3 apron
	_mark_zone(grid, 87, 67, 104, 71, "plaza")    # Teras Santai & Study Courtyard Utara FKIP 3

	# Manicured Park Lawns & Taman Utara Roundabout
	_mark_zone(grid, 38, 19, 59, 24, "roundabout")
	_mark_zone(grid, 40, 20, 57, 23, "park")
	_mark_zone(grid, 37, 42, 49, 47, "park")      # Taman Tengah
	_mark_zone(grid, 76, 5, 92, 12, "park")       # NE Botanical Park
	_mark_zone(grid, 68, 67, 84, 71, "park")      # Taman Masjid & Promenade Timur-Selatan!

	# Main Roads (Asphalt — North Main Avenue extends through NE Dungeon Exit, SE Avenue connects to Open World!)
	_mark_zone(grid, 1, 16, 107, 18, "road")      # North Main Avenue
	_mark_zone(grid, 68, 18, 70, 64, "road")      # East Vertical Spine
	_mark_zone(grid, 1, 62, 70, 64, "road")       # South Main Avenue
	_mark_zone(grid, 102, 62, 107, 64, "paving")  # Clean paved gateway out SE opening to Lembah Tidar Open World!

	# Render GroundLayer from semantic grid with crisp 8-way border transitions!
	for y in range(MAP_H_TILES):
		for x in range(MAP_W_TILES):
			var z: String = _get_zone(grid, x, y)
			var zn: String = _get_zone(grid, x, y - 1)
			var zs: String = _get_zone(grid, x, y + 1)
			var zw: String = _get_zone(grid, x - 1, y)
			var ze: String = _get_zone(grid, x + 1, y)

			if z == "grass":
				ground.set_cell(Vector2i(x, y), 0, _pick_grass_tile(x, y))
			elif z == "roundabout":
				ground.set_cell(Vector2i(x, y), 0, T_ROUNDABOUT)
			elif z == "paving":
				var is_n := (zn == "grass")
				var is_s := (zs == "grass")
				var is_w := (zw == "grass")
				var is_e := (ze == "grass")
				var is_stripe := ((y % 3 == 1) and not is_w and not is_e and not is_n and not is_s)
				var inner: Vector2i = T_PAVING_LINE if is_stripe else (T_PAVING_ALT if (_h2d(x, y, 41) % 19 == 0) else T_PAVING)
				var tile := _pick_bordered_tile(
					is_n, is_s, is_w, is_e,
					T_PAV_NW, T_PAV_NE, T_PAV_SW, T_PAV_SE,
					T_PAV_N, T_PAV_S, T_PAV_W, T_PAV_E,
					inner
				)
				ground.set_cell(Vector2i(x, y), 0, tile)
			elif z == "plaza":
				var is_n := (zn == "grass")
				var is_s := (zs == "grass")
				var is_w := (zw == "grass")
				var is_e := (ze == "grass")
				var is_alt := (not is_n and not is_s and not is_w and not is_e and ((x % 4 == 0) and (y % 4 == 0)))
				var inner: Vector2i = T_PLAZA_ALT if is_alt else T_PLAZA
				var tile := _pick_bordered_tile(
					is_n, is_s, is_w, is_e,
					T_PLZ_NW, T_PLZ_NE, T_PLZ_SW, T_PLZ_SE,
					T_PLZ_N, T_PLZ_S, T_PLZ_W, T_PLZ_E,
					inner
				)
				ground.set_cell(Vector2i(x, y), 0, tile)
			elif z == "park":
				var is_n := (zn == "grass")
				var is_s := (zs == "grass")
				var is_w := (zw == "grass")
				var is_e := (ze == "grass")
				var tile := _pick_bordered_tile(
					is_n, is_s, is_w, is_e,
					T_PARK_NW, T_PARK_NE, T_PARK_SW, T_PARK_SE,
					T_PARK_N, T_PARK_S, T_PARK_W, T_PARK_E,
					T_PARK_TURF
				)
				ground.set_cell(Vector2i(x, y), 0, tile)
			elif z == "road":
				# Clean asphalt + subtle aggregate cracks
				var base_a := T_ASPHALT_CRACK if (_h2d(x, y, 59) % 27 == 0) else T_ASPHALT
				ground.set_cell(Vector2i(x, y), 0, base_a)

	# --- ROAD MARKINGS, DUAL-SIDED UNTIDAR KANSTIN CURBS, STORM DRAINS & ZEBRA CROSSINGS ---
	# North Main Road (y = 16..18, x = 1..106)
	for x in range(1, 107):
		# Top curb (y=16) with periodic storm drain grates!
		var north_tile := T_DRAIN_H if (x % 14 == 6) else T_CURB_N
		ground.set_cell(Vector2i(x, 16), 0, north_tile)
		# Center dashed line (y=17)
		if x < 68 or x > 70:
			ground.set_cell(Vector2i(x, 17), 0, T_ROAD_H)
		# Bottom curb (y=18) everywhere except the East Vertical Spine junction (x=68..70)
		if x < 68 or x > 70:
			ground.set_cell(Vector2i(x, 18), 0, T_CURB_S)

	# East Vertical Spine (x = 68..70, y = 19..61)
	for y in range(19, 62):
		ground.set_cell(Vector2i(68, y), 0, T_DRAIN_V if (y % 12 == 5) else T_CURB_W)
		ground.set_cell(Vector2i(69, y), 0, T_ROAD_V)
		ground.set_cell(Vector2i(70, y), 0, T_CURB_E)

	# South Main Road (y = 62..64, x = 1..70)
	for x in range(1, 71):
		if x < 68:
			ground.set_cell(Vector2i(x, 62), 0, T_DRAIN_H if (x % 14 == 8) else T_CURB_N)
			ground.set_cell(Vector2i(x, 63), 0, T_ROAD_H)
		if x < 70:
			ground.set_cell(Vector2i(x, 64), 0, T_CURB_S)
	# Crisp rounded SE corner join at (70, 64) + East curb along junction
	ground.set_cell(Vector2i(70, 62), 0, T_CURB_E)
	ground.set_cell(Vector2i(70, 63), 0, T_CURB_E)
	ground.set_cell(Vector2i(70, 64), 0, T_CURB_CORNER_SE)

	# 6 Crisp Pedestrian Zebra Crossings connecting major campus landmarks!
	for zx in [22, 23, 24, 48, 49, 50, 81, 82, 83]:
		ground.set_cell(Vector2i(zx, 16), 0, T_ZEBRA_H)
		ground.set_cell(Vector2i(zx, 17), 0, T_ZEBRA_H)
		ground.set_cell(Vector2i(zx, 18), 0, T_ZEBRA_H)
	for zx in [22, 23, 24, 48, 49, 50]:
		ground.set_cell(Vector2i(zx, 62), 0, T_ZEBRA_H)
		ground.set_cell(Vector2i(zx, 63), 0, T_ZEBRA_H)
		ground.set_cell(Vector2i(zx, 64), 0, T_ZEBRA_H)
	for zy in [43, 44, 45]:
		ground.set_cell(Vector2i(68, zy), 0, T_ZEBRA_V)
		ground.set_cell(Vector2i(69, zy), 0, T_ZEBRA_V)
		ground.set_cell(Vector2i(70, zy), 0, T_ZEBRA_V)

	# Untidar Golden Emblem inlaid into Rektorat ceremonial plaza!
	ground.set_cell(Vector2i(49, 40), 0, T_EMBLEM)
	ground.set_cell(Vector2i(50, 40), 0, T_EMBLEM)

	# Charming Organic Sandstone Stepping-Stone Walkways (natural garden leading lines!)
	var step_pts: Array = []
	# 1. From North Crossing (23, 19) gently down toward GKU Suparsono plaza
	for sy in range(19, 25):
		step_pts.append(Vector2i(23, sy))
	# 2. From North Crossing (82, 15) into NE Botanical Park & Gazebo
	for sy in range(13, 16):
		step_pts.append(Vector2i(82, sy))
	# 3. From South Crossing (23, 65) straight into Kantin dining patio + direct path to Bank & Kantin doors!
	for sy in range(65, 67):
		step_pts.append(Vector2i(23, sy))
	for sy in range(71, 82):
		step_pts.append(Vector2i(14, sy))
	# 4. From Halaman Selatan (65, 82..83) across to Masjid plaza
	step_pts.append(Vector2i(65, 82)); step_pts.append(Vector2i(65, 83))
	# 5. Seamless stepping-stone pedestrian promenade connecting Halaman Selatan -> Taman Masjid -> Teras FKIP 3!
	step_pts.append(Vector2i(66, 69)); step_pts.append(Vector2i(67, 69))
	step_pts.append(Vector2i(85, 69)); step_pts.append(Vector2i(86, 69))
	_paint_stepping_path(ground, grid, step_pts)

	# ------------------------------------------------------------------
	# 2. WallDecorationLayer (Alternating tropical flowerbeds!)
	# ------------------------------------------------------------------
	var wall_deco := TileMapLayer.new()
	wall_deco.name = "WallDecorationLayer"
	wall_deco.tile_set = tileset
	wall_deco.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(wall_deco)
	wall_deco.owner = root

	wall_deco.set_cell(Vector2i(42, 21), 0, T_FLOWERBED_1)
	wall_deco.set_cell(Vector2i(43, 21), 0, T_FLOWERBED_2)
	wall_deco.set_cell(Vector2i(54, 21), 0, T_FLOWERBED_2)
	wall_deco.set_cell(Vector2i(55, 21), 0, T_FLOWERBED_1)
	wall_deco.set_cell(Vector2i(39, 43), 0, T_FLOWERBED_1)
	wall_deco.set_cell(Vector2i(40, 43), 0, T_FLOWERBED_2)
	wall_deco.set_cell(Vector2i(46, 43), 0, T_FLOWERBED_2)
	wall_deco.set_cell(Vector2i(47, 43), 0, T_FLOWERBED_1)
	wall_deco.set_cell(Vector2i(56, 75), 0, T_FLOWERBED_1)
	wall_deco.set_cell(Vector2i(57, 75), 0, T_FLOWERBED_2)
	wall_deco.set_cell(Vector2i(62, 75), 0, T_FLOWERBED_2)
	wall_deco.set_cell(Vector2i(63, 75), 0, T_FLOWERBED_1)
	wall_deco.set_cell(Vector2i(78, 11), 0, T_FLOWERBED_1)
	wall_deco.set_cell(Vector2i(79, 11), 0, T_FLOWERBED_2)
	wall_deco.set_cell(Vector2i(89, 11), 0, T_FLOWERBED_2)
	wall_deco.set_cell(Vector2i(90, 11), 0, T_FLOWERBED_1)
	# Taman Masjid flowerbeds (SE Promenade!)
	wall_deco.set_cell(Vector2i(70, 68), 0, T_FLOWERBED_1)
	wall_deco.set_cell(Vector2i(71, 68), 0, T_FLOWERBED_2)
	wall_deco.set_cell(Vector2i(81, 68), 0, T_FLOWERBED_2)
	wall_deco.set_cell(Vector2i(82, 68), 0, T_FLOWERBED_1)

	# 2b. GroundAccents (Tree planter rings on paved plazas, ferns, root grass tufts, fallen petals)
	var ground_accents := Node2D.new()
	ground_accents.name = "GroundAccents"
	root.add_child(ground_accents)
	ground_accents.owner = root

	# ------------------------------------------------------------------
	# 3. YSortEntities
	# ------------------------------------------------------------------
	var y_sort := Node2D.new()
	y_sort.name = "YSortEntities"
	y_sort.y_sort_enabled = true
	root.add_child(y_sort)
	y_sort.owner = root

	# SolidObjectsLayer: Authentic UNTIDAR Batu-Candi + Iron Campus Perimeter Fence + Pillars!
	var solid := TileMapLayer.new()
	solid.name = "SolidObjectsLayer"
	solid.y_sort_enabled = true
	solid.tile_set = tileset
	solid.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	y_sort.add_child(solid)
	solid.owner = root

	for x in range(MAP_W_TILES):
		var is_pillar := (x == 0 or x == MAP_W_TILES - 1 or x % 6 == 0)
		var top_t := T_FENCE_PILLAR if is_pillar else T_FENCE_H
		solid.set_cell(Vector2i(x, 0), 0, top_t)
		solid.set_cell(Vector2i(x, MAP_H_TILES - 1), 0, top_t)
	for y in range(1, MAP_H_TILES - 1):
		if y >= 16 and y <= 18:
			continue # Main Campus Gate Road Entry!
		if y >= 62 and y <= 64:
			continue # South Campus Road Exit!
		var is_gate_post := (y == 15 or y == 19 or y == 61 or y == 65 or y % 6 == 0)
		var side_t := T_FENCE_PILLAR if is_gate_post else T_FENCE_V
		solid.set_cell(Vector2i(0, y), 0, side_t)
		solid.set_cell(Vector2i(MAP_W_TILES - 1, y), 0, side_t)

	# Lush manicured ornamental hedge accents tucked along road shoulders & garden flanks (clear opening for Dojo Gate!)
	for hx in [15, 16, 28, 29, 30, 31, 32, 33, 34]:
		solid.set_cell(Vector2i(hx, 19), 0, T_HEDGE)
	for hx in [62, 63, 64, 65]:
		solid.set_cell(Vector2i(hx, 19), 0, T_HEDGE)
	for hx in [3, 4, 5, 6, 7, 8, 9, 10, 11]:
		solid.set_cell(Vector2i(hx, 65), 0, T_HEDGE)

	# Player (spawns cleanly inside Gerbang Utama UNTIDAR welcoming boulevard!)
	var player_scene: PackedScene = load(PLAYER_SCENE)
	var player := player_scene.instantiate() as CharacterBody2D
	player.name = "Player"
	player.position = Vector2(114.0, 276.0)
	y_sort.add_child(player)
	player.owner = root

	# Buildings container (All 14 polished Untidar buildings — clean in-game signage without blueprint numbers!)
	var buildings := Node2D.new()
	buildings.name = "Buildings"
	buildings.y_sort_enabled = true
	y_sort.add_child(buildings)
	buildings.owner = root

	# North Row (Pixel-tight wall colliders flush with solid sprite masonry!)
	_add_building(buildings, root, "PosMasuk_6", "res://assets/buildings/bldg_pos_masuk.png", Vector2(96, 236), "Pos Keamanan", 140.0, 62.0, 3.0)
	_add_building(buildings, root, "GedungEkonomi_7", "res://assets/buildings/bldg_ekonomi.png", Vector2(386, 236), "Fakultas Ekonomi", 352.0, 104.0)
	_add_building(buildings, root, "GedungFKIP1_8", "res://assets/buildings/bldg_fkip_1.png", Vector2(956, 214), "Gedung FKIP 1", 344.0, 100.0)

	# Center-West & Center
	_add_building(buildings, root, "GKU_Suparsono_15", "res://assets/buildings/bldg_gku_suparsono.png", Vector2(426, 628), "GKU dr. H. R. Suparsono", 326.0, 130.0)
	_add_building(buildings, root, "Rektorat_16", "res://assets/buildings/bldg_rektorat.png", Vector2(792, 624), "Rektorat — Ruang Guild", 296.0, 124.0)
	_add_building(buildings, root, "Perpustakaan_14", "res://assets/buildings/bldg_perpus.png", Vector2(382, 962), "Perpustakaan UNTIDAR", 264.0, 100.0)
	_add_building(buildings, root, "GedungTeknik3_13", "res://assets/buildings/bldg_teknik_3.png", Vector2(836, 968), "Gedung Teknik 3", 432.0, 120.0)

	# East Column
	_add_building(buildings, root, "GedungTeknik1_11", "res://assets/buildings/bldg_teknik_1.png", Vector2(1540, 642), "Gedung Teknik 1", 248.0, 178.0)
	_add_building(buildings, root, "GedungTeknik2_12", "res://assets/buildings/bldg_teknik_2.png", Vector2(1414, 964), "Gedung Teknik 2", 516.0, 114.0)

	# South Row
	_add_building(buildings, root, "Bank_18", "res://assets/buildings/bldg_bank.png", Vector2(110, 1330), "Bank Kampus", 160.0, 80.0)
	_add_building(buildings, root, "Kantin_17", "res://assets/buildings/bldg_kantin.png", Vector2(364, 1330), "Kantin Kampus", 234.0, 82.0)
	_add_building(buildings, root, "GedungFKIP2_10", "res://assets/buildings/bldg_fkip_2.png", Vector2(680, 1336), "Gedung FKIP 2", 352.0, 104.0)
	_add_building(buildings, root, "TempatDoa_21", "res://assets/buildings/bldg_masjid.png", Vector2(1188, 1336), "Masjid Kampus", 236.0, 98.0)
	_add_building(buildings, root, "GedungFKIP3_9", "res://assets/buildings/bldg_fkip_3.png", Vector2(1526, 1336), "Gedung FKIP 3", 290.0, 98.0)

	# Interactables container
	var interactables := Node2D.new()
	interactables.name = "Interactables"
	interactables.y_sort_enabled = true
	y_sort.add_child(interactables)
	interactables.owner = root

	var guide_npc := _add_campus_npc(
		interactables, root, "GuideNPC", &"npc_guide", "Prof. Untidar",
		Vector2(752.0, 654.0), "", [], load(QUEST1_RES)
	)
	var extra_quests: Array[QuestData] = []
	for qp in [
		"res://resources/quests/quest_frontier_patrol.tres",
		"res://resources/quests/quest_labyrinth_trial.tres",
		"res://resources/quests/quest_dungeon_boss.tres",
	]:
		if ResourceLoader.exists(qp):
			var qr := load(qp) as QuestData
			if qr:
				extra_quests.append(qr)
	guide_npc.set("additional_quests", extra_quests)
	_add_campus_npc(
		interactables, root, "SatpamPosNPC", &"npc_satpam_pos", "Pak Budi (Satpam)",
		Vector2(174.0, 248.0), "res://assets/characters/npc/npc_satpam.png",
		[
			"Selamat pagi, Mahasiswa! Selamat datang di Kampus Tuguran Universitas Tidar.",
			"Parkiran motor ada di sebelah Fakultas Ekonomi, Barat GKU, dan Kompleks Teknik. Gunakan zebra cross saat menyeberang jalan kampus!"
		]
	)
	var kafra_campus := StaticBody2D.new()
	kafra_campus.name = "KafraCampusNPC"
	kafra_campus.position = Vector2(246.0, 250.0)
	kafra_campus.set_script(load("res://scripts/entities/kafra_npc.gd"))
	kafra_campus.set("npc_id", &"npc_kafra_campus")
	kafra_campus.set("outpost_name", "Pos Kafra Gerbang Kampus")
	kafra_campus.set("outpost_quest_id", &"")
	interactables.add_child(kafra_campus)
	kafra_campus.owner = root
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
		Vector2(1392.0, 718.0), "res://assets/characters/npc/npc_student_casual.png",
		[
			"Halo! Ini area Kompleks Fakultas Teknik — Gedung Teknik 1 yang panjang di utara, Teknik 2 di selatan, dan Teknik 3 di seberang jalan.",
			"Parkiran di tengah sini selalu ramai motor kalau jam praktikum laboratorium!"
		]
	)
	var kantin_npc := _add_campus_npc(
		interactables, root, "PenjagaKantinNPC", &"npc_kantin", "Tika (Pelayan Kantin)",
		Vector2(324.0, 1106.0), "res://assets/characters/npc/npc_kantin_vendor.png",
		[
			"Kantin Kampus BUKA! Yuk masuk lewat pintu depan gedung Kantin di selatan patio ini — Mbak Sari & Pak Jono siap menyajikan Kupat Tahu Magelang, Es Kopi Susu, dan Nasi Rames Komplit!",
			"Kalau lagi buru-buru, kamu juga bisa langsung pesan menu atau jual hasil buruan lewat daftar Kantin di sini!"
		]
	)
	kantin_npc.set("opens_shop_after_dialogue", true)

	# Bengkel Fakultas Teknik — Senior Pandai Besi ("Mas Bima — Bengkel FT") + Meja Tempa!
	var blacksmith_npc := _add_campus_npc(
		interactables, root, "BlacksmithFTNPC", &"npc_blacksmith_ft", "Mas Bima — Bengkel FT",
		Vector2(1432.0, 668.0), "res://assets/characters/npc/npc_blacksmith_ft.png",
		[
			"Halo, Bro! Selamat datang di Bengkel Tempa Fakultas Teknik UNTIDAR! Punya Lendir Slime, Taring Liar dari Lembah Tidar, atau Inti Kristal Dungeon?",
			"Serahkan ke mejaku — bisa kutempa senjata & armormu sampai +3, atau kita racik Pedang Kristal Tidar & Cincin Pemburu Tidar!"
		]
	)
	blacksmith_npc.set("opens_forge_after_dialogue", true)

	var anvil := StaticBody2D.new()
	anvil.name = "ForgeWorkbench"
	var a_tex := load("res://assets/objects/campus/prop_anvil.png") as Texture2D
	var a_th: float = float(a_tex.get_height()) if a_tex else 28.0
	var a_orig_off: float = -a_th * 0.5 + 3.0
	var a_shift: float = 10.0 - (a_orig_off + _measure_solid_bot_from_center(a_tex, 1))
	anvil.position = Vector2(1476.0, 668.0 - a_shift)
	anvil.y_sort_enabled = true
	anvil.collision_layer = 1
	anvil.collision_mask = 0
	anvil.set_script(load("res://scripts/objects/forge_station.gd"))
	var a_spr := Sprite2D.new()
	a_spr.name = "Sprite2D"
	a_spr.texture = a_tex
	a_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	a_spr.offset = Vector2(0.0, a_orig_off + a_shift)
	anvil.add_child(a_spr)
	var a_col := CollisionShape2D.new()
	a_col.name = "CollisionShape2D"
	var a_rect := RectangleShape2D.new()
	a_rect.size = Vector2(36.0, 14.0)
	a_col.shape = a_rect
	a_col.position = Vector2(0.0, 4.5 - 7.0)
	anvil.add_child(a_col)
	interactables.add_child(anvil)
	anvil.owner = root
	a_spr.owner = root
	a_col.owner = root
	_add_campus_npc(
		interactables, root, "PustakawanNPC", &"npc_perpus", "Nadia (Mahasiswa FKIP)",
		Vector2(332.0, 982.0), "res://assets/characters/npc/npc_student_female.png",
		[
			"Perpustakaan UNTIDAR tenang banget buat baca referensi dan menyusun strategi petualangan.",
			"Di seberangnya juga langsung akses ke Kantin dan Bank Kampus kalau butuh istirahat."
		]
	)

	var door_scene: PackedScene = load(DOOR_SCENE)
	var gku_door := door_scene.instantiate() as Node2D
	gku_door.name = "GKUDoor"
	gku_door.position = Vector2(426.0, 640.0)
	gku_door.set("target_scene_path", "res://scenes/world/gku_interior.tscn")
	gku_door.set("target_spawn_id", &"from_outdoor")
	gku_door.set("door_label", "Masuk GKU dr. H. R. Suparsono")
	gku_door.set("hide_visual_sprite", true)
	interactables.add_child(gku_door)
	gku_door.owner = root

	var rektorat_door := door_scene.instantiate() as Node2D
	rektorat_door.name = "RektoratDoor"
	rektorat_door.position = Vector2(792.0, 636.0)
	rektorat_door.set("target_scene_path", "res://scenes/world/rektorat_guild_interior.tscn")
	rektorat_door.set("target_spawn_id", &"from_campus")
	rektorat_door.set("door_label", "Masuk Rektorat — Ruang Guild")
	rektorat_door.set("hide_visual_sprite", true)
	interactables.add_child(rektorat_door)
	rektorat_door.owner = root

	var perpus_door := door_scene.instantiate() as Node2D
	perpus_door.name = "PerpusDoor"
	perpus_door.position = Vector2(382.0, 974.0)
	perpus_door.set("target_scene_path", "res://scenes/world/perpus_interior.tscn")
	perpus_door.set("target_spawn_id", &"from_campus")
	perpus_door.set("door_label", "Masuk Perpustakaan UNTIDAR")
	perpus_door.set("hide_visual_sprite", true)
	interactables.add_child(perpus_door)
	perpus_door.owner = root

	# South Row Interiors: Kantin Kampus (Tavern), Bank Kampus (20-Slot Vault), & Masjid Kampus (Sanctuary)!
	var kantin_door := door_scene.instantiate() as Node2D
	kantin_door.name = "KantinDoor"
	kantin_door.position = Vector2(364.0, 1340.0)
	kantin_door.set("target_scene_path", "res://scenes/world/kantin_interior.tscn")
	kantin_door.set("target_spawn_id", &"from_campus")
	kantin_door.set("door_label", "Masuk Kantin Kampus (Kuliner Magelang)")
	kantin_door.set("hide_visual_sprite", true)
	interactables.add_child(kantin_door)
	kantin_door.owner = root

	var bank_door := door_scene.instantiate() as Node2D
	bank_door.name = "BankDoor"
	bank_door.position = Vector2(110.0, 1340.0)
	bank_door.set("target_scene_path", "res://scenes/world/bank_interior.tscn")
	bank_door.set("target_spawn_id", &"from_campus")
	bank_door.set("door_label", "Masuk Bank Kampus (Brankas 20 Slot)")
	bank_door.set("hide_visual_sprite", true)
	interactables.add_child(bank_door)
	bank_door.owner = root

	var masjid_door := door_scene.instantiate() as Node2D
	masjid_door.name = "MasjidDoor"
	masjid_door.position = Vector2(1188.0, 1348.0)
	masjid_door.set("target_scene_path", "res://scenes/world/masjid_interior.tscn")
	masjid_door.set("target_spawn_id", &"from_campus")
	masjid_door.set("door_label", "Masuk Masjid Kampus (Sanctuary)")
	masjid_door.set("hide_visual_sprite", true)
	interactables.add_child(masjid_door)
	masjid_door.owner = root

	# Direct Dojo Portal Gate right along the first-spawn boulevard for instant Combat Training access!
	var dojo_door := door_scene.instantiate() as Node2D
	dojo_door.name = "TrainingArenaDoor"
	dojo_door.position = Vector2(302.0, 310.0)
	dojo_door.set("target_scene_path", "res://scenes/world/training_arena.tscn")
	dojo_door.set("target_spawn_id", &"from_campus")
	dojo_door.set("door_label", "Masuk Arena Training Combat")
	dojo_door.set("hide_visual_sprite", true)
	interactables.add_child(dojo_door)
	dojo_door.owner = root

	# Combat Arena Portal right east of Rektorat / Prof. Untidar for Quest 1 (Slime Hunt)!
	var combat_door := door_scene.instantiate() as Node2D
	combat_door.name = "CombatArenaDoor"
	combat_door.position = Vector2(1018.0, 644.0)
	combat_door.set("target_scene_path", "res://scenes/world/combat_arena.tscn")
	combat_door.set("target_spawn_id", &"from_outdoor")
	combat_door.set("door_label", "Masuk Arena Tempur (Quest Slime)")
	combat_door.set("hide_visual_sprite", true)
	interactables.add_child(combat_door)
	combat_door.owner = root

	# East-North Campus Road Exit -> Anime Dungeon Frontier Hub!
	var frontier_door := door_scene.instantiate() as Node2D
	frontier_door.name = "DungeonFrontierDoor"
	frontier_door.position = Vector2(1698.0, 280.0)
	frontier_door.set("target_scene_path", "res://scenes/world/dungeon_frontier.tscn")
	frontier_door.set("target_spawn_id", &"from_campus")
	frontier_door.set("door_label", "Keluar ke Zona Dungeon")
	frontier_door.set("hide_visual_sprite", true)
	interactables.add_child(frontier_door)
	frontier_door.owner = root

	# East-South Campus Road Exit -> Open-World Untidar Wilds (Lembah & Hutan Pinggiran Tidar)!
	var wilds_door := door_scene.instantiate() as Node2D
	wilds_door.name = "UntidarWildsDoor"
	wilds_door.position = Vector2(1700.0, 1016.0)
	wilds_door.set("target_scene_path", "res://scenes/world/untidar_wilds.tscn")
	wilds_door.set("target_spawn_id", &"from_campus")
	wilds_door.set("door_label", "Keluar ke Lembah Tidar (Open World)")
	wilds_door.set("hide_visual_sprite", true)
	interactables.add_child(wilds_door)
	wilds_door.owner = root

	_add_info_board(
		interactables, root, "BoardGerbangWilds", Vector2(1632.0, 982.0),
		"Gerbang Tenggara — Lembah Tidar & Medan Petualangan RO",
		"JALUR EKSPLORASI OPEN WORLD & MEDAN PETUALANGAN LUAS!\nDi luar gerbang tenggara ini terbentang Lembah Tidar, lalu Warp Portal timur menuju 3 medan besar terhubung:\n• Greenwind Plains (Lv.1-5) — Padang rumput, Pos Kafra & MVP King Poring.\n• Moonshade Forest (Lv.5-10) — Hutan rimba, Serigala Pack & MVP Moonlight Fox.\n• Sunscorch Ruins (Lv.9-15) — Gurun reruntuhan, Oasis & MVP Pharaoh Guardian.\n• Tips: Tekan [X] untuk duduk istirahat cepat & buru Monster Card langka!"
	)

	_add_info_board(
		interactables, root, "BoardGerbangDungeon", Vector2(1632.0, 236.0),
		"Gerbang Timur — Zona Dungeon",
		"PERINGATAN GUILD PETUALANG UNTIDAR!\nDi luar gerbang ini terbentang Zona Gerbang Dungeon & Labirin Bawah Tanah.\n• Siapkan HP Potion dan perlengkapan sebelum melangkah keluar!\n• Kontrol: [Shift] Sprint, [Space] Dash, [F] Guard / Perfect Parry.\n• Gerbang Rift Dungeon membutuhkan Kunci Labirin dari Quest Prof. Untidar."
	)

	_add_info_board(
		interactables, root, "BoardPosMasuk", Vector2(188.0, 236.0),
		"Selamat Datang di Kampus Tuguran UNTIDAR!",
		"Peta Kampus Utama:\n• Utara: Fakultas Ekonomi, Parkir Utara, FKIP 1, Taman Timur Laut\n• Ujung Jalan Timur-Utara: Gerbang Timur menuju Zona Dungeon!\n• Tengah: GKU Suparsono, Rektorat / Guild, Taman Tengah, Parkir Utama, Perpustakaan\n• Timur & Selatan: Kompleks Teknik, Bank, Kantin, FKIP 2 & 3, Masjid / Tempat Doa"
	)
	_add_info_board(
		interactables, root, "BoardRektorat", Vector2(686.0, 648.0),
		"Gedung Rektorat — Ruang Guild",
		"Pusat pendaftaran misi petualang Universitas Tidar.\n• Bicaralah dengan Prof. Untidar di depan lobi untuk menerima misi!\n• Arena Tempur Slime berada di sisi timur Rektorat.\n• Ikuti Jalan Utama Utara ke arah timur menuju Gerbang Timur (Zona Dungeon)!"
	)
	_add_info_board(
		interactables, root, "BoardKantin", Vector2(212.0, 1120.0),
		"Kantin Buka! Masuk ke Dalam — Kuliner Magelang & Bank Kampus",
		"DERETAN SELATAN KAMPUS TUGURAN:\n• Kantin Kampus (Masuk pintu depan): Temui Mbak Sari (Toko + Quest Resep Spesial) & Pak Jono (Kupat Tahu Magelang, Es Kopi Susu, Nasi Rames Buff!).\n• Bank Kampus (Sebelah barat Kantin): Akses Brankas Penyimpanan 20 Slot gratis!\n• Ikuti jalan setapak batu di kanan ATM menuju pintu depan Bank & Kantin."
	)
	_add_info_board(
		interactables, root, "BoardParkirUtama", Vector2(892.0, 736.0),
		"Parkiran Utama & Halte Bus Kampus",
		"Area khusus menaruh kendaraan mahasiswa, tamu, dan halte Bus Kampus UNTIDAR."
	)
	_add_info_board(
		interactables, root, "BoardTamanMasjid", Vector2(1152.0, 1094.0),
		"Taman Masjid & Teras FKIP 3",
		"Taman teduh dengan gazebo baca, meja diskusi outdoor, serta akses langsung menuju Masjid Kampus dan Gedung FKIP 3."
	)

	var chest_scene: PackedScene = load(CHEST_SCENE)
	var chest := chest_scene.instantiate() as StaticBody2D
	chest.name = "CampusWelcomeChest"
	chest.position = Vector2(736.0, 726.0)
	chest.y_sort_enabled = true
	chest.collision_mask = 0
	chest.set("chest_id", &"campus_tuguran_welcome_chest")
	chest.set("reward_item_id", &"health_potion")
	chest.set("reward_quantity", 2)
	chest.set("reward_gold", 25)
	chest.set("reward_text", "Mendapatkan 2x Health Potion (Bekal Maba)!")
	interactables.add_child(chest)
	chest.owner = root

	# Campus Props
	var props := Node2D.new()
	props.name = "CampusProps"
	props.y_sort_enabled = true
	y_sort.add_child(props)
	props.owner = root

	_add_solid_prop(props, root, "TamanUtaraFountain", "res://assets/objects/campus/prop_fountain_sheet.png", Vector2(784, 366), Vector2(58, 28), -10.0, 4)
	_add_solid_prop(props, root, "UntidarMonument", "res://assets/objects/campus_gate_sign.png", Vector2(616, 366), Vector2(66, 18), -6.0)
	_add_solid_prop(props, root, "FlagpoleGKU", "res://assets/objects/campus/prop_flagpole_sheet.png", Vector2(604, 634), Vector2(18, 12), -4.0, 4, -4.0)
	_add_solid_prop(props, root, "FlagpoleRektorat", "res://assets/objects/campus/prop_flagpole_sheet.png", Vector2(630, 634), Vector2(18, 12), -4.0, 4, -4.0)
	_add_solid_prop(props, root, "GazeboTamanTengah", "res://assets/objects/campus/prop_gazebo.png", Vector2(648, 742), Vector2(70, 28), -10.0)
	_add_solid_prop(props, root, "GazeboSelatan", "res://assets/objects/campus/prop_gazebo.png", Vector2(954, 1276), Vector2(70, 28), -10.0)
	_add_solid_prop(props, root, "GazeboTimurLaut", "res://assets/objects/campus/prop_gazebo.png", Vector2(1344, 152), Vector2(70, 28), -10.0)
	_add_solid_prop(props, root, "GazeboMasjid", "res://assets/objects/campus/prop_gazebo.png", Vector2(1218, 1116), Vector2(70, 28), -10.0)
	var bus_utama := _add_solid_prop(props, root, "BusShelterUtama", "res://assets/objects/campus/prop_bus_shelter.png", Vector2(1040, 718), Vector2(70, 22), -8.0)
	var ft_utama := Node2D.new()
	ft_utama.name = "FastTravelStop"
	ft_utama.set_script(load("res://scripts/objects/fast_travel_stop.gd"))
	ft_utama.set("waypoint_id", &"campus_rektorat")
	ft_utama.set("stop_label", "Naik Bus Kampus / Fast Travel (Halte Utama)")
	ft_utama.set("interact_radius", 48.0)
	bus_utama.add_child(ft_utama)
	ft_utama.owner = root

	var bus_utara := _add_solid_prop(props, root, "BusShelterUtara", "res://assets/objects/campus/prop_bus_shelter.png", Vector2(1248, 246), Vector2(70, 22), -8.0)
	var ft_utara := Node2D.new()
	ft_utara.name = "FastTravelStop"
	ft_utara.set_script(load("res://scripts/objects/fast_travel_stop.gd"))
	ft_utara.set("waypoint_id", &"campus_gate")
	ft_utara.set("stop_label", "Naik Bus Kampus / Fast Travel (Halte Utara)")
	ft_utara.set("interact_radius", 48.0)
	bus_utara.add_child(ft_utara)
	ft_utara.owner = root
	_add_solid_prop(props, root, "ATMBoothBank", "res://assets/objects/campus/prop_atm_booth.png", Vector2(204, 1330), Vector2(26, 20), -7.0)

	# Iconic Gerbang Utama UNTIDAR flanking West main campus road entry (pillars Y-sorted, arch on OverheadLayer!)
	_add_solid_prop(props, root, "GerbangPillarNorth", "res://assets/objects/campus/prop_gerbang_pillar.png", Vector2(44, 248), Vector2(30, 18), -6.0)
	_add_solid_prop(props, root, "GerbangPillarSouth", "res://assets/objects/campus/prop_gerbang_pillar.png", Vector2(44, 316), Vector2(30, 18), -6.0)

	# Combat Training Dojo Gate right beside first-spawn welcoming boulevard!
	_add_solid_prop(props, root, "DojoPortalGate", "res://assets/objects/dojo_portal_gate.png", Vector2(302, 320), Vector2(44, 16), -4.0)
	var dojo_lbl := Label.new()
	dojo_lbl.name = "DojoGateLabel"
	dojo_lbl.text = "Arena Training"
	dojo_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dojo_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dojo_lbl.position = Vector2(256, 256)
	dojo_lbl.custom_minimum_size = Vector2(92, 0)
	var dojo_font := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	if dojo_font:
		dojo_lbl.add_theme_font_override("font", dojo_font)
	dojo_lbl.add_theme_font_size_override("font_size", 8)
	dojo_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42))
	dojo_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.14, 1.0))
	dojo_lbl.add_theme_constant_override("outline_size", 2)
	props.add_child(dojo_lbl)
	dojo_lbl.owner = root

	# Combat Arena Gate visual arch + crisp nameplate east of Rektorat
	var combat_gate := _add_solid_prop(props, root, "CombatPortalGate", "res://assets/objects/dojo_portal_gate.png", Vector2(1018, 654), Vector2(44, 16), -4.0)
	var combat_spr := combat_gate.get_node_or_null("Sprite2D") as Sprite2D
	if combat_spr:
		combat_spr.modulate = Color(1.0, 0.86, 0.78, 1.0)
	var combat_lbl := Label.new()
	combat_lbl.name = "CombatGateLabel"
	combat_lbl.text = "Arena Tempur"
	combat_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	combat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	combat_lbl.position = Vector2(972, 590)
	combat_lbl.custom_minimum_size = Vector2(92, 0)
	if dojo_font:
		combat_lbl.add_theme_font_override("font", dojo_font)
	combat_lbl.add_theme_font_size_override("font_size", 8)
	combat_lbl.add_theme_color_override("font_color", Color(1.0, 0.68, 0.42))
	combat_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.14, 1.0))
	combat_lbl.add_theme_constant_override("outline_size", 2)
	props.add_child(combat_lbl)
	combat_lbl.owner = root

	# East-North Campus Exit Gate Pillars flanking North Main Avenue toward Zona Dungeon!
	_add_solid_prop(props, root, "EastDungeonPillarNorth", "res://assets/objects/campus/prop_gerbang_pillar.png", Vector2(1676, 248), Vector2(30, 18), -6.0)
	_add_solid_prop(props, root, "EastDungeonPillarSouth", "res://assets/objects/campus/prop_gerbang_pillar.png", Vector2(1676, 316), Vector2(30, 18), -6.0)

	# East-North Dungeon Frontier Gate crisp nameplate + RPG wayfinder signpost
	var east_dungeon_lbl := Label.new()
	east_dungeon_lbl.name = "EastDungeonGateLabel"
	east_dungeon_lbl.text = "Zona Dungeon →"
	east_dungeon_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	east_dungeon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	east_dungeon_lbl.position = Vector2(1608, 212)
	east_dungeon_lbl.custom_minimum_size = Vector2(114, 0)
	east_dungeon_lbl.z_index = 9
	if dojo_font:
		east_dungeon_lbl.add_theme_font_override("font", dojo_font)
	east_dungeon_lbl.add_theme_font_size_override("font_size", 8)
	east_dungeon_lbl.add_theme_color_override("font_color", Color(0.56, 0.92, 1.0))
	east_dungeon_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.16, 1.0))
	east_dungeon_lbl.add_theme_constant_override("outline_size", 2)
	props.add_child(east_dungeon_lbl)
	east_dungeon_lbl.owner = root

	# RPG Directional Campus Wayfinder Signposts guiding exploration at major intersections!
	_add_solid_prop(props, root, "SignpostUtara", "res://assets/objects/campus/prop_signpost_rpg.png", Vector2(344, 318), Vector2(16, 10), -3.0)
	_add_solid_prop(props, root, "SignpostTimur", "res://assets/objects/campus/prop_signpost_rpg.png", Vector2(1068, 742), Vector2(16, 10), -3.0)
	_add_solid_prop(props, root, "SignpostSelatan", "res://assets/objects/campus/prop_signpost_rpg.png", Vector2(344, 1060), Vector2(16, 10), -3.0)
	_add_solid_prop(props, root, "SignpostMasjid", "res://assets/objects/campus/prop_signpost_rpg.png", Vector2(1374, 1114), Vector2(16, 10), -3.0)
	_add_solid_prop(props, root, "SignpostDungeonTimur", "res://assets/objects/campus/prop_signpost_rpg.png", Vector2(1636, 314), Vector2(16, 10), -3.0)
	_add_solid_prop(props, root, "SignpostWildsSE", "res://assets/objects/campus/prop_signpost_rpg.png", Vector2(1642, 1056), Vector2(16, 10), -3.0)
	_add_solid_prop(props, root, "WildsGatePillarN", "res://assets/objects/campus/prop_gerbang_pillar.png", Vector2(1682, 982), Vector2(30, 18), -6.0)
	_add_solid_prop(props, root, "WildsGatePillarS", "res://assets/objects/campus/prop_gerbang_pillar.png", Vector2(1682, 1054), Vector2(30, 18), -6.0)

	var wilds_gate_lbl := Label.new()
	wilds_gate_lbl.name = "WildsGateLabel"
	wilds_gate_lbl.text = "Lembah Tidar (Open World) →"
	wilds_gate_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wilds_gate_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wilds_gate_lbl.position = Vector2(1544.0, 960.0)
	wilds_gate_lbl.custom_minimum_size = Vector2(146.0, 0.0)
	wilds_gate_lbl.z_index = 9
	if dojo_font:
		wilds_gate_lbl.add_theme_font_override("font", dojo_font)
	wilds_gate_lbl.add_theme_font_size_override("font_size", 8)
	wilds_gate_lbl.add_theme_color_override("font_color", Color(0.64, 1.0, 0.62))
	wilds_gate_lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.06, 1.0))
	wilds_gate_lbl.add_theme_constant_override("outline_size", 2)
	props.add_child(wilds_gate_lbl)
	wilds_gate_lbl.owner = root

	var forge_lbl := Label.new()
	forge_lbl.name = "ForgeFTLabel"
	forge_lbl.text = "Bengkel Tempa FT"
	forge_lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	forge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	forge_lbl.position = Vector2(1402.0, 634.0)
	forge_lbl.custom_minimum_size = Vector2(108.0, 0.0)
	forge_lbl.z_index = 9
	if dojo_font:
		forge_lbl.add_theme_font_override("font", dojo_font)
	forge_lbl.add_theme_font_size_override("font_size", 8)
	forge_lbl.add_theme_color_override("font_color", Color(1.0, 0.80, 0.36))
	forge_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.05, 0.04, 1.0))
	forge_lbl.add_theme_constant_override("outline_size", 2)
	props.add_child(forge_lbl)
	forge_lbl.owner = root

	# Outdoor Umbrella Dining & Study Tables (Kantin Patio + Teras Santai FKIP 3!)
	var kantin_tables := [
		Vector2(284, 1116), Vector2(360, 1116), Vector2(436, 1116),
		Vector2(1446, 1112), Vector2(1516, 1112),
	]
	for i in range(kantin_tables.size()):
		_add_solid_prop(props, root, "KantinTable_%d" % i, "res://assets/objects/campus/prop_kantin_table.png", kantin_tables[i], Vector2(38, 18), -6.0)

	var planters := [
		Vector2(294, 242), Vector2(478, 242),
		Vector2(334, 638), Vector2(518, 638),
		Vector2(732, 634), Vector2(852, 634),
		Vector2(1116, 1344), Vector2(1260, 1344),
		Vector2(1108, 1094), Vector2(1328, 1094),
		Vector2(1408, 1084), Vector2(1548, 1084),
	]
	for i in range(planters.size()):
		_add_solid_prop(props, root, "Planter_%d" % i, "res://assets/objects/campus/prop_planter_box.png", planters[i], Vector2(38, 13), -5.0)

	var bins := [
		Vector2(266, 638), Vector2(934, 634), Vector2(248, 1122),
		Vector2(604, 748), Vector2(1046, 978), Vector2(1324, 1344),
		Vector2(1268, 1134), Vector2(1552, 1130),
	]
	for i in range(bins.size()):
		_add_solid_prop(props, root, "TrashBin_%d" % i, "res://assets/objects/campus/prop_trash_bins.png", bins[i], Vector2(31, 13), -4.0)

	var park_signs := [
		Vector2(598, 242), Vector2(228, 356), Vector2(1168, 356),
		Vector2(836, 752), Vector2(1168, 1052), Vector2(506, 1076),
		Vector2(1570, 1106),
	]
	for i in range(park_signs.size()):
		_add_solid_prop(props, root, "ParkSign_%d" % i, "res://assets/objects/campus/prop_parking_sign.png", park_signs[i], Vector2(10, 8), -2.0)

	# =====================================================================
	# ULTRA-DENSE INDONESIAN CAMPUS PARKING LOTS (~310 Student Scooters + Cars + Bus!)
	# All 8 official parking zones densely packed with >=32px walkable aisles & 9 varied sprites!
	# =====================================================================
	var mh_a := "res://assets/objects/campus/veh_motor_row_h.png"
	var mh_b := "res://assets/objects/campus/veh_motor_row_h_alt.png"
	var mh_w := "res://assets/objects/campus/veh_motor_row_h_warm.png"
	var mh_p := "res://assets/objects/campus/veh_motor_pair_h.png"
	var mv_a := "res://assets/objects/campus/veh_motor_row_v.png"
	var mv_b := "res://assets/objects/campus/veh_motor_row_v_alt.png"
	var mv_l := "res://assets/objects/campus/veh_motor_row_v_left.png"
	var mv_la := "res://assets/objects/campus/veh_motor_row_v_left_alt.png"
	var mv_s := "res://assets/objects/campus/veh_motor_single_v.png"

	# 1. Parkiran Utara (x: 592..768, y: 48..256 — 5 tight scooter rows + 2 cars = 40 scooters + 2 cars!)
	var utara_rows := [
		[70, mh_a, mh_b],
		[102, mh_w, mh_a],
		[134, mh_b, mh_w],
		[166, mh_a, mh_b],
		[198, mh_w, mh_a],
	]
	for i in range(utara_rows.size()):
		var ry: float = float(utara_rows[i][0])
		_add_solid_prop(props, root, "MotorU_L%d" % i, str(utara_rows[i][1]), Vector2(634, ry), Vector2(66, 18), -6.0)
		_add_solid_prop(props, root, "MotorU_R%d" % i, str(utara_rows[i][2]), Vector2(716, ry), Vector2(66, 18), -6.0)
	_add_solid_prop(props, root, "CarU_2", "res://assets/objects/campus/veh_car_red.png", Vector2(642, 232), Vector2(46, 18), -6.0)
	_add_solid_prop(props, root, "CarU_1", "res://assets/objects/campus/veh_car_silver.png", Vector2(724, 232), Vector2(46, 18), -6.0)

	# 2. Halaman Depan FKIP 1 (x: 768..1152, y: 192..256 — neat front wings leaving center entrance 920..992 wide open!)
	_add_solid_prop(props, root, "MotorFKIP1_1", mh_w, Vector2(812, 244), Vector2(66, 18), -6.0)
	_add_solid_prop(props, root, "MotorFKIP1_2", mh_b, Vector2(886, 244), Vector2(66, 18), -6.0)
	_add_solid_prop(props, root, "MotorFKIP1_3", mh_a, Vector2(1024, 244), Vector2(66, 18), -6.0)
	_add_solid_prop(props, root, "MotorFKIP1_4", mh_w, Vector2(1098, 244), Vector2(66, 18), -6.0)

	# 3. Parkiran Barat GKU (x: 32..240, y: 336..640 — 3 full vertical columns with >=40px twin aisles!)
	var gku_ys := [392.0, 460.0, 528.0, 596.0]
	for i in range(gku_ys.size()):
		var gy: float = gku_ys[i]
		_add_solid_prop(props, root, "MotorB_L%d" % i, mv_a if i % 2 == 0 else mv_b, Vector2(52, gy), Vector2(26, 52), -14.0)
		_add_solid_prop(props, root, "MotorB_C%d" % i, mv_l if i % 2 == 0 else mv_la, Vector2(118, gy), Vector2(26, 52), -14.0)
	_add_solid_prop(props, root, "MotorB_R0", mv_la, Vector2(204, 392), Vector2(26, 52), -14.0)
	_add_solid_prop(props, root, "CarB_1", "res://assets/objects/campus/veh_car_navy.png", Vector2(198, 464), Vector2(46, 18), -6.0)
	_add_solid_prop(props, root, "CarB_2", "res://assets/objects/campus/veh_car_silver.png", Vector2(198, 526), Vector2(46, 18), -6.0)
	_add_solid_prop(props, root, "MotorB_R3", mv_l, Vector2(204, 596), Vector2(26, 52), -14.0)

	# 4. Halaman Tengah Barat Courtyard (x: 32..528, y: 640..752 — 2 packed rows with 32px aisle & clear GKU front exit!)
	var bc_row1_specs := [
		[84, mh_a, Vector2(66, 18)],
		[166, mh_w, Vector2(66, 18)],
		[248, mh_b, Vector2(66, 18)],
		[330, mh_a, Vector2(66, 18)],
		[484, mh_p, Vector2(34, 18)],
	]
	for i in range(bc_row1_specs.size()):
		_add_solid_prop(props, root, "MotorBC_N%d" % i, str(bc_row1_specs[i][1]), Vector2(float(bc_row1_specs[i][0]), 682), bc_row1_specs[i][2], -6.0)
	var bc_row2_xs := [76, 156, 236, 316, 396, 476]
	var bc_row2_tex := [mh_b, mh_a, mh_w, mh_b, mh_a, mh_w]
	for i in range(bc_row2_xs.size()):
		_add_solid_prop(props, root, "MotorBC_S%d" % i, bc_row2_tex[i], Vector2(float(bc_row2_xs[i]), 732), Vector2(66, 18), -6.0)

	# 5. Parkiran Perpustakaan Barat (x: 32..224, y: 752..960 — 3 vertical columns with >=34px aisles!)
	var perpus_ys := [796.0, 864.0, 932.0]
	for i in range(perpus_ys.size()):
		var py: float = perpus_ys[i]
		_add_solid_prop(props, root, "MotorBP_L%d" % i, mv_b if i % 2 == 0 else mv_a, Vector2(52, py), Vector2(26, 52), -14.0)
		_add_solid_prop(props, root, "MotorBP_C%d" % i, mv_la if i % 2 == 0 else mv_l, Vector2(116, py), Vector2(26, 52), -14.0)
	_add_solid_prop(props, root, "MotorBP_R0", mv_l, Vector2(188, 796), Vector2(26, 52), -14.0)
	_add_solid_prop(props, root, "CarBP_1", "res://assets/objects/campus/veh_car_red.png", Vector2(186, 866), Vector2(46, 18), -6.0)
	_add_solid_prop(props, root, "MotorBP_R2", mv_la, Vector2(188, 932), Vector2(26, 52), -14.0)

	# Parkiran Utama & Halte Bus Kampus (+ neat scooter bay along south plaza curb!)
	_add_solid_prop(props, root, "UntidarBus", "res://assets/objects/campus/veh_campus_bus.png", Vector2(936, 712), Vector2(92, 26), -8.0)
	_add_solid_prop(props, root, "CarUtama_1", "res://assets/objects/campus/veh_car_red.png", Vector2(852, 716), Vector2(46, 18), -6.0)
	_add_solid_prop(props, root, "MotorUtama_1", mh_w, Vector2(976, 752), Vector2(66, 18), -6.0)

	# 6. Parkiran Kompleks Teknik Utara (3 dense columns, 48px aisles!) & Courtyard Teknik 1–2 (2 rows, clear Dimas FT plaza!)
	var tek_ys := [402.0, 468.0, 534.0, 600.0]
	for i in range(tek_ys.size()):
		var ty: float = tek_ys[i]
		_add_solid_prop(props, root, "MotorT_L%d" % i, mv_a if i % 2 == 0 else mv_b, Vector2(1178, ty), Vector2(26, 52), -14.0)
		_add_solid_prop(props, root, "MotorT_C%d" % i, mv_l if i % 2 == 0 else mv_la, Vector2(1252, ty), Vector2(26, 52), -14.0)
	_add_solid_prop(props, root, "MotorT_R0", mv_la, Vector2(1336, 402), Vector2(26, 52), -14.0)
	_add_solid_prop(props, root, "CarT_1", "res://assets/objects/campus/veh_car_navy.png", Vector2(1332, 468), Vector2(46, 18), -6.0)
	_add_solid_prop(props, root, "CarT_2", "res://assets/objects/campus/veh_car_silver.png", Vector2(1332, 532), Vector2(46, 18), -6.0)
	_add_solid_prop(props, root, "MotorT_R3", mv_l, Vector2(1336, 600), Vector2(26, 52), -14.0)
	# Courtyard between Teknik 1 & Teknik 2 (open front bay for Bengkel FT at 1432..1476, 668!)
	var th_n_specs := [
		[1200, mh_b, Vector2(66, 18)],
		[1280, mh_a, Vector2(66, 18)],
		[1360, mh_w, Vector2(66, 18)],
		[1556, mh_b, Vector2(66, 18)],
		[1636, mh_w, Vector2(66, 18)],
	]
	for i in range(th_n_specs.size()):
		_add_solid_prop(props, root, "MotorTH_N%d" % i, str(th_n_specs[i][1]), Vector2(float(th_n_specs[i][0]), 680), th_n_specs[i][2], -6.0)
	var th_s_specs := [
		[1200, mh_w],
		[1280, mh_b],
		[1474, mh_b],
		[1554, mh_a],
		[1634, mh_w],
	]
	for i in range(th_s_specs.size()):
		_add_solid_prop(props, root, "MotorTH_S%d" % i, str(th_s_specs[i][1]), Vector2(float(th_s_specs[i][0]), 732), Vector2(66, 18), -6.0)

	# 7. Parkiran Tenggara / Selatan Teknik 2 (x: 1152..1696, y: 976..1072 — 2 full-length dense rows + 32px aisle!)
	_add_solid_prop(props, root, "CarSE_1", "res://assets/objects/campus/veh_car_silver.png", Vector2(1208, 1002), Vector2(46, 18), -6.0)
	_add_solid_prop(props, root, "CarSE_2", "res://assets/objects/campus/veh_car_red.png", Vector2(1282, 1002), Vector2(46, 18), -6.0)
	var se_n_specs := [
		[1366, mh_a, Vector2(66, 18)],
		[1446, mh_b, Vector2(66, 18)],
		[1526, mh_w, Vector2(66, 18)],
		[1594, mh_p, Vector2(34, 18)],
	]
	for i in range(se_n_specs.size()):
		_add_solid_prop(props, root, "MotorSE_N%d" % i, str(se_n_specs[i][1]), Vector2(float(se_n_specs[i][0]), 1002), se_n_specs[i][2], -6.0)
	var se_s_xs := [1228, 1308, 1388, 1468, 1548]
	var se_s_tex := [mh_w, mh_a, mh_b, mh_w, mh_b]
	for i in range(se_s_xs.size()):
		_add_solid_prop(props, root, "MotorSE_S%d" % i, se_s_tex[i], Vector2(float(se_s_xs[i]), 1052), Vector2(66, 18), -6.0)

	# 8. Parkiran Depan FKIP 2 (full span across 556..1018!) + Overflow FKIP 3 Teras!
	var fkip2_specs := [
		[556, mh_a, Vector2(66, 18)],
		[636, mh_b, Vector2(66, 18)],
		[716, mh_w, Vector2(66, 18)],
		[796, mh_a, Vector2(66, 18)],
		[876, mh_b, Vector2(66, 18)],
		[956, mh_w, Vector2(66, 18)],
		[1018, mh_p, Vector2(34, 18)],
	]
	for i in range(fkip2_specs.size()):
		_add_solid_prop(props, root, "MotorS_%d" % i, str(fkip2_specs[i][1]), Vector2(float(fkip2_specs[i][0]), 1092), fkip2_specs[i][2], -6.0)
	_add_solid_prop(props, root, "MotorFKIP3_1", mh_b, Vector2(1618, 1106), Vector2(66, 18), -6.0)
	_add_solid_prop(props, root, "MotorFKIP3_2", mh_p, Vector2(1618, 1142), Vector2(34, 18), -6.0)

	# Street Lamps & Benches (including new SE Taman Masjid & Teras FKIP 3 lamps/benches!)
	var lamp_positions := [
		Vector2(198, 250), Vector2(578, 250), Vector2(776, 250), Vector2(1140, 250),
		Vector2(1072, 444), Vector2(1072, 664), Vector2(1072, 924),
		Vector2(232, 984), Vector2(564, 984), Vector2(1056, 984),
		Vector2(596, 704), Vector2(796, 704), Vector2(1056, 1348), Vector2(1330, 1348),
		Vector2(1118, 1134), Vector2(1316, 1134), Vector2(1560, 1132),
	]
	for i in range(lamp_positions.size()):
		_add_solid_prop(props, root, "Lamp_%d" % i, "res://assets/objects/lamp_post.png", lamp_positions[i], Vector2(10, 10), -3.0)

	var bench_positions := [
		Vector2(148, 314), Vector2(716, 368), Vector2(852, 368),
		Vector2(716, 756), Vector2(892, 1248), Vector2(1016, 1248),
		Vector2(1284, 174), Vector2(1408, 174),
		Vector2(1148, 1128), Vector2(1288, 1128), Vector2(1482, 1084),
	]
	for i in range(bench_positions.size()):
		_add_solid_prop(props, root, "Bench_%d" % i, "res://assets/objects/campus_bench.png", bench_positions[i], Vector2(30, 12), -4.0)

	# 6 Organic Tree Species + Understory Ecosystem (clean baked oval shadows only — NO harsh square T_GRASS_SHADE blocks!)
	# 1. Grand Shade Banyan / Trembesi
	var banyan_pos := [
		Vector2(1192, 134), Vector2(1504, 152), Vector2(612, 504),
		Vector2(1024, 524), Vector2(1346, 1236),
	]
	for i in range(banyan_pos.size()):
		_add_solid_prop(props, root, "Banyan_%d" % i, "res://assets/objects/campus/tree_banyan.png", banyan_pos[i], Vector2(28, 14), -5.0)

	# 2. Medium Shade Angsana
	var angsana_pos := [
		Vector2(566, 876), Vector2(262, 338), Vector2(568, 338),
		Vector2(1016, 356), Vector2(1564, 212), Vector2(1684, 1122),
	]
	for i in range(angsana_pos.size()):
		_add_solid_prop(props, root, "Angsana_%d" % i, "res://assets/objects/campus/tree_banyan_medium.png", angsana_pos[i], Vector2(24, 12), -5.0)

	# 3. Graceful Tropical Royal Palms
	var palm_pos := [
		Vector2(664, 366), Vector2(904, 366),
		Vector2(240, 528), Vector2(972, 528),
		Vector2(1054, 1284), Vector2(1344, 1284),
		Vector2(1152, 224), Vector2(1612, 186),
	]
	for i in range(palm_pos.size()):
		_add_solid_prop(props, root, "Palm_%d" % i, "res://assets/objects/campus/tree_palm.png", palm_pos[i], Vector2(16, 10), -4.0)

	# 4. Blooming Golden Flamboyan (with scattered golden petals & tree wells on plazas!)
	var flamboyan_gold_pos := [
		Vector2(1268, 98), Vector2(1598, 128),
		Vector2(604, 694), Vector2(894, 1178),
		Vector2(1088, 1120),
	]
	for i in range(flamboyan_gold_pos.size()):
		var p: Vector2 = flamboyan_gold_pos[i]
		if _get_zone(grid, int(p.x / 16.0), int(p.y / 16.0)) == "plaza":
			_add_ground_accent(ground_accents, root, "TreeWellGold_%d" % i, "res://assets/objects/campus/veg_tree_planter_ring.png", p + Vector2(0, -4))
		else:
			_paint_petals_around(ground, grid, p)
			_add_ground_accent(ground_accents, root, "PetalPile_%d" % i, "res://assets/objects/campus/veg_petal_pile.png", p + Vector2(6, 6))
		_add_solid_prop(props, root, "Flamboyan_%d" % i, "res://assets/objects/campus/tree_flamboyan.png", p, Vector2(20, 12), -4.0)

	# 5. Blooming Tropical Tabebuya Pink
	var tabebuya_pink_pos := [
		Vector2(1442, 94), Vector2(772, 752), Vector2(1014, 1178), Vector2(472, 1076),
		Vector2(1344, 1122),
	]
	for i in range(tabebuya_pink_pos.size()):
		var p: Vector2 = tabebuya_pink_pos[i]
		if _get_zone(grid, int(p.x / 16.0), int(p.y / 16.0)) == "plaza":
			_add_ground_accent(ground_accents, root, "TreeWellPink_%d" % i, "res://assets/objects/campus/veg_tree_planter_ring.png", p + Vector2(0, -4))
		_add_solid_prop(props, root, "TabebuyaPink_%d" % i, "res://assets/objects/campus/tree_flamboyan_pink.png", p, Vector2(20, 12), -4.0)

	# 6. Organic Layered Campus Cemara Pines
	var pine_pos := [
		Vector2(582, 160), Vector2(1156, 76), Vector2(1352, 68), Vector2(1666, 76),
		Vector2(226, 854), Vector2(1686, 492), Vector2(132, 1164), Vector2(1056, 1140),
	]
	for i in range(pine_pos.size()):
		_add_solid_prop(props, root, "Pine_%d" % i, "res://assets/objects/campus/tree_pine.png", pine_pos[i], Vector2(16, 10), -4.0)

	# 7. Understory Lush & Flowering Campus Shrubs (softening building corners & enriching SE Promenade!)
	var lush_bush_pos := [
		Vector2(216, 314), Vector2(582, 212), Vector2(1148, 176),
		Vector2(612, 594), Vector2(968, 594), Vector2(534, 944), Vector2(600, 946),
		Vector2(1154, 200), Vector2(1468, 198), Vector2(76, 1144), Vector2(106, 1166),
		Vector2(1344, 1316), Vector2(1692, 1300), Vector2(1122, 1076), Vector2(1312, 1076),
		Vector2(1672, 1082),
	]
	for i in range(lush_bush_pos.size()):
		_add_solid_prop(props, root, "BushLush_%d" % i, "res://assets/objects/campus/veg_bush_lush.png", lush_bush_pos[i], Vector2(32, 12), -4.0)

	var flower_bush_pos := [
		Vector2(260, 314), Vector2(404, 314), Vector2(572, 356), Vector2(996, 356),
		Vector2(612, 616), Vector2(968, 624), Vector2(512, 758),
		Vector2(1264, 210), Vector2(1424, 210), Vector2(198, 1106), Vector2(1054, 1318),
		Vector2(1332, 1318), Vector2(1182, 1134), Vector2(1254, 1134), Vector2(1386, 1086),
		Vector2(1678, 1144),
	]
	for i in range(flower_bush_pos.size()):
		_add_solid_prop(props, root, "BushFlower_%d" % i, "res://assets/objects/campus/veg_bush_flowering.png", flower_bush_pos[i], Vector2(34, 12), -4.0)

	# 8. Ground-level Ferns & Wild Grass/Flower Tufts
	var fern_pos := [
		Vector2(246, 326), Vector2(304, 330), Vector2(582, 536), Vector2(624, 534),
		Vector2(986, 538), Vector2(1172, 148), Vector2(1484, 166), Vector2(1062, 1296),
		Vector2(1290, 1296), Vector2(1354, 1266), Vector2(544, 892),
		Vector2(1098, 1132), Vector2(1356, 1134),
	]
	for i in range(fern_pos.size()):
		_add_ground_accent(ground_accents, root, "Fern_%d" % i, "res://assets/objects/campus/veg_fern_cluster.png", fern_pos[i], -4.0)

	var tuft_pos := [
		Vector2(44, 320), Vector2(204, 336), Vector2(394, 334), Vector2(464, 332),
		Vector2(524, 180), Vector2(1148, 96), Vector2(1240, 120), Vector2(1420, 120),
		Vector2(1580, 152), Vector2(560, 446), Vector2(968, 446), Vector2(494, 796),
		Vector2(98, 1084), Vector2(212, 1084), Vector2(1028, 1192), Vector2(1344, 1184),
		Vector2(1656, 1184), Vector2(1078, 1086), Vector2(1368, 1082),
	]
	for i in range(tuft_pos.size()):
		_add_ground_accent(ground_accents, root, "GrassTuft_%d" % i, "res://assets/objects/campus/veg_grass_tuft.png", tuft_pos[i], -4.0)

	# 4. OverheadLayer (z_index = 5: Iconic Gerbang Utama UNTIDAR Arch so player walks right UNDER it!)
	var overhead := TileMapLayer.new()
	overhead.name = "OverheadLayer"
	overhead.z_index = 5
	overhead.tile_set = tileset
	root.add_child(overhead)
	overhead.owner = root

	var gerbang_arch := Sprite2D.new()
	gerbang_arch.name = "GerbangUtamaArch"
	gerbang_arch.texture = load("res://assets/objects/campus/prop_gerbang_arch.png") as Texture2D
	gerbang_arch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gerbang_arch.position = Vector2(44.0, 272.0)
	gerbang_arch.add_to_group(&"occluder", true)
	overhead.add_child(gerbang_arch)
	gerbang_arch.owner = root

	var east_dungeon_arch := Sprite2D.new()
	east_dungeon_arch.name = "EastDungeonArch"
	east_dungeon_arch.texture = load("res://assets/objects/east_dungeon_arch.png") as Texture2D
	east_dungeon_arch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	east_dungeon_arch.position = Vector2(1676.0, 272.0)
	east_dungeon_arch.add_to_group(&"occluder", true)
	overhead.add_child(east_dungeon_arch)
	east_dungeon_arch.owner = root

	# 4b. CampusAtmosphere (Animated Fountain & Flagpoles, Warm Morning Sunlight, Additive Lamp/Lantern Glows, Drifting Petals!)
	var atmo := Node2D.new()
	atmo.name = "CampusAtmosphere"
	atmo.set_script(load("res://scripts/world/campus_atmosphere.gd"))
	var anim_paths: Array[NodePath] = [
		NodePath("../YSortEntities/CampusProps/TamanUtaraFountain/Sprite2D"),
		NodePath("../YSortEntities/CampusProps/FlagpoleGKU/Sprite2D"),
		NodePath("../YSortEntities/CampusProps/FlagpoleRektorat/Sprite2D"),
	]
	atmo.set("animated_prop_paths", anim_paths)
	var lamp_glow_pts: Array[Vector2] = []
	for lp in lamp_positions:
		lamp_glow_pts.append(lp)
	atmo.set("lamp_glow_positions", lamp_glow_pts)
	var lantern_pts: Array[Vector2] = [
		Vector2(648.0, 742.0), Vector2(954.0, 1276.0), Vector2(1344.0, 152.0), Vector2(1218.0, 1116.0),
	]
	atmo.set("lantern_glow_positions", lantern_pts)
	var petal_zones: Array[Vector2] = [
		Vector2(260.0, 290.0),    # Gerbang Utama & Ekonomi welcome breeze!
		Vector2(680.0, 710.0),    # Taman Tengah Flamboyan & Tabebuya petals
		Vector2(930.0, 1210.0),   # Halaman Selatan Gazebo petals
		Vector2(1360.0, 140.0),   # NE Botanical Park petals
		Vector2(450.0, 1110.0),   # Kantin & Perpus crossing petals
		Vector2(1218.0, 1110.0),  # Taman Masjid SE Promenade petals!
	]
	atmo.set("petal_emitter_zones", petal_zones)
	root.add_child(atmo)
	atmo.owner = root

	# 5. WorldBoundaries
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
		["default", Vector2(114.0, 276.0)],
		["from_building", Vector2(426.0, 654.0)],
		["from_rektorat", Vector2(792.0, 656.0)],
		["from_perpus", Vector2(382.0, 992.0)],
		["from_kantin", Vector2(364.0, 1360.0)],
		["from_bank", Vector2(110.0, 1360.0)],
		["from_masjid", Vector2(1188.0, 1364.0)],
		["from_training", Vector2(302.0, 276.0)],
		["from_arena", Vector2(1018.0, 676.0)],
		["from_dungeon", Vector2(1644.0, 280.0)],
		["from_dungeon_frontier", Vector2(1644.0, 280.0)],
		["from_wilds", Vector2(1656.0, 1016.0)],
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
	prompt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	prompt.set_anchors_preset(Control.PRESET_CENTER_TOP)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.grow_vertical = Control.GROW_DIRECTION_END
	prompt.offset_left = 0.0
	prompt.offset_top = 8.0
	prompt.offset_right = 0.0
	prompt.offset_bottom = 24.0
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 8)
	prompt.add_theme_color_override("font_color", Color(1.0, 0.92, 0.38, 1.0))
	hud.add_child(prompt)
	prompt.owner = root

	var zone := Label.new()
	zone.name = "ZoneLabel"
	zone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	zone.position = Vector2(8.0, 70.0)
	zone.text = "Kampus Tuguran UNTIDAR"
	var font_bold: Font = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	if font_bold:
		zone.add_theme_font_override("font", font_bold)
	zone.add_theme_font_size_override("font_size", 8)
	zone.add_theme_color_override("font_color", Color(1.0, 0.94, 0.66, 1.0))
	hud.add_child(zone)
	zone.owner = root

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, OUT_PATH)
	root.free()
	print("[CampusBuilder] Saved %s -> err=%d" % [OUT_PATH, err])
