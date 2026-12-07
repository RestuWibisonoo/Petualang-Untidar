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
const T_KANTIN_TILE_A := Vector2i(4, 2)
const T_KANTIN_TILE_B := Vector2i(5, 2)
const T_BANK_TILE := Vector2i(6, 2)
const T_MASJID_CARPET := Vector2i(7, 2)


func _init() -> void:
	var ts: TileSet = _build_tileset()
	_build_gku_interior(ts)
	_build_rektorat_guild_interior(ts)
	_build_perpus_interior(ts)
	_build_kantin_interior(ts)
	_build_bank_interior(ts)
	_build_masjid_interior(ts)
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
	_add_chest(
		inter, root, "GKUBarrierBookChest", &"gku_barrier_book_chest", Vector2(44.0, 92.0),
		&"book_barrier_aura", 1, 30, "Mendapatkan Grimoire: Barrier Aura! Pelajari di Tas [I] lalu pasang di Skill Tree [T]!"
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
			"Tips tempur Guild: Tekan [F] tepat sebelum musuh menghantam untuk PERFECT PARRY (0 damage + stun musuh!), dan tekan [T] untuk membuka SKILL TREE & CLASS!",
			"Ambil Swordsman Emblem di peti sudut barat aula ini, atau temukan Emblem Assassin & Mage serta Buku Skill (Grimoire) untuk mengkustomisasi Socket [SWAP] di Skill Tree!"
		]
	)
	luna.set("interact_radius", 52.0)

	_add_chest(
		inter, root, "GuildHallChest", &"rektorat_guild_chest", Vector2(368.0, 128.0),
		&"health_potion", 2, 35, "Mendapatkan 2x Ramuan Pemulih (Tunjangan Guild)!"
	)
	_add_chest(
		inter, root, "GuildSwordsmanEmblemChest", &"rektorat_swordsman_emblem_chest", Vector2(50.0, 214.0),
		&"emblem_swordsman", 1, 25, "Mendapatkan Swordsman Emblem! Buka Tas [I] untuk mengaktifkan Class Swordsman!"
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
	_add_chest(
		inter, root, "PerpusMageEmblemChest", &"perpus_mage_emblem_chest", Vector2(48.0, 148.0),
		&"emblem_mage", 1, 30, "Mendapatkan Tome of Pyromancy (+1 SP)! Buka Tas [I] untuk mempelajari pohon rahasia!"
	)
	_add_chest(
		inter, root, "PerpusCryoTomeChest", &"perpus_cryo_tome_chest", Vector2(372.0, 200.0),
		&"tome_cryomancer", 1, 30, "Mendapatkan Tome of Cryomancy (+1 SP)! Buka Tas [I] untuk mempelajari pohon rahasia!"
	)

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, "res://scenes/world/perpus_interior.tscn")
	root.free()
	print("[InteriorBuilder] Saved scenes/world/perpus_interior.tscn -> err=%d" % err)


func _add_warm_glow(
	parent: Node2D,
	root: Node,
	g_name: String,
	pos: Vector2,
	glow_scale: float = 1.3,
	glow_color: Color = Color(1.0, 0.84, 0.46, 0.34)
) -> void:
	var tex := load("res://assets/effects/warm_lamp_glow.png") as Texture2D
	if not tex:
		return
	var sp := Sprite2D.new()
	sp.name = g_name
	sp.texture = tex
	sp.position = pos
	sp.scale = Vector2(glow_scale, glow_scale)
	sp.modulate = glow_color
	sp.z_index = 6
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sp.material = mat
	parent.add_child(sp)
	sp.owner = root


func _set_npc_interact_radius(npc: CharacterBody2D, radius: float) -> void:
	npc.set("interact_radius", radius)


# ==============================================================================
# 4. KANTIN KAMPUS UNTIDAR — TAVERN & KULINER MAGELANG (26x18 = 416x288 px)
# ==============================================================================
func _build_kantin_interior(ts: TileSet) -> void:
	var w_t := 26
	var h_t := 18
	var ctx := _create_base_interior(
		"KantinInterior", "Kantin Kampus — Kuliner Magelang",
		w_t, h_t, ts, &"from_kantin", "Keluar ke Teras Kantin"
	)
	var root: Node2D = ctx["root"]
	var ground: TileMapLayer = ctx["ground"]
	var inter: Node2D = ctx["interactables"]
	var props: Node2D = ctx["props"]

	for y in range(h_t):
		for x in range(w_t):
			var is_exit_notch := (y == h_t - 1 and (x == 12 or x == 13))
			if is_exit_notch:
				ground.set_cell(Vector2i(x, y), 0, T_MAT)
			elif y == 0:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
			elif y == 1:
				if x == 0 or x == w_t - 1:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
				elif x in [4, 5, 20, 21]:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_WINDOW)
				elif x in [8, 12, 13, 17]:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_SCONCE)
				else:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_CREAM)
			elif y == h_t - 1:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SOUTH_CAP)
			elif x == 0 or x == w_t - 1:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
			elif y >= 2 and y <= 5:
				# Cozy wooden kitchen & serving zone behind counters
				ground.set_cell(Vector2i(x, y), 0, T_OAK_A if ((x + y) % 2 == 0) else T_OAK_B)
			else:
				# Warm terracotta-cream ceramic café checkerboard dining floor
				ground.set_cell(Vector2i(x, y), 0, T_KANTIN_TILE_A if ((x + y) % 2 == 0) else T_KANTIN_TILE_B)

	# Warm tavern ambient lighting glows (sconces + dining lamps)
	var lights := Node2D.new()
	lights.name = "WarmTavernGlows"
	root.add_child(lights)
	lights.owner = root
	for gp in [
		[Vector2(136.0, 40.0), 1.4, Color(1.0, 0.82, 0.44, 0.34)],
		[Vector2(208.0, 40.0), 1.5, Color(1.0, 0.84, 0.48, 0.38)],
		[Vector2(280.0, 40.0), 1.4, Color(1.0, 0.82, 0.44, 0.34)],
		[Vector2(94.0, 166.0), 1.5, Color(1.0, 0.80, 0.42, 0.24)],
		[Vector2(322.0, 166.0), 1.5, Color(1.0, 0.80, 0.42, 0.24)],
	]:
		_add_warm_glow(lights, root, "Glow_%d_%d" % [int((gp[0] as Vector2).x), int((gp[0] as Vector2).y)], gp[0], float(gp[1]), gp[2])

	# Interactive Chalkboard Menu Board flush near NW wall (readable Magelang menu & buff guide!)
	var menu_board := (load(BOARD_SCENE) as PackedScene).instantiate() as StaticBody2D
	menu_board.name = "KantinMenuBoard"
	menu_board.position = Vector2(62.0, 60.0)
	menu_board.y_sort_enabled = true
	menu_board.collision_layer = 1
	menu_board.collision_mask = 0
	var mb_spr := menu_board.get_node_or_null("Sprite2D") as Sprite2D
	var mb_tex := load("res://assets/objects/interior/prop_kantin_menu_board.png") as Texture2D
	if mb_spr and mb_tex:
		mb_spr.texture = mb_tex
		mb_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mb_spr.offset = Vector2(0.0, -float(mb_tex.get_height()) * 0.5 + 3.0)
	var mb_col := menu_board.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if mb_col:
		var mb_rect := RectangleShape2D.new()
		mb_rect.size = Vector2(42.0, 24.0)
		mb_col.shape = mb_rect
		mb_col.position = Vector2(0.0, 5.0 - 12.0)
	menu_board.set("custom_texture", load("res://assets/objects/interior/prop_kantin_menu_board.png") as Texture2D)
	menu_board.set("board_title", "Daftar Menu Kuliner Magelang — Kantin UNTIDAR")
	menu_board.set("board_content", "MENU SPESIAL PENAMBAH TENAGA PETUALANG:\n• Kupat Tahu Magelang (45 Koin): +60 HP & Buff +5 ATK selama 90 detik!\n• Es Kopi Susu Kampus (40 Koin): 100% Stamina & +20% Kecepatan Gerak +50% Regen Stamina (90d)!\n• Nasi Rames Komplit (75 Koin): 100% HP & Buff +4 ATK +4 DEF selama 120 detik!\nTip: Buka Tas [I], pilih makanan, lalu klik 'Makan' sebelum masuk Dungeon atau Lembah Tidar!")
	inter.add_child(menu_board)
	menu_board.owner = root

	# Continuous North Serving Bar (Glass food showcase + Steaming kitchen counter + Coffee bar + Drink cooler)
	_add_solid_furniture(props, root, "KantinGlassCase", "res://assets/objects/interior/prop_kantin_glass_case.png", Vector2(148.0, 96.0), Vector2(54.0, 20.0), 5.0)
	_add_solid_furniture(props, root, "KantinKitchenCounter", "res://assets/objects/interior/prop_kantin_kitchen_counter.png", Vector2(216.0, 96.0), Vector2(62.0, 20.0), 5.0)
	_add_solid_furniture(props, root, "KantinCoffeeCounter", "res://assets/objects/interior/prop_kantin_glass_case.png", Vector2(284.0, 96.0), Vector2(54.0, 20.0), 5.0)
	_add_solid_furniture(props, root, "KantinDrinkRack", "res://assets/objects/interior/prop_kantin_drink_rack.png", Vector2(360.0, 66.0), Vector2(30.0, 24.0), 5.0)

	# Cozy Dining Hall Long Tables & Wooden Stools (generous central walkway x=160..256 straight to ExitDoor!)
	_add_solid_furniture(props, root, "DiningTableW1", "res://assets/objects/interior/prop_kantin_long_table.png", Vector2(94.0, 166.0), Vector2(52.0, 18.0), 5.0)
	_add_solid_furniture(props, root, "DiningStoolW1A", "res://assets/objects/interior/prop_kantin_stool.png", Vector2(78.0, 192.0), Vector2(14.0, 10.0), 4.5)
	_add_solid_furniture(props, root, "DiningStoolW1B", "res://assets/objects/interior/prop_kantin_stool.png", Vector2(110.0, 192.0), Vector2(14.0, 10.0), 4.5)
	_add_solid_furniture(props, root, "DiningTableW2", "res://assets/objects/interior/prop_kantin_long_table.png", Vector2(94.0, 234.0), Vector2(52.0, 18.0), 5.0)

	_add_solid_furniture(props, root, "DiningTableE1", "res://assets/objects/interior/prop_kantin_long_table.png", Vector2(322.0, 166.0), Vector2(52.0, 18.0), 5.0)
	_add_solid_furniture(props, root, "DiningStoolE1A", "res://assets/objects/interior/prop_kantin_stool.png", Vector2(306.0, 192.0), Vector2(14.0, 10.0), 4.5)
	_add_solid_furniture(props, root, "DiningStoolE1B", "res://assets/objects/interior/prop_kantin_stool.png", Vector2(338.0, 192.0), Vector2(14.0, 10.0), 4.5)
	_add_solid_furniture(props, root, "DiningTableE2", "res://assets/objects/interior/prop_kantin_long_table.png", Vector2(322.0, 234.0), Vector2(52.0, 18.0), 5.0)

	for pp in [Vector2(36.0, 252.0), Vector2(380.0, 252.0)]:
		_add_solid_furniture(props, root, "KantinPlant_%d" % int(pp.x), "res://assets/objects/interior/prop_indoor_plant.png", pp, Vector2(16.0, 14.0), 5.0)

	# 1. Mbak Sari (Pemilik Kantin) — Opens ShopUI + offers side quest 'Resep Spesial Kantin'!
	var mbak_sari := _add_npc(
		inter, root, "MbakSariNPC", &"npc_kantin_sari", "Mbak Sari (Pemilik Kantin)",
		Vector2(148.0, 68.0), "res://assets/characters/npc/npc_kantin_vendor.png",
		[
			"Halo, Nak! Selamat datang di dalam Kantin Kampus UNTIDAR! Di sini kamu bisa beli Kupat Tahu Magelang, Nasi Rames Komplit, Ramuan, sampai perlengkapan Guild.",
			"Oh iya, Mbak lagi butuh 3 Slime Jelly dan 2 Taring Liar dari Lembah Tidar buat bikin kaldu herbal spesial petualang. Mau bantu Mbak? Nanti kuberi Koin & 2 Kupat Tahu gratis!"
		]
	)
	mbak_sari.set("opens_shop_after_dialogue", true)
	mbak_sari.set("shop_initial_tab", &"buy")
	var kantin_q := load("res://resources/quests/quest_kantin_special.tres") as QuestData
	if kantin_q:
		mbak_sari.set("quest_to_offer", kantin_q)
	var sari_active := DialogueData.new()
	sari_active.dialogue_id = &"npc_kantin_sari_active"
	sari_active.speaker_name = "Mbak Sari (Pemilik Kantin)"
	sari_active.lines = [
		"Bahan 3 Slime Jelly & 2 Taring Liar dari Lembah Tidar sudah terkumpul? Kalau belum, sambil cari bahan boleh banget borong bekal dulu ya!"
	]
	mbak_sari.set("active_quest_dialogue", sari_active)
	var sari_done := DialogueData.new()
	sari_done.dialogue_id = &"npc_kantin_sari_done"
	sari_done.speaker_name = "Mbak Sari (Pemilik Kantin)"
	sari_done.lines = [
		"Makasih banyak soal bahan bumbu spesialnya kemarin! Sekarang Kupat Tahu & Nasi Rames di kantin makin mantap buat bekal ke Dungeon. Mau pesan apa hari ini?"
	]
	mbak_sari.set("completed_quest_dialogue", sari_done)
	_set_npc_interact_radius(mbak_sari, 52.0)

	# 2. Pak Jono (Stand Kopi & Jajanan Magelang) — Opens ShopUI directly to Food & Buff tab!
	var pak_jono := _add_npc(
		inter, root, "PakJonoNPC", &"npc_pak_jono", "Pak Jono (Stand Kopi)",
		Vector2(284.0, 68.0), "res://assets/characters/npc/npc_nomad_merchant.png",
		[
			"Monggo, Mas/Mbak! Kopi susu dingin racikan Pak Jono paling pas buat nambah kecepatan lari & regenerasi stamina!",
			"Coba juga Kupat Tahu Magelang (+5 ATK) atau Nasi Rames Komplit (+4 ATK & +4 DEF) sebelum menantang Dungeon atau Arena 3 Gelombang!"
		]
	)
	pak_jono.set("opens_shop_after_dialogue", true)
	pak_jono.set("shop_initial_tab", &"food")
	_set_npc_interact_radius(pak_jono, 52.0)

	# 3. 2 NPC Mahasiswa Nongkrong (Tavern Rumors!)
	_add_npc(
		inter, root, "MahasiswaKantin1", &"npc_kantin_bagas", "Bagas (Mahasiswa FT)",
		Vector2(142.0, 166.0), "res://assets/characters/npc/npc_student_casual.png",
		[
			"Psst, kabar dari anak-anak petualang: di luar gerbang tenggara ada Lembah & Hutan Tidar! Babi Hutan di sana suka menjatuhkan Taring Liar yang dicari Mbak Sari & Mas Bima.",
			"Kalau ketemu Babi Hutan lagi ancang-ancang menyeruduk, tekan [F] tepat sebelum kena untuk PERFECT PARRY — musuhnya langsung stun, terus hajar pakai Whirlwind [V]!",
			"Jangan lupa mampir ke Bengkel Mas Bima di Fakultas Teknik buat upgrade senjatamu sampai +3!"
		]
	)
	_add_npc(
		inter, root, "MahasiswaKantin2", &"npc_kantin_sinta", "Sinta (Mahasiswa FKIP)",
		Vector2(274.0, 166.0), "res://assets/characters/npc/npc_student_yellow.png",
		[
			"Dengar-dengar rahasia dari Ruang Guild Rektorat: Dungeon di gerbang timur punya 2 lantai penuh kristal saklar — tembak kristal jauh pakai Arcane Bolt [R]!",
			"Sebelum melawan Ksatria Penjaga atau Boss Gorgon, makan dulu Nasi Rames Komplit + Es Kopi Susu dari Kantin — buff ATK, DEF, & speed-nya kerasa banget!",
			"Kalau tasmu kepenuhan hasil buruan, tinggal mampir ke Bank Kampus di sebelah barat Kantin buat simpan barang di Brankas!"
		]
	)

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, "res://scenes/world/kantin_interior.tscn")
	root.free()
	print("[InteriorBuilder] Saved scenes/world/kantin_interior.tscn -> err=%d" % err)


# ==============================================================================
# 5. BANK KAMPUS UNTIDAR — LOKET TELLER & BRANKAS 20 SLOT (24x18 = 384x288 px)
# ==============================================================================
func _build_bank_interior(ts: TileSet) -> void:
	var w_t := 24
	var h_t := 18
	var ctx := _create_base_interior(
		"BankInterior", "Bank Kampus — Brankas Penyimpanan",
		w_t, h_t, ts, &"from_bank", "Keluar ke Depan Bank Kampus"
	)
	var root: Node2D = ctx["root"]
	var ground: TileMapLayer = ctx["ground"]
	var inter: Node2D = ctx["interactables"]
	var props: Node2D = ctx["props"]

	for y in range(h_t):
		for x in range(w_t):
			var is_exit_notch := (y == h_t - 1 and (x == 11 or x == 12))
			if is_exit_notch:
				ground.set_cell(Vector2i(x, y), 0, T_CARPET_NAVY)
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
			elif (x == 11 or x == 12) and y >= 7:
				ground.set_cell(Vector2i(x, y), 0, T_CARPET_NAVY)
			elif x >= 8 and x <= 15 and y >= 8 and y <= 11:
				ground.set_cell(Vector2i(x, y), 0, T_CARPET_NAVY)
			else:
				ground.set_cell(Vector2i(x, y), 0, T_BANK_TILE if ((x + y) % 2 == 0) else T_MARBLE_A)

	# Sleek Bank Teller Counter in center-north
	_add_solid_furniture(props, root, "BankTellerCounter", "res://assets/objects/interior/prop_bank_teller_counter.png", Vector2(192.0, 96.0), Vector2(78.0, 22.0), 5.0)

	# Interactive Armored Bank Vault Safe (NW corner) — opens 20-slot BankStorageUI!
	var vault := StaticBody2D.new()
	vault.name = "BankVaultDoor"
	vault.position = Vector2(80.0, 66.0)
	vault.y_sort_enabled = true
	vault.collision_layer = 1
	vault.collision_mask = 0
	vault.set_script(load("res://scripts/objects/bank_vault_station.gd"))
	vault.set("station_label", "Buka Brankas Penyimpanan (20 Slot)")
	var vspr := Sprite2D.new()
	vspr.name = "Sprite2D"
	var vtex := load("res://assets/objects/interior/prop_bank_vault_door.png") as Texture2D
	vspr.texture = vtex
	vspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vspr.offset = Vector2(0.0, -(float(vtex.get_height()) * 0.5) + 3.0 if vtex else -20.0)
	vault.add_child(vspr)
	var vcol := CollisionShape2D.new()
	vcol.name = "CollisionShape2D"
	var vrect := RectangleShape2D.new()
	vrect.size = Vector2(42.0, 24.0)
	vcol.shape = vrect
	vcol.position = Vector2(0.0, 5.0 - 12.0)
	vault.add_child(vcol)
	inter.add_child(vault)
	vault.owner = root
	vspr.owner = root
	vcol.owner = root

	# Interactive Indoor ATM Kiosk (NE corner)
	var atm_board := (load(BOARD_SCENE) as PackedScene).instantiate() as StaticBody2D
	atm_board.name = "BankIndoorATM"
	atm_board.position = Vector2(304.0, 66.0)
	atm_board.y_sort_enabled = true
	atm_board.collision_layer = 1
	atm_board.collision_mask = 0
	var aspr := atm_board.get_node_or_null("Sprite2D") as Sprite2D
	var atex := load("res://assets/objects/interior/prop_bank_atm_indoor.png") as Texture2D
	if aspr and atex:
		aspr.texture = atex
		aspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		aspr.offset = Vector2(0.0, -float(atex.get_height()) * 0.5 + 3.0)
	var acol := atm_board.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if acol:
		var arect := RectangleShape2D.new()
		arect.size = Vector2(26.0, 22.0)
		acol.shape = arect
		acol.position = Vector2(0.0, 5.0 - 11.0)
	atm_board.set("custom_texture", load("res://assets/objects/interior/prop_bank_atm_indoor.png") as Texture2D)
	atm_board.set("board_title", "Layanan ATM & Brankas Bank Kampus UNTIDAR")
	atm_board.set("board_content", "LAYANAN PENYIMPANAN PETUALANG UNTIDAR:\n• Gunakan Brankas Baja di sisi kiri atau bicara dengan Mbak Dewi di loket untuk membuka Brankas 20 Slot.\n• Simpan perlengkapan cadangan, material tempa (Slime Jelly, Taring Liar, Inti Kristal), maupun bekal makanan!\n• Seluruh isi brankas otomatis tersimpan aman di Save Data kamu.")
	inter.add_child(atm_board)
	atm_board.owner = root

	# Queue stanchion posts, customer writing desk, & corner potted plants
	_add_solid_furniture(props, root, "QueuePostW", "res://assets/objects/interior/prop_bank_queue_post.png", Vector2(142.0, 146.0), Vector2(12.0, 10.0), 4.5)
	_add_solid_furniture(props, root, "QueuePostE", "res://assets/objects/interior/prop_bank_queue_post.png", Vector2(242.0, 146.0), Vector2(12.0, 10.0), 4.5)
	_add_solid_furniture(props, root, "BankDeskW", "res://assets/objects/interior/prop_study_table.png", Vector2(82.0, 206.0), Vector2(42.0, 18.0), 5.0)
	_add_solid_furniture(props, root, "BankDeskE", "res://assets/objects/interior/prop_study_table.png", Vector2(302.0, 206.0), Vector2(42.0, 18.0), 5.0)
	for pp in [Vector2(36.0, 62.0), Vector2(348.0, 62.0), Vector2(36.0, 250.0), Vector2(348.0, 250.0)]:
		_add_solid_furniture(props, root, "BankPlant_%d_%d" % [int(pp.x), int(pp.y)], "res://assets/objects/interior/prop_indoor_plant.png", pp, Vector2(16.0, 14.0), 5.0)

	# NPC Teller behind Bank counter (wide interactable reach across counter!)
	var teller := _add_npc(
		inter, root, "TellerBankNPC", &"npc_bank_teller", "Mbak Dewi (Teller Bank)",
		Vector2(192.0, 66.0), "res://assets/characters/npc/npc_student_female.png",
		[
			"Selamat datang di Bank Kampus UNTIDAR! Tas petualangmu mulai penuh oleh hasil buruan dari Lembah Tidar atau Dungeon?",
			"Silakan gunakan Brankas Penyimpanan 20 Slot kami secara gratis! Level upgrade perlengkapanmu (+1..+3) tetap aman terjaga."
		]
	)
	teller.set("opens_bank_after_dialogue", true)
	_set_npc_interact_radius(teller, 52.0)

	# Friendly campus visitor NPC
	_add_npc(
		inter, root, "NasabahBankNPC", &"npc_bank_visitor", "Arif (Mahasiswa Ekonomi)",
		Vector2(268.0, 178.0), "res://assets/characters/npc/npc_student_casual.png",
		[
			"Enak banget sekarang Bank Kampus buka! Aku biasa menitipkan cadangan Kupat Tahu & Inti Kristal di Brankas supaya tas tidak penuh waktu eksplorasi Dungeon."
		]
	)

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, "res://scenes/world/bank_interior.tscn")
	root.free()
	print("[InteriorBuilder] Saved scenes/world/bank_interior.tscn -> err=%d" % err)


# ==============================================================================
# 6. MASJID KAMPUS UNTIDAR — SANCTUARY ISTIRAHAT & AUTO-SAVE (24x18 = 384x288 px)
# ==============================================================================
func _build_masjid_interior(ts: TileSet) -> void:
	var w_t := 24
	var h_t := 18
	var ctx := _create_base_interior(
		"MasjidInterior", "Masjid Kampus — Sanctuary",
		w_t, h_t, ts, &"from_masjid", "Keluar ke Halaman Masjid"
	)
	var root: Node2D = ctx["root"]
	var ground: TileMapLayer = ctx["ground"]
	var inter: Node2D = ctx["interactables"]
	var props: Node2D = ctx["props"]

	for y in range(h_t):
		for x in range(w_t):
			var is_exit_notch := (y == h_t - 1 and (x == 11 or x == 12))
			if is_exit_notch:
				ground.set_cell(Vector2i(x, y), 0, T_MAT)
			elif y == 0:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
			elif y == 1:
				if x == 0 or x == w_t - 1:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
				elif x in [4, 5, 18, 19]:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_WINDOW)
				elif x in [8, 15]:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_SCONCE)
				else:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_CREAM)
			elif y == h_t - 1:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SOUTH_CAP)
			elif x == 0 or x == w_t - 1:
				ground.set_cell(Vector2i(x, y), 0, T_WALL_SIDE)
			elif x >= 9 and x <= 14 and y >= 2 and y <= 3:
				ground.set_cell(Vector2i(x, y), 0, T_RUG_EMERALD)
			elif x >= 3 and x <= 20 and y >= 4 and y <= 13:
				# Neat lush emerald saf prayer carpet rows
				ground.set_cell(Vector2i(x, y), 0, T_MASJID_CARPET)
			elif y == 2 and x in [4, 5, 18, 19]:
				ground.set_cell(Vector2i(x, y), 0, T_SUN_MARBLE)
			else:
				ground.set_cell(Vector2i(x, y), 0, T_MARBLE_A if ((x + y) % 2 == 0) else T_MARBLE_B)

	# Serene warm lantern & sanctuary daylight glows
	var glows := Node2D.new()
	glows.name = "SanctuaryGlows"
	root.add_child(glows)
	glows.owner = root
	for gp in [
		[Vector2(192.0, 56.0), 1.8, Color(1.0, 0.90, 0.56, 0.42)],
		[Vector2(144.0, 58.0), 1.3, Color(1.0, 0.86, 0.46, 0.34)],
		[Vector2(240.0, 58.0), 1.3, Color(1.0, 0.86, 0.46, 0.34)],
		[Vector2(192.0, 108.0), 1.5, Color(0.45, 1.0, 0.78, 0.24)],
	]:
		_add_warm_glow(glows, root, "SGlow_%d_%d" % [int((gp[0] as Vector2).x), int((gp[0] as Vector2).y)], gp[0], float(gp[1]), gp[2])

	# Ornate North Mihrab, flanking brass lanterns, Al-Qur'an & mukena shelves, & corner plants
	_add_solid_furniture(props, root, "MasjidMihrab", "res://assets/objects/interior/prop_masjid_mihrab.png", Vector2(192.0, 62.0), Vector2(52.0, 26.0), 5.0)
	_add_solid_furniture(props, root, "MasjidLanternW", "res://assets/objects/interior/prop_masjid_lantern.png", Vector2(144.0, 66.0), Vector2(16.0, 14.0), 5.0)
	_add_solid_furniture(props, root, "MasjidLanternE", "res://assets/objects/interior/prop_masjid_lantern.png", Vector2(240.0, 66.0), Vector2(16.0, 14.0), 5.0)
	_add_solid_furniture(props, root, "MasjidBookRackW", "res://assets/objects/interior/prop_masjid_book_rack.png", Vector2(44.0, 112.0), Vector2(32.0, 22.0), 5.0)
	_add_solid_furniture(props, root, "MasjidBookRackE", "res://assets/objects/interior/prop_masjid_book_rack.png", Vector2(340.0, 112.0), Vector2(32.0, 22.0), 5.0)
	for pp in [Vector2(36.0, 248.0), Vector2(348.0, 248.0)]:
		_add_solid_furniture(props, root, "MasjidPlant_%d" % int(pp.x), "res://assets/objects/interior/prop_indoor_plant.png", pp, Vector2(16.0, 14.0), 5.0)

	# Walkable embroidered Sajadah Sanctuary Mat (mounted cleanly above GroundLayer & below YSortEntities!)
	var mat_spr := Sprite2D.new()
	mat_spr.name = "SanctuarySajadahMat"
	mat_spr.texture = load("res://assets/objects/interior/prop_masjid_shrine_mat.png") as Texture2D
	mat_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mat_spr.position = Vector2(192.0, 108.0)
	mat_spr.z_index = 0
	root.add_child(mat_spr)
	root.move_child(mat_spr, ground.get_index() + 1)
	mat_spr.owner = root

	var shrine := Node2D.new()
	shrine.name = "MasjidRecoverShrine"
	shrine.set_script(load("res://scripts/objects/recover_shrine.gd"))
	shrine.set("shrine_label", "Berdoa & Istirahat (Pulih 100% HP/STA + Simpan)")
	shrine.set("auto_save_on_recover", true)
	shrine.position = Vector2(192.0, 108.0)
	inter.add_child(shrine)
	shrine.owner = root

	# Calm, welcoming Takmir Masjid NPC
	_add_npc(
		inter, root, "TakmirMasjidNPC", &"npc_takmir_masjid", "Ustadz Hasan (Takmir Masjid)",
		Vector2(280.0, 88.0), "res://assets/characters/npc/npc_guide.png",
		[
			"Assalamu'alaikum, Nak. Selamat datang di Masjid Kampus UNTIDAR — tempat paling tenang untuk beristirahat sejenak dari padatnya kuliah dan petualangan.",
			"Berdoalah di sajadah depan Mihrab untuk memulihkan 100% HP & Stamina sekaligus menyimpan progresmu otomatis. Bila hari sudah senja atau malam, beristirahat di sini juga akan menyegarkan waktu kembali ke pagi yang cerah."
		]
	)

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, "res://scenes/world/masjid_interior.tscn")
	root.free()
	print("[InteriorBuilder] Saved scenes/world/masjid_interior.tscn -> err=%d" % err)
