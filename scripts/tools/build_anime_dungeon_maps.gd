extends SceneTree

## build_anime_dungeon_maps.gd
## Builds the Anime Dungeon Expansion maps & tileset for Petualang Untidar:
## 1. resources/tilesets/dungeon_frontier_tileset.tres
## 2. scenes/world/dungeon_frontier.tscn  (Anime Dungeon Frontier Hub)
## 3. scenes/dungeon/dungeon_floor_1.tscn (Multi-chamber Dungeon Floor 1)
##
## Run via: godot --headless --script scripts/tools/build_anime_dungeon_maps.gd

const FRONTIER_TS_TEX := "res://assets/tilesets/dungeon_frontier_tileset.png"
const FRONTIER_TS_PATH := "res://resources/tilesets/dungeon_frontier_tileset.tres"
const ARENA_DUNGEON_TS_PATH := "res://resources/tilesets/arena_dungeon_tileset.tres"

const PLAYER_SCENE := "res://scenes/player/player.tscn"
const NPC_SCENE := "res://scenes/entities/npc.tscn"
const DOOR_SCENE := "res://scenes/objects/door.tscn"
const DUNGEON_DOOR_SCENE := "res://scenes/objects/dungeon_door.tscn"
const CHEST_SCENE := "res://scenes/objects/treasure_chest.tscn"
const BOARD_SCENE := "res://scenes/objects/information_board.tscn"
const TOUCH_SCENE := "res://scenes/ui/touch_controls.tscn"
const BASE_ENEMY_SCENE := "res://scenes/enemy/base_enemy.tscn"
const LOOT_SLIME := "res://resources/enemies/dummy_slime_loot.tres"

const FRONTIER_SCENE_OUT := "res://scenes/world/dungeon_frontier.tscn"
const FLOOR1_SCENE_OUT := "res://scenes/dungeon/dungeon_floor_1.tscn"
const FLOOR2_SCENE_OUT := "res://scenes/dungeon/dungeon_floor_2.tscn"


func _init() -> void:
	var frontier_ts: TileSet = _build_frontier_tileset()
	var dungeon_ts: TileSet = load(ARENA_DUNGEON_TS_PATH) as TileSet
	_build_dungeon_frontier(frontier_ts)
	_build_dungeon_floor_1(dungeon_ts)
	_build_dungeon_floor_2(dungeon_ts)
	quit()


func _build_frontier_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var source := TileSetAtlasSource.new()
	source.texture = load(FRONTIER_TS_TEX) as Texture2D
	source.texture_region_size = Vector2i(16, 16)
	ts.add_source(source, 0)

	var full_box := PackedVector2Array([
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)
	])
	var solid_tiles := [
		Vector2i(6, 0), Vector2i(7, 0), # Cliff faces & caps
		Vector2i(0, 1), Vector2i(1, 1), # Boundary boulder & ruin border
		Vector2i(4, 1), Vector2i(5, 1), # Highland spring water
	]

	for y in range(2):
		for x in range(8):
			var c := Vector2i(x, y)
			source.create_tile(c)
			if c in solid_tiles:
				var td: TileData = source.get_tile_data(c, 0)
				td.add_collision_polygon(0)
				td.set_collision_polygon_points(0, 0, full_box)

	var err := ResourceSaver.save(ts, FRONTIER_TS_PATH)
	print("[AnimeDungeonBuilder] Saved %s -> err=%d" % [FRONTIER_TS_PATH, err])
	return load(FRONTIER_TS_PATH) as TileSet


func _add_backdrop(root: Node, col: Color, rect_bounds: Rect2) -> void:
	var bg := ColorRect.new()
	bg.name = "Backdrop"
	bg.z_index = -20
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.color = col
	bg.position = rect_bounds.position - Vector2(360.0, 240.0)
	bg.size = rect_bounds.size + Vector2(720.0, 480.0)
	root.add_child(bg)
	bg.owner = root


func _add_hud_and_touch(root: Node, zone_title: String) -> void:
	var touch_scene: PackedScene = load(TOUCH_SCENE)
	var touch := touch_scene.instantiate() as CanvasLayer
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
	zone.text = zone_title
	var font_bold: Font = load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	if font_bold:
		zone.add_theme_font_override("font", font_bold)
	zone.add_theme_font_size_override("font_size", 8)
	zone.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0, 1.0))
	hud.add_child(zone)
	zone.owner = root


func _add_world_bounds(root: Node, w_px: float, h_px: float) -> void:
	var bounds := StaticBody2D.new()
	bounds.name = "WorldBoundaries"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	root.add_child(bounds)
	bounds.owner = root

	var specs := [
		["Top", Vector2(w_px * 0.5, 8.0), Vector2(w_px, 16.0)],
		["Bottom", Vector2(w_px * 0.5, h_px - 8.0), Vector2(w_px, 16.0)],
		["Left", Vector2(8.0, h_px * 0.5), Vector2(16.0, h_px)],
		["Right", Vector2(w_px - 8.0, h_px * 0.5), Vector2(16.0, h_px)],
	]
	for sp in specs:
		var c := CollisionShape2D.new()
		c.name = sp[0]
		c.position = sp[1]
		var s := RectangleShape2D.new()
		s.size = sp[2]
		c.shape = s
		bounds.add_child(c)
		c.owner = root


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
	prop_name: String,
	tex_path: String,
	pos: Vector2,
	col_size: Vector2,
	_col_offset_y: float = -4.0,
	add_landmark_group: bool = false
) -> StaticBody2D:
	var tex := load(tex_path) as Texture2D
	var th: float = float(tex.get_height()) if tex else 32.0
	var orig_off_y: float = -th * 0.5 + 3.0
	var pivot_shift: float = 10.0 - (orig_off_y + _measure_solid_bot_from_center(tex))

	var body := StaticBody2D.new()
	body.name = prop_name
	body.position = Vector2(pos.x, pos.y - pivot_shift)
	body.y_sort_enabled = true
	body.collision_layer = 1
	body.collision_mask = 0
	if add_landmark_group:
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
		col.position = Vector2(0.0, 4.5 - col_size.y * 0.5)
		body.add_child(col)
		col.owner = root
	return body


func _add_brazier(parent: Node2D, root: Node, b_name: String, tex_path: String, pos: Vector2, glow_color: Color) -> void:
	var b_tex := load(tex_path) as Texture2D
	var orig_off_y: float = -14.0
	var pivot_shift: float = 10.0 - (orig_off_y + _measure_solid_bot_from_center(b_tex))

	var holder := StaticBody2D.new()
	holder.name = b_name
	holder.position = Vector2(pos.x, pos.y - pivot_shift)
	holder.y_sort_enabled = true
	holder.collision_layer = 1
	holder.collision_mask = 0
	parent.add_child(holder)
	holder.owner = root

	var glow_tex := load("res://assets/effects/warm_lamp_glow.png") as Texture2D
	if glow_tex:
		var glow := Sprite2D.new()
		glow.name = "Glow"
		glow.texture = glow_tex
		glow.position = Vector2(0.0, -16.0 + pivot_shift)
		glow.scale = Vector2(1.45, 1.45)
		glow.modulate = glow_color
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = mat
		holder.add_child(glow)
		glow.owner = root

	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = b_tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.offset = Vector2(0.0, orig_off_y + pivot_shift)
	holder.add_child(spr)
	spr.owner = root

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16.0, 12.0)
	col.shape = rect
	col.position = Vector2(0.0, 4.5 - 6.0)
	holder.add_child(col)
	col.owner = root


func _add_breakable(parent: Node2D, root: Node, b_name: String, kind: StringName, pos: Vector2, heal_amt: int = 10, item_id: StringName = &"") -> void:
	var prop := StaticBody2D.new()
	prop.name = b_name
	prop.position = pos
	prop.set_script(load("res://scripts/objects/breakable_prop.gd"))
	prop.set("prop_kind", kind)
	prop.set("heal_drop_amount", heal_amt)
	prop.set("drop_item_id", item_id)
	parent.add_child(prop)
	prop.owner = root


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
	lbl.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.14, 1.0))
	lbl.add_theme_constant_override("outline_size", 2)
	parent.add_child(lbl)
	lbl.owner = root


# ==============================================================================
# 1. ANIME DUNGEON FRONTIER HUB (48x32 tiles = 768x512 px)
# ==============================================================================
func _build_dungeon_frontier(ts: TileSet) -> void:
	var w_t := 48
	var h_t := 32
	var w_px := float(w_t * 16)
	var h_px := float(h_t * 16)

	var root := Node2D.new()
	root.name = "DungeonFrontier"
	root.set_script(load("res://scripts/world/dungeon_frontier.gd"))
	root.set("level_name", "Zona Gerbang Dungeon")
	root.set("bgm_track_id", &"combat_arena")
	root.set("map_bounds", Rect2(0.0, 0.0, w_px, h_px))
	root.set("clamp_camera_to_bounds", true)

	_add_backdrop(root, Color(0.08, 0.12, 0.14, 1.0), Rect2(0.0, 0.0, w_px, h_px))

	var ground := TileMapLayer.new()
	ground.name = "GroundLayer"
	ground.tile_set = ts
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(ground)
	ground.owner = root

	# Base anime highland grass + cliffs + expedition cobble road + ruin plaza + mystic rift dais + crystal spring!
	for y in range(h_t):
		for x in range(w_t):
			var is_west_entry := (x == 0 and y >= 16 and y <= 18)
			if y == 0 or y == 1:
				ground.set_cell(Vector2i(x, y), 0, Vector2i(7, 0) if y == 0 else Vector2i(6, 0))
			elif y == h_t - 1 or x == w_t - 1 or (x == 0 and not is_west_entry):
				ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 1))
			elif x >= 39 and x <= 44 and y >= 23 and y <= 28:
				# Crystal mountain spring pool (SE corner!)
				ground.set_cell(Vector2i(x, y), 0, Vector2i(4 + ((x + y) % 2), 1))
			elif x >= 20 and x <= 28 and y >= 4 and y <= 10:
				# Monumental Anime Dungeon Rift Dais!
				var is_rune := (
					(x == 24 and y == 8)
					or (x == 21 and y == 6) or (x == 27 and y == 6)
					or (x == 21 and y == 9) or (x == 27 and y == 9)
				)
				ground.set_cell(Vector2i(x, y), 0, Vector2i(3, 1) if is_rune else Vector2i(2, 1))
			elif x >= 23 and x <= 25 and y == 11:
				# Carved stone steps climbing to the Rift Dais
				ground.set_cell(Vector2i(x, y), 0, Vector2i(6, 1))
			elif x >= 19 and x <= 30 and y >= 12 and y <= 20:
				# Ancient Ruin Plaza central courtyard
				var is_marker := ((x == 21 or x == 27) and (y == 14 or y == 18))
				if is_marker:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(7, 1))
				else:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(4 + ((x * 3 + y) % 2), 0))
			elif (x >= 0 and x <= 20 and y >= 16 and y <= 18) or (x >= 29 and x <= 41 and y >= 16 and y <= 18):
				# West expedition cobble road from Kampus Tuguran + East ruin path!
				ground.set_cell(Vector2i(x, y), 0, Vector2i(2 + ((x + y) % 2), 0))
			elif x >= 6 and x <= 16 and y >= 20 and y <= 26:
				# Adventurer Guild Camp packed cobble clearing
				ground.set_cell(Vector2i(x, y), 0, Vector2i(2 + ((x * 2 + y) % 2), 0))
			else:
				var is_flower := ((x * 7 + y * 13) % 5 == 0)
				ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 0) if is_flower else Vector2i(0, 0))

	# YSortEntities
	var y_sort := Node2D.new()
	y_sort.name = "YSortEntities"
	y_sort.y_sort_enabled = true
	root.add_child(y_sort)
	y_sort.owner = root

	# Player
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as CharacterBody2D
	player.name = "Player"
	player.position = Vector2(76.0, 280.0)
	y_sort.add_child(player)
	player.owner = root

	# Interactables
	var interactables := Node2D.new()
	interactables.name = "Interactables"
	interactables.y_sort_enabled = true
	y_sort.add_child(interactables)
	interactables.owner = root

	# West exit back to Kampus Tuguran (East-North Gate)
	var campus_door := (load(DOOR_SCENE) as PackedScene).instantiate() as Node2D
	campus_door.name = "CampusReturnDoor"
	campus_door.position = Vector2(26.0, 280.0)
	campus_door.set("target_scene_path", "res://scenes/world/campus_tuguran.tscn")
	campus_door.set("target_spawn_id", &"from_dungeon_frontier")
	campus_door.set("door_label", "Kembali ke Kampus Tuguran")
	campus_door.set("hide_visual_sprite", true)
	interactables.add_child(campus_door)
	campus_door.owner = root

	# Monumental Anime Dungeon Rift Gate (Locked by dungeon_key -> Dungeon Floor 1!)
	var rift_door := (load(DUNGEON_DOOR_SCENE) as PackedScene).instantiate() as Node2D
	rift_door.name = "DungeonRiftDoor"
	rift_door.position = Vector2(392.0, 120.0)
	rift_door.add_to_group(&"landmark", true)
	rift_door.set("door_id", &"frontier_rift_gate")
	rift_door.set("target_scene_path", FLOOR1_SCENE_OUT)
	rift_door.set("target_spawn_id", &"from_frontier")
	rift_door.set("required_key_id", &"dungeon_key")
	rift_door.set("required_key_name", "Kunci Labirin")
	rift_door.set("door_label", "Gerbang Rift Dungeon Lantai 1")
	rift_door.set("is_locked", true)
	rift_door.set("custom_texture", load("res://assets/objects/dungeon_rift_gate.png"))
	rift_door.set("custom_hframes", 2)
	rift_door.set("custom_sprite_offset", Vector2(0.0, -22.0))
	var glow_tex := load("res://assets/effects/warm_lamp_glow.png") as Texture2D
	if glow_tex:
		var rglow := Sprite2D.new()
		rglow.name = "RiftGlow"
		rglow.texture = glow_tex
		rglow.position = Vector2(0.0, -24.0)
		rglow.scale = Vector2(2.35, 2.35)
		rglow.modulate = Color(0.54, 0.38, 1.0, 0.54)
		var rmat := CanvasItemMaterial.new()
		rmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		rglow.material = rmat
		rift_door.add_child(rglow)
	interactables.add_child(rift_door)
	rift_door.owner = root
	var rglow_node := rift_door.get_node_or_null("RiftGlow")
	if rglow_node:
		rglow_node.owner = root

	# Fast Travel Signpost at Guild Expedition Camp (return to Campus / Untidar Wilds!)
	var ft_frontier := StaticBody2D.new()
	ft_frontier.name = "FrontierTravelSign"
	ft_frontier.position = Vector2(124.0, 392.0)
	ft_frontier.y_sort_enabled = true
	ft_frontier.collision_layer = 1
	ft_frontier.collision_mask = 0
	var fts_spr := Sprite2D.new()
	fts_spr.name = "Sprite2D"
	fts_spr.texture = load("res://assets/objects/campus/prop_signpost_rpg.png") as Texture2D
	fts_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fts_spr.offset = Vector2(0.0, -14.0)
	ft_frontier.add_child(fts_spr)
	var fts_col := CollisionShape2D.new()
	fts_col.name = "CollisionShape2D"
	var fts_rect := RectangleShape2D.new()
	fts_rect.size = Vector2(16.0, 10.0)
	fts_col.shape = fts_rect
	fts_col.position = Vector2(0.0, -2.0)
	ft_frontier.add_child(fts_col)
	var fts_stop := Node2D.new()
	fts_stop.name = "FastTravelStop"
	fts_stop.set_script(load("res://scripts/objects/fast_travel_stop.gd"))
	fts_stop.set("waypoint_id", &"dungeon_frontier")
	fts_stop.set("stop_label", "Fast Travel — Bus Kampus / Peta Zona")
	fts_stop.set("interact_radius", 36.0)
	ft_frontier.add_child(fts_stop)
	interactables.add_child(ft_frontier)
	ft_frontier.owner = root
	fts_spr.owner = root
	fts_col.owner = root
	fts_stop.owner = root

	# Guild Campfire Recover Shrine (HP/STA full + auto-save)
	var camp := Node2D.new()
	camp.name = "CampfireRecover"
	camp.position = Vector2(218.0, 384.0)
	camp.set_script(load("res://scripts/objects/recover_shrine.gd"))
	camp.set("shrine_label", "Istirahat di Api Unggun (Pulih Penuh)")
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
	camp_body.name = "CampfireSolidBody"
	camp_body.collision_layer = 1
	camp_body.collision_mask = 0
	var camp_col := CollisionShape2D.new()
	var camp_rect := RectangleShape2D.new()
	camp_rect.size = Vector2(18.0, 12.0)
	camp_col.shape = camp_rect
	camp_col.position = Vector2(0.0, -3.0)
	camp_body.add_child(camp_col)
	camp.add_child(camp_body)
	interactables.add_child(camp)
	camp.owner = root
	cspr.owner = root
	camp_body.owner = root
	camp_col.owner = root
	var cglow_node := camp.get_node_or_null("Glow")
	if cglow_node:
		cglow_node.owner = root

	# Guild Scout NPC at Expedition Camp
	var scout := (load(NPC_SCENE) as PackedScene).instantiate() as CharacterBody2D
	scout.name = "GuildScoutNPC"
	scout.position = Vector2(168.0, 396.0)
	scout.set("npc_id", &"npc_guild_scout")
	scout.set("npc_name", "Kael (Pengintai Guild)")
	scout.set("sprite_texture", load("res://assets/characters/npc/npc_student_casual.png"))
	var diag := DialogueData.new()
	diag.dialogue_id = &"guild_scout_frontier_talk"
	diag.speaker_name = "Kael (Pengintai Guild)"
	diag.lines = [
		"Whoa, mahasiswa baru sampai di Zona Gerbang Dungeon! Selamat datang di Pos Ekspedisi Guild!",
		"Di utara sana berdiri Gerbang Rift Dimensi yang tersegel — kamu butuh Kunci Labirin dari Quest Prof. Untidar untuk membukanya.",
		"Di dalam Dungeon Lantai 1 ada Kristal Saklar untuk membuka Gerbang Besi, peti kayu berisi pemulih, dan di ujungnya menunggu Boss Gorgon!",
		"Tips bertahan hidup: tahan [F] untuk Guard, atau tekan [F] tepat sebelum serangan mengenai kamu untuk PERFECT PARRY dan membalikkan keadaan!"
	]
	scout.set("default_dialogue", diag)
	var q_frontier := load("res://resources/quests/quest_frontier_patrol.tres") as QuestData
	if q_frontier:
		scout.set("quest_to_offer", q_frontier)
	var scout_more: Array[QuestData] = []
	for sqp in [
		"res://resources/quests/quest_labyrinth_trial.tres",
		"res://resources/quests/quest_dungeon_boss.tres",
	]:
		if ResourceLoader.exists(sqp):
			var sq := load(sqp) as QuestData
			if sq:
				scout_more.append(sq)
	scout.set("additional_quests", scout_more)
	interactables.add_child(scout)
	scout.owner = root

	# Frontier Warning Board
	var board := (load(BOARD_SCENE) as PackedScene).instantiate() as StaticBody2D
	board.name = "FrontierWarningBoard"
	board.position = Vector2(120.0, 336.0)
	board.y_sort_enabled = true
	board.collision_mask = 0
	board.set("board_title", "Papan Ekspedisi — Zona Gerbang Dungeon")
	board.set("board_content", "Panduan Petualang:\n• Api Unggun Pos Guild memulihkan 100% HP & Stamina + menyimpan progres.\n• Gerbang Rift Utara → Dungeon Lantai 1 → Ruang Boss Gorgon.\n• Cek padang reruntuhan timur untuk peti perbekalan tersembunyi!\n• Kontrol: [Shift] Sprint | [Space] Dash | [F] Guard & Perfect Parry.")
	interactables.add_child(board)
	board.owner = root

	# Hidden Corner Treasure Chest (East Ruins Glade)
	var chest := (load(CHEST_SCENE) as PackedScene).instantiate() as StaticBody2D
	chest.name = "FrontierHiddenChest"
	chest.position = Vector2(674.0, 266.0)
	chest.y_sort_enabled = true
	chest.collision_mask = 0
	chest.set("chest_id", &"dungeon_frontier_hidden_chest")
	chest.set("reward_item_id", &"health_potion")
	chest.set("reward_quantity", 2)
	chest.set("reward_gold", 35)
	chest.set("reward_text", "Mendapatkan 2x Health Potion (Bekal Ekspedisi)!")
	interactables.add_child(chest)
	chest.owner = root

	# Crystal Spring Grimoire Chest (Frost Lance Skill Book!)
	var frost_chest := (load(CHEST_SCENE) as PackedScene).instantiate() as StaticBody2D
	frost_chest.name = "FrontierFrostBookChest"
	frost_chest.position = Vector2(604.0, 344.0)
	frost_chest.y_sort_enabled = true
	frost_chest.collision_mask = 0
	frost_chest.set("chest_id", &"frontier_frost_book_chest")
	frost_chest.set("reward_item_id", &"book_frost_lance")
	frost_chest.set("reward_quantity", 1)
	frost_chest.set("reward_gold", 35)
	frost_chest.set("reward_text", "Mendapatkan Grimoire: Frost Lance (Skill Es Penembus)! Pelajari di Tas [I]!")
	interactables.add_child(frost_chest)
	frost_chest.owner = root

	# Warm-up Field Enemies (1 melee slime + 1 ranged SpitterSlime)
	var enemies := Node2D.new()
	enemies.name = "Enemies"
	enemies.y_sort_enabled = true
	y_sort.add_child(enemies)
	enemies.owner = root

	var f_slime := (load(BASE_ENEMY_SCENE) as PackedScene).instantiate() as CharacterBody2D
	f_slime.name = "FrontierSlime"
	f_slime.position = Vector2(548.0, 266.0)
	f_slime.set("enemy_id", &"frontier_slime_1")
	f_slime.set("enemy_type_id", &"dummy_slime")
	f_slime.set("enemy_name", "Slime Perbatasan")
	f_slime.set("loot_table", load(LOOT_SLIME))
	enemies.add_child(f_slime)
	f_slime.owner = root

	var f_spitter := CharacterBody2D.new()
	f_spitter.name = "FrontierSpitter"
	f_spitter.position = Vector2(604.0, 174.0)
	f_spitter.set_script(load("res://scripts/enemy/spitter_slime.gd"))
	f_spitter.set("enemy_id", &"frontier_spitter_1")
	f_spitter.set("enemy_type_id", &"spitter_slime")
	f_spitter.set("loot_table", load(LOOT_SLIME))
	enemies.add_child(f_spitter)
	f_spitter.owner = root

	# Props & Scenic Anime Highland Dressing
	var props := Node2D.new()
	props.name = "FrontierProps"
	props.y_sort_enabled = true
	y_sort.add_child(props)
	props.owner = root

	_add_solid_prop(props, root, "GuildExpeditionTent", "res://assets/objects/guild_tent.png", Vector2(154.0, 360.0), Vector2(54.0, 26.0), -6.0, true)
	_add_label(props, root, "GuildCampLabel", "Pos Ekspedisi Guild", Vector2(100.0, 294.0), 108.0, Color(1.0, 0.92, 0.56))
	_add_label(props, root, "RiftGateLabel", "Gerbang Rift Dungeon", Vector2(326.0, 52.0), 132.0, Color(0.68, 0.90, 1.0))
	_add_label(props, root, "CampusExitLabel", "← Kampus UNTIDAR", Vector2(12.0, 232.0), 104.0, Color(1.0, 0.94, 0.62))

	# Twin Arcane Braziers & Ruin Pillars flanking the Rift Gate Dais
	_add_brazier(props, root, "RiftBrazierW", "res://assets/objects/dungeon_brazier.png", Vector2(338.0, 146.0), Color(0.52, 0.44, 1.0, 0.58))
	_add_brazier(props, root, "RiftBrazierE", "res://assets/objects/dungeon_brazier.png", Vector2(446.0, 146.0), Color(0.52, 0.44, 1.0, 0.58))
	_add_solid_prop(props, root, "RuinPillarNW", "res://assets/objects/dungeon_pillar.png", Vector2(314.0, 206.0), Vector2(18.0, 16.0), -5.0)
	_add_solid_prop(props, root, "RuinPillarNE", "res://assets/objects/dungeon_pillar.png", Vector2(470.0, 206.0), Vector2(18.0, 16.0), -5.0)
	_add_solid_prop(props, root, "SignpostFrontier", "res://assets/objects/campus/prop_signpost_rpg.png", Vector2(76.0, 244.0), Vector2(16.0, 10.0), -3.0)

	# Breakable expedition supply crates & mana crystals
	_add_breakable(props, root, "FrontierCrate1", &"crate", Vector2(270.0, 366.0), 10)
	_add_breakable(props, root, "FrontierBarrel1", &"barrel", Vector2(292.0, 376.0), 10)
	_add_breakable(props, root, "FrontierCrystal1", &"crystal", Vector2(512.0, 154.0), 12)

	# Highland pine trees & bushes framing cliffside
	var pine_pts := [
		Vector2(68, 84), Vector2(144, 96), Vector2(232, 86),
		Vector2(560, 88), Vector2(656, 94), Vector2(716, 134),
		Vector2(66, 444), Vector2(286, 456), Vector2(496, 444), Vector2(564, 424),
	]
	for i in range(pine_pts.size()):
		_add_solid_prop(props, root, "Pine_%d" % i, "res://assets/objects/campus/tree_pine.png", pine_pts[i], Vector2(16, 10), -4.0)
	var bush_pts := [
		Vector2(98, 174), Vector2(204, 178), Vector2(526, 336), Vector2(692, 208), Vector2(362, 448),
	]
	for i in range(bush_pts.size()):
		_add_solid_prop(props, root, "Bush_%d" % i, "res://assets/objects/campus/veg_bush_flowering.png", bush_pts[i], Vector2(34, 13), -4.0)

	# Subtle mystical twilight tint
	var mod := CanvasModulate.new()
	mod.name = "FrontierAmbience"
	mod.color = Color(0.92, 0.94, 1.0, 1.0)
	root.add_child(mod)
	mod.owner = root

	_add_world_bounds(root, w_px, h_px)

	# SpawnPoints
	var spawns := Node2D.new()
	spawns.name = "SpawnPoints"
	root.add_child(spawns)
	spawns.owner = root
	for sp in [
		["default", Vector2(76.0, 280.0)],
		["from_campus", Vector2(76.0, 280.0)],
		["from_dungeon_floor_1", Vector2(392.0, 194.0)],
	]:
		var m := Marker2D.new()
		m.name = sp[0]
		m.position = sp[1]
		spawns.add_child(m)
		m.owner = root

	_add_hud_and_touch(root, "Zona Gerbang Dungeon")

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, FRONTIER_SCENE_OUT)
	root.free()
	print("[AnimeDungeonBuilder] Saved %s -> err=%d" % [FRONTIER_SCENE_OUT, err])


# ==============================================================================
# 2. DUNGEON FLOOR 1 — CRYSTAL CORRIDOR (40x32 tiles = 640x512 px)
# ==============================================================================
func _build_dungeon_floor_1(ts: TileSet) -> void:
	var w_t := 40
	var h_t := 32
	var w_px := float(w_t * 16)
	var h_px := float(h_t * 16)

	var root := Node2D.new()
	root.name = "DungeonFloor1"
	root.set_script(load("res://scripts/world/dungeon_floor_1.gd"))
	root.set("level_name", "Dungeon Lantai 1 — Koridor Kristal")
	root.set("bgm_track_id", &"dungeon_boss")
	root.set("map_bounds", Rect2(0.0, 0.0, w_px, h_px))
	root.set("clamp_camera_to_bounds", true)

	_add_backdrop(root, Color(0.04, 0.03, 0.07, 1.0), Rect2(0.0, 0.0, w_px, h_px))

	var ground := TileMapLayer.new()
	ground.name = "GroundLayer"
	ground.tile_set = ts
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(ground)
	ground.owner = root

	# Multi-chamber Dungeon Floor 1 layout using arena_dungeon_tileset.tres Row 1 (Obsidian Crypt)!
	# Walkable rooms:
	# - South Entrance Hall: x 14..25, y 23..30 (exit doorway notch at x 19..20, y 31)
	# - Central Main Hall:   x 14..25, y 13..22
	# - West Switch Chamber: x  3..13, y 13..22 (connected via x=13..14, y=16..19!)
	# - East Loot Alcove:    x 26..36, y 13..22 (connected via x=25..26, y=16..19!)
	# - North Gate Archway:  x 18..20, y 12 (blocked by DungeonGate IronPortcullis!)
	# - Boss Antechamber:    x 12..27, y  3..11 (royal violet dais + BossSanctumDoor at north!)
	for y in range(h_t):
		for x in range(w_t):
			var in_south := (x >= 14 and x <= 25 and y >= 23 and y <= 30)
			var in_center := (x >= 14 and x <= 25 and y >= 13 and y <= 22)
			var in_west := (x >= 3 and x <= 12 and y >= 13 and y <= 22)
			var in_east := (x >= 27 and x <= 36 and y >= 13 and y <= 22)
			var in_west_door := (x == 13 and y >= 16 and y <= 19)
			var in_east_door := (x == 26 and y >= 16 and y <= 19)
			var in_north_gate := (x >= 18 and x <= 20 and y == 12)
			var in_north := (x >= 12 and x <= 27 and y >= 3 and y <= 11)
			var in_south_exit_notch := (y == 31 and (x == 19 or x == 20))

			var walkable := (
				in_south or in_center or in_west or in_east
				or in_west_door or in_east_door or in_north_gate or in_north
			)

			if in_south_exit_notch:
				# Open floor behind recessed interior exit doorway
				ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 1))
			elif not walkable:
				# Solid obsidian crypt wall (sconces along north chamber walls!)
				var is_north_wall := (
					(y == 2 and x >= 12 and x <= 27)
					or (y == 12 and ((x >= 3 and x <= 17) or (x >= 21 and x <= 36)))
				)
				var is_sconce := is_north_wall and (x in [6, 10, 15, 24, 29, 33])
				if y == 31 and x >= 13 and x <= 26:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(3, 2)) # South wall cap
				else:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(7, 1) if is_sconce else Vector2i(6, 1))
			else:
				# Styled walkable dungeon floors
				if in_north and x >= 16 and x <= 23 and y >= 4 and y <= 8:
					# Royal violet Boss Antechamber dais
					var is_seal := ((x == 19 or x == 20) and y == 6) or (x in [17, 22] and y in [5, 7])
					ground.set_cell(Vector2i(x, y), 0, Vector2i(4, 1) if is_seal else Vector2i(3, 1))
				elif (x == 19 or x == 20) and (y in [29, 30, 9, 10]):
					# Carved stone steps at south entrance & north boss stairs
					ground.set_cell(Vector2i(x, y), 0, Vector2i(5, 1))
				elif in_north_gate:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(3, 1))
				else:
					var h: int = absi(x * 11 + y * 7)
					if h % 13 == 0:
						ground.set_cell(Vector2i(x, y), 0, Vector2i(2, 1)) # Mossy obsidian
					elif h % 9 == 0:
						ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 1)) # Cracked obsidian
					else:
						ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 1)) # Obsidian flagstone

	# YSortEntities
	var y_sort := Node2D.new()
	y_sort.name = "YSortEntities"
	y_sort.y_sort_enabled = true
	root.add_child(y_sort)
	y_sort.owner = root

	# Player
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as CharacterBody2D
	player.name = "Player"
	player.position = Vector2(320.0, 456.0)
	y_sort.add_child(player)
	player.owner = root

	# Interactables & Puzzle Mechanisms
	var interactables := Node2D.new()
	interactables.name = "Interactables"
	interactables.y_sort_enabled = true
	y_sort.add_child(interactables)
	interactables.owner = root

	# Recessed South Interior Exit back to Dungeon Frontier
	var exit_door := (load(DOOR_SCENE) as PackedScene).instantiate() as Node2D
	exit_door.name = "ExitDoor"
	exit_door.position = Vector2(320.0, 496.0)
	exit_door.set("is_interior_exit", true)
	exit_door.set("target_scene_path", FRONTIER_SCENE_OUT)
	exit_door.set("target_spawn_id", &"from_dungeon_floor_1")
	exit_door.set("door_label", "Keluar ke Zona Gerbang Dungeon")
	interactables.add_child(exit_door)
	exit_door.owner = root

	# North Descent Door -> Dungeon Floor 2 (Ruang Ujian Ksatria)!
	var floor2_door := (load(DOOR_SCENE) as PackedScene).instantiate() as Node2D
	floor2_door.name = "Floor2StairsDoor"
	floor2_door.position = Vector2(312.0, 62.0)
	floor2_door.set("target_scene_path", FLOOR2_SCENE_OUT)
	floor2_door.set("target_spawn_id", &"from_floor_1")
	floor2_door.set("door_label", "Turun ke Dungeon Lantai 2")
	var bspr := floor2_door.get_node_or_null("Sprite2D") as Sprite2D
	if bspr:
		bspr.texture = load("res://assets/objects/dungeon_door.png") as Texture2D
		bspr.hframes = 2
		bspr.frame = 1
		bspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	interactables.add_child(floor2_door)
	floor2_door.owner = root

	# Crystal Switch in West Chamber (strike with sword OR press [E]!)
	var crystal_sw := Node2D.new()
	crystal_sw.name = "CrystalSwitch1"
	crystal_sw.position = Vector2(104.0, 244.0)
	crystal_sw.set_script(load("res://scripts/objects/dungeon_switch.gd"))
	crystal_sw.set("switch_id", &"floor1_crystal_switch")
	crystal_sw.set("switch_label", "Aktifkan Kristal Gerbang")
	interactables.add_child(crystal_sw)
	crystal_sw.owner = root

	# Iron Portcullis Gate blocking North Archway (x = 18..20 -> center x = 312, y = 204)
	var iron_gate := StaticBody2D.new()
	iron_gate.name = "IronPortcullis"
	iron_gate.position = Vector2(312.0, 204.0)
	iron_gate.set_script(load("res://scripts/objects/dungeon_gate.gd"))
	iron_gate.set("gate_id", &"floor1_north_gate")
	var sw_paths: Array[NodePath] = [NodePath("../CrystalSwitch1")]
	iron_gate.set("linked_switch_paths", sw_paths)
	interactables.add_child(iron_gate)
	iron_gate.owner = root

	# East Wing Treasure Chest (Leather Armor!)
	var chest := (load(CHEST_SCENE) as PackedScene).instantiate() as StaticBody2D
	chest.name = "Floor1TreasureChest"
	chest.position = Vector2(536.0, 248.0)
	chest.y_sort_enabled = true
	chest.collision_mask = 0
	chest.set("chest_id", &"dungeon_floor_1_armor_chest")
	chest.set("reward_item_id", &"leather_armor")
	chest.set("reward_quantity", 1)
	chest.set("reward_gold", 50)
	chest.set("reward_text", "Mendapatkan Leather Armor (Harta Lantai 1)!")
	interactables.add_child(chest)
	chest.owner = root

	# West Wing Grimoire Chest (Flame Cleave Skill Book for Swordsman!)
	var flame_chest := (load(CHEST_SCENE) as PackedScene).instantiate() as StaticBody2D
	flame_chest.name = "Floor1FlameBookChest"
	flame_chest.position = Vector2(174.0, 236.0)
	flame_chest.y_sort_enabled = true
	flame_chest.collision_mask = 0
	flame_chest.set("chest_id", &"floor1_flame_book_chest")
	flame_chest.set("reward_item_id", &"book_flame_cleave")
	flame_chest.set("reward_quantity", 1)
	flame_chest.set("reward_gold", 45)
	flame_chest.set("reward_text", "Mendapatkan Grimoire: Flame Cleave! Pelajari di Tas [I]!")
	interactables.add_child(flame_chest)
	flame_chest.owner = root

	# East Wing Grimoire Chest (Execution Slash Skill Book!)
	var exec_chest := (load(CHEST_SCENE) as PackedScene).instantiate() as StaticBody2D
	exec_chest.name = "Floor1ExecutionBookChest"
	exec_chest.position = Vector2(486.0, 248.0)
	exec_chest.y_sort_enabled = true
	exec_chest.collision_mask = 0
	exec_chest.set("chest_id", &"floor1_execution_book_chest")
	exec_chest.set("reward_item_id", &"book_execution_slash")
	exec_chest.set("reward_quantity", 1)
	exec_chest.set("reward_gold", 45)
	exec_chest.set("reward_text", "Mendapatkan Grimoire: Execution Slash! Pelajari di Tas [I]!")
	interactables.add_child(exec_chest)
	exec_chest.owner = root

	# Dungeon Lore Hint Tablet near Entrance
	var tablet := (load(BOARD_SCENE) as PackedScene).instantiate() as StaticBody2D
	tablet.name = "Floor1HintBoard"
	tablet.position = Vector2(262.0, 424.0)
	tablet.y_sort_enabled = true
	tablet.collision_mask = 0
	tablet.set("board_title", "Prasasti Koridor Kristal")
	tablet.set("board_content", "Gerbang Besi Utara hanya terbuka jika Kristal Saklar di Ruang Barat diaktifkan (tebas dengan pedang atau tekan [E]).\n• Hancurkan peti kayu & kristal mana untuk memulihkan HP/Stamina!\n• Ruang Timur menyimpan peti perlengkapan penjelajah.")
	interactables.add_child(tablet)
	tablet.owner = root

	# Mixed Melee + Ranged Enemies
	var enemies := Node2D.new()
	enemies.name = "Enemies"
	enemies.y_sort_enabled = true
	y_sort.add_child(enemies)
	enemies.owner = root

	var slime_center := (load(BASE_ENEMY_SCENE) as PackedScene).instantiate() as CharacterBody2D
	slime_center.name = "Floor1SlimeCenter"
	slime_center.position = Vector2(320.0, 294.0)
	slime_center.set("enemy_id", &"floor1_slime_center")
	slime_center.set("enemy_type_id", &"dummy_slime")
	slime_center.set("enemy_name", "Slime Penjaga Koridor")
	slime_center.set("loot_table", load(LOOT_SLIME))
	enemies.add_child(slime_center)
	slime_center.owner = root

	var spitter_west := CharacterBody2D.new()
	spitter_west.name = "Floor1SpitterWest"
	spitter_west.position = Vector2(138.0, 316.0)
	spitter_west.set_script(load("res://scripts/enemy/spitter_slime.gd"))
	spitter_west.set("enemy_id", &"floor1_spitter_west")
	spitter_west.set("enemy_type_id", &"spitter_slime")
	spitter_west.set("loot_table", load(LOOT_SLIME))
	enemies.add_child(spitter_west)
	spitter_west.owner = root

	var slime_east := (load(BASE_ENEMY_SCENE) as PackedScene).instantiate() as CharacterBody2D
	slime_east.name = "Floor1SlimeEast"
	slime_east.position = Vector2(492.0, 310.0)
	slime_east.set("enemy_id", &"floor1_slime_east")
	slime_east.set("enemy_type_id", &"dummy_slime")
	slime_east.set("enemy_name", "Slime Penjaga Harta")
	slime_east.set("loot_table", load(LOOT_SLIME))
	enemies.add_child(slime_east)
	slime_east.owner = root

	var spitter_north := CharacterBody2D.new()
	spitter_north.name = "Floor1SpitterNorth"
	spitter_north.position = Vector2(364.0, 124.0)
	spitter_north.set_script(load("res://scripts/enemy/spitter_slime.gd"))
	spitter_north.set("enemy_id", &"floor1_spitter_north")
	spitter_north.set("enemy_type_id", &"spitter_slime")
	spitter_north.set("loot_table", load(LOOT_SLIME))
	enemies.add_child(spitter_north)
	spitter_north.owner = root

	# Atmospheric Dungeon Props & Smashable Crates/Barrels/Crystals
	var props := Node2D.new()
	props.name = "DungeonProps"
	props.y_sort_enabled = true
	y_sort.add_child(props)
	props.owner = root

	for bspec in [
		["BrazierSouthW", Vector2(252.0, 466.0)],
		["BrazierSouthE", Vector2(388.0, 466.0)],
		["BrazierGateW", Vector2(272.0, 224.0)],
		["BrazierGateE", Vector2(352.0, 224.0)],
		["BrazierNorthW", Vector2(232.0, 82.0)],
		["BrazierNorthE", Vector2(392.0, 82.0)],
	]:
		_add_brazier(props, root, bspec[0], "res://assets/objects/dungeon_brazier.png", bspec[1], Color(0.54, 0.42, 1.0, 0.58))

	_add_solid_prop(props, root, "PillarNW", "res://assets/objects/dungeon_pillar.png", Vector2(252.0, 128.0), Vector2(18.0, 16.0), -5.0)
	_add_solid_prop(props, root, "PillarNE", "res://assets/objects/dungeon_pillar.png", Vector2(372.0, 128.0), Vector2(18.0, 16.0), -5.0)

	# Smashable BreakableProps across chambers
	_add_breakable(props, root, "CrateEntrance1", &"crate", Vector2(372.0, 412.0), 12)
	_add_breakable(props, root, "BarrelEntrance2", &"barrel", Vector2(392.0, 424.0), 10)
	_add_breakable(props, root, "CrystalWest1", &"crystal", Vector2(72.0, 232.0), 15)
	_add_breakable(props, root, "BarrelWest2", &"barrel", Vector2(76.0, 336.0), 10)
	_add_breakable(props, root, "CrateEast1", &"crate", Vector2(564.0, 326.0), 12)
	_add_breakable(props, root, "CrystalNorth1", &"crystal", Vector2(224.0, 152.0), 15)

	_add_label(props, root, "Floor2DoorLabel", "Dungeon Lantai 2", Vector2(252.0, 30.0), 120.0, Color(0.68, 0.88, 1.0))
	_add_label(props, root, "SwitchLabel", "Kristal Saklar", Vector2(60.0, 212.0), 88.0, Color(0.56, 0.94, 1.0))

	var mod := CanvasModulate.new()
	mod.name = "DungeonAmbience"
	mod.color = Color(0.88, 0.87, 0.96, 1.0)
	root.add_child(mod)
	mod.owner = root

	_add_world_bounds(root, w_px, h_px)

	var spawns := Node2D.new()
	spawns.name = "SpawnPoints"
	root.add_child(spawns)
	spawns.owner = root
	for sp in [
		["default", Vector2(320.0, 456.0)],
		["from_frontier", Vector2(320.0, 456.0)],
		["from_floor_2", Vector2(312.0, 114.0)],
		["from_boss_room", Vector2(312.0, 114.0)],
	]:
		var m := Marker2D.new()
		m.name = sp[0]
		m.position = sp[1]
		spawns.add_child(m)
		m.owner = root

	_add_hud_and_touch(root, "Dungeon Lantai 1 — Koridor Kristal")

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, FLOOR1_SCENE_OUT)
	root.free()
	print("[AnimeDungeonBuilder] Saved %s -> err=%d" % [FLOOR1_SCENE_OUT, err])


# ==============================================================================
# 3. DUNGEON FLOOR 2 — RUANG UJIAN KSATRIA (44x34 tiles = 704x544 px)
# ==============================================================================
func _add_spike_trap(
	parent: Node2D,
	root: Node,
	t_name: String,
	pos: Vector2,
	phase_offset: float
) -> void:
	var trap := Node2D.new()
	trap.name = t_name
	trap.position = pos
	trap.set_script(load("res://scripts/objects/floor_spike_trap.gd"))
	trap.set("phase_offset", phase_offset)
	parent.add_child(trap)
	trap.owner = root


func _build_dungeon_floor_2(ts: TileSet) -> void:
	var w_t := 44
	var h_t := 34
	var w_px := float(w_t * 16)
	var h_px := float(h_t * 16)

	var root := Node2D.new()
	root.name = "DungeonFloor2"
	root.set_script(load("res://scripts/world/dungeon_floor_2.gd"))
	root.set("level_name", "Dungeon Lantai 2 — Ruang Ujian Ksatria")
	root.set("bgm_track_id", &"dungeon_boss")
	root.set("map_bounds", Rect2(0.0, 0.0, w_px, h_px))
	root.set("clamp_camera_to_bounds", true)

	_add_backdrop(root, Color(0.03, 0.02, 0.06, 1.0), Rect2(0.0, 0.0, w_px, h_px))

	var ground := TileMapLayer.new()
	ground.name = "GroundLayer"
	ground.tile_set = ts
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	root.add_child(ground)
	ground.owner = root

	# Multi-wing Floor 2 layout (44x34) — 100% sealed perimeter & partition walls:
	# - South Entrance Hall:   x 17..26, y 25..32 (recessed exit notch x 21..22, y 33)
	# - Central Hub Hall:      x 16..27, y 16..24 (spike gauntlet & slime guard)
	# - West Spike Corridor:   x 11..15, y 18..20 -> West Switch Room: x 3..10, y 16..23
	# - East Puzzle Doorway:   x 28..29, y 18..20 -> East Chasm Room: x 30..40, y 16..23
	#     (Chasm Barrier spans x 34..35, y 16..23 -> player shoots CrystalSwitchRemote at x=38 with [R] Arcane Bolt!)
	# - Row y == 15 is a FULL solid wall across the entire floor EXCEPT North Portcullis Gate (x 20..22, y 15)!
	# - North Mini-Boss Arena: x 11..32, y 3..14 (DungeonSentinel + Knight Vest Chest + BossSanctumDoor!)
	for y in range(h_t):
		for x in range(w_t):
			var in_south := (x >= 17 and x <= 26 and y >= 25 and y <= 32)
			var in_center := (x >= 16 and x <= 27 and y >= 16 and y <= 24)
			var in_west_corr := (x >= 11 and x <= 15 and y >= 18 and y <= 20)
			var in_west_room := (x >= 3 and x <= 10 and y >= 16 and y <= 23)
			var in_east_corr := (x >= 28 and x <= 29 and y >= 18 and y <= 20)
			var in_east_room := (x >= 30 and x <= 40 and y >= 16 and y <= 23)
			var in_north_gate := (x >= 20 and x <= 22 and y == 15)
			var in_north := (x >= 11 and x <= 32 and y >= 3 and y <= 14)
			var in_south_exit_notch := (y == 33 and (x == 21 or x == 22))

			var walkable := (
				in_south or in_center or in_west_corr or in_west_room
				or in_east_corr or in_east_room or in_north_gate or in_north
			)

			if in_south_exit_notch:
				ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 1))
			elif not walkable:
				var is_north_wall := (
					(y == 2 and x >= 11 and x <= 32)
					or (y == 15 and ((x >= 3 and x <= 10) or (x >= 16 and x <= 19) or (x >= 23 and x <= 27) or (x >= 30 and x <= 40)))
				)
				var is_sconce := is_north_wall and (x in [5, 8, 14, 18, 25, 29, 32, 38])
				if y == 33 and x >= 16 and x <= 27:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(3, 2))
				else:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(7, 1) if is_sconce else Vector2i(6, 1))
			else:
				if in_north and x >= 16 and x <= 27 and y >= 5 and y <= 11:
					var is_seal := (
						((x == 21 or x == 22) and y == 8)
						or (x in [18, 25] and y in [6, 10])
					)
					ground.set_cell(Vector2i(x, y), 0, Vector2i(4, 1) if is_seal else Vector2i(3, 1))
				elif (x == 21 or x == 22) and (y in [31, 32, 12, 13]):
					ground.set_cell(Vector2i(x, y), 0, Vector2i(5, 1))
				elif in_north_gate:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(3, 1))
				else:
					var h: int = absi(x * 13 + y * 7)
					if h % 13 == 0:
						ground.set_cell(Vector2i(x, y), 0, Vector2i(2, 1))
					elif h % 9 == 0:
						ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 1))
					else:
						ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 1))

	# Floor-level hazards container (renders above floor tiles, below Y-sorted characters!)
	var hazards := Node2D.new()
	hazards.name = "FloorHazards"
	hazards.z_index = 1
	root.add_child(hazards)
	hazards.owner = root

	# 1) Central Spike Gauntlet (2 alternating horizontal rows across center entry)
	for sx in range(18, 26):
		_add_spike_trap(hazards, root, "CenterSpikeA_%d" % sx, Vector2(float(sx) * 16.0 + 8.0, 23.0 * 16.0 + 8.0), 0.0 if (sx % 2 == 0) else 1.65)
	for sx in range(19, 25):
		_add_spike_trap(hazards, root, "CenterSpikeB_%d" % sx, Vector2(float(sx) * 16.0 + 8.0, 21.0 * 16.0 + 8.0), 1.65 if (sx % 2 == 0) else 0.0)

	# 2) West Spike Corridor Wave (3 columns x 3 rows -> rhythmic wave timing!)
	for col_idx in range(3):
		var tx: int = 12 + col_idx
		var offset: float = float(col_idx) * 0.95
		for ty in range(18, 21):
			_add_spike_trap(hazards, root, "WestSpike_%d_%d" % [tx, ty], Vector2(float(tx) * 16.0 + 8.0, float(ty) * 16.0 + 8.0), offset)

	# 3) East Abyssal Chasm Barrier (x = 34..35, y = 16..23 -> 8 tiles = 128 px tall, center y = 20*16 = 320)
	#    Blocks player walking (Layer 1) while ArcaneBoltProjectile ignores &"ranged_passthrough"!
	var chasm := StaticBody2D.new()
	chasm.name = "EastAbyssalChasm"
	chasm.position = Vector2(35.0 * 16.0, 20.0 * 16.0)
	chasm.collision_layer = 1
	chasm.collision_mask = 0
	chasm.add_to_group(&"ranged_passthrough", true)
	hazards.add_child(chasm)
	chasm.owner = root

	var chasm_tex := load("res://assets/objects/chasm_barrier.png") as Texture2D
	for cy in range(16, 24):
		for cx in range(34, 36):
			var cspr := Sprite2D.new()
			cspr.name = "ChasmTile_%d_%d" % [cx, cy]
			cspr.texture = chasm_tex
			cspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			cspr.position = Vector2(float(cx) * 16.0 + 8.0, float(cy) * 16.0 + 8.0) - chasm.position
			chasm.add_child(cspr)
			cspr.owner = root

	var chasm_col := CollisionShape2D.new()
	chasm_col.name = "CollisionShape2D"
	var chasm_rect := RectangleShape2D.new()
	chasm_rect.size = Vector2(32.0, 128.0)
	chasm_col.shape = chasm_rect
	chasm.add_child(chasm_col)
	chasm_col.owner = root

	# YSortEntities
	var y_sort := Node2D.new()
	y_sort.name = "YSortEntities"
	y_sort.y_sort_enabled = true
	root.add_child(y_sort)
	y_sort.owner = root

	# Player
	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as CharacterBody2D
	player.name = "Player"
	player.position = Vector2(352.0, 488.0)
	y_sort.add_child(player)
	player.owner = root

	# Interactables & Dual-Switch Arcane Bolt Puzzle
	var interactables := Node2D.new()
	interactables.name = "Interactables"
	interactables.y_sort_enabled = true
	y_sort.add_child(interactables)
	interactables.owner = root

	# Recessed South Interior Exit back to Dungeon Floor 1
	var exit_door := (load(DOOR_SCENE) as PackedScene).instantiate() as Node2D
	exit_door.name = "ExitDoor"
	exit_door.position = Vector2(352.0, 528.0)
	exit_door.set("is_interior_exit", true)
	exit_door.set("target_scene_path", FLOOR1_SCENE_OUT)
	exit_door.set("target_spawn_id", &"from_floor_2")
	exit_door.set("door_label", "Naik ke Dungeon Lantai 1")
	interactables.add_child(exit_door)
	exit_door.owner = root

	# North Boss Sanctum Door -> Boss Gorgon Chamber (dungeon_room.tscn)!
	var boss_door := (load(DOOR_SCENE) as PackedScene).instantiate() as Node2D
	boss_door.name = "BossSanctumDoor"
	boss_door.position = Vector2(344.0, 62.0)
	boss_door.set("target_scene_path", "res://scenes/dungeon/dungeon_room.tscn")
	boss_door.set("target_spawn_id", &"dungeon_entrance")
	boss_door.set("door_label", "Masuk Ruang Boss Gorgon")
	var bspr := boss_door.get_node_or_null("Sprite2D") as Sprite2D
	if bspr:
		bspr.texture = load("res://assets/objects/dungeon_door.png") as Texture2D
		bspr.hframes = 2
		bspr.frame = 1
		bspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	interactables.add_child(boss_door)
	boss_door.owner = root

	# Switch 1 (West Chamber — reachable past spike corridor!)
	var sw_west := Node2D.new()
	sw_west.name = "CrystalSwitchWest"
	sw_west.position = Vector2(104.0, 312.0)
	sw_west.set_script(load("res://scripts/objects/dungeon_switch.gd"))
	sw_west.set("switch_id", &"floor2_switch_west")
	sw_west.set("switch_label", "Aktifkan Kristal Barat (1/2)")
	interactables.add_child(sw_west)
	sw_west.owner = root

	# Switch 2 (East Remote Alcove across Abyssal Chasm — activate with [R] Arcane Bolt!)
	var sw_remote := Node2D.new()
	sw_remote.name = "CrystalSwitchRemote"
	sw_remote.position = Vector2(616.0, 312.0)
	sw_remote.set_script(load("res://scripts/objects/dungeon_switch.gd"))
	sw_remote.set("switch_id", &"floor2_switch_remote")
	sw_remote.set("switch_label", "Kristal Seberang Jurang (2/2)")
	interactables.add_child(sw_remote)
	sw_remote.owner = root

	# North Iron Portcullis requiring BOTH switches!
	var iron_gate := StaticBody2D.new()
	iron_gate.name = "IronPortcullisF2"
	iron_gate.position = Vector2(344.0, 252.0)
	iron_gate.set_script(load("res://scripts/objects/dungeon_gate.gd"))
	iron_gate.set("gate_id", &"floor2_north_gate")
	iron_gate.set("require_all_switches", true)
	var sw_paths: Array[NodePath] = [NodePath("../CrystalSwitchWest"), NodePath("../CrystalSwitchRemote")]
	iron_gate.set("linked_switch_paths", sw_paths)
	interactables.add_child(iron_gate)
	iron_gate.owner = root

	# Mini-Boss Sanctum Treasure Chest (Rank B Knight Vest + 75 Koin!)
	var chest := (load(CHEST_SCENE) as PackedScene).instantiate() as StaticBody2D
	chest.name = "Floor2KnightChest"
	chest.position = Vector2(488.0, 128.0)
	chest.y_sort_enabled = true
	chest.collision_mask = 0
	chest.set("chest_id", &"dungeon_floor_2_knight_chest")
	chest.set("reward_item_id", &"knight_vest")
	chest.set("reward_quantity", 1)
	chest.set("reward_gold", 75)
	chest.set("reward_text", "Mendapatkan Zirah Pelindung Ksatria (+8 DEF, +40 HP)!")
	interactables.add_child(chest)
	chest.owner = root

	# West Sanctum Grimoire Chest (Aegis Shockwave Skill Book for Swordsman!)
	var aegis_chest := (load(CHEST_SCENE) as PackedScene).instantiate() as StaticBody2D
	aegis_chest.name = "Floor2AegisBookChest"
	aegis_chest.position = Vector2(208.0, 120.0)
	aegis_chest.y_sort_enabled = true
	aegis_chest.collision_mask = 0
	aegis_chest.set("chest_id", &"floor2_aegis_book_chest")
	aegis_chest.set("reward_item_id", &"book_aegis_slam")
	aegis_chest.set("reward_quantity", 1)
	aegis_chest.set("reward_gold", 55)
	aegis_chest.set("reward_text", "Mendapatkan Grimoire: Aegis Shockwave (Skill Perisai Swordsman)! Pelajari di Tas [I]!")
	interactables.add_child(aegis_chest)
	aegis_chest.owner = root

	# Entrance Instruction Tablet explaining Spike timing + Arcane Bolt Chasm Puzzle + Parry!
	var tablet := (load(BOARD_SCENE) as PackedScene).instantiate() as StaticBody2D
	tablet.name = "Floor2HintBoard"
	tablet.position = Vector2(296.0, 466.0)
	tablet.y_sort_enabled = true
	tablet.collision_mask = 0
	tablet.set("board_title", "Prasasti Ujian Ksatria (Lantai 2)")
	tablet.set("board_content", "• JEBAKAN DURI: Lewati lorong duri menggunakan Dash [Spasi] (kebal sesaat) atau Sprint [Shift] saat duri masuk!\n• PUZZLE 2 KRISTAL: Gerbang Utara butuh 2 Kristal aktif — Kristal Barat di balik lorong duri, dan Kristal Timur di seberang jurang harus ditembak dari jauh memakai ARCANE BOLT [R]!\n• MINI-BOSS KSATRIA: Saat garis serbu merah muncul, tekan [F] tepat sebelum tabrakan untuk PERFECT PARRY -> STUNNED!")
	interactables.add_child(tablet)
	tablet.owner = root

	# Enemies: Mini-Boss DungeonSentinel + Floor 2 Guards
	var enemies := Node2D.new()
	enemies.name = "Enemies"
	enemies.y_sort_enabled = true
	y_sort.add_child(enemies)
	enemies.owner = root

	var sentinel := CharacterBody2D.new()
	sentinel.name = "DungeonSentinel"
	sentinel.position = Vector2(352.0, 152.0)
	sentinel.set_script(load("res://scripts/enemy/dungeon_sentinel.gd"))
	sentinel.set("enemy_id", &"dungeon_sentinel")
	sentinel.set("enemy_type_id", &"dungeon_sentinel")
	sentinel.set("reward_item_id", &"steel_blade")
	enemies.add_child(sentinel)
	sentinel.owner = root

	var slime_hub := (load(BASE_ENEMY_SCENE) as PackedScene).instantiate() as CharacterBody2D
	slime_hub.name = "Floor2SlimeHub"
	slime_hub.position = Vector2(352.0, 294.0)
	slime_hub.set("enemy_id", &"floor2_slime_hub")
	slime_hub.set("enemy_type_id", &"dummy_slime")
	slime_hub.set("enemy_name", "Slime Penjaga Duri")
	slime_hub.set("loot_table", load(LOOT_SLIME))
	enemies.add_child(slime_hub)
	slime_hub.owner = root

	var spitter_west := CharacterBody2D.new()
	spitter_west.name = "Floor2SpitterWest"
	spitter_west.position = Vector2(118.0, 344.0)
	spitter_west.set_script(load("res://scripts/enemy/spitter_slime.gd"))
	spitter_west.set("enemy_id", &"floor2_spitter_west")
	spitter_west.set("enemy_type_id", &"spitter_slime")
	spitter_west.set("loot_table", load(LOOT_SLIME))
	enemies.add_child(spitter_west)
	spitter_west.owner = root

	# Atmospheric Dungeon Props & Smashable Crates/Barrels/Crystals
	var props := Node2D.new()
	props.name = "DungeonProps"
	props.y_sort_enabled = true
	y_sort.add_child(props)
	props.owner = root

	for bspec in [
		["BrazierSouthW", Vector2(288.0, 502.0)],
		["BrazierSouthE", Vector2(416.0, 502.0)],
		["BrazierGateW", Vector2(304.0, 272.0)],
		["BrazierGateE", Vector2(384.0, 272.0)],
		["BrazierBossNW", Vector2(212.0, 86.0)],
		["BrazierBossNE", Vector2(476.0, 86.0)],
		["BrazierBossSW", Vector2(212.0, 206.0)],
		["BrazierBossSE", Vector2(476.0, 206.0)],
	]:
		_add_brazier(props, root, bspec[0], "res://assets/objects/dungeon_brazier.png", bspec[1], Color(0.92, 0.36, 0.56, 0.56))

	_add_solid_prop(props, root, "PillarBossW", "res://assets/objects/dungeon_pillar.png", Vector2(256.0, 128.0), Vector2(18.0, 16.0), -5.0)
	_add_solid_prop(props, root, "PillarBossE", "res://assets/objects/dungeon_pillar.png", Vector2(432.0, 128.0), Vector2(18.0, 16.0), -5.0)

	# Smashable recovery props before & after hazards
	_add_breakable(props, root, "CrateStart1", &"crate", Vector2(404.0, 456.0), 12)
	_add_breakable(props, root, "CrystalStart2", &"crystal", Vector2(420.0, 468.0), 15)
	_add_breakable(props, root, "CrystalWest1", &"crystal", Vector2(76.0, 276.0), 15)
	_add_breakable(props, root, "BarrelWest2", &"barrel", Vector2(76.0, 356.0), 10)
	_add_breakable(props, root, "CrateEast1", &"crate", Vector2(500.0, 354.0), 12)
	_add_breakable(props, root, "CrystalBossW", &"crystal", Vector2(204.0, 152.0), 15)
	_add_breakable(props, root, "BarrelBossE", &"barrel", Vector2(488.0, 176.0), 10)

	_add_label(props, root, "BossDoorLabel", "Ruang Boss Gorgon", Vector2(284.0, 30.0), 120.0, Color(1.0, 0.68, 0.56))
	_add_label(props, root, "WestSwitchLabel", "Kristal 1/2", Vector2(60.0, 278.0), 88.0, Color(0.56, 0.94, 1.0))
	_add_label(props, root, "EastPuzzleHint", "Tembak [R]!", Vector2(480.0, 278.0), 76.0, Color(0.54, 0.96, 1.0))
	_add_label(props, root, "EastSwitchLabel", "Kristal 2/2", Vector2(572.0, 278.0), 88.0, Color(0.56, 0.94, 1.0))

	var mod := CanvasModulate.new()
	mod.name = "DungeonAmbience"
	mod.color = Color(0.90, 0.85, 0.96, 1.0)
	root.add_child(mod)
	mod.owner = root

	_add_world_bounds(root, w_px, h_px)

	var spawns := Node2D.new()
	spawns.name = "SpawnPoints"
	root.add_child(spawns)
	spawns.owner = root
	for sp in [
		["default", Vector2(352.0, 488.0)],
		["from_floor_1", Vector2(352.0, 488.0)],
		["from_boss_room", Vector2(344.0, 108.0)],
	]:
		var m := Marker2D.new()
		m.name = sp[0]
		m.position = sp[1]
		spawns.add_child(m)
		m.owner = root

	_add_hud_and_touch(root, "Dungeon Lantai 2 — Ruang Ujian Ksatria")

	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, FLOOR2_SCENE_OUT)
	root.free()
	print("[AnimeDungeonBuilder] Saved %s -> err=%d" % [FLOOR2_SCENE_OUT, err])
