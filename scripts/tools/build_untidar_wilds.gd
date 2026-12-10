extends SceneTree

## build_untidar_wilds.gd
## Builds the Open-World Exploration & Hunting Field for Petualang Untidar:
##   1. resources/tilesets/untidar_wilds_tileset.tres (Row 0 walkable, Row 1 solid physics)
##   2. scenes/world/untidar_wilds.tscn ("Lembah & Hutan Pinggiran Tidar", 72x48 = 1152x768 px)
##
## Run via: godot --headless --script scripts/tools/build_untidar_wilds.gd

const TS_TEX := "res://assets/tilesets/untidar_wilds_tileset.png"
const TS_OUT := "res://resources/tilesets/untidar_wilds_tileset.tres"
const SCENE_OUT := "res://scenes/world/untidar_wilds.tscn"

const PLAYER_SCENE := "res://scenes/player/player.tscn"
const NPC_SCENE := "res://scenes/entities/npc.tscn"
const DOOR_SCENE := "res://scenes/objects/door.tscn"
const WARP_PORTAL_SCENE := "res://scenes/objects/warp_portal.tscn"
const CHEST_SCENE := "res://scenes/objects/treasure_chest.tscn"
const BOARD_SCENE := "res://scenes/objects/information_board.tscn"
const TOUCH_SCENE := "res://scenes/ui/touch_controls.tscn"
const BASE_ENEMY_SCENE := "res://scenes/enemy/base_enemy.tscn"
const LOOT_SLIME := "res://resources/enemies/dummy_slime_loot.tres"
const LOOT_BOAR := "res://resources/enemies/wild_charger_loot.tres"
const QUEST_WILDS := "res://resources/quests/quest_wilds_hunt.tres"

# Atlas coords in untidar_wilds_tileset.png (8x2)
const T_GRASS_A := Vector2i(0, 0)
const T_GRASS_B := Vector2i(1, 0)
const T_FLOWERS := Vector2i(2, 0)
const T_DIRT_A := Vector2i(3, 0)
const T_DIRT_B := Vector2i(4, 0)
const T_BRIDGE := Vector2i(5, 0)
const T_RUIN_FLOOR := Vector2i(6, 0)
const T_CAMP_EARTH := Vector2i(7, 0)

# Solid tiles (Row 1)
const T_WATER_A := Vector2i(0, 1)
const T_WATER_B := Vector2i(1, 1)
const T_CLIFF_TOP := Vector2i(2, 1)
const T_CLIFF_FACE := Vector2i(3, 1)
const T_THICKET := Vector2i(4, 1)
const T_BOULDER := Vector2i(5, 1)
const T_COLUMN := Vector2i(6, 1)
const T_FOREST_EDGE := Vector2i(7, 1)

const W_TILES := 72
const H_TILES := 48


func _init() -> void:
	var ts := _build_tileset()
	_build_wilds_scene(ts)
	quit(0)


func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var src := TileSetAtlasSource.new()
	src.texture = load(TS_TEX) as Texture2D
	src.texture_region_size = Vector2i(16, 16)
	ts.add_source(src, 0)

	var full_box := PackedVector2Array([
		Vector2(-8.0, -8.0), Vector2(8.0, -8.0),
		Vector2(8.0, 8.0), Vector2(-8.0, 8.0),
	])

	for ty in range(2):
		for tx in range(8):
			var c := Vector2i(tx, ty)
			src.create_tile(c)
			if ty == 1:
				var td: TileData = src.get_tile_data(c, 0)
				if td:
					td.add_collision_polygon(0)
					td.set_collision_polygon_points(0, 0, full_box)

	var err := ResourceSaver.save(ts, TS_OUT)
	print("[WildsBuilder] Saved %s -> err=%d" % [TS_OUT, err])
	return load(TS_OUT) as TileSet


func _measure_solid_bot_from_center(tex: Texture2D) -> float:
	if not tex:
		return 10.0
	var img: Image = tex.get_image()
	var fh: int = tex.get_height()
	if not img or fh <= 0:
		return float(fh) * 0.5 - 3.0
	var fw: int = tex.get_width()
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
	p_name: String,
	tex_path: String,
	pos: Vector2,
	col_size: Vector2,
	col_bottom_offset: float = 4.5,
	is_landmark: bool = false
) -> StaticBody2D:
	var tex := load(tex_path) as Texture2D
	var th: float = float(tex.get_height()) if tex else 32.0
	var orig_off_y: float = -th * 0.5 + 3.0
	var local_bot: float = _measure_solid_bot_from_center(tex)
	var pivot_shift: float = 10.0 - (orig_off_y + local_bot)

	var body := StaticBody2D.new()
	body.name = p_name
	body.position = Vector2(pos.x, pos.y - pivot_shift)
	body.y_sort_enabled = true
	body.collision_layer = 1
	body.collision_mask = 0
	if is_landmark:
		body.add_to_group(&"landmark", true)
	parent.add_child(body)
	body.owner = root

	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.offset = Vector2(0.0, orig_off_y + pivot_shift)
	if th >= 56.0:
		body.add_to_group(&"occluder", true)
	body.add_child(spr)
	spr.owner = root

	if col_size.x > 0.0 and col_size.y > 0.0:
		var col := CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var rect := RectangleShape2D.new()
		rect.size = col_size
		col.shape = rect
		col.position = Vector2(0.0, maxf(4.5, col_bottom_offset) - col_size.y * 0.5)
		body.add_child(col)
		col.owner = root
	return body


func _add_breakable(parent: Node2D, root: Node, b_name: String, kind: StringName, pos: Vector2, gold: int) -> void:
	var b := StaticBody2D.new()
	b.name = b_name
	b.position = pos
	b.set_script(load("res://scripts/objects/breakable_prop.gd"))
	b.set("prop_kind", kind)
	b.set("gold_reward", gold)
	parent.add_child(b)
	b.owner = root


func _add_label(parent: Node, root: Node, l_name: String, text: String, pos: Vector2, width: float, col: Color) -> void:
	var lbl := Label.new()
	lbl.name = l_name
	lbl.text = text
	lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = pos
	lbl.custom_minimum_size = Vector2(width, 0.0)
	lbl.z_index = 9
	var f := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	if f:
		lbl.add_theme_font_override("font", f)
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.12, 1.0))
	lbl.add_theme_constant_override("outline_size", 2)
	parent.add_child(lbl)
	lbl.owner = root


func _build_wilds_scene(ts: TileSet) -> void:
	var w_px: float = float(W_TILES * 16)
	var h_px: float = float(H_TILES * 16)

	var root := Node2D.new()
	root.name = "UntidarWilds"
	root.set_script(load("res://scripts/world/untidar_wilds.gd"))
	root.set("level_name", "Lembah & Hutan Pinggiran Tidar")
	root.set("bgm_track_id", &"wilds")
	root.set("map_bounds", Rect2(0.0, 0.0, w_px, h_px))
	root.set("clamp_camera_to_bounds", true)

	var bg := ColorRect.new()
	bg.name = "Backdrop"
	bg.z_index = -20
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.color = Color(0.08, 0.16, 0.10, 1.0)
	bg.position = Vector2(-240.0, -240.0)
	bg.size = Vector2(w_px + 480.0, h_px + 480.0)
	root.add_child(bg)
	bg.owner = root

	var ground := TileMapLayer.new()
	ground.name = "GroundLayer"
	ground.tile_set = ts
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(ground)
	ground.owner = root

	# Paint rich open-world terrain:
	# - Outer forest & cliff borders (west opening y = 22..24 back to Kampus Tuguran!)
	# - Clear flowing river at x = 37..39 (crossed by 2 wooden bridges: y = 22..24 & y = 10..11!)
	# - Branching explorer dirt trails -> North Forest, South Nomad Camp, East Ancient Ruins!
	for y in range(H_TILES):
		for x in range(W_TILES):
			var is_west_entry := (x <= 1 and y >= 22 and y <= 24)
			var is_east_entry := (x >= W_TILES - 2 and y >= 22 and y <= 24)
			var is_main_bridge := (x >= 36 and x <= 40 and y >= 22 and y <= 24)
			var is_north_bridge := (x >= 36 and x <= 40 and y >= 10 and y <= 11)
			var is_river := (x >= 37 and x <= 39 and y >= 2 and y <= H_TILES - 3 and not is_main_bridge and not is_north_bridge)

			if y == 0:
				ground.set_cell(Vector2i(x, y), 0, T_CLIFF_TOP)
			elif y == 1:
				ground.set_cell(Vector2i(x, y), 0, T_CLIFF_FACE)
			elif y >= H_TILES - 2 or (x >= W_TILES - 2 and not is_east_entry) or (x <= 1 and not is_west_entry):
				ground.set_cell(Vector2i(x, y), 0, T_FOREST_EDGE if ((x + y) % 2 == 0) else T_THICKET)
			elif is_main_bridge or is_north_bridge:
				ground.set_cell(Vector2i(x, y), 0, T_BRIDGE)
			elif is_river:
				ground.set_cell(Vector2i(x, y), 0, T_WATER_A if ((x + y) % 2 == 0) else T_WATER_B)
			elif x >= 52 and x <= 64 and y >= 14 and y <= 27:
				# East Ancient Stone Ruins Plaza (corner columns on outer corners!)
				var is_col := (x in [52, 64] and y in [14, 27]) or (x in [55, 61] and y in [14, 27])
				ground.set_cell(Vector2i(x, y), 0, T_COLUMN if is_col else T_RUIN_FLOOR)
			elif x >= 15 and x <= 31 and y >= 36 and y <= 43:
				# South Nomad Camp Clearing
				ground.set_cell(Vector2i(x, y), 0, T_CAMP_EARTH)
			elif (
				(y >= 22 and y <= 24 and (x <= 53 or x >= 65))
				or (x >= 22 and x <= 24 and y >= 10 and y <= 36)
				or (y >= 10 and y <= 11 and x >= 22 and x <= 58)
				or (x >= 57 and x <= 58 and y >= 11 and y <= 14)
				or (x >= 57 and x <= 58 and y >= 27 and y <= 39)
			):
				ground.set_cell(Vector2i(x, y), 0, T_DIRT_A if ((x * 3 + y) % 3 != 0) else T_DIRT_B)
			else:
				var h: int = absi(x * 17 + y * 31)
				if h % 9 == 0:
					ground.set_cell(Vector2i(x, y), 0, T_FLOWERS)
				elif h % 2 == 0:
					ground.set_cell(Vector2i(x, y), 0, T_GRASS_A)
				else:
					ground.set_cell(Vector2i(x, y), 0, T_GRASS_B)

	# Decorative mossy boulders framing mountain edges (keeping paths wide open!)
	for bpos in [
		Vector2i(10, 4), Vector2i(33, 5), Vector2i(44, 5), Vector2i(66, 6),
		Vector2i(6, 36), Vector2i(44, 38), Vector2i(66, 41),
	]:
		ground.set_cell(bpos, 0, T_BOULDER)

	# YSortEntities
	var y_sort := Node2D.new()
	y_sort.name = "YSortEntities"
	y_sort.y_sort_enabled = true
	root.add_child(y_sort)
	y_sort.owner = root

	# Player
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as CharacterBody2D
	player.name = "Player"
	player.position = Vector2(76.0, 376.0)
	y_sort.add_child(player)
	player.owner = root

	# Interactables
	var inter := Node2D.new()
	inter.name = "Interactables"
	inter.y_sort_enabled = true
	y_sort.add_child(inter)
	inter.owner = root

	# West exit back to Campus Tuguran SE Gate
	var campus_door := (load(DOOR_SCENE) as PackedScene).instantiate() as Node2D
	campus_door.name = "CampusWildsReturnDoor"
	campus_door.position = Vector2(26.0, 376.0)
	campus_door.set("target_scene_path", "res://scenes/world/campus_tuguran.tscn")
	campus_door.set("target_spawn_id", &"from_wilds")
	campus_door.set("door_label", "Kembali ke Kampus Tuguran")
	campus_door.set("hide_visual_sprite", true)
	inter.add_child(campus_door)
	campus_door.owner = root

	# East RO Warp Portal -> Greenwind Plains (Lv.1-5)
	var plains_portal := (load(WARP_PORTAL_SCENE) as PackedScene).instantiate() as Area2D
	plains_portal.name = "GreenwindPlainsPortal"
	plains_portal.position = Vector2(1112.0, 376.0)
	plains_portal.set("target_scene_path", "res://scenes/world/field_greenwind_plains.tscn")
	plains_portal.set("target_spawn_point", &"from_wilds")
	plains_portal.set("destination_label", "-> Greenwind Plains (Lv.1-5)")
	plains_portal.set("portal_color", Color(0.38, 0.95, 0.72, 1.0))
	inter.add_child(plains_portal)
	plains_portal.owner = root

	# South Nomad Campfire Recover Shrine (Heal 100% + Save!)
	var glow_tex := load("res://assets/effects/warm_lamp_glow.png") as Texture2D
	var camp := Node2D.new()
	camp.name = "WildsCampfire"
	camp.position = Vector2(384.0, 636.0)
	camp.set_script(load("res://scripts/objects/recover_shrine.gd"))
	camp.set("shrine_label", "Istirahat di Api Unggun Lembah (Pulih Penuh)")
	var cspr := Sprite2D.new()
	cspr.name = "Sprite2D"
	cspr.texture = load("res://assets/objects/campfire_prop.png") as Texture2D
	cspr.hframes = 2
	cspr.frame = 0
	cspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cspr.offset = Vector2(0.0, -6.0)
	camp.add_child(cspr)
	if glow_tex:
		var cglow := Sprite2D.new()
		cglow.name = "Glow"
		cglow.texture = glow_tex
		cglow.position = Vector2(0.0, -8.0)
		cglow.scale = Vector2(1.65, 1.65)
		cglow.modulate = Color(1.0, 0.68, 0.28, 0.56)
		var cmat := CanvasItemMaterial.new()
		cmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		cglow.material = cmat
		camp.add_child(cglow)
	var camp_body := StaticBody2D.new()
	camp_body.name = "CampfireSolid"
	camp_body.collision_layer = 1
	camp_body.collision_mask = 0
	var camp_col := CollisionShape2D.new()
	var camp_rect := RectangleShape2D.new()
	camp_rect.size = Vector2(18.0, 12.0)
	camp_col.shape = camp_rect
	camp_col.position = Vector2(0.0, -2.0)
	camp_body.add_child(camp_col)
	camp.add_child(camp_body)
	inter.add_child(camp)
	camp.owner = root
	cspr.owner = root
	camp_body.owner = root
	camp_col.owner = root
	var cg_node := camp.get_node_or_null("Glow")
	if cg_node:
		cg_node.owner = root

	# Nomad Hunter Quest Giver (Bima)
	var bima := (load(NPC_SCENE) as PackedScene).instantiate() as CharacterBody2D
	bima.name = "NomadHunterNPC"
	bima.position = Vector2(332.0, 646.0)
	bima.set("npc_id", &"npc_nomad_merchant")
	bima.set("npc_name", "Bima (Pemburu Lembah)")
	bima.set("sprite_texture", load("res://assets/characters/npc/npc_nomad_merchant.png"))
	var d_bima := DialogueData.new()
	d_bima.dialogue_id = &"bima_wilds_talk"
	d_bima.speaker_name = "Bima (Pemburu Lembah)"
	d_bima.lines = [
		"Selamat datang di Lembah & Hutan Pinggiran Tidar! Tempat terbaik untuk berburu Koin, EXP, dan melatih reflek tempur di alam terbuka.",
		"Hati-hati dengan Babi Hutan Tidar — saat garis oranye seruduk muncul, tekan [Spasi] untuk Dash atau [F] tepat waktu untuk Perfect Parry!",
		"Monster liar di lembah ini akan muncul kembali secara berkala, jadi kamu bisa kembali berburu kapan saja!"
	]
	bima.set("default_dialogue", d_bima)
	if ResourceLoader.exists(QUEST_WILDS):
		bima.set("quest_to_offer", load(QUEST_WILDS))
	inter.add_child(bima)
	bima.owner = root

	# Traveling Merchant (Surya — opens ShopUI directly from camp!)
	var surya := (load(NPC_SCENE) as PackedScene).instantiate() as CharacterBody2D
	surya.name = "NomadTraderNPC"
	surya.position = Vector2(436.0, 640.0)
	surya.set("npc_id", &"npc_wilds_trader")
	surya.set("npc_name", "Surya (Pedagang Keliling)")
	surya.set("sprite_texture", load("res://assets/characters/npc/npc_kantin_vendor.png"))
	surya.set("opens_shop_after_dialogue", true)
	var d_surya := DialogueData.new()
	d_surya.dialogue_id = &"surya_wilds_shop"
	d_surya.speaker_name = "Surya (Pedagang Keliling)"
	d_surya.lines = [
		"Butuh Ramuan Pemulih, Tonik Stamina, atau mau jual hasil buruan Slime Jelly langsung di lapangan? Mari lihat daganganku!"
	]
	surya.set("default_dialogue", d_surya)
	inter.add_child(surya)
	surya.owner = root

	# Camp Lore / Map Signboard
	var board := (load(BOARD_SCENE) as PackedScene).instantiate() as StaticBody2D
	board.name = "WildsCampBoard"
	board.position = Vector2(264.0, 644.0)
	board.y_sort_enabled = true
	board.collision_mask = 0
	board.set("board_title", "Papan Penjelajah — Lembah Tidar")
	board.set("board_content", "Peta Lembah & Hutan Pinggiran Tidar:\n• Barat: Jalan kembali ke Kampus Tuguran UNTIDAR.\n• Utara: Hutan Rimbun & Jembatan Kayu Utara (peti harta tersembunyi!).\n• Timur: Reruntuhan Batu Kuno -> Warp Portal ke Greenwind Plains (Lv.1-5), Moonshade Forest & Sunscorch Ruins!\n• Selatan: Perkemahan Pengembara (Api Unggun Pulih Penuh, Quest Bima & Toko Surya).")
	inter.add_child(board)
	board.owner = root

	# Fast Travel Signpost at Nomad Camp (jump straight back to Kampus / Dungeon Frontier!)
	var ft_wilds := StaticBody2D.new()
	ft_wilds.name = "WildsTravelSign"
	ft_wilds.position = Vector2(474.0, 642.0)
	ft_wilds.y_sort_enabled = true
	ft_wilds.collision_layer = 1
	ft_wilds.collision_mask = 0
	var wts_spr := Sprite2D.new()
	wts_spr.name = "Sprite2D"
	wts_spr.texture = load("res://assets/objects/campus/prop_signpost_rpg.png") as Texture2D
	wts_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wts_spr.offset = Vector2(0.0, -14.0)
	ft_wilds.add_child(wts_spr)
	var wts_col := CollisionShape2D.new()
	wts_col.name = "CollisionShape2D"
	var wts_rect := RectangleShape2D.new()
	wts_rect.size = Vector2(16.0, 10.0)
	wts_col.shape = wts_rect
	wts_col.position = Vector2(0.0, -2.0)
	ft_wilds.add_child(wts_col)
	var wts_stop := Node2D.new()
	wts_stop.name = "FastTravelStop"
	wts_stop.set_script(load("res://scripts/objects/fast_travel_stop.gd"))
	wts_stop.set("waypoint_id", &"untidar_wilds")
	wts_stop.set("stop_label", "Fast Travel — Bus Kampus / Peta Zona")
	wts_stop.set("interact_radius", 36.0)
	ft_wilds.add_child(wts_stop)
	inter.add_child(ft_wilds)
	ft_wilds.owner = root
	wts_spr.owner = root
	wts_col.owner = root
	wts_stop.owner = root

	# 5 Hidden Open-World Treasure Chests (including Mirage Strike & Swift Aura Grimoires!)
	for ch_spec in [
		["WildsForestChest", &"wilds_forest_chest", Vector2(176.0, 144.0), &"stamina_tonic", 2, 45, "Mendapatkan 2x Tonik Stamina (Harta Hutan Utara)!"],
		["WildsSwiftBookChest", &"wilds_swift_book_chest", Vector2(256.0, 148.0), &"book_swift_aura", 1, 35, "Mendapatkan Grimoire: Swift Aura! Pelajari di Tas [I] lalu pasang di Skill Tree [T]!"],
		["WildsRuinsChest", &"wilds_ruins_chest", Vector2(984.0, 176.0), &"health_potion", 3, 75, "Mendapatkan 3x Ramuan Pemulih (Harta Reruntuhan Timur)!"],
		["WildsMirageBookChest", &"wilds_mirage_book_chest", Vector2(916.0, 168.0), &"book_mirage_strike", 1, 40, "Mendapatkan Grimoire: Mirage Strike! Pelajari di Tas [I]!"],
		["WildsRiversideChest", &"wilds_riverside_chest", Vector2(968.0, 636.0), &"stamina_tonic", 2, 60, "Mendapatkan 2x Tonik Stamina (Harta Tepi Sungai)!"],
	]:
		var ch := (load(CHEST_SCENE) as PackedScene).instantiate() as StaticBody2D
		ch.name = String(ch_spec[0])
		ch.position = ch_spec[2]
		ch.y_sort_enabled = true
		ch.collision_mask = 0
		ch.set("chest_id", ch_spec[1])
		ch.set("reward_item_id", ch_spec[3])
		ch.set("reward_quantity", ch_spec[4])
		ch.set("reward_gold", ch_spec[5])
		ch.set("reward_text", String(ch_spec[6]))
		inter.add_child(ch)
		ch.owner = root

	# Wild Territory Enemies (auto-tracked for organic periodic respawn in untidar_wilds.gd!)
	var enemies := Node2D.new()
	enemies.name = "Enemies"
	enemies.y_sort_enabled = true
	y_sort.add_child(enemies)
	enemies.owner = root

	# 3x WildCharger (Babi Hutan Tidar!)
	for wc_spec in [
		["WildChargerNW", &"wild_charger_nw", Vector2(468.0, 132.0)],
		["WildChargerEast1", &"wild_charger_east_1", Vector2(764.0, 296.0)],
		["WildChargerEast2", &"wild_charger_east_2", Vector2(920.0, 464.0)],
	]:
		var wc := CharacterBody2D.new()
		wc.name = String(wc_spec[0])
		wc.position = wc_spec[2]
		wc.set_script(load("res://scripts/enemy/wild_charger.gd"))
		wc.set("enemy_id", wc_spec[1])
		wc.set("enemy_type_id", &"wild_charger")
		wc.set("loot_table", load(LOOT_BOAR))
		enemies.add_child(wc)
		wc.owner = root

	# 2x SpitterSlime across river
	for sp_spec in [
		["WildSpitterRuins1", &"wild_spitter_ruins", Vector2(892.0, 272.0)],
		["WildSpitterSouth2", &"wild_spitter_south", Vector2(786.0, 584.0)],
	]:
		var sp := CharacterBody2D.new()
		sp.name = String(sp_spec[0])
		sp.position = sp_spec[2]
		sp.set_script(load("res://scripts/enemy/spitter_slime.gd"))
		sp.set("enemy_id", sp_spec[1])
		sp.set("enemy_type_id", &"spitter_slime")
		sp.set("loot_table", load(LOOT_SLIME))
		enemies.add_child(sp)
		sp.owner = root

	# 3x Wild Slimes (Meadow, Central-South, East Ruins)
	for sl_spec in [
		["WildSlimeNW", &"wild_slime_nw", "Slime Padang Rumput", Vector2(220.0, 212.0)],
		["WildSlimeMid", &"wild_slime_mid", "Slime Tepi Sungai", Vector2(486.0, 504.0)],
		["WildSlimeRuins", &"wild_slime_ruins", "Slime Reruntuhan", Vector2(988.0, 356.0)],
	]:
		var sl := (load(BASE_ENEMY_SCENE) as PackedScene).instantiate() as CharacterBody2D
		sl.name = String(sl_spec[0])
		sl.position = sl_spec[3]
		sl.set("enemy_id", sl_spec[1])
		sl.set("enemy_type_id", &"dummy_slime")
		sl.set("enemy_name", String(sl_spec[2]))
		sl.set("loot_table", load(LOOT_SLIME))
		enemies.add_child(sl)
		sl.owner = root

	# Props, Nomad Tent, Tall Trees (Occlusion-ready!), Ruin Pillars, & Smashable Loot Props
	var props := Node2D.new()
	props.name = "WildsProps"
	props.y_sort_enabled = true
	y_sort.add_child(props)
	props.owner = root

	_add_solid_prop(props, root, "NomadCampTent", "res://assets/objects/guild_tent.png", Vector2(304.0, 612.0), Vector2(54.0, 26.0), 6.0, true)
	_add_solid_prop(props, root, "SignpostWest", "res://assets/objects/campus/prop_signpost_rpg.png", Vector2(96.0, 340.0), Vector2(16.0, 10.0), 4.0)
	_add_solid_prop(props, root, "SignpostCrossroads", "res://assets/objects/campus/prop_signpost_rpg.png", Vector2(408.0, 340.0), Vector2(16.0, 10.0), 4.0)
	_add_solid_prop(props, root, "RuinPillar1", "res://assets/objects/dungeon_pillar.png", Vector2(856.0, 296.0), Vector2(18.0, 16.0), 5.0)
	_add_solid_prop(props, root, "RuinPillar2", "res://assets/objects/dungeon_pillar.png", Vector2(1010.0, 296.0), Vector2(18.0, 16.0), 5.0)

	# 7 Smashable crates, barrels & mana crystals for open-world coin & heal farming!
	_add_breakable(props, root, "WildCrate1", &"crate", Vector2(210.0, 128.0), 12)
	_add_breakable(props, root, "WildBarrel1", &"barrel", Vector2(232.0, 138.0), 10)
	_add_breakable(props, root, "WildCrystal1", &"crystal", Vector2(526.0, 212.0), 14)
	_add_breakable(props, root, "WildCrate2", &"crate", Vector2(860.0, 386.0), 12)
	_add_breakable(props, root, "WildCrystal2", &"crystal", Vector2(996.0, 224.0), 16)
	_add_breakable(props, root, "WildBarrel2", &"barrel", Vector2(724.0, 520.0), 10)
	_add_breakable(props, root, "WildCrystal3", &"crystal", Vector2(920.0, 620.0), 16)

	# Scenic Tall Trees framing forest glades, riverbanks & hunting meadows (all auto-tagged &"occluder"!)
	for i in range(6):
		var b_pts := [
			Vector2(108, 120), Vector2(292, 118), Vector2(534, 118),
			Vector2(118, 520), Vector2(738, 118), Vector2(1062, 540),
		]
		_add_solid_prop(props, root, "Banyan_%d" % i, "res://assets/objects/campus/tree_banyan_medium.png", b_pts[i], Vector2(24, 12), 4.5)

	for i in range(5):
		var f_pts := [
			Vector2(456, 260), Vector2(174, 464), Vector2(526, 616),
			Vector2(704, 428), Vector2(1042, 146),
		]
		var f_tex := "res://assets/objects/campus/tree_flamboyan.png" if i % 2 == 0 else "res://assets/objects/campus/tree_flamboyan_pink.png"
		_add_solid_prop(props, root, "Flamboyan_%d" % i, f_tex, f_pts[i], Vector2(20, 12), 4.5)

	var pine_pts := [
		Vector2(82, 240), Vector2(242, 82), Vector2(548, 306),
		Vector2(688, 224), Vector2(1072, 264), Vector2(688, 660),
		Vector2(1064, 676), Vector2(540, 684),
	]
	for i in range(pine_pts.size()):
		_add_solid_prop(props, root, "Pine_%d" % i, "res://assets/objects/campus/tree_pine.png", pine_pts[i], Vector2(16, 10), 4.5)

	var bush_pts := [
		Vector2(148, 320), Vector2(288, 294), Vector2(512, 426),
		Vector2(716, 336), Vector2(812, 180), Vector2(1046, 396),
		Vector2(842, 650), Vector2(216, 676),
	]
	for i in range(bush_pts.size()):
		var b_tex := "res://assets/objects/campus/veg_bush_flowering.png" if i % 2 == 0 else "res://assets/objects/campus/veg_bush_lush.png"
		_add_solid_prop(props, root, "WildBush_%d" % i, b_tex, bush_pts[i], Vector2(32, 12), 4.5)

	# Helpful World Area Labels
	_add_label(props, root, "LblCampusBack", "← Kampus Tuguran", Vector2(8.0, 336.0), 108.0, Color(1.0, 0.94, 0.62))
	_add_label(props, root, "LblCamp", "Perkemahan Pengembara", Vector2(316.0, 560.0), 136.0, Color(1.0, 0.92, 0.56))
	_add_label(props, root, "LblRuins", "Reruntuhan Batu Kuno", Vector2(862.0, 198.0), 144.0, Color(0.84, 0.94, 1.0))

	# WorldBoundaries
	var bounds := StaticBody2D.new()
	bounds.name = "WorldBoundaries"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	root.add_child(bounds)
	bounds.owner = root
	for sp in [
		["Top", Vector2(w_px * 0.5, 8.0), Vector2(w_px, 16.0)],
		["Bottom", Vector2(w_px * 0.5, h_px - 8.0), Vector2(w_px, 16.0)],
		["Left", Vector2(8.0, h_px * 0.5), Vector2(16.0, h_px)],
		["Right", Vector2(w_px - 8.0, h_px * 0.5), Vector2(16.0, h_px)],
	]:
		var c := CollisionShape2D.new()
		c.name = sp[0]
		c.position = sp[1]
		var s := RectangleShape2D.new()
		s.size = sp[2]
		c.shape = s
		bounds.add_child(c)
		c.owner = root

	# SpawnPoints
	var spawns := Node2D.new()
	spawns.name = "SpawnPoints"
	root.add_child(spawns)
	spawns.owner = root
	for sp in [
		["default", Vector2(76.0, 376.0)],
		["from_campus", Vector2(76.0, 376.0)],
		["from_plains", Vector2(1056.0, 376.0)],
	]:
		var m := Marker2D.new()
		m.name = sp[0]
		m.position = sp[1]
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
	zone.text = "Lembah & Hutan Pinggiran Tidar"
	hud.add_child(zone)
	zone.owner = root

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, SCENE_OUT)
	root.free()
	print("[WildsBuilder] Saved %s -> err=%d" % [SCENE_OUT, err])
