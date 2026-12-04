extends SceneTree

## build_temporary_maps.gd
## Populates rich, playable, regression-safe temporary tile layouts & campus props
## across outdoor_test.tscn, building_test.tscn, combat_arena.tscn, and dungeon_room.tscn.
## Preserves all existing interactive nodes, spawn points, boundaries, and test coordinates.

const TILESET_PATH := "res://resources/tilesets/world_tileset.tres"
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
	_build_outdoor_campus()
	_build_gkb_indoor()
	_build_combat_arena()
	_build_dungeon_boss_room()
	print("[MapBuilder] All 4 temporary playable maps updated successfully.")
	quit(0)


func _set_owner_recursive(node: Node, new_owner: Node) -> void:
	for child in node.get_children():
		child.owner = new_owner
		if child.scene_file_path.is_empty():
			_set_owner_recursive(child, new_owner)


func _add_prop_sprite(parent: Node2D, scene_root: Node, prop_name: String, tex_path: String, pos: Vector2, offset_y: float = 0.0) -> void:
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

	# Floor (-10..10, -8..8)
	for y in range(-8, 9):
		for x in range(-10, 11):
			ground.set_cell(Vector2i(x, y), 0, T_INDOOR)

	# Royal crimson-gold carpet runner down the center hall (-1..1, -6..7)
	for y in range(-6, 8):
		for x in range(-1, 2):
			ground.set_cell(Vector2i(x, y), 0, T_CARPET)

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


func _build_combat_arena() -> void:
	var path := "res://scenes/world/combat_arena.tscn"
	var packed: PackedScene = load(path)
	var root := packed.instantiate()
	_add_dark_backdrop(root, Color(0.08, 0.1, 0.13, 1.0))

	var ground: TileMapLayer = root.get_node("GroundLayer") as TileMapLayer
	var wall_deco: TileMapLayer = root.get_node("WallDecorationLayer") as TileMapLayer
	ground.clear()
	wall_deco.clear()

	# Outer cobblestone ring & inner dark arena floor
	for y in range(-8, 9):
		for x in range(-10, 11):
			if abs(x) >= 8 or abs(y) >= 6:
				ground.set_cell(Vector2i(x, y), 0, T_COBBLE)
			else:
				var is_moss := ((x * 5 + y * 9) % 7 == 0)
				ground.set_cell(Vector2i(x, y), 0, T_DUNGEON_MOSS if is_moss else T_DUNGEON_FLOOR)

	# Arcane sparring runes in the arena center & corners
	for pos in [Vector2i(0, 0), Vector2i(-4, -1), Vector2i(4, -1), Vector2i(0, -4)]:
		ground.set_cell(pos, 0, T_ARCANE_RUNE)

	# Top decorative arena walls & torches (non-blocking decoration layer so arena bounds remain unchanged)
	for x in range(-10, 11):
		var tile := T_TORCH_WALL if (abs(x) == 3 or abs(x) == 8) else T_WALL
		wall_deco.set_cell(Vector2i(x, -8), 0, tile)

	var out_packed := PackedScene.new()
	out_packed.pack(root)
	var err := ResourceSaver.save(out_packed, path)
	root.free()
	print("[MapBuilder] Saved combat_arena.tscn -> err=%d" % err)


func _build_dungeon_boss_room() -> void:
	var path := "res://scenes/dungeon/dungeon_room.tscn"
	var packed: PackedScene = load(path)
	var root := packed.instantiate()
	_add_dark_backdrop(root, Color(0.05, 0.04, 0.08, 1.0))

	var ground: TileMapLayer = root.get_node("GroundLayer") as TileMapLayer
	ground.clear()

	# Atmospheric obsidian dungeon flagstones + mossy cracks
	for y in range(-8, 9):
		for x in range(-10, 11):
			if y == -8:
				var wall_tile := T_TORCH_WALL if (abs(x) == 3 or abs(x) == 7) else T_DUNGEON_WALL
				ground.set_cell(Vector2i(x, y), 0, wall_tile)
			elif abs(x) == 10:
				ground.set_cell(Vector2i(x, y), 0, T_DUNGEON_WALL)
			else:
				var is_moss := ((x * 11 + y * 5) % 6 == 0)
				ground.set_cell(Vector2i(x, y), 0, T_DUNGEON_MOSS if is_moss else T_DUNGEON_FLOOR)

	# Glowing arcane boss ritual ring around BossEnemy (0, -50 -> tile (0, -3))
	for pos in [
		Vector2i(0, -3), Vector2i(-2, -3), Vector2i(2, -3),
		Vector2i(0, -5), Vector2i(0, -1), Vector2i(-2, -5), Vector2i(2, -5)
	]:
		ground.set_cell(pos, 0, T_ARCANE_RUNE)

	# Stone entrance steps leading up from ExitDoor (0, 110)
	for x in range(-1, 2):
		ground.set_cell(Vector2i(x, 6), 0, T_STEPS)

	var out_packed := PackedScene.new()
	out_packed.pack(root)
	var err := ResourceSaver.save(out_packed, path)
	root.free()
	print("[MapBuilder] Saved dungeon_room.tscn -> err=%d" % err)
