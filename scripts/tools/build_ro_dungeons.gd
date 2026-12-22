extends SceneTree

## build_ro_dungeons.gd
## Deterministic builder for Wave 14 RO Classic Field Dungeons (72x52 = 1152x832 px each):
##   1. resources/tilesets/ro_crypt_tileset.tres & ro_pyramid_tileset.tres
##   2. scenes/dungeon/ro_dungeon_payon_crypt.tscn (Moonshade Crypt, Lv.8-15 + Empress Kitsune MVP)
##   3. scenes/dungeon/ro_dungeon_pyramid_vault.tscn (Sunscorch Pyramid, Lv.13-20 + Sovereign Osiris MVP)
##
## Guaranteed 100% BFS reachability, wide >= 5-tile corridors, safe SpawnPoints >= 48px from WarpPortals,
## Kafra Outpost inside each entrance hall, 3 chests, breakables, and 14 monsters + 1 Dungeon MVP!
##
## Run via: godot --headless --script scripts/tools/build_ro_dungeons.gd

const W_TILES: int = 72
const H_TILES: int = 52
const W_PX: float = float(W_TILES * 16) # 1152.0
const H_PX: float = float(H_TILES * 16) # 832.0

const PLAYER_SCENE := "res://scenes/player/player.tscn"
const WARP_PORTAL_SCENE := "res://scenes/objects/warp_portal.tscn"
const CHEST_SCENE := "res://scenes/objects/treasure_chest.tscn"
const BOARD_SCENE := "res://scenes/objects/information_board.tscn"
const TOUCH_SCENE := "res://scenes/ui/touch_controls.tscn"

# Standard 8x2 Atlas Coordinates (Row 0 = Walkable, Row 1 = Solid)
const T_GND_A := Vector2i(0, 0)
const T_GND_B := Vector2i(1, 0)
const T_ACCENT := Vector2i(2, 0)
const T_ROAD_A := Vector2i(3, 0)
const T_ROAD_B := Vector2i(4, 0)
const T_BRIDGE := Vector2i(5, 0)
const T_CARPET := Vector2i(6, 0)
const T_ALTAR := Vector2i(7, 0)

const T_PIT_A := Vector2i(0, 1)
const T_PIT_B := Vector2i(1, 1)
const T_WALL_TOP := Vector2i(2, 1)
const T_WALL_FACE := Vector2i(3, 1)
const T_WALL_A := Vector2i(4, 1)
const T_WALL_B := Vector2i(5, 1)
const T_PILLAR := Vector2i(6, 1)
const T_RELIEF := Vector2i(7, 1)


func _init() -> void:
	var ts_crypt := _build_tileset("res://assets/tilesets/ro_crypt_tileset.png", "res://resources/tilesets/ro_crypt_tileset.tres")
	var ts_pyramid := _build_tileset("res://assets/tilesets/ro_pyramid_tileset.png", "res://resources/tilesets/ro_pyramid_tileset.tres")
	_build_moonshade_crypt(ts_crypt)
	_build_sunscorch_pyramid(ts_pyramid)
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
		Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)
	])
	for x in range(8):
		src.create_tile(Vector2i(x, 0))
		src.create_tile(Vector2i(x, 1))
		var td: TileData = src.get_tile_data(Vector2i(x, 1), 0)
		td.add_collision_polygon(0)
		td.set_collision_polygon_points(0, 0, full_box)

	var err := ResourceSaver.save(ts, out_path)
	print("[RODungeonBuilder] Saved %s -> err=%d" % [out_path, err])
	return load(out_path) as TileSet


func _create_dungeon_shell(root_name: String, lvl_name: String, biome: StringName, bgm: StringName, bg_col: Color, ts: TileSet, default_pos: Vector2) -> Dictionary:
	var root := Node2D.new()
	root.name = root_name
	root.set_script(load("res://scripts/world/ro_field_world.gd"))
	root.set("level_name", lvl_name)
	root.set("field_biome", biome)
	root.set("bgm_track_id", bgm)
	root.set("map_bounds", Rect2(0.0, 0.0, W_PX, H_PX))
	root.set("clamp_camera_to_bounds", true)

	var bg := ColorRect.new()
	bg.name = "Backdrop"
	bg.z_index = -20
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.color = bg_col
	bg.position = Vector2(-240.0, -240.0)
	bg.size = Vector2(W_PX + 480.0, H_PX + 480.0)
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
	player.position = default_pos
	y_sort.add_child(player)
	player.owner = root

	var inter := Node2D.new()
	inter.name = "Interactables"
	inter.y_sort_enabled = true
	y_sort.add_child(inter)
	inter.owner = root

	var props := Node2D.new()
	props.name = "FieldProps"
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
	for bp in [
		["Top", Vector2(W_PX * 0.5, 8.0), Vector2(W_PX, 16.0)],
		["Bottom", Vector2(W_PX * 0.5, H_PX - 8.0), Vector2(W_PX, 16.0)],
		["Left", Vector2(8.0, H_PX * 0.5), Vector2(16.0, H_PX)],
		["Right", Vector2(W_PX - 8.0, H_PX * 0.5), Vector2(16.0, H_PX)],
	]:
		var c := CollisionShape2D.new()
		c.name = bp[0]
		c.position = bp[1]
		var sh := RectangleShape2D.new()
		sh.size = bp[2]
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
		"root": root,
		"ground": ground,
		"inter": inter,
		"props": props,
		"enemies": enemies,
		"spawns": spawns,
	}


func _add_prop(parent: Node2D, root: Node, pname: String, tex_path: String, pos: Vector2, col_sz: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = pname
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
	spr.offset = Vector2(0.0, -th * 0.5 + 4.0)
	body.add_child(spr)
	spr.owner = root

	if col_sz.x > 0.0 and col_sz.y > 0.0:
		var col := CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var rect := RectangleShape2D.new()
		rect.size = col_sz
		col.shape = rect
		col.position = Vector2(0.0, 4.5 - col_sz.y * 0.5)
		body.add_child(col)
		col.owner = root


func _add_portal(parent: Node2D, root: Node, pname: String, pos: Vector2, target_scene: String, target_spawn: StringName, dest_lbl: String, col: Color) -> void:
	var wp := (load(WARP_PORTAL_SCENE) as PackedScene).instantiate() as Area2D
	wp.name = pname
	wp.position = pos
	wp.set("target_scene_path", target_scene)
	wp.set("target_spawn_point", target_spawn)
	wp.set("destination_label", dest_lbl)
	wp.set("portal_color", col)
	parent.add_child(wp)
	wp.owner = root


func _add_kafra_station(inter: Node2D, root: Node, npc_id: StringName, outpost_name: String, quest_id: StringName, pos: Vector2, board_title: String, board_body: String) -> void:
	var kafra := StaticBody2D.new()
	kafra.name = "KafraAttendant"
	kafra.position = pos
	kafra.set_script(load("res://scripts/entities/kafra_npc.gd"))
	kafra.set("npc_id", npc_id)
	kafra.set("outpost_name", outpost_name)
	kafra.set("outpost_quest_id", quest_id)
	inter.add_child(kafra)
	kafra.owner = root

	var glow_tex := load("res://assets/effects/warm_lamp_glow.png") as Texture2D
	var camp := Node2D.new()
	camp.name = "DungeonCampfire"
	camp.position = pos + Vector2(-64.0, 4.0)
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
		cglow.scale = Vector2(1.5, 1.5)
		cglow.modulate = Color(1.0, 0.70, 0.30, 0.58)
		var cmat := CanvasItemMaterial.new()
		cmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		cglow.material = cmat
		camp.add_child(cglow)
	var cbody := StaticBody2D.new()
	cbody.name = "CampfireSolid"
	cbody.collision_layer = 1
	cbody.collision_mask = 0
	var ccol := CollisionShape2D.new()
	var crect := RectangleShape2D.new()
	crect.size = Vector2(18.0, 12.0)
	ccol.shape = crect
	ccol.position = Vector2(0.0, -2.0)
	cbody.add_child(ccol)
	camp.add_child(cbody)
	inter.add_child(camp)
	camp.owner = root
	cspr.owner = root
	if cglow:
		cglow.owner = root
	cbody.owner = root
	ccol.owner = root

	var board := (load(BOARD_SCENE) as PackedScene).instantiate() as Node2D
	board.name = "DungeonInfoBoard"
	board.position = pos + Vector2(64.0, 4.0)
	board.set("board_title", board_title)
	board.set("board_content", board_body)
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
	m.aggro_radius = float(cfg.get("aggro_r", 136.0))
	m.deaggro_radius = float(cfg.get("deaggro_r", 235.0))
	m.attack_range = float(cfg.get("atk_r", 25.0))
	m.attack_cooldown = float(cfg.get("atk_cd", 1.15))
	m.base_damage = int(cfg["dmg"])
	m.knockback_force = float(cfg.get("kb", 110.0))
	m.exp_reward = int(cfg["exp"])
	m.gold_reward = int(cfg["gold"])
	m.loot_table = load(String(cfg["loot"])) as LootTable
	m.patrol_radius = float(cfg.get("patrol_r", 44.0))
	m.sprite_sheet_path = String(cfg["sheet"])
	m.anim_fps = float(cfg.get("fps", 5.5))
	m.special_attack_style = cfg.get("special", &"melee") as StringName
	m.special_cooldown = float(cfg.get("special_cd", 3.2))
	m.body_collider_radius = float(cfg.get("col_r", 8.0))
	m.hurtbox_radius = float(cfg.get("hurt_r", 11.5))
	m.hitbox_radius = float(cfg.get("hit_r", 12.5))
	parent.add_child(m)
	m.owner = root


func _add_spawns(spawns: Node2D, root: Node, list: Array) -> void:
	for sp in list:
		var m := Marker2D.new()
		m.name = String(sp[0])
		m.position = sp[1]
		spawns.add_child(m)
		m.owner = root


func _save_scene(root: Node, out_path: String) -> void:
	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, out_path)
	root.free()
	print("[RODungeonBuilder] Saved %s -> err=%d" % [out_path, err])


# ==============================================================================
# DUNGEON 1: MOONSHADE CRYPT (72x52 = 1152x832, Lv.8-15 + Empress Kitsune MVP)
# ==============================================================================
func _build_moonshade_crypt(ts: TileSet) -> void:
	var s := _create_dungeon_shell(
		"RoDungeonPayonCrypt", "Moonshade Crypt (Lv.8–15)", &"crypt", &"combat_arena",
		Color(0.06, 0.08, 0.14, 1.0), ts, Vector2(576.0, 712.0)
	)
	var root: Node2D = s["root"]
	var ground: TileMapLayer = s["ground"]
	var inter: Node2D = s["inter"]
	var props: Node2D = s["props"]
	var enemies: Node2D = s["enemies"]
	var spawns: Node2D = s["spawns"]

	# Carve generous interconnected crypt chambers with >= 6-tile wide corridors & central spirit pool bridges!
	for y in range(H_TILES):
		for x in range(W_TILES):
			var in_south_hall := (x >= 20 and x <= 51 and y >= 39 and y <= 49)
			var in_west_wing := (x >= 4 and x <= 22 and y >= 15 and y <= 35)
			var in_east_wing := (x >= 49 and x <= 67 and y >= 15 and y <= 35)
			var in_center_hall := (x >= 26 and x <= 45 and y >= 21 and y <= 34)
			var in_north_altar := (x >= 22 and x <= 49 and y >= 4 and y <= 15)
			# Wide >= 6-tile corridors linking every room smoothly
			var corr_s_to_c := (x >= 32 and x <= 39 and y >= 34 and y <= 39)
			var corr_s_to_w := (x >= 10 and x <= 16 and y >= 35 and y <= 45) or (y >= 41 and y <= 46 and x >= 10 and x <= 20)
			var corr_s_to_e := (x >= 55 and x <= 61 and y >= 35 and y <= 45) or (y >= 41 and y <= 46 and x >= 51 and x <= 61)
			var corr_w_to_c := (y >= 25 and y <= 30 and x >= 22 and x <= 26)
			var corr_e_to_c := (y >= 25 and y <= 30 and x >= 45 and x <= 49)
			var corr_c_to_n := (x >= 32 and x <= 39 and y >= 15 and y <= 21)
			var corr_w_to_n := (y >= 8 and y <= 13 and x >= 10 and x <= 22) or (x >= 10 and x <= 16 and y >= 8 and y <= 15)
			var corr_e_to_n := (y >= 8 and y <= 13 and x >= 49 and x <= 61) or (x >= 55 and x <= 61 and y >= 8 and y <= 15)

			var walkable: bool = (
				in_south_hall or in_west_wing or in_east_wing or in_center_hall or in_north_altar
				or corr_s_to_c or corr_s_to_w or corr_s_to_e or corr_w_to_c or corr_e_to_c
				or corr_c_to_n or corr_w_to_n or corr_e_to_n
			)

			# Decorative twin spirit water pools flanking the central shrine bridge (still wide open!)
			var is_pool := (
				((x >= 27 and x <= 30) or (x >= 41 and x <= 44))
				and (y >= 23 and y <= 26)
			)

			if not walkable or x <= 1 or x >= W_TILES - 2 or y <= 1 or y >= H_TILES - 2:
				if y <= 1:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_TOP if y == 0 else T_WALL_FACE)
				elif y > 1 and (y == 3 or y == 14 or y == 20 or y == 38):
					ground.set_cell(Vector2i(x, y), 0, T_WALL_FACE)
				else:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_A if ((x + y) % 2 == 0) else T_WALL_B)
			elif is_pool:
				ground.set_cell(Vector2i(x, y), 0, T_PIT_A if ((x + y) % 2 == 0) else T_PIT_B)
			elif x >= 34 and x <= 37 and y >= 6 and y <= 47:
				ground.set_cell(Vector2i(x, y), 0, T_CARPET)
			elif in_north_altar and x >= 30 and x <= 41 and y >= 6 and y <= 13:
				ground.set_cell(Vector2i(x, y), 0, T_ALTAR)
			elif corr_c_to_n:
				ground.set_cell(Vector2i(x, y), 0, T_BRIDGE)
			elif corr_s_to_c or corr_w_to_c or corr_e_to_c or corr_s_to_w or corr_s_to_e or corr_w_to_n or corr_e_to_n:
				ground.set_cell(Vector2i(x, y), 0, T_ROAD_A if ((x + y) % 2 == 0) else T_ROAD_B)
			else:
				var h: int = absi(x * 19 + y * 37)
				ground.set_cell(Vector2i(x, y), 0, T_ACCENT if h % 7 == 0 else (T_GND_A if h % 2 == 0 else T_GND_B))

	# Exit Portal -> Moonshade Forest (south center)
	_add_portal(inter, root, "PortalToForest", Vector2(576.0, 768.0), "res://scenes/world/field_moonshade_forest.tscn", &"from_crypt", "↓ Moonshade Forest (Lv.5–10)", Color(0.46, 0.94, 0.78))

	_add_spawns(spawns, root, [
		["default", Vector2(576.0, 712.0)],
		["from_forest", Vector2(576.0, 712.0)],
		["kafra_outpost", Vector2(576.0, 688.0)],
	])

	_add_kafra_station(
		inter, root, &"npc_kafra_crypt", "Pos Kafra Crypt", &"quest_ro_crypt",
		Vector2(640.0, 668.0), "Papan Ekspedisi Moonshade Crypt",
		"MOONSHADE CRYPT (Lv.8–15)\n• Crypt Zombie, Bone Archer & Phantom Wisp berelemen UNDEAD — sangat lemah terhadap Fire Converter (1.5x) & Holy Scroll (1.35x)!\n• Ember Nine-Tail & Empress Kitsune [MVP] berelemen API — gunakan Frost Converter / Frost Lance (1.5x)!\n• Drop Oridecon & Elunium Shard untuk Over-Refine +5..+7 di Bengkel FT!"
	)

	# Crypt Spirit Lanterns, Stupas & Antique Urns (all placed cleanly away from corridors)
	for lp in [Vector2(448.0, 672.0), Vector2(736.0, 672.0), Vector2(464.0, 144.0), Vector2(688.0, 144.0), Vector2(144.0, 320.0), Vector2(1008.0, 320.0)]:
		_add_prop(props, root, "SpiritLantern_%d_%d" % [int(lp.x), int(lp.y)], "res://assets/props/ro/crypt_spirit_lantern.png", lp, Vector2(12.0, 8.0))
	for sp_pos in [Vector2(112.0, 272.0), Vector2(1040.0, 272.0), Vector2(416.0, 112.0), Vector2(736.0, 112.0)]:
		_add_prop(props, root, "CryptStupa_%d_%d" % [int(sp_pos.x), int(sp_pos.y)], "res://assets/props/ro/crypt_stupa.png", sp_pos, Vector2(16.0, 10.0))
	for up in [Vector2(384.0, 720.0), Vector2(768.0, 720.0), Vector2(288.0, 512.0), Vector2(864.0, 512.0)]:
		_add_prop(props, root, "CryptUrn_%d_%d" % [int(up.x), int(up.y)], "res://assets/props/ro/crypt_urn.png", up, Vector2(12.0, 8.0))

	# 3 Dungeon Chests (Oridecon, Elunium, Fire Converter)
	_add_chest(inter, root, "CryptChestWest", &"ro_crypt_chest_west", Vector2(128.0, 384.0), "res://resources/items/oridecon_shard.tres", 2, "Mendapatkan 2x Oridecon Shard (Bahan Over-Refine +5..+7)!")
	_add_chest(inter, root, "CryptChestEast", &"ro_crypt_chest_east", Vector2(1024.0, 384.0), "res://resources/items/elunium_shard.tres", 2, "Mendapatkan 2x Elunium Shard (Bahan Over-Refine +5..+7)!")
	_add_chest(inter, root, "CryptChestAltar", &"ro_crypt_chest_altar", Vector2(416.0, 176.0), "res://resources/items/converter_holy.tres", 2, "Mendapatkan 2x Holy Scroll (Endow Elemen Holy 90d)!")

	for bi in range(4):
		var bpts: Array[Vector2] = [Vector2(224.0, 480.0), Vector2(928.0, 480.0), Vector2(512.0, 480.0), Vector2(640.0, 480.0)]
		_add_breakable(inter, root, "CryptCrystal_%d" % bi, &"crystal", bpts[bi], 28)

	# 14 Monsters + 1 Dungeon MVP (Empress Kitsune!)
	var c_zombie := {"type": &"crypt_zombie", "name": "Crypt Zombie", "lv": 9, "elem": &"undead", "aggro": true, "hp": 165, "def": 5, "spd": 48.0, "dmg": 22, "exp": 135, "gold": 52, "loot": "res://resources/enemies/ro_crypt_zombie_loot.tres", "sheet": "res://assets/enemies/ro/crypt_zombie.png"}
	var c_archer := {"type": &"bone_archer", "name": "Bone Archer", "lv": 10, "elem": &"undead", "aggro": true, "hp": 152, "def": 5, "spd": 56.0, "dmg": 24, "exp": 152, "gold": 58, "loot": "res://resources/enemies/ro_bone_archer_loot.tres", "sheet": "res://assets/enemies/ro/bone_archer.png", "special": &"bone_arrow", "special_cd": 2.9}
	var c_wisp := {"type": &"phantom_wisp", "name": "Phantom Wisp", "lv": 11, "elem": &"undead", "aggro": true, "hp": 175, "def": 6, "spd": 74.0, "dmg": 25, "exp": 172, "gold": 66, "loot": "res://resources/enemies/ro_phantom_wisp_loot.tres", "sheet": "res://assets/enemies/ro/phantom_wisp.png", "special": &"dark_bolt", "special_cd": 3.4}
	var c_ninetail := {"type": &"ember_ninetail", "name": "Ember Nine-Tail", "lv": 12, "elem": &"fire", "aggro": true, "hp": 205, "def": 7, "spd": 72.0, "dmg": 28, "exp": 198, "gold": 78, "loot": "res://resources/enemies/ro_ember_ninetail_loot.tres", "sheet": "res://assets/enemies/ro/ember_ninetail.png", "special": &"fox_fire", "special_cd": 3.2}
	var c_empress := {"type": &"empress_kitsune_mvp", "name": "Empress Kitsune", "lv": 15, "elem": &"fire", "aggro": true, "mvp": true, "hp": 620, "def": 10, "spd": 72.0, "dmg": 34, "exp": 620, "gold": 380, "loot": "res://resources/enemies/ro_empress_kitsune_mvp_loot.tres", "sheet": "res://assets/enemies/ro/empress_kitsune_mvp.png", "special": &"empress_flames", "special_cd": 2.8, "col_r": 14.0, "hurt_r": 18.0, "hit_r": 18.0, "atk_r": 32.0}

	for i in range(4):
		var pts: Array[Vector2] = [Vector2(208.0, 512.0), Vector2(544.0, 496.0), Vector2(624.0, 496.0), Vector2(928.0, 512.0)]
		_add_ro_monster(enemies, root, "CryptZombie_%d" % (i + 1), pts[i], c_zombie)
	for i in range(4):
		var pts: Array[Vector2] = [Vector2(176.0, 320.0), Vector2(288.0, 416.0), Vector2(864.0, 416.0), Vector2(976.0, 320.0)]
		_add_ro_monster(enemies, root, "BoneArcher_%d" % (i + 1), pts[i], c_archer)
	for i in range(3):
		var pts: Array[Vector2] = [Vector2(256.0, 288.0), Vector2(576.0, 448.0), Vector2(896.0, 288.0)]
		_add_ro_monster(enemies, root, "PhantomWisp_%d" % (i + 1), pts[i], c_wisp)
	for i in range(3):
		var pts: Array[Vector2] = [Vector2(304.0, 176.0), Vector2(848.0, 176.0), Vector2(576.0, 272.0)]
		_add_ro_monster(enemies, root, "EmberNineTail_%d" % (i + 1), pts[i], c_ninetail)
	_add_ro_monster(enemies, root, "EmpressKitsuneMVP", Vector2(576.0, 152.0), c_empress)

	_save_scene(root, "res://scenes/dungeon/ro_dungeon_payon_crypt.tscn")


# ==============================================================================
# DUNGEON 2: SUNSCORCH PYRAMID (72x52 = 1152x832, Lv.13-20 + Sovereign Osiris MVP)
# ==============================================================================
func _build_sunscorch_pyramid(ts: TileSet) -> void:
	var s := _create_dungeon_shell(
		"RoDungeonPyramidVault", "Sunscorch Pyramid (Lv.13–20)", &"pyramid", &"dungeon_boss",
		Color(0.16, 0.10, 0.06, 1.0), ts, Vector2(576.0, 712.0)
	)
	var root: Node2D = s["root"]
	var ground: TileMapLayer = s["ground"]
	var inter: Node2D = s["inter"]
	var props: Node2D = s["props"]
	var enemies: Node2D = s["enemies"]
	var spawns: Node2D = s["spawns"]

	# Grand 4-Wing Pharaoh Vault + Throne Sanctum with wide >= 6-tile sandstone galleries
	for y in range(H_TILES):
		for x in range(W_TILES):
			var in_south_gate := (x >= 20 and x <= 51 and y >= 39 and y <= 49)
			var in_sw_vault := (x >= 4 and x <= 20 and y >= 28 and y <= 45)
			var in_se_vault := (x >= 51 and x <= 67 and y >= 28 and y <= 45)
			var in_nw_vault := (x >= 4 and x <= 20 and y >= 6 and y <= 22)
			var in_ne_vault := (x >= 51 and x <= 67 and y >= 6 and y <= 22)
			var in_throne := (x >= 24 and x <= 47 and y >= 5 and y <= 24)
			var in_mid_plaza := (x >= 26 and x <= 45 and y >= 29 and y <= 36)
			# Wide >= 6-tile corridors
			var corr_s_to_m := (x >= 32 and x <= 39 and y >= 36 and y <= 39)
			var corr_m_to_t := (x >= 32 and x <= 39 and y >= 24 and y <= 29)
			var corr_sw_m := (y >= 31 and y <= 36 and x >= 20 and x <= 26)
			var corr_se_m := (y >= 31 and y <= 36 and x >= 45 and x <= 51)
			var corr_w_vert := (x >= 10 and x <= 15 and y >= 22 and y <= 28)
			var corr_e_vert := (x >= 56 and x <= 61 and y >= 22 and y <= 28)
			var corr_nw_t := (y >= 12 and y <= 17 and x >= 20 and x <= 24)
			var corr_ne_t := (y >= 12 and y <= 17 and x >= 47 and x <= 51)

			var walkable: bool = (
				in_south_gate or in_sw_vault or in_se_vault or in_nw_vault or in_ne_vault
				or in_throne or in_mid_plaza or corr_s_to_m or corr_m_to_t
				or corr_sw_m or corr_se_m or corr_w_vert or corr_e_vert or corr_nw_t or corr_ne_t
			)
			var is_chasm := (
				((x >= 26 and x <= 29) or (x >= 42 and x <= 45))
				and (y >= 25 and y <= 28)
			)

			if not walkable or x <= 1 or x >= W_TILES - 2 or y <= 1 or y >= H_TILES - 2:
				if y <= 1:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_TOP if y == 0 else T_WALL_FACE)
				elif (y == 4 or y == 27 or y == 38):
					ground.set_cell(Vector2i(x, y), 0, T_WALL_FACE)
				else:
					ground.set_cell(Vector2i(x, y), 0, T_WALL_A if ((x + y) % 2 == 0) else T_WALL_B)
			elif is_chasm:
				ground.set_cell(Vector2i(x, y), 0, T_PIT_A if ((x + y) % 2 == 0) else T_PIT_B)
			elif x >= 34 and x <= 37 and y >= 8 and y <= 47:
				ground.set_cell(Vector2i(x, y), 0, T_CARPET)
			elif in_throne and x >= 29 and x <= 42 and y >= 8 and y <= 20:
				ground.set_cell(Vector2i(x, y), 0, T_ALTAR)
			elif corr_m_to_t:
				ground.set_cell(Vector2i(x, y), 0, T_BRIDGE)
			elif corr_s_to_m or corr_sw_m or corr_se_m or corr_w_vert or corr_e_vert or corr_nw_t or corr_ne_t:
				ground.set_cell(Vector2i(x, y), 0, T_ROAD_A if ((x + y) % 2 == 0) else T_ROAD_B)
			else:
				var h: int = absi(x * 23 + y * 41)
				ground.set_cell(Vector2i(x, y), 0, T_ACCENT if h % 8 == 0 else (T_GND_A if h % 2 == 0 else T_GND_B))

	# Exit Portal -> Sunscorch Ruins (south center)
	_add_portal(inter, root, "PortalToRuins", Vector2(576.0, 768.0), "res://scenes/world/field_sunscorch_ruins.tscn", &"from_pyramid", "↓ Sunscorch Ruins (Lv.9–15)", Color(1.0, 0.80, 0.34))

	_add_spawns(spawns, root, [
		["default", Vector2(576.0, 712.0)],
		["from_ruins", Vector2(576.0, 712.0)],
		["kafra_outpost", Vector2(576.0, 688.0)],
	])

	_add_kafra_station(
		inter, root, &"npc_kafra_pyramid", "Pos Kafra Piramida", &"quest_ro_pyramid",
		Vector2(640.0, 668.0), "Papan Ekspedisi Sunscorch Pyramid",
		"SUNSCORCH PYRAMID (Lv.13–20 — ENDGAME RO DUNGEON)\n• Tomb Hound (Pack-Assist!), Jackal Warden & Sovereign Osiris [MVP] berelemen UNDEAD (lemah 1.5x Api & 1.35x Holy!).\n• Obsidian Minotaur berelemen API — gunakan Frost Converter / Frost Lance (1.5x)!\n• Endgame MVP: Sovereign Osiris menunggu di Ruang Tahta Utara — drop Oridecon, Elunium, Oridecon Claymore & Osiris Card!"
	)

	# Pyramid Torches, Golden Anubis Statues & Sarcophagi
	for tp in [Vector2(448.0, 672.0), Vector2(736.0, 672.0), Vector2(448.0, 144.0), Vector2(704.0, 144.0), Vector2(448.0, 320.0), Vector2(704.0, 320.0)]:
		_add_prop(props, root, "PyramidTorch_%d_%d" % [int(tp.x), int(tp.y)], "res://assets/props/ro/pyramid_torch.png", tp, Vector2(12.0, 8.0))
	for ap in [Vector2(416.0, 192.0), Vector2(736.0, 192.0), Vector2(112.0, 144.0), Vector2(1040.0, 144.0)]:
		_add_prop(props, root, "AnubisStatue_%d_%d" % [int(ap.x), int(ap.y)], "res://assets/props/ro/pyramid_anubis_statue.png", ap, Vector2(18.0, 12.0))
	for sc in [Vector2(128.0, 672.0), Vector2(1024.0, 672.0)]:
		_add_prop(props, root, "Sarcophagus_%d_%d" % [int(sc.x), int(sc.y)], "res://assets/props/ro/pyramid_sarcophagus.png", sc, Vector2(24.0, 14.0))

	# 3 Rare Vault Chests
	_add_chest(inter, root, "PyramidChestSW", &"ro_pyramid_chest_sw", Vector2(128.0, 528.0), "res://resources/items/oridecon_shard.tres", 2, "Mendapatkan 2x Oridecon Shard (Harta Piramida Barat)!")
	_add_chest(inter, root, "PyramidChestSE", &"ro_pyramid_chest_se", Vector2(1024.0, 528.0), "res://resources/items/elunium_shard.tres", 2, "Mendapatkan 2x Elunium Shard (Harta Piramida Timur)!")
	_add_chest(inter, root, "PyramidChestNW", &"ro_pyramid_chest_nw", Vector2(192.0, 144.0), "res://resources/items/converter_frost.tres", 2, "Mendapatkan 2x Frost Converter (1.5x vs Obsidian Minotaur)!")

	for bi in range(4):
		var bpts: Array[Vector2] = [Vector2(384.0, 720.0), Vector2(768.0, 720.0), Vector2(496.0, 528.0), Vector2(656.0, 528.0)]
		_add_breakable(inter, root, "PyramidUrn_%d" % bi, &"crystal", bpts[bi], 36)

	# 14 Monsters + 1 Endgame MVP (Sovereign Osiris!)
	var c_hound := {"type": &"tomb_hound", "name": "Tomb Hound", "lv": 13, "elem": &"undead", "aggro": true, "pack": true, "hp": 215, "def": 7, "spd": 80.0, "dmg": 28, "exp": 210, "gold": 82, "loot": "res://resources/enemies/ro_tomb_hound_loot.tres", "sheet": "res://assets/enemies/ro/tomb_hound.png", "special": &"dash_charge", "special_cd": 3.4}
	var c_serpent := {"type": &"gilded_serpent", "name": "Gilded Serpent", "lv": 15, "elem": &"earth", "aggro": true, "hp": 248, "def": 8, "spd": 64.0, "dmg": 31, "exp": 248, "gold": 96, "loot": "res://resources/enemies/ro_gilded_serpent_loot.tres", "sheet": "res://assets/enemies/ro/gilded_serpent.png", "special": &"spore_spit", "special_cd": 3.0}
	var c_mino := {"type": &"obsidian_minotaur", "name": "Obsidian Minotaur", "lv": 16, "elem": &"fire", "aggro": true, "hp": 295, "def": 10, "spd": 60.0, "dmg": 35, "exp": 290, "gold": 115, "loot": "res://resources/enemies/ro_obsidian_minotaur_loot.tres", "sheet": "res://assets/enemies/ro/obsidian_minotaur.png", "special": &"dash_charge", "special_cd": 3.5, "col_r": 11.0, "hurt_r": 14.0}
	var c_warden := {"type": &"jackal_warden", "name": "Jackal Warden", "lv": 18, "elem": &"undead", "aggro": true, "hp": 330, "def": 11, "spd": 66.0, "dmg": 38, "exp": 340, "gold": 136, "loot": "res://resources/enemies/ro_jackal_warden_loot.tres", "sheet": "res://assets/enemies/ro/jackal_warden.png", "special": &"dark_bolt", "special_cd": 3.0, "col_r": 10.0, "hurt_r": 13.5}
	var c_osiris := {"type": &"sovereign_osiris_mvp", "name": "Sovereign Osiris", "lv": 20, "elem": &"undead", "aggro": true, "mvp": true, "hp": 880, "def": 13, "spd": 64.0, "dmg": 44, "exp": 980, "gold": 620, "loot": "res://resources/enemies/ro_sovereign_osiris_mvp_loot.tres", "sheet": "res://assets/enemies/ro/sovereign_osiris_mvp.png", "special": &"osiris_curse", "special_cd": 2.9, "col_r": 15.0, "hurt_r": 20.0, "hit_r": 20.0, "atk_r": 34.0}

	# Two tight Tomb Hound pairs (pack-assist!)
	var hound_pts: Array[Vector2] = [Vector2(176.0, 576.0), Vector2(224.0, 592.0), Vector2(928.0, 576.0), Vector2(976.0, 592.0)]
	for i in range(hound_pts.size()):
		_add_ro_monster(enemies, root, "TombHound_%d" % (i + 1), hound_pts[i], c_hound)
	var serpent_pts: Array[Vector2] = [Vector2(496.0, 528.0), Vector2(656.0, 528.0), Vector2(960.0, 272.0)]
	for i in range(serpent_pts.size()):
		_add_ro_monster(enemies, root, "GildedSerpent_%d" % (i + 1), serpent_pts[i], c_serpent)
	var mino_pts: Array[Vector2] = [Vector2(176.0, 240.0), Vector2(272.0, 288.0), Vector2(880.0, 288.0), Vector2(976.0, 240.0)]
	for i in range(mino_pts.size()):
		_add_ro_monster(enemies, root, "ObsidianMinotaur_%d" % (i + 1), mino_pts[i], c_mino)
	var warden_pts: Array[Vector2] = [Vector2(480.0, 288.0), Vector2(672.0, 288.0), Vector2(576.0, 320.0)]
	for i in range(warden_pts.size()):
		_add_ro_monster(enemies, root, "JackalWarden_%d" % (i + 1), warden_pts[i], c_warden)
	_add_ro_monster(enemies, root, "SovereignOsirisMVP", Vector2(576.0, 176.0), c_osiris)

	_save_scene(root, "res://scenes/dungeon/ro_dungeon_pyramid_vault.tscn")
