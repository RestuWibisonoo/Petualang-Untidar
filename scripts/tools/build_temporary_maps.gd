extends SceneTree

## build_temporary_maps.gd
## Populates rich, playable, regression-safe temporary tile layouts & campus props
## across outdoor_test.tscn, building_test.tscn, combat_arena.tscn, and dungeon_room.tscn.
## Preserves all existing interactive nodes, spawn points, boundaries, and test coordinates.

const TILESET_PATH := "res://resources/tilesets/world_tileset.tres"
const ARENA_DUNGEON_TILESET_TEX := "res://assets/tilesets/arena_dungeon_tileset.png"
const ARENA_DUNGEON_TILESET_PATH := "res://resources/tilesets/arena_dungeon_tileset.tres"
const TREE_SCENE_PATH := "res://scenes/objects/tree.tscn"

# Atlas coordinates in world_tileset.tres (source_id = 0)
const T_GRASS := Vector2i(0, 0)
const T_FLOWER_GRASS := Vector2i(1, 0)
const T_COBBLE := Vector2i(2, 0)
const T_WALL := Vector2i(3, 0)
const T_ROOF := Vector2i(4, 0)
const T_ROOF_RIDGE := Vector2i(5, 0)
const T_WINDOW_WALL := Vector2i(6, 0)
const T_HEDGE := Vector2i(7, 0)

const T_INDOOR := Vector2i(0, 1)
const T_DUNGEON_FLOOR := Vector2i(1, 1)
const T_DUNGEON_MOSS := Vector2i(2, 1)
const T_DUNGEON_WALL := Vector2i(3, 1)
const T_WOOD_DECK := Vector2i(4, 1)
const T_WATER := Vector2i(5, 1)
const T_CARPET := Vector2i(6, 1)
const T_STEPS := Vector2i(7, 1)

const T_FLOWERBED := Vector2i(0, 2)
const T_PLAZA_GOLD := Vector2i(1, 2)
const T_PILLAR_TOP := Vector2i(2, 2)
const T_PILLAR_BASE := Vector2i(3, 2)
const T_BOOKSHELF := Vector2i(4, 2)
const T_DESK := Vector2i(5, 2)
const T_TORCH_WALL := Vector2i(6, 2)
const T_ARCANE_RUNE := Vector2i(7, 2)


func _init() -> void:
	var ad_ts := _ensure_arena_dungeon_tileset()
	_build_outdoor_campus()
	_build_gkb_indoor()
	_build_combat_arena(ad_ts)
	_build_dungeon_boss_room(ad_ts)
	print("[MapBuilder] All 4 playable maps updated successfully.")
	quit(0)


func _ensure_arena_dungeon_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var src := TileSetAtlasSource.new()
	src.texture = load(ARENA_DUNGEON_TILESET_TEX) as Texture2D
	src.texture_region_size = Vector2i(16, 16)
	ts.add_source(src, 0)

	var full_box := PackedVector2Array([
		Vector2(-8.0, -8.0), Vector2(8.0, -8.0),
		Vector2(8.0, 8.0), Vector2(-8.0, 8.0),
	])
	var solid_wall_tiles: Array[Vector2i] = [
		Vector2i(6, 0), Vector2i(7, 0), # Arena battlement & torch wall
		Vector2i(6, 1), Vector2i(7, 1), # Obsidian crypt & sconce wall
		Vector2i(2, 2), Vector2i(3, 2), # South wall caps (Arena & Dungeon)
	]

	for ty in range(3):
		for tx in range(8):
			if ty == 2 and tx >= 4:
				continue
			var coord := Vector2i(tx, ty)
			src.create_tile(coord)
			if solid_wall_tiles.has(coord):
				var td: TileData = src.get_tile_data(coord, 0)
				if td:
					td.add_collision_polygon(0)
					td.set_collision_polygon_points(0, 0, full_box)

	ResourceSaver.save(ts, ARENA_DUNGEON_TILESET_PATH)
	return load(ARENA_DUNGEON_TILESET_PATH) as TileSet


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


func _add_brazier_with_glow(parent: Node2D, scene_root: Node, prop_name: String, tex_path: String, pos: Vector2, glow_color: Color) -> void:
	var b_tex := load(tex_path) as Texture2D
	var orig_off_y: float = -14.0
	var pivot_shift: float = 10.0 - (orig_off_y + _measure_solid_bot_from_center(b_tex))

	var holder := StaticBody2D.new()
	holder.name = prop_name
	holder.position = Vector2(pos.x, pos.y - pivot_shift)
	holder.y_sort_enabled = true
	holder.collision_layer = 1
	holder.collision_mask = 0
	parent.add_child(holder)
	holder.owner = scene_root

	var spr := Sprite2D.new()
	spr.name = "Sprite2D"
	spr.texture = b_tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.offset = Vector2(0.0, orig_off_y + pivot_shift)
	holder.add_child(spr)
	spr.owner = scene_root

	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var rect := RectangleShape2D.new()
	rect.size = Vector2(16.0, 12.0)
	col.shape = rect
	col.position = Vector2(0.0, 4.5 - 6.0)
	holder.add_child(col)
	col.owner = scene_root

	if ResourceLoader.exists("res://assets/effects/warm_lamp_glow.png"):
		var glow := Sprite2D.new()
		glow.name = "Glow"
		glow.texture = load("res://assets/effects/warm_lamp_glow.png") as Texture2D
		glow.position = Vector2(0.0, -22.0 + pivot_shift)
		glow.scale = Vector2(1.45, 1.45)
		glow.modulate = glow_color
		glow.z_index = 4
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = mat
		holder.add_child(glow)
		glow.owner = scene_root


func _set_owner_recursive(node: Node, new_owner: Node) -> void:
	for child in node.get_children():
		child.owner = new_owner
		if child.scene_file_path.is_empty():
			_set_owner_recursive(child, new_owner)


func _add_prop_sprite(parent: Node2D, scene_root: Node, prop_name: String, tex_path: String, pos: Vector2, offset_y: float = 0.0, col_size: Vector2 = Vector2.ZERO, _col_offset_y: float = -4.0) -> void:
	if col_size.x > 0.0 and col_size.y > 0.0:
		var prop_tex := load(tex_path) as Texture2D
		var pivot_shift: float = 10.0 - (offset_y + _measure_solid_bot_from_center(prop_tex))
		var body := StaticBody2D.new()
		body.name = prop_name
		body.position = Vector2(pos.x, pos.y - pivot_shift)
		body.y_sort_enabled = true
		body.collision_layer = 1
		body.collision_mask = 0
		parent.add_child(body)
		body.owner = scene_root
		var spr := Sprite2D.new()
		spr.name = "Sprite2D"
		spr.texture = prop_tex
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.offset = Vector2(0.0, offset_y + pivot_shift)
		if prop_tex and prop_tex.get_height() >= 56:
			body.add_to_group(&"occluder", true)
		body.add_child(spr)
		spr.owner = scene_root
		var col := CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var rect := RectangleShape2D.new()
		rect.size = col_size
		col.shape = rect
		col.position = Vector2(0.0, 4.5 - col_size.y * 0.5)
		body.add_child(col)
		col.owner = scene_root
		return
	var spr := Sprite2D.new()
	spr.name = prop_name
	spr.texture = load(tex_path) as Texture2D
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.position = pos
	spr.offset = Vector2(0.0, offset_y)
	spr.y_sort_enabled = true
	parent.add_child(spr)
	spr.owner = scene_root


func _build_outdoor_campus() -> void:
	var path := "res://scenes/world/outdoor_test.tscn"
	var packed: PackedScene = load(path)
	var root := packed.instantiate()
	root.set("level_name", "Kampus Untidar - Alun-Alun Utama")

	var ground: TileMapLayer = root.get_node("GroundLayer") as TileMapLayer
	var wall_deco: TileMapLayer = root.get_node("WallDecorationLayer") as TileMapLayer
	var solid: TileMapLayer = root.get_node("YSortEntities/SolidObjectsLayer") as TileMapLayer
	var overhead: TileMapLayer = root.get_node("OverheadLayer") as TileMapLayer
	var y_sort: Node2D = root.get_node("YSortEntities") as Node2D

	ground.clear()
	wall_deco.clear()
	solid.clear()
	overhead.clear()

	# 1. Lush campus grass & deterministic wildflowers (-21..20, -15..15)
	for y in range(-15, 16):
		for x in range(-21, 21):
			var is_flower: bool = ((x * 7 + y * 13) % 9 == 0)
			ground.set_cell(Vector2i(x, y), 0, T_FLOWER_GRASS if is_flower else T_GRASS)

	# 2. Central Alun-Alun Cobblestone Plaza (-3..3, -2..4)
	for y in range(-2, 5):
		for x in range(-3, 4):
			ground.set_cell(Vector2i(x, y), 0, T_COBBLE)
	# Gold-inlaid Untidar centerpiece (-1..1, 0..2)
	for y in range(0, 3):
		for x in range(-1, 2):
			ground.set_cell(Vector2i(x, y), 0, T_PLAZA_GOLD)

	# 3. North Boulevard to GKB (-1..1, -7..-2) + Stone Steps at y = -7
	for y in range(-6, -2):
		for x in range(-1, 2):
			ground.set_cell(Vector2i(x, y), 0, T_COBBLE)
	for x in range(-1, 2):
		ground.set_cell(Vector2i(x, -7), 0, T_STEPS)

	# 4. South Boulevard to Welcome Monument (-1..1, 5..14)
	for y in range(5, 15):
		for x in range(-1, 2):
			ground.set_cell(Vector2i(x, y), 0, T_COBBLE)
	# South plaza widening around monument
	for y in range(10, 14):
		for x in range(-3, 4):
			ground.set_cell(Vector2i(x, y), 0, T_COBBLE)

	# 5. West Walkway to Combat Arena (-13..-4, 2..3) + Wooden Porch around ArenaDoor (-180, 40)
	for y in range(2, 4):
		for x in range(-13, -3):
			ground.set_cell(Vector2i(x, y), 0, T_COBBLE)
	for y in range(1, 5):
		for x in range(-13, -10):
			ground.set_cell(Vector2i(x, y), 0, T_WOOD_DECK)

	# 6. East Walkway to Dungeon Gate (4..13, 2..3) transitioning to mossy dungeon stone near DungeonDoor (180, 40)
	for y in range(2, 4):
		for x in range(4, 10):
			ground.set_cell(Vector2i(x, y), 0, T_COBBLE)
	for y in range(1, 5):
		for x in range(10, 14):
			var t := T_DUNGEON_MOSS if ((x + y) % 2 == 0) else T_DUNGEON_FLOOR
			ground.set_cell(Vector2i(x, y), 0, t)

	# 7. Decorative Flowerbeds on WallDecorationLayer (walkable visual beds)
	for x in [-6, -5, -4, 4, 5, 6]:
		wall_deco.set_cell(Vector2i(x, -6), 0, T_FLOWERBED)
	for x in [-6, -5, 5, 6]:
		wall_deco.set_cell(Vector2i(x, 8), 0, T_FLOWERBED)

	# 8. Gedung Kuliah Bersama (GKB) Architectural Facade on SolidObjectsLayer
	# Preserves solid collision along y = -8 (x = -12..-2 and 2..12) for Phase 3 wall test at (80, -80)!
	for x in range(-12, 13):
		# Roof ridge (y = -11) & Navy shingles (y = -10..-9)
		solid.set_cell(Vector2i(x, -11), 0, T_ROOF_RIDGE)
		solid.set_cell(Vector2i(x, -10), 0, T_ROOF)
		solid.set_cell(Vector2i(x, -9), 0, T_ROOF)
		# Wall row (y = -8) with doorway gap at x = -1..1
		if x >= -1 and x <= 1:
			continue
		if x == -2 or x == 2:
			solid.set_cell(Vector2i(x, -8), 0, T_PILLAR_BASE)
			overhead.set_cell(Vector2i(x, -9), 0, T_PILLAR_TOP)
		elif abs(x) % 3 == 1:
			solid.set_cell(Vector2i(x, -8), 0, T_WINDOW_WALL)
		else:
			solid.set_cell(Vector2i(x, -8), 0, T_WALL)

	# 9. Ornamental Campus Pond on East Lawn (x = 13..16, y = -5..-3) — safely away from (115,-45) test spot!
	for y in range(-5, -2):
		for x in range(13, 17):
			solid.set_cell(Vector2i(x, y), 0, T_WATER)

	# 10. Trimmed Southern Campus Hedge Border (y = 14, leaving entrance gap & keeping NW corner clear)
	for x in range(-17, -4):
		solid.set_cell(Vector2i(x, 14), 0, T_HEDGE)
	for x in range(5, 18):
		solid.set_cell(Vector2i(x, 14), 0, T_HEDGE)

	# 11. Campus Props container (idempotent rebuild)
	var old_props := y_sort.get_node_or_null("CampusProps")
	if old_props:
		old_props.get_parent().remove_child(old_props)
		old_props.free()

	var props := Node2D.new()
	props.name = "CampusProps"
	props.y_sort_enabled = true
	y_sort.add_child(props)
	props.owner = root

	_add_prop_sprite(props, root, "CampusGateSign", "res://assets/objects/campus_gate_sign.png", Vector2(0, 198), -12.0)
	_add_prop_sprite(props, root, "LampNW", "res://assets/objects/lamp_post.png", Vector2(-42, -74), -16.0)
	_add_prop_sprite(props, root, "LampNE", "res://assets/objects/lamp_post.png", Vector2(42, -74), -16.0)
	_add_prop_sprite(props, root, "LampSW", "res://assets/objects/lamp_post.png", Vector2(-34, 118), -16.0)
	_add_prop_sprite(props, root, "LampSE", "res://assets/objects/lamp_post.png", Vector2(34, 118), -16.0)
	_add_prop_sprite(props, root, "BenchWest", "res://assets/objects/campus_bench.png", Vector2(-84, 72), -4.0)
	_add_prop_sprite(props, root, "BenchEast", "res://assets/objects/campus_bench.png", Vector2(84, 72), -4.0)

	# Extra perimeter trees framing the campus park (far from all test paths!)
	var tree_scene: PackedScene = load(TREE_SCENE_PATH)
	var extra_tree_positions := [
		["TreeNW", Vector2(-235, -145)],
		["TreeNE", Vector2(240, -145)],
		["TreeSW", Vector2(-235, 155)],
		["TreeSE", Vector2(235, 155)],
	]
	for entry in extra_tree_positions:
		var t_node := tree_scene.instantiate() as StaticBody2D
		t_node.name = entry[0]
		t_node.position = entry[1]
		t_node.y_sort_enabled = true
		t_node.collision_mask = 0
		props.add_child(t_node)
		t_node.owner = root

	var out_packed := PackedScene.new()
	out_packed.pack(root)
	var err := ResourceSaver.save(out_packed, path)
	root.free()
	print("[MapBuilder] Saved outdoor_test.tscn -> err=%d" % err)


func _add_dark_backdrop(root: Node, color: Color) -> void:
	var old_bg := root.get_node_or_null("RoomBackdrop")
	if old_bg:
		old_bg.get_parent().remove_child(old_bg)
		old_bg.free()
	var bg := Polygon2D.new()
	bg.name = "RoomBackdrop"
	bg.z_index = -20
	bg.color = color
	bg.polygon = PackedVector2Array([
		Vector2(-800, -600), Vector2(800, -600),
		Vector2(800, 600), Vector2(-800, 600)
	])
	root.add_child(bg)
	root.move_child(bg, 0)
	bg.owner = root


func _build_gkb_indoor() -> void:
	var path := "res://scenes/world/building_test.tscn"
	var packed: PackedScene = load(path)
	var root := packed.instantiate()
	_add_dark_backdrop(root, Color(0.07, 0.09, 0.14, 1.0))

	var ground: TileMapLayer = root.get_node("GroundLayer") as TileMapLayer
	var solid: TileMapLayer = root.get_node("YSortEntities/SolidObjectsLayer") as TileMapLayer
	ground.clear()
	solid.clear()

	# Floor (-10..10, -8..8) with south wall border and central exit doorway gap (x = -1..0)
	for y in range(-8, 9):
		for x in range(-10, 11):
			if y == 8 and (x < -1 or x > 0):
				ground.set_cell(Vector2i(x, y), 0, T_WALL)
			else:
				ground.set_cell(Vector2i(x, y), 0, T_INDOOR)

	# Royal crimson-gold carpet runner down the center hall (-1..1, -6..7) and through exit gap (-1..0, 8)
	for y in range(-6, 8):
		for x in range(-1, 2):
			ground.set_cell(Vector2i(x, y), 0, T_CARPET)
	for x in range(-1, 1):
		ground.set_cell(Vector2i(x, 8), 0, T_CARPET)

	# Configure Interior Exit doorway visual & accurate room bounds
	root.set("map_bounds", Rect2(-160.0, -128.0, 336.0, 272.0))
	var exit_door := root.get_node_or_null("YSortEntities/Interactables/ExitDoor") as Node2D
	if exit_door:
		exit_door.position = Vector2(0.0, 128.0)
		exit_door.set("is_interior_exit", true)

	# Perimeter upper wall with windows & bookshelves
	for x in range(-10, 11):
		var tile := T_WINDOW_WALL if (abs(x) == 4 or abs(x) == 8) else T_WALL
		solid.set_cell(Vector2i(x, -8), 0, tile)

	# Academic bookshelves along north wall
	for x in [-7, -6, -5, 5, 6, 7]:
		solid.set_cell(Vector2i(x, -7), 0, T_BOOKSHELF)

	# Classroom study desks neatly arranged on sides (keeping (60,-30) InfoBoard & center clear)
	for pos in [Vector2i(-7, -2), Vector2i(-5, -2), Vector2i(-7, 1), Vector2i(-5, 1), Vector2i(5, 1), Vector2i(7, 1)]:
		solid.set_cell(pos, 0, T_DESK)

	var out_packed := PackedScene.new()
	out_packed.pack(root)
	var err := ResourceSaver.save(out_packed, path)
	root.free()
	print("[MapBuilder] Saved building_test.tscn -> err=%d" % err)


func _build_combat_arena(ad_ts: TileSet) -> void:
	var path := "res://scenes/world/combat_arena.tscn"
	var packed: PackedScene = load(path)
	var root := packed.instantiate()
	_add_dark_backdrop(root, Color(0.07, 0.08, 0.12, 1.0))

	var ground: TileMapLayer = root.get_node("GroundLayer") as TileMapLayer
	var wall_deco: TileMapLayer = root.get_node("WallDecorationLayer") as TileMapLayer
	ground.tile_set = ad_ts
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wall_deco.tile_set = ad_ts
	wall_deco.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.clear()
	wall_deco.clear()

	# High-detail Javanese Sandstone Colosseum Courtyard + Gold-Framed Slate Fighting Ring
	for y in range(-8, 9):
		for x in range(-12, 12):
			if y == 8 and (x < -1 or x > 0):
				ground.set_cell(Vector2i(x, y), 0, Vector2i(2, 2))  # Arena south wall cap
			elif x == -12 or x == 11:
				ground.set_cell(Vector2i(x, y), 0, Vector2i(6, 0))  # Side battlement wall flush with WorldBoundaries (±176px)
			elif abs(x) == 7 and y >= -5 and y <= 5:
				ground.set_cell(Vector2i(x, y), 0, Vector2i(4, 0))  # Gold-crimson ring border
			elif abs(y) == 5 and x >= -7 and x <= 7:
				ground.set_cell(Vector2i(x, y), 0, Vector2i(4, 0))  # Gold-crimson ring border
			elif abs(x) < 7 and abs(y) < 5:
				var is_cracked := ((x * 5 + y * 9) % 7 == 0)
				ground.set_cell(Vector2i(x, y), 0, Vector2i(3, 0) if is_cracked else Vector2i(2, 0))
			else:
				var sand_v := Vector2i(1, 0) if ((x + y) % 2 == 0) else Vector2i(0, 0)
				ground.set_cell(Vector2i(x, y), 0, sand_v)

	# Glowing amber arena runes inside the sparring ring
	for pos in [Vector2i(0, 0), Vector2i(-4, -2), Vector2i(4, -2), Vector2i(-4, 2), Vector2i(4, 2)]:
		ground.set_cell(pos, 0, Vector2i(5, 0))

	# North battlement wall & mounted flaming sconces
	for x in range(-12, 12):
		var tile := Vector2i(7, 0) if (abs(x) == 3 or abs(x) == 7) else Vector2i(6, 0)
		wall_deco.set_cell(Vector2i(x, -8), 0, tile)

	# Atmospheric Arena Props (corner braziers + north wall banners + weapon racks; ZERO obstacle in fighting ring!)
	var y_sort: Node2D = root.get_node("YSortEntities") as Node2D
	var old_props := y_sort.get_node_or_null("ArenaProps")
	if old_props:
		old_props.get_parent().remove_child(old_props)
		old_props.free()
	var props := Node2D.new()
	props.name = "ArenaProps"
	props.y_sort_enabled = true
	y_sort.add_child(props)
	props.owner = root

	for bspec in [
		["BrazierNW", Vector2(-142.0, -94.0)],
		["BrazierNE", Vector2(142.0, -94.0)],
		["BrazierSW", Vector2(-142.0, 108.0)],
		["BrazierSE", Vector2(142.0, 108.0)],
	]:
		_add_brazier_with_glow(props, root, bspec[0], "res://assets/objects/arena_brazier.png", bspec[1], Color(1.0, 0.72, 0.34, 0.52))
	_add_prop_sprite(props, root, "BannerNW", "res://assets/objects/arena_banner.png", Vector2(-84.0, -110.0), 0.0)
	_add_prop_sprite(props, root, "BannerNE", "res://assets/objects/arena_banner.png", Vector2(84.0, -110.0), 0.0)
	_add_prop_sprite(props, root, "WeaponRackNW", "res://assets/objects/weapon_rack.png", Vector2(-120.0, -104.0), -12.0, Vector2(24.0, 12.0), -4.0)
	_add_prop_sprite(props, root, "WeaponRackNE", "res://assets/objects/weapon_rack.png", Vector2(120.0, -104.0), -12.0, Vector2(24.0, 12.0), -4.0)

	# Configure Interior Exit doorway visual, return destination to Kampus Tuguran, & accurate room bounds
	root.set("map_bounds", Rect2(-160.0, -128.0, 336.0, 272.0))
	var exit_door := root.get_node_or_null("YSortEntities/Interactables/ExitDoor") as Node2D
	if exit_door:
		exit_door.position = Vector2(0.0, 128.0)
		exit_door.set("is_interior_exit", true)
		exit_door.set("target_scene_path", "res://scenes/world/campus_tuguran.tscn")
		exit_door.set("target_spawn_id", &"from_arena")
		exit_door.set("door_label", "Kembali ke Kampus Tuguran")

	# Align DummySlime quest species ID while preserving distinct enemy_id for Phase 4 runtime tests
	for slime_name in ["DummySlime1", "DummySlime2"]:
		var slime := root.get_node_or_null("YSortEntities/%s" % slime_name)
		if slime:
			slime.set("enemy_type_id", &"dummy_slime")

	# Add dynamic ranged enemy variant: SpitterSlime (Slime Peludah) at north ring edge!
	var old_spitter := y_sort.get_node_or_null("SpitterSlime")
	if old_spitter:
		old_spitter.get_parent().remove_child(old_spitter)
		old_spitter.free()
	var spitter := CharacterBody2D.new()
	spitter.name = "SpitterSlime"
	spitter.position = Vector2(0.0, -86.0)
	spitter.set_script(load("res://scripts/enemy/spitter_slime.gd"))
	spitter.set("loot_table", load("res://resources/enemies/dummy_slime_loot.tres"))
	y_sort.add_child(spitter)
	spitter.owner = root

	var out_packed := PackedScene.new()
	out_packed.pack(root)
	var err := ResourceSaver.save(out_packed, path)
	root.free()
	print("[MapBuilder] Saved combat_arena.tscn -> err=%d" % err)


func _build_dungeon_boss_room(ad_ts: TileSet) -> void:
	var path := "res://scenes/dungeon/dungeon_room.tscn"
	var packed: PackedScene = load(path)
	var root := packed.instantiate()
	_add_dark_backdrop(root, Color(0.04, 0.03, 0.07, 1.0))

	var ground: TileMapLayer = root.get_node("GroundLayer") as TileMapLayer
	ground.tile_set = ad_ts
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.clear()

	# Atmospheric Obsidian Sanctum Flagstones + Royal Violet Boss Dais + Arcane Seals
	for y in range(-8, 9):
		for x in range(-10, 11):
			if y == -8:
				var wall_tile := Vector2i(7, 1) if (abs(x) == 3 or abs(x) == 7) else Vector2i(6, 1)
				ground.set_cell(Vector2i(x, y), 0, wall_tile)
			elif y == 8 and (x < -1 or x > 0):
				ground.set_cell(Vector2i(x, y), 0, Vector2i(3, 2))  # Dungeon south wall cap
			elif abs(x) == 10:
				ground.set_cell(Vector2i(x, y), 0, Vector2i(6, 1))
			elif x >= -3 and x <= 3 and y >= -5 and y <= -1:
				ground.set_cell(Vector2i(x, y), 0, Vector2i(3, 1))  # Violet-gold boss sanctum floor
			else:
				var h: int = absi(x * 11 + y * 5)
				if h % 13 == 0:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(2, 1))  # Mossy obsidian
				elif h % 9 == 0:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 1))  # Cracked obsidian
				elif h % 23 == 0 and abs(x) >= 6:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(1, 2))  # Scattered rubble
				else:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(0, 1))  # Obsidian flagstone

	# Subterranean drainage grates on flanks
	for gpos in [Vector2i(-6, 2), Vector2i(6, 2)]:
		ground.set_cell(gpos, 0, Vector2i(0, 2))

	# Glowing violet arcane boss ritual circle around BossEnemy (0, -50 -> tile (0, -3))
	for pos in [
		Vector2i(0, -3), Vector2i(-2, -3), Vector2i(2, -3),
		Vector2i(0, -5), Vector2i(0, -1), Vector2i(-2, -5), Vector2i(2, -5)
	]:
		ground.set_cell(pos, 0, Vector2i(4, 1))

	# Carved dungeon stairs leading up from ExitDoor (0, 128), centered on x = -1..0
	for x in range(-1, 1):
		ground.set_cell(Vector2i(x, 6), 0, Vector2i(5, 1))
		ground.set_cell(Vector2i(x, 7), 0, Vector2i(5, 1))

	# Atmospheric Dungeon Props (4 arcane braziers + 2 mossy sanctum pillars + subtle cool CanvasModulate!)
	var y_sort: Node2D = root.get_node("YSortEntities") as Node2D
	var old_props := y_sort.get_node_or_null("DungeonProps")
	if old_props:
		old_props.get_parent().remove_child(old_props)
		old_props.free()
	var props := Node2D.new()
	props.name = "DungeonProps"
	props.y_sort_enabled = true
	y_sort.add_child(props)
	props.owner = root

	for bspec in [
		["ArcaneBrazierNW", Vector2(-138.0, -96.0)],
		["ArcaneBrazierNE", Vector2(138.0, -96.0)],
		["ArcaneBrazierSW", Vector2(-138.0, 106.0)],
		["ArcaneBrazierSE", Vector2(138.0, 106.0)],
	]:
		_add_brazier_with_glow(props, root, bspec[0], "res://assets/objects/dungeon_brazier.png", bspec[1], Color(0.58, 0.42, 1.0, 0.62))
	_add_prop_sprite(props, root, "SanctumPillarNW", "res://assets/objects/dungeon_pillar.png", Vector2(-106.0, -94.0), -18.0, Vector2(18.0, 16.0), -5.0)
	_add_prop_sprite(props, root, "SanctumPillarNE", "res://assets/objects/dungeon_pillar.png", Vector2(106.0, -94.0), -18.0, Vector2(18.0, 16.0), -5.0)

	# Subtle cool subterranean ambience tint (HUD CanvasLayers are unaffected!)
	var old_mod := root.get_node_or_null("DungeonAmbience")
	if old_mod:
		old_mod.get_parent().remove_child(old_mod)
		old_mod.free()
	var mod := CanvasModulate.new()
	mod.name = "DungeonAmbience"
	mod.color = Color(0.88, 0.86, 0.96, 1.0)
	root.add_child(mod)
	mod.owner = root

	# Configure Interior Exit doorway back to Dungeon Floor 2 + Fast-Return Campus Portal on west flank
	root.set("map_bounds", Rect2(-160.0, -128.0, 336.0, 272.0))
	var exit_door := root.get_node_or_null("YSortEntities/Interactables/ExitDoor") as Node2D
	if exit_door:
		exit_door.position = Vector2(0.0, 128.0)
		exit_door.set("is_interior_exit", true)
		exit_door.set("target_scene_path", "res://scenes/dungeon/dungeon_floor_2.tscn")
		exit_door.set("target_spawn_id", &"from_boss_room")
		exit_door.set("door_label", "Kembali ke Dungeon Lantai 2")

	# Fast-return arcane portal directly back to Kampus Tuguran (tucked cleanly on west sanctum flank!)
	var interactables_node := root.get_node_or_null("YSortEntities/Interactables")
	if interactables_node:
		var old_portal := interactables_node.get_node_or_null("CampusReturnPortal")
		if old_portal:
			old_portal.get_parent().remove_child(old_portal)
			old_portal.free()
		var door_scene: PackedScene = load("res://scenes/objects/door.tscn")
		var portal := door_scene.instantiate() as Node2D
		portal.name = "CampusReturnPortal"
		portal.position = Vector2(-108.0, -44.0)
		portal.set("target_scene_path", "res://scenes/world/campus_tuguran.tscn")
		portal.set("target_spawn_id", &"from_dungeon_frontier")
		portal.set("door_label", "Portal Cepat ke Kampus Tuguran")
		portal.set("hide_visual_sprite", true)
		var ring := Polygon2D.new()
		ring.name = "PortalAura"
		var rpts := PackedVector2Array()
		for i in range(16):
			var ang: float = TAU * float(i) / 16.0
			rpts.append(Vector2(cos(ang) * 12.0, sin(ang) * 8.0))
		ring.polygon = rpts
		ring.color = Color(0.32, 0.86, 1.0, 0.55)
		portal.add_child(ring)
		var plbl := Label.new()
		plbl.name = "PortalLabel"
		plbl.text = "Portal Kampus"
		plbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plbl.position = Vector2(-42.0, -24.0)
		plbl.custom_minimum_size = Vector2(84.0, 0.0)
		var pfont := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
		if pfont:
			plbl.add_theme_font_override("font", pfont)
		plbl.add_theme_font_size_override("font_size", 8)
		plbl.add_theme_color_override("font_color", Color(0.54, 0.94, 1.0))
		plbl.add_theme_color_override("font_outline_color", Color(0.06, 0.06, 0.16))
		plbl.add_theme_constant_override("outline_size", 2)
		portal.add_child(plbl)
		interactables_node.add_child(portal)
		portal.owner = root
		ring.owner = root
		plbl.owner = root

	# Grant real Iron Sword + 100 Koin reward from Dungeon Boss Chest
	var boss_chest := root.get_node_or_null("YSortEntities/Interactables/TreasureChest")
	if boss_chest:
		boss_chest.set("reward_item_id", &"iron_sword")
		boss_chest.set("reward_quantity", 1)
		boss_chest.set("reward_gold", 100)
		boss_chest.set("reward_text", "Mendapatkan Iron Sword (Harta Labirin)!")

	var out_packed := PackedScene.new()
	out_packed.pack(root)
	var err := ResourceSaver.save(out_packed, path)
	root.free()
	print("[MapBuilder] Saved dungeon_room.tscn -> err=%d" % err)
