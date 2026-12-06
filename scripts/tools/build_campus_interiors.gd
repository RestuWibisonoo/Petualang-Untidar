extends SceneTree

## build_campus_interiors.gd
## Builds the pixel-art campus interior tileset and 3 iconic UNTIDAR interior scenes:
## 1. resources/tilesets/campus_interior_tileset.tres
## 2. scenes/world/gku_interior.tscn             (GKU dr. H. R. Suparsono — Aula Utama)
## 3. scenes/world/rektorat_guild_interior.tscn  (Rektorat — Ruang Guild Petualang)
## 4. scenes/world/perpus_interior.tscn          (Perpustakaan UNTIDAR — Arsip & Bestiary)
##
## Run via: godot --headless --script scripts/tools/build_campus_interiors.gd

const INT_TS_TEX := "res://assets/tilesets/campus_interior_tileset.png"
const INT_TS_PATH := "res://resources/tilesets/campus_interior_tileset.tres"
const PLAYER_SCENE := "res://scenes/player/player.tscn"
const NPC_SCENE := "res://scenes/entities/npc.tscn"
const DOOR_SCENE := "res://scenes/objects/door.tscn"
const CHEST_SCENE := "res://scenes/objects/treasure_chest.tscn"
const BOARD_SCENE := "res://scenes/objects/information_board.tscn"
const TOUCH_SCENE := "res://scenes/ui/touch_controls.tscn"
const CAMPUS_SCENE := "res://scenes/world/campus_tuguran.tscn"

# Atlas coordinates in campus_interior_tileset.png (8x3)
const T_MARBLE_A := Vector2i(0, 0)
const T_MARBLE_B := Vector2i(1, 0)
const T_OAK_A := Vector2i(2, 0)
const T_OAK_B := Vector2i(3, 0)
const T_CARPET_NAVY := Vector2i(4, 0)
const T_CARPET_CRIMSON := Vector2i(5, 0)
const T_EMBLEM_FLOOR := Vector2i(6, 0)
const T_MAT := Vector2i(7, 0)

const T_WALL_CREAM := Vector2i(0, 1)
const T_WALL_WINDOW := Vector2i(1, 1)
const T_WALL_CREST := Vector2i(2, 1)
const T_WALL_OAK := Vector2i(3, 1)
const T_WALL_SHELF := Vector2i(4, 1)
const T_WALL_SCONCE := Vector2i(5, 1)
const T_WALL_SIDE := Vector2i(6, 1)
const T_WALL_SOUTH_CAP := Vector2i(7, 1)

const T_SUN_MARBLE := Vector2i(0, 2)
const T_SUN_OAK := Vector2i(1, 2)
const T_RUG_EMERALD := Vector2i(2, 2)
const T_STAGE_WOOD := Vector2i(3, 2)


func _init() -> void:
	var ts: TileSet = _build_tileset()
	_build_gku_interior(ts)
	_build_rektorat_guild_interior(ts)
	_build_perpus_interior(ts)
	quit()


func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var src := TileSetAtlasSource.new()
	src.texture = load(INT_TS_TEX) as Texture2D
	src.texture_region_size = Vector2i(16, 16)
	ts.add_source(src, 0)

	var full_box := PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)
	])

	for y in range(3):
		for x in range(8):
			if y == 2 and x >= 4:
				continue
			var c := Vector2i(x, y)
			src.create_tile(c)
			if y == 1:
				# All Row 1 wall tiles are solid architectural boundaries
				var td: TileData = src.get_tile_data(c, 0)
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, full_box)

	var err := ResourceSaver.save(ts, INT_TS_PATH)
	print("[InteriorBuilder] Saved %s -> err=%d" % [INT_TS_PATH, err])
	return load(INT_TS_PATH) as TileSet


func _create_base_interior(
	node_name: String,
	title: String,
	w_t: int,
	h_t: int,
	ts: TileSet,
	return_spawn: StringName,
	return_label: String
) -> Dictionary:
	var w_px := float(w_t * 16)
	var h_px := float(h_t * 16)

	var root := Node2D.new()
	root.name = node_name
	root.set_script(load("res://scripts/world/world_base.gd"))
	root.set("level_name", title)
	root.set("bgm_track_id", &"campus")
	root.set("map_bounds", Rect2(0.0, 0.0, w_px, h_px))
	root.set("clamp_camera_to_bounds", true)

	var bg := ColorRect.new()
	bg.name = "Backdrop"
	bg.z_index = -20
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.color = Color(0.06, 0.07, 0.11, 1.0)
	bg.position = Vector2(-360.0, -240.0)
	bg.size = Vector2(w_px + 720.0, h_px + 480.0)
	root.add_child(bg)
	bg.owner = root

	var ground := TileMapLayer.new()
	ground.name = "GroundLayer"
	ground.tile_set = ts
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(ground)
	ground.owner = root

	var y_sort := Node2D.new()
	y_sort.name = "YSortEntities"
	y_sort.y_sort_enabled = true
	root.add_child(y_sort)
	y_sort.owner = root

	var exit_x: float = float(w_t / 2) * 16.0
	var exit_y: float = float(h_t - 1) * 16.0

	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as CharacterBody2D
	player.name = "Player"
	player.position = Vector2(exit_x, exit_y - 38.0)
	y_sort.add_child(player)
	player.owner = root

	var interactables := Node2D.new()
	interactables.name = "Interactables"
	interactables.y_sort_enabled = true
	y_sort.add_child(interactables)
	interactables.owner = root

	# Standard recessed southern Interior Exit doorway!
	var exit_door := (load(DOOR_SCENE) as PackedScene).instantiate() as Node2D
	exit_door.name = "ExitDoor"
	exit_door.position = Vector2(exit_x, exit_y)
	exit_door.set("is_interior_exit", true)
	exit_door.set("target_scene_path", CAMPUS_SCENE)
	exit_door.set("target_spawn_id", return_spawn)
	exit_door.set("door_label", return_label)
	interactables.add_child(exit_door)
	exit_door.owner = root

	var props := Node2D.new()
	props.name = "InteriorProps"
	props.y_sort_enabled = true
	y_sort.add_child(props)
	props.owner = root

	# WorldBoundaries
	var bounds := StaticBody2D.new()
	bounds.name = "WorldBoundaries"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	root.add_child(bounds)
	bounds.owner = root
	for sp in [
		["Top", Vector2(w_px * 0.5, 8.0), Vector2(w_px, 16.0)],
		["Bottom", Vector2(w_px * 0.5, h_px - 4.0), Vector2(w_px, 8.0)],
		["Left", Vector2(8.0, h_px * 0.5), Vector2(16.0, h_px)],
		["Right", Vector2(w_px - 8.0, h_px * 0.5), Vector2(16.0, h_px)],
	]:
		var c := CollisionShape2D.new()
		c.name = sp[0]
		c.position = sp[1]
		var r := RectangleShape2D.new()
		r.size = sp[2]
		c.shape = r
		bounds.add_child(c)
		c.owner = root

	# SpawnPoints
	var spawns := Node2D.new()
	spawns.name = "SpawnPoints"
	root.add_child(spawns)
	spawns.owner = root
	for sp_name in ["default", "from_outdoor", "from_campus"]:
		var m := Marker2D.new()
		m.name = sp_name
		m.position = Vector2(exit_x, exit_y - 38.0)
		spawns.add_child(m)
		m.owner = root

	# TouchControls & HUD
	var touch := (load(TOUCH_SCENE) as PackedScene).instantiate() as CanvasLayer
	touch.name = "TouchControls"
	root.add_child(touch)
	touch.owner = root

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
	prompt.offset_top = 8.0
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
	zone.text = title
	var fbold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	if fbold:
		zone.add_theme_font_override("font", fbold)
	zone.add_theme_font_size_override("font_size", 8)
	zone.add_theme_color_override("font_color", Color(1.0, 0.94, 0.66, 1.0))
	hud.add_child(zone)
	zone.owner = root

	return {
		"root": root,
		"ground": ground,
		"interactables": interactables,
		"props": props,
	}


func _add_solid_furniture(
	parent: Node2D,
	root: Node,
	f_name: String,
	tex_path: String,
	pos: Vector2,
	col_size: Vector2,
	col_bottom_offset: float = 5.0
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = f_name
	body.position = pos
	body.y_sort_enabled = true
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	body.owner = root

	var tex := load(tex_path) as Texture2D
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var th: float = float(tex.get_height()) if tex else 24.0
	spr.offset = Vector2(0.0, -th * 0.5 + 3.0)
	if th >= 56.0:
		body.add_to_group(&"occluder", true)
	body.add_child(spr)
	spr.owner = root

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = col_size
	col.shape = rect
	# Align bottom edge cleanly at pos.y + col_bottom_offset (+5..+6 px) so player approaching
	# from the front stops at player.y >= pos.y + 3 -> ZERO Y-Sort clip or pass-through!
	col.position = Vector2(0.0, col_bottom_offset - col_size.y * 0.5)
	body.add_child(col)
	col.owner = root
	return body


func _add_dynamic_station(
	parent: Node2D,
	root: Node,
	s_name: String,
	tex_path: String,
	pos: Vector2,
	col_size: Vector2,
	mode: StringName,
	prompt: String,
	col_bottom_offset: float = 6.0
) -> StaticBody2D:
	var body := StaticBody2D.new()
	body.name = s_name
	body.position = pos
	body.set_script(load("res://scripts/objects/dynamic_info_object.gd"))
	body.set("info_mode", mode)
	body.set("prompt_label", prompt)
	parent.add_child(body)
	body.owner = root

	var tex := load(tex_path) as Texture2D
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var th: float = float(tex.get_height()) if tex else 34.0
	spr.offset = Vector2(0.0, -th * 0.5 + 3.0)
	body.add_child(spr)
	spr.owner = root

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = col_size
	col.shape = rect
	col.position = Vector2(0.0, col_bottom_offset - col_size.y * 0.5)
	body.add_child(col)
	col.owner = root
	return body


func _add_npc(
	parent: Node2D,
	root: Node,
	n_name: String,
	id: StringName,
	display: String,
	pos: Vector2,
	tex_path: String,
	lines: Array[String]
) -> CharacterBody2D:
	var n := (load(NPC_SCENE) as PackedScene).instantiate() as CharacterBody2D
	n.name = n_name
	n.position = pos
	n.set("npc_id", id)
	n.set("npc_name", display)
	if not tex_path.is_empty():
		n.set("sprite_texture", load(tex_path))
	var d := DialogueData.new()
	d.dialogue_id = StringName("%s_talk" % id)
	d.speaker_name = display
	d.lines = lines
	n.set("default_dialogue", d)
	parent.add_child(n)
	n.owner = root
	return n


func _add_chest(
	parent: Node2D,
	root: Node,
	c_name: String,
	cid: StringName,
	pos: Vector2,
	item_id: StringName,
	qty: int,
	gold: int,
	text: String
) -> void:
	var ch := (load(CHEST_SCENE) as PackedScene).instantiate() as StaticBody2D
	ch.name = c_name
	ch.position = pos
	ch.y_sort_enabled = true
	ch.collision_mask = 0
	ch.set("chest_id", cid)
	ch.set("reward_item_id", item_id)
	ch.set("reward_quantity", qty)
	ch.set("reward_gold", gold)
	ch.set("reward_text", text)
	parent.add_child(ch)
	ch.owner = root


# ==============================================================================
# 1. GKU dr. H. R. SUPARSONO — AULA UTAMA (24x18 = 384x288 px)
# ==============================================================================
func _build_gku_interior(ts: TileSet) -> void:
	var w_t := 24
	var h_t := 18
	var ctx := _create_base_interior(
		"GKUInterior", "GKU dr. H. R. Suparsono — Aula Utama",
		w_t, h_t, ts, &"from_building", "Keluar ke Kampus Tuguran"
	)
	var root: Node2D = ctx["root"]
	var ground: TileMapLayer = ctx["ground"]
	var inter: Node2D = ctx["interactables"]
	var props: Node2D = ctx["props"]

	for y in range(h_t):
		for x in range(w_t):
			var is_exit_notch := (y == h_t - 1 and (x == 11 or x == 12))
			if is_exit_notch:
				ground.set_cell(Vector2i(x, y), 0, T_CARPET_CRIMSON)
			elif y == 0:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
			elif y == 1:
				if x == 0 or x == w_t - 1:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
				elif x in [4, 5, 18, 19]:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_WINDOW)
				elif x in [11, 12]:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_CREST)
				elif x in [8, 15]:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_SCONCE)
				else:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_CREAM)
			elif y == h_t - 1:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SOUTH_CAP)
			elif x == 0 or x == w_t - 1:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
			elif y >= 2 and y <= 4 and x >= 6 and x <= 17:
				ground.set_cell(Vector2i(x, y), 0, T_STAGE_WOOD)
			elif (x == 11 or x == 12) and y >= 5:
				ground.set_cell(Vector2i(x, y), 0, T_CARPET_CRIMSON)
			elif y == 2 and x in [4, 5, 18, 19]:
				ground.set_cell(Vector2i(x, y), 0, T_SUN_MARBLE)
			else:
				ground.set_cell(Vector2i(x, y), 0, T_MARBLE_A if ((x + y) % 2 == 0) else T_MARBLE_B)

	# Podium on wooden lecture stage + symmetrical student desks + potted plants
	_add_solid_furniture(props, root, "PodiumGKU", "res://assets/objects/interior/prop_podium.png", Vector2(192.0, 68.0), Vector2(28.0, 20.0), 5.0)
	for dy in [122.0, 166.0, 210.0]:
		_add_solid_furniture(props, root, "DeskW_%d" % int(dy), "res://assets/objects/interior/prop_lecture_desk.png", Vector2(96.0, dy), Vector2(36.0, 16.0), 5.0)
		_add_solid_furniture(props, root, "DeskE_%d" % int(dy), "res://assets/objects/interior/prop_lecture_desk.png", Vector2(288.0, dy), Vector2(36.0, 16.0), 5.0)
	for pp in [Vector2(42.0, 56.0), Vector2(342.0, 56.0), Vector2(42.0, 250.0), Vector2(342.0, 250.0)]:
		_add_solid_furniture(props, root, "Plant_%d_%d" % [int(pp.x), int(pp.y)], "res://assets/objects/interior/prop_indoor_plant.png", pp, Vector2(16.0, 14.0), 5.0)

	# Info Board & Lore Lecturer NPC & Hidden Corner Chest
	var board := (load(BOARD_SCENE) as PackedScene).instantiate() as StaticBody2D
	board.name = "GKUAulaBoard"
	board.position = Vector2(268.0, 68.0)
	board.y_sort_enabled = true
	board.collision_mask = 0
	board.set("board_title", "Papan Kuliah Umum — GKU Suparsono")
	board.set("board_content", "Selamat datang di Gedung Kuliah Umum dr. H. R. Suparsono!\n• Tempat seminar mahasiswa baru & pembekalan ekspedisi ilmiah UNTIDAR.\n• Kabar akademis: Reruntuhan di timur kampus menyimpan Labirin Kristal 2 lantai yang dijaga Ksatria Penjaga & Gorgon!")
	inter.add_child(board)
	board.owner = root

	_add_npc(
		inter, root, "DosenGKUNPC", &"npc_dosen_gku", "Dr. Hendra (Dosen GKU)",
		Vector2(148.0, 78.0), "res://assets/characters/npc/npc_student_casual.png",
		[
			"Halo, Mahasiswa! Aula GKU Suparsono selalu jadi saksi dimulainya perjalanan besar mahasiswa UNTIDAR.",
			"Tips akademis untuk ekspedisi dungeon: jangan lupa cek Arsip Bestiary di Perpustakaan untuk mempelajari kelemahan monster yang pernah kamu kalahkan!"
		]
	)
	_add_chest(
		inter, root, "GKUAulaChest", &"gku_aula_hidden_chest", Vector2(344.0, 92.0),
		&"stamina_tonic", 1, 25, "Mendapatkan Tonik Stamina (Arsip GKU)!"
	)

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, "res://scenes/world/gku_interior.tscn")
	root.free()
	print("[InteriorBuilder] Saved scenes/world/gku_interior.tscn -> err=%d" % err)


# ==============================================================================
# 2. REKTORAT — RUANG GUILD PETUALANG (26x18 = 416x288 px)
# ==============================================================================
func _build_rektorat_guild_interior(ts: TileSet) -> void:
	var w_t := 26
	var h_t := 18
	var ctx := _create_base_interior(
		"RektoratGuildInterior", "Rektorat — Ruang Guild Petualang",
		w_t, h_t, ts, &"from_rektorat", "Keluar ke Halaman Rektorat"
	)
	var root: Node2D = ctx["root"]
	var ground: TileMapLayer = ctx["ground"]
	var inter: Node2D = ctx["interactables"]
	var props: Node2D = ctx["props"]

	for y in range(h_t):
		for x in range(w_t):
			var is_exit_notch := (y == h_t - 1 and (x == 12 or x == 13))
			if is_exit_notch:
				ground.set_cell(Vector2i(x, y), 0, T_CARPET_NAVY)
			elif y == 0:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
			elif y == 1:
				if x == 0 or x == w_t - 1:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
				elif x in [4, 5, 20, 21]:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_WINDOW)
				elif x in [11, 12, 13, 14]:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_CREST)
				elif x in [8, 17]:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_SCONCE)
				else:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_OAK)
			elif y == h_t - 1:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SOUTH_CAP)
			elif x == 0 or x == w_t - 1:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
			elif (x == 12 or x == 13) and y >= 7:
				ground.set_cell(Vector2i(x, y), 0, T_CARPET_NAVY)
			elif x >= 9 and x <= 16 and y >= 8 and y <= 11:
				var is_mid := (x == 12 or x == 13) and (y == 9 or y == 10)
				ground.set_cell(Vector2i(x, y), 0, T_EMBLEM_FLOOR if is_mid else T_CARPET_NAVY)
			elif y == 2 and x in [4, 5, 20, 21]:
				ground.set_cell(Vector2i(x, y), 0, T_SUN_MARBLE)
			else:
				ground.set_cell(Vector2i(x, y), 0, T_MARBLE_A if ((x + y) % 2 == 0) else T_MARBLE_B)

	# Anime Adventurer Guild Reception Counter + Flush-Wall Guild Mission Board + Trophies
	_add_solid_furniture(props, root, "GuildReceptionCounter", "res://assets/objects/interior/prop_guild_counter.png", Vector2(208.0, 92.0), Vector2(80.0, 22.0), 5.0)
	_add_dynamic_station(
		inter, root, "GuildMissionBoard", "res://assets/objects/interior/prop_guild_board.png",
		Vector2(96.0, 62.0), Vector2(44.0, 32.0), &"guild_board", "Cek Papan Misi & Peringkat Guild", 6.0
	)
	# Standing Wardrobe Mirror for anytime in-game character customization!
	var mirror := StaticBody2D.new()
	mirror.name = "WardrobeMirror"
	mirror.position = Vector2(52.0, 128.0)
	mirror.y_sort_enabled = true
	mirror.collision_layer = 1
	mirror.collision_mask = 0
	mirror.set_script(load("res://scripts/objects/wardrobe_mirror.gd"))
	var mspr := Sprite2D.new()
	mspr.name = "Sprite2D"
	var mtex := load("res://assets/objects/interior/prop_wardrobe_mirror.png") as Texture2D
	mspr.texture = mtex
	mspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mspr.offset = Vector2(0.0, -(float(mtex.get_height()) * 0.5) + 3.0 if mtex else -18.0)
	mirror.add_child(mspr)
	var mcol := CollisionShape2D.new()
	mcol.name = "CollisionShape2D"
	var mrect := RectangleShape2D.new()
	mrect.size = Vector2(24.0, 16.0)
	mcol.shape = mrect
	mcol.position = Vector2(0.0, 5.0 - 8.0)
	mirror.add_child(mcol)
	inter.add_child(mirror)
	mirror.owner = root
	mspr.owner = root
	mcol.owner = root
	_add_dynamic_station(
		inter, root, "GuildTrophy1", "res://assets/objects/interior/prop_trophy_pedestal.png",
		Vector2(316.0, 66.0), Vector2(20.0, 22.0), &"guild_trophies", "Lihat Trofi & Pencapaian Petualang", 5.0
	)
	_add_dynamic_station(
		inter, root, "GuildTrophy2", "res://assets/objects/interior/prop_trophy_pedestal.png",
		Vector2(352.0, 66.0), Vector2(20.0, 22.0), &"guild_trophies", "Lihat Trofi & Pencapaian Petualang", 5.0
	)
	_add_solid_furniture(props, root, "GuildDeskWest", "res://assets/objects/interior/prop_study_table.png", Vector2(88.0, 184.0), Vector2(42.0, 18.0), 5.0)
	_add_solid_furniture(props, root, "GuildDeskEast", "res://assets/objects/interior/prop_study_table.png", Vector2(328.0, 184.0), Vector2(42.0, 18.0), 5.0)
	for pp in [Vector2(42.0, 62.0), Vector2(374.0, 62.0), Vector2(42.0, 250.0), Vector2(374.0, 250.0)]:
		_add_solid_furniture(props, root, "GuildPlant_%d_%d" % [int(pp.x), int(pp.y)], "res://assets/objects/interior/prop_indoor_plant.png", pp, Vector2(16.0, 14.0), 5.0)

	# Guild Receptionist & Combat Mentor NPC (wider interactable reach across counter!)
	var luna := _add_npc(
		inter, root, "GuildMentorNPC", &"npc_guild_mentor", "Luna (Resepsionis Guild)",
		Vector2(208.0, 66.0), "res://assets/characters/npc/npc_student_female.png",
		[
			"Selamat datang di Aula Guild Petualang UNTIDAR! Kamu bisa mengecek peringkat Guild & daftar misi aktif di Papan Misi sebelah kiri.",
			"Tips tempur Guild: Tekan [F] tepat sebelum musuh menghantam untuk PERFECT PARRY (0 damage + stun musuh!), dan gunakan [R] Arcane Bolt untuk menembak saklar kristal dari kejauhan!",
			"Setiap kenaikan Guild Rank (E -> D -> C -> B -> A -> S) akan membuka perlengkapan tempur elit di Kantin & reputasi legendaris di Lemari Trofi!"
		]
	)
	var luna_inter := luna.get_node_or_null("Interactable/CollisionShape2D") as CollisionShape2D
	if luna_inter and luna_inter.shape is CircleShape2D:
		var cs := (luna_inter.shape as CircleShape2D).duplicate() as CircleShape2D
		cs.radius = 52.0
		luna_inter.shape = cs

	_add_chest(
		inter, root, "GuildHallChest", &"rektorat_guild_chest", Vector2(368.0, 128.0),
		&"health_potion", 2, 35, "Mendapatkan 2x Ramuan Pemulih (Tunjangan Guild)!"
	)

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, "res://scenes/world/rektorat_guild_interior.tscn")
	root.free()
	print("[InteriorBuilder] Saved scenes/world/rektorat_guild_interior.tscn -> err=%d" % err)


# ==============================================================================
# 3. PERPUSTAKAAN UNTIDAR — ARSIP & BESTIARY (26x18 = 416x288 px)
# ==============================================================================
func _build_perpus_interior(ts: TileSet) -> void:
	var w_t := 26
	var h_t := 18
	var ctx := _create_base_interior(
		"PerpusInterior", "Perpustakaan UNTIDAR — Arsip & Bestiary",
		w_t, h_t, ts, &"from_perpus", "Keluar ke Depan Perpustakaan"
	)
	var root: Node2D = ctx["root"]
	var ground: TileMapLayer = ctx["ground"]
	var inter: Node2D = ctx["interactables"]
	var props: Node2D = ctx["props"]

	for y in range(h_t):
		for x in range(w_t):
			var is_exit_notch := (y == h_t - 1 and (x == 12 or x == 13))
			if is_exit_notch:
				ground.set_cell(Vector2i(x, y), 0, T_RUG_EMERALD)
			elif y == 0:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
			elif y == 1:
				if x == 0 or x == w_t - 1:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
				elif x in [6, 7, 18, 19]:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_WINDOW)
				elif x in [12, 13]:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_CREST)
				else:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_SHELF)
			elif y == h_t - 1:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SOUTH_CAP)
			elif x == 0 or x == w_t - 1:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
			elif (x >= 10 and x <= 15 and y >= 5 and y <= 12) or ((x == 12 or x == 13) and y >= 13):
				ground.set_cell(Vector2i(x, y), 0, T_RUG_EMERALD)
			elif y == 2 and x in [6, 7, 18, 19]:
				ground.set_cell(Vector2i(x, y), 0, T_SUN_OAK)
			else:
				ground.set_cell(Vector2i(x, y), 0, T_OAK_A if ((x + y) % 2 == 0) else T_OAK_B)

	# Tall bookshelves framing west & east aisles + warm study tables + glowing Bestiary Archive Lectern!
	for bx in [66.0, 118.0, 298.0, 350.0]:
		_add_solid_furniture(props, root, "BookshelfN_%d" % int(bx), "res://assets/objects/interior/prop_bookshelf_tall.png", Vector2(bx, 112.0), Vector2(36.0, 22.0), 5.0)
	_add_solid_furniture(props, root, "StudyTableW", "res://assets/objects/interior/prop_study_table.png", Vector2(92.0, 196.0), Vector2(42.0, 18.0), 5.0)
	_add_solid_furniture(props, root, "StudyTableE", "res://assets/objects/interior/prop_study_table.png", Vector2(324.0, 196.0), Vector2(42.0, 18.0), 5.0)
	for pp in [Vector2(42.0, 248.0), Vector2(374.0, 248.0)]:
		_add_solid_furniture(props, root, "PerpusPlant_%d" % int(pp.x), "res://assets/objects/interior/prop_indoor_plant.png", pp, Vector2(16.0, 14.0), 5.0)

	# Interactive Bestiary Archive Lectern in center of emerald study rug!
	_add_dynamic_station(
		inter, root, "BestiaryLectern", "res://assets/objects/interior/prop_bestiary_lectern.png",
		Vector2(208.0, 104.0), Vector2(26.0, 20.0), &"bestiary", "Baca Arsip Bestiary Monster", 6.0
	)

	_add_npc(
		inter, root, "KepalaPerpusNPC", &"npc_pustakawan_arsip", "Bu Ratna (Kepala Arsip)",
		Vector2(256.0, 96.0), "res://assets/characters/npc/npc_kantin_vendor.png",
		[
			"Ssst... Selamat datang di Perpustakaan & Arsip Monster Universitas Tidar!",
			"Setiap kali kamu mengalahkan monster di Arena, Zona Dungeon, atau Labirin, data kelemahan & jumlah buruanmu otomatis tercatat di Meja Bestiary di sebelahku."
		]
	)

	_add_chest(
		inter, root, "PerpusArchiveChest", &"perpus_archive_chest", Vector2(368.0, 148.0),
		&"stamina_tonic", 1, 30, "Mendapatkan Tonik Stamina (Arsip Perpustakaan)!"
	)

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, "res://scenes/world/perpus_interior.tscn")
	root.free()
	print("[InteriorBuilder] Saved scenes/world/perpus_interior.tscn -> err=%d" % err)
