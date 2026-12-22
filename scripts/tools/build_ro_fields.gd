extends SceneTree

## build_ro_fields.gd
## Deterministic builder for the 3 Huge Interconnected 96x64 (1536x1024 px) RO Classic Fields:
## 1. scenes/world/field_greenwind_plains.tscn (Lv.1-5 + King Poring MVP)
## 2. scenes/world/field_moonshade_forest.tscn (Lv.5-10 + Moonlight Fox MVP)
## 3. scenes/world/field_sunscorch_ruins.tscn  (Lv.9-15 + Pharaoh Guardian MVP)
##
## Anti-Bug Guarantees:
## - Outer 2-tile perimeter solid + WorldBoundaries StaticBody2D
## - Every SpawnPoint >= 56px inward from its WarpPortal (0% warp loop!)
## - Every Portal, SpawnPoint, Kafra Outpost, Chest, and all 17 monsters on Row-0 walkable tiles
## - All props use precise Y-Sort _measure_solid_bot_from_center() base-only colliders!
##
## Run via: godot --headless --script scripts/tools/build_ro_fields.gd

const W_TILES := 96
const H_TILES := 64

const PLAYER_SCENE := "res://scenes/player/player.tscn"
const CHEST_SCENE := "res://scenes/objects/treasure_chest.tscn"
const BOARD_SCENE := "res://scenes/objects/information_board.tscn"
const TOUCH_SCENE := "res://scenes/ui/touch_controls.tscn"
const PORTAL_SCENE := "res://scenes/objects/warp_portal.tscn"

# Standard 8x2 Atlas Coords (Row 0 = Walkable, Row 1 = Solid)
const T_GND_A := Vector2i(0, 0)
const T_GND_B := Vector2i(1, 0)
const T_ACCENT := Vector2i(2, 0)
const T_ROAD_A := Vector2i(3, 0)
const T_ROAD_B := Vector2i(4, 0)
const T_BRIDGE := Vector2i(5, 0)
const T_STONE := Vector2i(6, 0)
const T_PLAZA := Vector2i(7, 0)

const T_WATER_A := Vector2i(0, 1)
const T_WATER_B := Vector2i(1, 1)
const T_CLIFF_TOP := Vector2i(2, 1)
const T_CLIFF_FACE := Vector2i(3, 1)
const T_BUSH := Vector2i(4, 1)
const T_BOULDER := Vector2i(5, 1)
const T_BLOCK := Vector2i(6, 1)
const T_BORDER := Vector2i(7, 1)


func _init() -> void:
	var ts_plains := _build_tileset("res://assets/tilesets/ro_plains_tileset.png", "res://resources/tilesets/ro_plains_tileset.tres")
	var ts_forest := _build_tileset("res://assets/tilesets/ro_forest_tileset.png", "res://resources/tilesets/ro_forest_tileset.tres")
	var ts_desert := _build_tileset("res://assets/tilesets/ro_desert_tileset.png", "res://resources/tilesets/ro_desert_tileset.tres")

	_build_greenwind_plains(ts_plains)
	_build_moonshade_forest(ts_forest)
	_build_sunscorch_ruins(ts_desert)
	quit(0)


func _build_tileset(tex_path: String, out_path: String) -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var src := TileSetAtlasSource.new()
	src.texture = load(tex_path) as Texture2D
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

	var err := ResourceSaver.save(ts, out_path)
	print("[ROFieldBuilder] Saved %s -> err=%d" % [out_path, err])
	return load(out_path) as TileSet


func _measure_solid_bot_from_center(tex: Texture2D) -> float:
	if not tex:
		return 10.0
	var img: Image = tex.get_image()
	var fh: int = tex.get_height()
	if not img or fh <= 0:
		return float(fh) * 0.5 - 3.0
	var fw: int = tex.get_width()
	var solid_y_bot: int = fh - 3
	for y in range(fh - 1, -1, -1):
		var found: bool = false
		for x in range(0, fw, 2):
			if img.get_pixel(x, y).a > 0.72:
				found = true
				break
		if found:
			solid_y_bot = y
			break
	return float(solid_y_bot) - float(fh) * 0.5


func _add_prop(parent: Node2D, root: Node, pname: String, tex_path: String, pos: Vector2, col_size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = pname
	body.position = pos
	body.collision_layer = 1
	body.collision_mask = 0
	var tex := load(tex_path) as Texture2D
	var bot_c: float = _measure_solid_bot_from_center(tex)
	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.offset = Vector2(0.0, -bot_c)
	body.add_child(spr)
	if col_size.x > 0.0 and col_size.y > 0.0:
		var col := CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var rect := RectangleShape2D.new()
		rect.size = col_size
		col.shape = rect
		col.position = Vector2(0.0, -col_size.y * 0.5 + 1.0)
		body.add_child(col)
	parent.add_child(body)
	body.owner = root
	for ch in body.get_children():
		ch.owner = root


func _add_portal(parent: Node2D, root: Node, pname: String, pos: Vector2, target_scene: String, target_spawn: StringName, dest_lbl: String, col: Color = Color(0.32, 0.86, 1.0)) -> void:
	var wp := (load(PORTAL_SCENE) as PackedScene).instantiate() as Area2D
	wp.name = pname
	wp.position = pos
	wp.set("target_scene_path", target_scene)
	wp.set("target_spawn_point", target_spawn)
	wp.set("destination_label", dest_lbl)
	wp.set("portal_color", col)
	parent.add_child(wp)
	wp.owner = root


func _add_kafra_outpost(props: Node2D, inter: Node2D, root: Node, outpost_id: StringName, outpost_name: String, quest_id: StringName, center_pos: Vector2, info_title: String, info_body: String) -> void:
	# Blue-Gold Kafra Tent slightly behind Kafra Attendant NPC
	_add_prop(props, root, "KafraTent", "res://assets/props/ro/kafra_tent.png", center_pos + Vector2(0.0, -34.0), Vector2(48.0, 14.0))

	var kafra := StaticBody2D.new()
	kafra.name = "KafraAttendant"
	kafra.position = center_pos + Vector2(0.0, 6.0)
	kafra.set_script(load("res://scripts/entities/kafra_npc.gd"))
	kafra.set("npc_id", outpost_id)
	kafra.set("outpost_name", outpost_name)
	kafra.set("outpost_quest_id", quest_id)
	inter.add_child(kafra)
	kafra.owner = root

	# Campfire RecoverShrine to the left of Kafra (with animated-ready sprite, warm glow & solid collider)
	var glow_tex := load("res://assets/effects/warm_lamp_glow.png") as Texture2D
	var camp := Node2D.new()
	camp.name = "OutpostCampfire"
	camp.position = center_pos + Vector2(-72.0, 6.0)
	camp.set_script(load("res://scripts/objects/recover_shrine.gd"))
	camp.set("shrine_label", "Istirahat di Api Unggun " + outpost_name + " (Pulih 100%)")
	var cspr := Sprite2D.new()
	cspr.name = "Sprite2D"
	cspr.texture = load("res://assets/objects/campfire_prop.png") as Texture2D
	cspr.hframes = 2
	cspr.frame = 0
	cspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cspr.offset = Vector2(0.0, -6.0)
	camp.add_child(cspr)
	var cglow: Sprite2D = null
	if glow_tex:
		cglow = Sprite2D.new()
		cglow.name = "Glow"
		cglow.texture = glow_tex
		cglow.position = Vector2(0.0, -8.0)
		cglow.scale = Vector2(1.6, 1.6)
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
	if cglow:
		cglow.owner = root
	camp_body.owner = root
	camp_col.owner = root

	# Info Board to the right of Kafra
	var board := (load(BOARD_SCENE) as PackedScene).instantiate() as Node2D
	board.name = "OutpostInfoBoard"
	board.position = center_pos + Vector2(72.0, 4.0)
	board.set("board_title", info_title)
	board.set("board_content", info_body)
	inter.add_child(board)
	board.owner = root


func _add_chest(parent: Node2D, root: Node, cname: String, cid: StringName, pos: Vector2, item_path: String, qty: int, msg: String) -> void:
	var ch := (load(CHEST_SCENE) as PackedScene).instantiate() as StaticBody2D
	ch.name = cname
	ch.position = pos
	ch.y_sort_enabled = true
	ch.collision_mask = 0
	ch.set("chest_id", cid)
	ch.set("reward_item", load(item_path) as ItemData)
	ch.set("reward_quantity", qty)
	ch.set("reward_text", msg)
	parent.add_child(ch)
	ch.owner = root


func _add_breakable(parent: Node2D, root: Node, bname: String, kind: StringName, pos: Vector2, gold: int) -> void:
	var b := StaticBody2D.new()
	b.name = bname
	b.position = pos
	b.set_script(load("res://scripts/objects/breakable_prop.gd"))
	b.set("prop_kind", kind)
	b.set("gold_reward", gold)
	parent.add_child(b)
	b.owner = root


func _add_ro_monster(parent: Node2D, root: Node, node_name: String, pos: Vector2, cfg: Dictionary) -> void:
	var m := RoMonster.new()
	m.name = node_name
	m.position = pos
	m.enemy_id = StringName(node_name.to_snake_case())
	m.enemy_type_id = cfg["type"] as StringName
	m.enemy_name = String(cfg["name"])
	m.monster_level = int(cfg["lv"])
	m.element_type = cfg["elem"] as StringName
	m.is_aggressive = bool(cfg["aggro"])
	m.is_pack_assist = bool(cfg.get("pack", false))
	m.is_mvp_boss = bool(cfg.get("mvp", false))
	m.max_health = int(cfg["hp"])
	m.defense = int(cfg["def"])
	m.move_speed = float(cfg["spd"])
	m.aggro_radius = float(cfg.get("aggro_r", 130.0))
	m.deaggro_radius = float(cfg.get("deaggro_r", 230.0))
	m.attack_range = float(cfg.get("atk_r", 24.0))
	m.attack_cooldown = float(cfg.get("atk_cd", 1.15))
	m.base_damage = int(cfg["dmg"])
	m.knockback_force = float(cfg.get("kb", 105.0))
	m.exp_reward = int(cfg["exp"])
	m.gold_reward = int(cfg["gold"])
	m.loot_table = load(String(cfg["loot"])) as LootTable
	m.patrol_radius = float(cfg.get("patrol_r", 48.0))
	m.sprite_sheet_path = String(cfg["sheet"])
	m.anim_fps = float(cfg.get("fps", 5.5))
	m.special_attack_style = cfg.get("special", &"melee") as StringName
	m.special_cooldown = float(cfg.get("special_cd", 3.4))
	m.body_collider_radius = float(cfg.get("col_r", 8.0))
	m.hurtbox_radius = float(cfg.get("hurt_r", 11.0))
	m.hitbox_radius = float(cfg.get("hit_r", 12.0))
	parent.add_child(m)
	m.owner = root


func _create_field_shell(node_name: String, lvl_name: String, biome: StringName, bgm_id: StringName, bg_col: Color, ts: TileSet, player_start: Vector2) -> Dictionary:
	var w_px: float = float(W_TILES * 16)
	var h_px: float = float(H_TILES * 16)

	var root := Node2D.new()
	root.name = node_name
	root.set_script(load("res://scripts/world/ro_field_world.gd"))
	root.set("level_name", lvl_name)
	root.set("field_biome", biome)
	root.set("bgm_track_id", bgm_id)
	root.set("map_bounds", Rect2(0.0, 0.0, w_px, h_px))
	root.set("clamp_camera_to_bounds", true)

	var bg := ColorRect.new()
	bg.name = "Backdrop"
	bg.z_index = -20
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.color = bg_col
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

	var y_sort := Node2D.new()
	y_sort.name = "YSortEntities"
	y_sort.y_sort_enabled = true
	root.add_child(y_sort)
	y_sort.owner = root

	var player := (load(PLAYER_SCENE) as PackedScene).instantiate() as CharacterBody2D
	player.name = "Player"
	player.position = player_start
	y_sort.add_child(player)
	player.owner = root

	var inter := Node2D.new()
	inter.name = "Interactables"
	inter.y_sort_enabled = true
	y_sort.add_child(inter)
	inter.owner = root

	var props := Node2D.new()
	props.name = "Props"
	props.y_sort_enabled = true
	y_sort.add_child(props)
	props.owner = root

	var enemies := Node2D.new()
	enemies.name = "Enemies"
	enemies.y_sort_enabled = true
	y_sort.add_child(enemies)
	enemies.owner = root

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
		var sh := RectangleShape2D.new()
		sh.size = sp[2]
		c.shape = sh
		bounds.add_child(c)
		c.owner = root

	var spawns := Node2D.new()
	spawns.name = "SpawnPoints"
	root.add_child(spawns)
	spawns.owner = root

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
	zone.text = lvl_name
	hud.add_child(zone)
	zone.owner = root

	return {
		"root": root, "ground": ground, "inter": inter,
		"props": props, "enemies": enemies, "spawns": spawns,
	}


func _add_spawns(spawns: Node2D, root: Node, list: Array[Array]) -> void:
	for sp in list:
		var m := Marker2D.new()
		m.name = String(sp[0])
		m.position = sp[1] as Vector2
		spawns.add_child(m)
		m.owner = root


func _save_scene(root: Node, path: String) -> void:
	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, path)
	root.free()
	print("[ROFieldBuilder] Saved %s -> err=%d" % [path, err])


# ==============================================================================
# MAP 1: GREENWIND PLAINS (96x64, Lv.1-5 + King Poring MVP)
# ==============================================================================
func _build_greenwind_plains(ts: TileSet) -> void:
	var s := _create_field_shell(
		"FieldGreenwindPlains", "Greenwind Plains (Lv.1–5)", &"plains", &"wilds",
		Color(0.14, 0.28, 0.14, 1.0), ts, Vector2(120.0, 512.0)
	)
	var root: Node2D = s["root"]
	var ground: TileMapLayer = s["ground"]
	var inter: Node2D = s["inter"]
	var props: Node2D = s["props"]
	var enemies: Node2D = s["enemies"]
	var spawns: Node2D = s["spawns"]

	for y in range(H_TILES):
		for x in range(W_TILES):
			var is_west_gate := (x <= 1 and y >= 29 and y <= 34)
			var is_east_gate := (x >= W_TILES - 2 and y >= 29 and y <= 34)
			var is_north_gate := (y <= 1 and x >= 42 and x <= 47)
			var is_main_bridge := (x >= 51 and x <= 55 and y >= 29 and y <= 34)
			var is_north_bridge := (x >= 51 and x <= 55 and y >= 11 and y <= 16)
			var is_river := (x >= 52 and x <= 54 and y >= 2 and y <= H_TILES - 3 and not is_main_bridge and not is_north_bridge)

			if y <= 1 and not is_north_gate:
				ground.set_cell(Vector2i(x, y), 0, T_CLIFF_TOP if y == 0 else T_CLIFF_FACE)
			elif y >= H_TILES - 2 or (x <= 1 and not is_west_gate) or (x >= W_TILES - 2 and not is_east_gate):
				ground.set_cell(Vector2i(x, y), 0, T_BORDER if ((x + y) % 2 == 0) else T_BUSH)
			elif is_main_bridge or is_north_bridge:
				ground.set_cell(Vector2i(x, y), 0, T_BRIDGE)
			elif is_river:
				ground.set_cell(Vector2i(x, y), 0, T_WATER_A if ((x + y) % 2 == 0) else T_WATER_B)
			elif x >= 34 and x <= 50 and y >= 46 and y <= 55:
				ground.set_cell(Vector2i(x, y), 0, T_STONE if (x == 34 or x == 50 or y == 46 or y == 55) else T_PLAZA)
			elif (
				(y >= 29 and y <= 34)
				or (x >= 42 and x <= 47 and y <= 55)
				or (y >= 12 and y <= 15 and x >= 42 and x <= 78)
			):
				ground.set_cell(Vector2i(x, y), 0, T_ROAD_A if ((x * 3 + y) % 3 != 0) else T_ROAD_B)
			elif x >= 66 and x <= 84 and y >= 8 and y <= 22:
				ground.set_cell(Vector2i(x, y), 0, T_ACCENT if ((x + y) % 2 == 0) else T_GND_A)
			else:
				var h: int = absi(x * 19 + y * 37)
				ground.set_cell(Vector2i(x, y), 0, T_ACCENT if h % 8 == 0 else (T_GND_A if h % 2 == 0 else T_GND_B))

	# 3 Interconnected RO Warp Portals + Safe SpawnPoints (64 px inward!)
	_add_portal(inter, root, "PortalToWilds", Vector2(56.0, 512.0), "res://scenes/world/untidar_wilds.tscn", &"from_plains", "← Lembah Tidar", Color(0.46, 0.94, 0.64))
	_add_portal(inter, root, "PortalToForest", Vector2(712.0, 56.0), "res://scenes/world/field_moonshade_forest.tscn", &"from_plains", "↑ Moonshade Forest (Lv.5–10)", Color(0.42, 0.90, 0.78))
	_add_portal(inter, root, "PortalToRuins", Vector2(1480.0, 512.0), "res://scenes/world/field_sunscorch_ruins.tscn", &"from_plains", "→ Sunscorch Ruins (Lv.9–15)", Color(1.0, 0.78, 0.34))

	_add_spawns(spawns, root, [
		["default", Vector2(120.0, 512.0)],
		["from_wilds", Vector2(120.0, 512.0)],
		["from_forest", Vector2(712.0, 120.0)],
		["from_ruins", Vector2(1416.0, 512.0)],
		["kafra_outpost", Vector2(672.0, 844.0)],
	])

	# South Kafra Outpost Plaza
	_add_kafra_outpost(
		props, inter, root, &"npc_kafra_plains", "Pos Kafra Greenwind", &"quest_ro_plains",
		Vector2(672.0, 804.0), "Papan Penjelajah Greenwind Plains",
		"GREENWIND PLAINS (Lv.1–5)\n• Monster pasif (Meadow Blob, Fluffy Hopper, Silk Larva) tidak menyerang sebelum dipukul!\n• Tekan [X] saat diam untuk Duduk Istirahat (Regen HP & Stamina cepat!).\n• Waspada Field MVP: King Poring di Padang Bunga Timur-Laut!\n• Utara → Moonshade Forest | Timur → Sunscorch Ruins."
	)

	# Scenic Plains Props (Windmills, Fences) — all well away from roads & spawn points!
	for wm_pos in [Vector2(248.0, 260.0), Vector2(1140.0, 680.0)]:
		_add_prop(props, root, "Windmill_%d" % int(wm_pos.x), "res://assets/props/ro/plains_windmill.png", wm_pos, Vector2(24.0, 12.0))
	for fp in [Vector2(296.0, 608.0), Vector2(360.0, 608.0), Vector2(1010.0, 412.0), Vector2(1074.0, 412.0)]:
		_add_prop(props, root, "Fence_%d_%d" % [int(fp.x), int(fp.y)], "res://assets/props/ro/plains_fence.png", fp, Vector2(26.0, 8.0))

	# 3 Hidden Chests & Breakables
	_add_chest(inter, root, "PlainsChestNW", &"ro_plains_chest_nw", Vector2(224.0, 192.0), "res://resources/items/fly_wing.tres", 3, "Mendapatkan 3x Fly Wing!")
	_add_chest(inter, root, "PlainsChestSW", &"ro_plains_chest_sw", Vector2(208.0, 816.0), "res://resources/items/card_fluffy_hopper.tres", 1, "★ Mendapatkan Fluffy Hopper Card!")
	_add_chest(inter, root, "PlainsChestSE", &"ro_plains_chest_se", Vector2(1184.0, 832.0), "res://resources/items/butterfly_wing.tres", 2, "Mendapatkan 2x Butterfly Wing!")
	for bi in range(4):
		var bpts: Array[Vector2] = [Vector2(360.0, 416.0), Vector2(960.0, 592.0), Vector2(1088.0, 288.0), Vector2(448.0, 720.0)]
		_add_breakable(inter, root, "PlainsCrate_%d" % bi, &"crate", bpts[bi], 16)

	# 16 Monsters + 1 Field MVP (King Poring!)
	var c_poring := {"type": &"meadow_poring", "name": "Meadow Blob", "lv": 1, "elem": &"water", "aggro": false, "hp": 42, "def": 1, "spd": 38.0, "dmg": 8, "exp": 32, "gold": 14, "loot": "res://resources/enemies/ro_meadow_poring_loot.tres", "sheet": "res://assets/enemies/ro/meadow_poring.png"}
	var c_hopper := {"type": &"fluffy_hopper", "name": "Fluffy Hopper", "lv": 2, "elem": &"neutral", "aggro": false, "hp": 52, "def": 1, "spd": 56.0, "dmg": 10, "exp": 42, "gold": 18, "loot": "res://resources/enemies/ro_fluffy_hopper_loot.tres", "sheet": "res://assets/enemies/ro/fluffy_hopper.png"}
	var c_larva := {"type": &"silk_larva", "name": "Silk Larva", "lv": 3, "elem": &"earth", "aggro": false, "hp": 64, "def": 2, "spd": 34.0, "dmg": 11, "exp": 52, "gold": 22, "loot": "res://resources/enemies/ro_silk_larva_loot.tres", "sheet": "res://assets/enemies/ro/silk_larva.png"}
	var c_cricket := {"type": &"bard_cricket", "name": "Meadow Cricket", "lv": 4, "elem": &"earth", "aggro": true, "hp": 78, "def": 3, "spd": 64.0, "dmg": 14, "exp": 68, "gold": 28, "loot": "res://resources/enemies/ro_bard_cricket_loot.tres", "sheet": "res://assets/enemies/ro/bard_cricket.png"}
	var c_king := {"type": &"king_poring_mvp", "name": "King Poring", "lv": 6, "elem": &"water", "aggro": true, "mvp": true, "hp": 320, "def": 6, "spd": 52.0, "dmg": 22, "exp": 260, "gold": 180, "loot": "res://resources/enemies/ro_king_poring_mvp_loot.tres", "sheet": "res://assets/enemies/ro/king_poring_mvp.png", "special": &"king_bounce", "special_cd": 3.4, "col_r": 14.0, "hurt_r": 18.0, "hit_r": 18.0, "atk_r": 32.0}

	var poring_pts: Array[Vector2] = [Vector2(256.0, 400.0), Vector2(368.0, 320.0), Vector2(288.0, 688.0), Vector2(544.0, 272.0), Vector2(992.0, 368.0)]
	for i in range(poring_pts.size()):
		_add_ro_monster(enemies, root, "MeadowPoring_%d" % (i + 1), poring_pts[i], c_poring)
	var hopper_pts: Array[Vector2] = [Vector2(176.0, 656.0), Vector2(448.0, 656.0), Vector2(544.0, 144.0), Vector2(1072.0, 608.0)]
	for i in range(hopper_pts.size()):
		_add_ro_monster(enemies, root, "FluffyHopper_%d" % (i + 1), hopper_pts[i], c_hopper)
	var larva_pts: Array[Vector2] = [Vector2(992.0, 688.0), Vector2(1248.0, 624.0), Vector2(1312.0, 768.0), Vector2(1152.0, 384.0)]
	for i in range(larva_pts.size()):
		_add_ro_monster(enemies, root, "SilkLarva_%d" % (i + 1), larva_pts[i], c_larva)
	var cricket_pts: Array[Vector2] = [Vector2(944.0, 176.0), Vector2(1328.0, 368.0), Vector2(1056.0, 784.0)]
	for i in range(cricket_pts.size()):
		_add_ro_monster(enemies, root, "MeadowCricket_%d" % (i + 1), cricket_pts[i], c_cricket)
	_add_ro_monster(enemies, root, "KingPoringMVP", Vector2(1200.0, 240.0), c_king)

	_save_scene(root, "res://scenes/world/field_greenwind_plains.tscn")


# ==============================================================================
# MAP 2: MOONSHADE FOREST (96x64, Lv.5-10 + Moonlight Fox MVP)
# ==============================================================================
func _build_moonshade_forest(ts: TileSet) -> void:
	var s := _create_field_shell(
		"FieldMoonshadeForest", "Moonshade Forest (Lv.5–10)", &"forest", &"wilds",
		Color(0.06, 0.14, 0.11, 1.0), ts, Vector2(712.0, 904.0)
	)
	var root: Node2D = s["root"]
	var ground: TileMapLayer = s["ground"]
	var inter: Node2D = s["inter"]
	var props: Node2D = s["props"]
	var enemies: Node2D = s["enemies"]
	var spawns: Node2D = s["spawns"]

	for y in range(H_TILES):
		for x in range(W_TILES):
			var is_south_gate := (y >= H_TILES - 2 and x >= 42 and x <= 47)
			var is_se_gate := (x >= W_TILES - 2 and y >= 46 and y <= 51)
			var is_ne_crypt_gate := (x >= W_TILES - 2 and y >= 14 and y <= 19)
			var is_central_bridge := (x >= 42 and x <= 47 and y >= 31 and y <= 35)
			var is_east_bridge := (x >= 70 and x <= 75 and y >= 31 and y <= 35)
			var is_stream := (y >= 32 and y <= 34 and x >= 14 and x <= 82 and not is_central_bridge and not is_east_bridge)

			if y <= 1:
				ground.set_cell(Vector2i(x, y), 0, T_CLIFF_TOP if y == 0 else T_CLIFF_FACE)
			elif (y >= H_TILES - 2 and not is_south_gate) or x <= 1 or (x >= W_TILES - 2 and not is_se_gate and not is_ne_crypt_gate):
				ground.set_cell(Vector2i(x, y), 0, T_BORDER if ((x + y) % 2 == 0) else T_BUSH)
			elif is_central_bridge or is_east_bridge:
				ground.set_cell(Vector2i(x, y), 0, T_BRIDGE)
			elif is_stream:
				ground.set_cell(Vector2i(x, y), 0, T_WATER_A if ((x + y) % 2 == 0) else T_WATER_B)
			elif x >= 12 and x <= 30 and y >= 8 and y <= 22:
				ground.set_cell(Vector2i(x, y), 0, T_STONE if ((x + y) % 2 == 0) else T_PLAZA)
			elif x >= 52 and x <= 64 and y >= 43 and y <= 53:
				ground.set_cell(Vector2i(x, y), 0, T_PLAZA)
			elif (
				(x >= 42 and x <= 47 and y >= 14)
				or (y >= 14 and y <= 19 and x >= 26)
				or (y >= 46 and y <= 51 and x >= 22)
				or (x >= 70 and x <= 75 and y >= 14 and y <= 51)
			):
				ground.set_cell(Vector2i(x, y), 0, T_ROAD_A if ((x * 3 + y) % 3 != 0) else T_ROAD_B)
			else:
				var h: int = absi(x * 23 + y * 41)
				ground.set_cell(Vector2i(x, y), 0, T_ACCENT if h % 7 == 0 else (T_GND_A if h % 2 == 0 else T_GND_B))

	_add_portal(inter, root, "PortalToPlains", Vector2(712.0, 968.0), "res://scenes/world/field_greenwind_plains.tscn", &"from_forest", "↓ Greenwind Plains (Lv.1–5)", Color(0.46, 0.94, 0.64))
	_add_portal(inter, root, "PortalToRuins", Vector2(1480.0, 776.0), "res://scenes/world/field_sunscorch_ruins.tscn", &"from_forest", "→ Sunscorch Ruins (Lv.9–15)", Color(1.0, 0.78, 0.34))
	_add_portal(inter, root, "PortalToCrypt", Vector2(1480.0, 264.0), "res://scenes/dungeon/ro_dungeon_payon_crypt.tscn", &"from_forest", "→ Moonshade Crypt (Lv.8–15)", Color(0.76, 0.48, 1.0))

	_add_spawns(spawns, root, [
		["default", Vector2(712.0, 904.0)],
		["from_plains", Vector2(712.0, 904.0)],
		["from_ruins", Vector2(1416.0, 776.0)],
		["from_crypt", Vector2(1416.0, 264.0)],
		["kafra_outpost", Vector2(928.0, 816.0)],
	])

	_add_kafra_outpost(
		props, inter, root, &"npc_kafra_forest", "Pos Kafra Moonshade", &"quest_ro_forest",
		Vector2(928.0, 768.0), "Papan Penjelajah Moonshade Forest",
		"MOONSHADE FOREST (Lv.5–10)\n• Hati-hati! Timber Wolf berburu berkelompok (Pack-Assist): menyerang satu ekor akan memanggil kawannya!\n• Monster elemen Earth (Shroomling, Moss Treant, Grizzly) menerima 1.5x Damage dari skill API (Flame Cleave / Meteor Flare)!\n• Field MVP: Moonlight Fox (Elemen Api — lemah Es!) bersemayam di Kuil Barat-Laut."
	)

	# Atmospheric Payon-style Lanterns, Bamboo & Giant Mushrooms
	for lp in [Vector2(240.0, 200.0), Vector2(432.0, 200.0), Vector2(240.0, 320.0), Vector2(432.0, 320.0), Vector2(640.0, 740.0)]:
		_add_prop(props, root, "ShrineLantern_%d_%d" % [int(lp.x), int(lp.y)], "res://assets/props/ro/forest_shrine_lantern.png", lp, Vector2(12.0, 8.0))
	for bp in [Vector2(176.0, 624.0), Vector2(304.0, 624.0), Vector2(1264.0, 416.0), Vector2(1376.0, 624.0)]:
		_add_prop(props, root, "Bamboo_%d_%d" % [int(bp.x), int(bp.y)], "res://assets/props/ro/forest_bamboo.png", bp, Vector2(16.0, 10.0))
	for mp in [Vector2(1248.0, 192.0), Vector2(1360.0, 288.0), Vector2(560.0, 432.0)]:
		_add_prop(props, root, "GiantShroom_%d_%d" % [int(mp.x), int(mp.y)], "res://assets/props/ro/forest_giant_shroom.png", mp, Vector2(18.0, 10.0))

	_add_chest(inter, root, "ForestChestNE", &"ro_forest_chest_ne", Vector2(1312.0, 224.0), "res://resources/items/card_forest_shroom.tres", 1, "★ Mendapatkan Shroomling Card!")
	_add_chest(inter, root, "ForestChestSW", &"ro_forest_chest_sw", Vector2(208.0, 816.0), "res://resources/items/stamina_tonic.tres", 3, "Mendapatkan 3x Stamina Tonic!")
	_add_chest(inter, root, "ForestChestNW", &"ro_forest_chest_nw", Vector2(224.0, 160.0), "res://resources/items/book_frost_lance.tres", 1, "Mendapatkan Grimoire: Frost Lance!")
	for bi in range(4):
		var bpts: Array[Vector2] = [Vector2(608.0, 832.0), Vector2(1072.0, 640.0), Vector2(848.0, 224.0), Vector2(368.0, 448.0)]
		_add_breakable(inter, root, "ForestCrate_%d" % bi, &"crystal", bpts[bi], 24)

	# 16 Monsters + 1 Field MVP (Moonlight Fox!)
	var c_shroom := {"type": &"forest_shroom", "name": "Shroomling", "lv": 5, "elem": &"earth", "aggro": false, "hp": 92, "def": 3, "spd": 42.0, "dmg": 14, "exp": 76, "gold": 30, "loot": "res://resources/enemies/ro_forest_shroom_loot.tres", "sheet": "res://assets/enemies/ro/forest_shroom.png", "special": &"spore_spit", "special_cd": 3.4}
	var c_wolf := {"type": &"timber_wolf", "name": "Timber Wolf", "lv": 7, "elem": &"earth", "aggro": true, "pack": true, "hp": 115, "def": 4, "spd": 74.0, "dmg": 18, "exp": 98, "gold": 38, "loot": "res://resources/enemies/ro_timber_wolf_loot.tres", "sheet": "res://assets/enemies/ro/timber_wolf.png", "special": &"dash_charge", "special_cd": 3.6}
	var c_treant := {"type": &"moss_treant", "name": "Moss Treant", "lv": 8, "elem": &"earth", "aggro": true, "hp": 148, "def": 6, "spd": 46.0, "dmg": 21, "exp": 122, "gold": 46, "loot": "res://resources/enemies/ro_moss_treant_loot.tres", "sheet": "res://assets/enemies/ro/moss_treant.png", "col_r": 10.0, "hurt_r": 13.0}
	var c_grizzly := {"type": &"forest_grizzly", "name": "Forest Grizzly", "lv": 9, "elem": &"earth", "aggro": true, "hp": 175, "def": 7, "spd": 54.0, "dmg": 24, "exp": 144, "gold": 56, "loot": "res://resources/enemies/ro_forest_grizzly_loot.tres", "sheet": "res://assets/enemies/ro/forest_grizzly.png", "col_r": 11.0, "hurt_r": 14.0}
	var c_kitsune := {"type": &"kitsune_mvp", "name": "Moonlight Fox", "lv": 11, "elem": &"fire", "aggro": true, "mvp": true, "hp": 460, "def": 8, "spd": 68.0, "dmg": 28, "exp": 420, "gold": 280, "loot": "res://resources/enemies/ro_kitsune_mvp_loot.tres", "sheet": "res://assets/enemies/ro/kitsune_mvp.png", "special": &"fox_fire", "special_cd": 2.9, "col_r": 14.0, "hurt_r": 18.0, "hit_r": 18.0, "atk_r": 32.0}

	var shroom_pts: Array[Vector2] = [Vector2(560.0, 624.0), Vector2(368.0, 816.0), Vector2(1232.0, 320.0), Vector2(1344.0, 416.0), Vector2(1152.0, 672.0)]
	for i in range(shroom_pts.size()):
		_add_ro_monster(enemies, root, "Shroomling_%d" % (i + 1), shroom_pts[i], c_shroom)
	# Two tight Timber Wolf packs (pair distance ~50px <= 115px so Pack-Assist triggers reliably!)
	var wolf_pts: Array[Vector2] = [Vector2(496.0, 688.0), Vector2(544.0, 704.0), Vector2(960.0, 320.0), Vector2(1008.0, 336.0)]
	for i in range(wolf_pts.size()):
		_add_ro_monster(enemies, root, "TimberWolf_%d" % (i + 1), wolf_pts[i], c_wolf)
	var treant_pts: Array[Vector2] = [Vector2(272.0, 688.0), Vector2(848.0, 400.0), Vector2(1248.0, 640.0), Vector2(608.0, 208.0)]
	for i in range(treant_pts.size()):
		_add_ro_monster(enemies, root, "MossTreant_%d" % (i + 1), treant_pts[i], c_treant)
	var grizzly_pts: Array[Vector2] = [Vector2(768.0, 144.0), Vector2(1072.0, 176.0), Vector2(528.0, 384.0)]
	for i in range(grizzly_pts.size()):
		_add_ro_monster(enemies, root, "ForestGrizzly_%d" % (i + 1), grizzly_pts[i], c_grizzly)
	_add_ro_monster(enemies, root, "MoonlightFoxMVP", Vector2(336.0, 240.0), c_kitsune)

	_save_scene(root, "res://scenes/world/field_moonshade_forest.tscn")


# ==============================================================================
# MAP 3: SUNSCORCH RUINS (96x64, Lv.9-15 + Pharaoh Guardian MVP)
# ==============================================================================
func _build_sunscorch_ruins(ts: TileSet) -> void:
	var s := _create_field_shell(
		"FieldSunscorchRuins", "Sunscorch Ruins (Lv.9–15)", &"desert", &"combat_arena",
		Color(0.28, 0.20, 0.10, 1.0), ts, Vector2(120.0, 488.0)
	)
	var root: Node2D = s["root"]
	var ground: TileMapLayer = s["ground"]
	var inter: Node2D = s["inter"]
	var props: Node2D = s["props"]
	var enemies: Node2D = s["enemies"]
	var spawns: Node2D = s["spawns"]

	for y in range(H_TILES):
		for x in range(W_TILES):
			var is_west_gate := (x <= 1 and y >= 28 and y <= 33)
			var is_nw_gate := (y <= 1 and x >= 18 and x <= 23)
			var is_ne_pyramid_gate := (x >= W_TILES - 2 and y >= 14 and y <= 19)
			var is_oasis_bridge := (x >= 35 and x <= 39 and y >= 36 and y <= 47)
			var is_oasis_water := (x >= 31 and x <= 43 and y >= 37 and y <= 46 and not is_oasis_bridge)
			var is_oasis_shore := (x >= 29 and x <= 45 and y >= 35 and y <= 48 and not is_oasis_water and not is_oasis_bridge)

			if y <= 1 and not is_nw_gate:
				ground.set_cell(Vector2i(x, y), 0, T_CLIFF_TOP if y == 0 else T_CLIFF_FACE)
			elif y >= H_TILES - 2 or (x >= W_TILES - 2 and not is_ne_pyramid_gate) or (x <= 1 and not is_west_gate):
				ground.set_cell(Vector2i(x, y), 0, T_BORDER if ((x + y) % 2 == 0) else T_BLOCK)
			elif is_oasis_bridge:
				ground.set_cell(Vector2i(x, y), 0, T_BRIDGE)
			elif is_oasis_water:
				ground.set_cell(Vector2i(x, y), 0, T_WATER_A if ((x + y) % 2 == 0) else T_WATER_B)
			elif is_oasis_shore:
				ground.set_cell(Vector2i(x, y), 0, T_PLAZA)
			elif x >= 68 and x <= 88 and y >= 8 and y <= 24:
				ground.set_cell(Vector2i(x, y), 0, T_STONE)
			elif x >= 46 and x <= 58 and y >= 37 and y <= 47:
				ground.set_cell(Vector2i(x, y), 0, T_STONE if (x == 46 or x == 58 or y == 37 or y == 47) else T_ROAD_A)
			elif (
				(y >= 28 and y <= 33 and x <= 86)
				or (y >= 14 and y <= 19 and x >= 88)
				or (x >= 18 and x <= 23 and y <= 55)
				or (y >= 50 and y <= 55 and x >= 18 and x <= 82)
				or (x >= 76 and x <= 81 and y >= 22 and y <= 55)
			):
				ground.set_cell(Vector2i(x, y), 0, T_ROAD_A if ((x * 3 + y) % 3 != 0) else T_ROAD_B)
			else:
				var h: int = absi(x * 29 + y * 43)
				ground.set_cell(Vector2i(x, y), 0, T_ACCENT if h % 6 == 0 else (T_GND_A if h % 2 == 0 else T_GND_B))

	_add_portal(inter, root, "PortalToPlains", Vector2(56.0, 488.0), "res://scenes/world/field_greenwind_plains.tscn", &"from_ruins", "← Greenwind Plains (Lv.1–5)", Color(0.46, 0.94, 0.64))
	_add_portal(inter, root, "PortalToForest", Vector2(328.0, 56.0), "res://scenes/world/field_moonshade_forest.tscn", &"from_ruins", "↑ Moonshade Forest (Lv.5–10)", Color(0.42, 0.90, 0.78))
	_add_portal(inter, root, "PortalToPyramid", Vector2(1480.0, 264.0), "res://scenes/dungeon/ro_dungeon_pyramid_vault.tscn", &"from_ruins", "→ Sunscorch Pyramid (Lv.13–20)", Color(1.0, 0.84, 0.30))

	_add_spawns(spawns, root, [
		["default", Vector2(120.0, 488.0)],
		["from_plains", Vector2(120.0, 488.0)],
		["from_forest", Vector2(328.0, 120.0)],
		["from_pyramid", Vector2(1416.0, 264.0)],
		["kafra_outpost", Vector2(832.0, 720.0)],
	])

	_add_kafra_outpost(
		props, inter, root, &"npc_kafra_ruins", "Pos Kafra Oasis", &"quest_ro_ruins",
		Vector2(832.0, 672.0), "Papan Penjelajah Sunscorch Ruins",
		"SUNSCORCH RUINS (Lv.9–15)\n• Ember Scorpion berelemen API (lemah 1.5x terhadap Frost Lance / Es!).\n• Ruin Mummy & Pharaoh Guardian berelemen UNDEAD (lemah 1.5x terhadap Api & 1.35x terhadap Holy!).\n• Field MVP: Pharaoh Guardian menanti di Pelataran Piramida Timur-Laut — berpeluang menjatuhkan Sunblade Saber & Pharaoh Card!"
	)

	# Desert Palms, Obelisks & Sandstone Pillars
	for pp in [Vector2(472.0, 584.0), Vector2(696.0, 584.0), Vector2(472.0, 768.0), Vector2(704.0, 768.0)]:
		_add_prop(props, root, "OasisPalm_%d_%d" % [int(pp.x), int(pp.y)], "res://assets/props/ro/desert_palm.png", pp, Vector2(14.0, 10.0))
	for op in [Vector2(1120.0, 192.0), Vector2(1376.0, 320.0), Vector2(1120.0, 352.0)]:
		_add_prop(props, root, "Obelisk_%d_%d" % [int(op.x), int(op.y)], "res://assets/props/ro/desert_obelisk.png", op, Vector2(18.0, 12.0))
	for rp in [Vector2(992.0, 192.0), Vector2(992.0, 352.0), Vector2(1072.0, 720.0), Vector2(1264.0, 720.0)]:
		_add_prop(props, root, "Pillar_%d_%d" % [int(rp.x), int(rp.y)], "res://assets/props/ro/desert_pillar.png", rp, Vector2(16.0, 10.0))

	_add_chest(inter, root, "RuinsChestOasis", &"ro_ruins_chest_oasis", Vector2(544.0, 832.0), "res://resources/items/butterfly_wing.tres", 3, "Mendapatkan 3x Butterfly Wing!")
	_add_chest(inter, root, "RuinsChestSE", &"ro_ruins_chest_se", Vector2(1344.0, 832.0), "res://resources/items/card_ruin_mummy.tres", 1, "★ Mendapatkan Ruin Mummy Card!")
	_add_chest(inter, root, "RuinsChestPyramid", &"ro_ruins_chest_pyramid", Vector2(1376.0, 176.0), "res://resources/equipment/sunblade_saber.tres", 1, "★ Mendapatkan Sunblade Saber!")
	for bi in range(4):
		var bpts: Array[Vector2] = [Vector2(208.0, 624.0), Vector2(736.0, 224.0), Vector2(1104.0, 592.0), Vector2(1328.0, 560.0)]
		_add_breakable(inter, root, "RuinsUrn_%d" % bi, &"crystal", bpts[bi], 32)

	# 16 Monsters + 1 Field MVP (Pharaoh Guardian!)
	var c_strider := {"type": &"sand_strider", "name": "Sand Strider", "lv": 10, "elem": &"fire", "aggro": false, "hp": 165, "def": 6, "spd": 82.0, "dmg": 22, "exp": 155, "gold": 56, "loot": "res://resources/enemies/ro_sand_strider_loot.tres", "sheet": "res://assets/enemies/ro/sand_strider.png", "special": &"dash_charge", "special_cd": 3.2}
	var c_scorpion := {"type": &"ember_scorpion", "name": "Ember Scorpion", "lv": 11, "elem": &"fire", "aggro": true, "hp": 195, "def": 7, "spd": 64.0, "dmg": 25, "exp": 178, "gold": 68, "loot": "res://resources/enemies/ro_ember_scorpion_loot.tres", "sheet": "res://assets/enemies/ro/ember_scorpion.png"}
	var c_mummy := {"type": &"ruin_mummy", "name": "Ruin Mummy", "lv": 13, "elem": &"undead", "aggro": true, "hp": 235, "def": 8, "spd": 48.0, "dmg": 28, "exp": 215, "gold": 84, "loot": "res://resources/enemies/ro_ruin_mummy_loot.tres", "sheet": "res://assets/enemies/ro/ruin_mummy.png"}
	var c_golem := {"type": &"sand_golem", "name": "Sand Golem", "lv": 14, "elem": &"earth", "aggro": true, "hp": 280, "def": 11, "spd": 42.0, "dmg": 32, "exp": 245, "gold": 96, "loot": "res://resources/enemies/ro_sand_golem_loot.tres", "sheet": "res://assets/enemies/ro/sand_golem.png", "col_r": 11.0, "hurt_r": 14.0}
	var c_pharaoh := {"type": &"pharaoh_mvp", "name": "Pharaoh Guardian", "lv": 16, "elem": &"undead", "aggro": true, "mvp": true, "hp": 640, "def": 12, "spd": 58.0, "dmg": 36, "exp": 680, "gold": 460, "loot": "res://resources/enemies/ro_pharaoh_mvp_loot.tres", "sheet": "res://assets/enemies/ro/pharaoh_mvp.png", "special": &"sand_nova", "special_cd": 3.2, "col_r": 14.0, "hurt_r": 18.0, "hit_r": 18.0, "atk_r": 34.0}

	var strider_pts: Array[Vector2] = [Vector2(208.0, 320.0), Vector2(448.0, 224.0), Vector2(192.0, 752.0), Vector2(688.0, 848.0)]
	for i in range(strider_pts.size()):
		_add_ro_monster(enemies, root, "SandStrider_%d" % (i + 1), strider_pts[i], c_strider)
	var scorp_pts: Array[Vector2] = [Vector2(576.0, 192.0), Vector2(816.0, 272.0), Vector2(976.0, 624.0), Vector2(1120.0, 816.0), Vector2(368.0, 848.0)]
	for i in range(scorp_pts.size()):
		_add_ro_monster(enemies, root, "EmberScorpion_%d" % (i + 1), scorp_pts[i], c_scorpion)
	var mummy_pts: Array[Vector2] = [Vector2(928.0, 160.0), Vector2(1072.0, 448.0), Vector2(1296.0, 608.0), Vector2(1376.0, 432.0)]
	for i in range(mummy_pts.size()):
		_add_ro_monster(enemies, root, "RuinMummy_%d" % (i + 1), mummy_pts[i], c_mummy)
	var golem_pts: Array[Vector2] = [Vector2(1056.0, 272.0), Vector2(1216.0, 432.0), Vector2(1216.0, 784.0)]
	for i in range(golem_pts.size()):
		_add_ro_monster(enemies, root, "SandGolem_%d" % (i + 1), golem_pts[i], c_golem)
	_add_ro_monster(enemies, root, "PharaohGuardianMVP", Vector2(1248.0, 256.0), c_pharaoh)

	_save_scene(root, "res://scenes/world/field_sunscorch_ruins.tscn")
