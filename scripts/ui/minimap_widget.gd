class_name MinimapWidget
extends Control

## MinimapWidget.gd
## Vibrant, pixel-crisp 2D RPG minimap for 640x360 HUD.
## Preserves exact world aspect ratio, caches multi-layer terrain color zones,
## zone-coded proportional building footprints, fountains, and canopy trees once per level,
## and plots high-contrast live entity markers (Player + facing, Doors/Exits/Rifts,
## NPCs + quest halos, Enemies/Bosses/Dummies, Unopened Chests, and Recover Shrines).

@export var world_bounds: Rect2 = Rect2(-330.0, -250.0, 660.0, 500.0):
	set(value):
		if world_bounds != value:
			world_bounds = value
			invalidate_static_cache()

@export var bg_color: Color = Color(0.06, 0.08, 0.13, 0.92)
@export var border_color: Color = Color(0.86, 0.74, 0.38, 0.94)
@export var map_contour_color: Color = Color(0.14, 0.18, 0.26, 0.95)
@export var show_landmark_labels: bool = false
@export var blink_player: bool = false
@export var marker_scale: float = 1.0

var target_world: Node2D = null:
	set(value):
		if target_world != value:
			target_world = value
			invalidate_static_cache()

var target_player: Player = null

var _cache_dirty: bool = true
var _cached_world_id: int = 0
var _map_theme: StringName = &"default"
var _base_floor_color: Color = Color(0.18, 0.24, 0.34, 1.0)
var _terrain_layers: Array[Dictionary] = []     # [{ "color": Color, "rects": Array[Rect2] }]
var _cached_landmarks: Array[Dictionary] = []   # [{ "rect": Rect2, "fill": Color, "border": Color, "label": String }]
var _cached_accents: Array[Dictionary] = []     # [{ "pos": Vector2, "size": float, "color": Color }]
var _label_font: Font = null


func _ready() -> void:
	custom_minimum_size = Vector2(84, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_label_font = load("res://assets/fonts/untidar_pixel_compact.ttf") as Font


func _process(_delta: float) -> void:
	if visible and is_inside_tree():
		queue_redraw()


func invalidate_static_cache() -> void:
	_cache_dirty = true
	if is_inside_tree():
		queue_redraw()


func get_map_rect() -> Rect2:
	var eff_size: Vector2 = size if (size.x > 1.0 and size.y > 1.0) else custom_minimum_size
	var pad: float = 3.0
	var inner_w: float = maxf(1.0, eff_size.x - pad * 2.0)
	var inner_h: float = maxf(1.0, eff_size.y - pad * 2.0)
	var world_w: float = maxf(1.0, world_bounds.size.x)
	var world_h: float = maxf(1.0, world_bounds.size.y)
	var uniform_scale: float = minf(inner_w / world_w, inner_h / world_h)
	var draw_w: float = world_w * uniform_scale
	var draw_h: float = world_h * uniform_scale
	var origin_x: float = pad + (inner_w - draw_w) * 0.5
	var origin_y: float = pad + (inner_h - draw_h) * 0.5
	return Rect2(origin_x, origin_y, draw_w, draw_h)


func world_to_minimap(world_pos: Vector2) -> Vector2:
	var mrect: Rect2 = get_map_rect()
	var norm_x: float = clampf((world_pos.x - world_bounds.position.x) / maxf(1.0, world_bounds.size.x), 0.0, 1.0)
	var norm_y: float = clampf((world_pos.y - world_bounds.position.y) / maxf(1.0, world_bounds.size.y), 0.0, 1.0)
	return Vector2(
		mrect.position.x + norm_x * mrect.size.x,
		mrect.position.y + norm_y * mrect.size.y
	)


func world_rect_to_minimap(wrect: Rect2, min_size: Vector2 = Vector2(1.0, 1.0)) -> Rect2:
	var p0: Vector2 = world_to_minimap(wrect.position)
	var p1: Vector2 = world_to_minimap(wrect.end)
	var w: float = maxf(min_size.x, p1.x - p0.x)
	var h: float = maxf(min_size.y, p1.y - p0.y)
	return Rect2(floorf(p0.x), floorf(p0.y), ceilf(w), ceilf(h))


func _ensure_static_cache() -> void:
	var wid: int = target_world.get_instance_id() if (target_world and is_instance_valid(target_world)) else 0
	if not _cache_dirty and wid == _cached_world_id:
		return
	_cache_dirty = false
	_cached_world_id = wid
	_terrain_layers.clear()
	_cached_landmarks.clear()
	_cached_accents.clear()
	_map_theme = &"default"
	_base_floor_color = Color(0.18, 0.24, 0.34, 1.0)

	if not is_inside_tree():
		return

	_cache_ground_schematic()
	_cache_landmark_footprints()
	_cache_world_accents()


func _cache_ground_schematic() -> void:
	if not target_world or not is_instance_valid(target_world):
		return
	var ground := target_world.get_node_or_null("GroundLayer") as TileMapLayer
	if not ground or not ground.tile_set:
		return

	var ts_path: String = ground.tile_set.resource_path
	var scene_name: String = target_world.name.to_lower()
	var tile_sz: Vector2 = Vector2(ground.tile_set.tile_size)
	if tile_sz.x <= 0.0 or tile_sz.y <= 0.0:
		tile_sz = Vector2(16.0, 16.0)

	# Bucket map: bucket_id -> { row_y -> Array[x] }
	var buckets: Dictionary = {}
	var palette: Dictionary = {} # bucket_id -> Color
	var draw_order: Array[int] = []

	if ts_path.contains("campus_tileset"):
		_map_theme = &"campus"
		_base_floor_color = Color(0.32, 0.62, 0.28, 1.0) # Fresh sunlit campus grass
		palette = {
			1: Color(0.22, 0.54, 0.31, 1.0), # Emerald manicured parks & flowerbeds
			2: Color(0.62, 0.66, 0.72, 1.0), # Light conblock parking lots
			3: Color(0.84, 0.75, 0.56, 1.0), # Warm sandstone plazas & courtyards
			4: Color(0.21, 0.24, 0.30, 1.0), # Charcoal campus asphalt roads
			5: Color(0.86, 0.88, 0.92, 0.82), # Zebra crossings & roundabouts
		}
		draw_order = [1, 2, 3, 4, 5]
		for cell in ground.get_used_cells():
			var a: Vector2i = ground.get_cell_atlas_coords(cell)
			var b: int = 0
			if (a.y == 1 and a.x in [1, 3, 13]) or (a.y == 3 and a.x <= 7):
				b = 1
			elif (a.y == 0 and a.x in [6, 7]) or (a.y == 2 and a.x <= 7) or (a.y == 3 and a.x == 10):
				b = 2
			elif (a.y == 1 and a.x in [2, 5, 7]) or (a.y == 2 and a.x >= 8) or (a.y == 3 and a.x in [8, 9]):
				b = 3
			elif (a.y == 0 and a.x in [2, 3, 4, 5, 14, 15]) or (a.y == 1 and a.x in [8, 9, 10]) or (a.y == 3 and a.x in [14, 15]):
				b = 4
			elif a.y == 1 and a.x in [11, 12]:
				b = 5
			if b > 0:
				_append_bucket_cell(buckets, b, cell)

	elif ts_path.contains("dungeon_frontier_tileset"):
		_map_theme = &"frontier"
		_base_floor_color = Color(0.24, 0.46, 0.28, 1.0) # Anime highland moss/grass
		palette = {
			1: Color(0.66, 0.54, 0.38, 1.0), # Dirt/cobble expedition road
			2: Color(0.46, 0.44, 0.56, 1.0), # Ancient ruin paving / plaza
			3: Color(0.46, 0.28, 0.72, 1.0), # Magical glowing rift dais
			4: Color(0.26, 0.24, 0.34, 1.0), # Cliff walls & rock borders
			5: Color(0.22, 0.64, 0.86, 1.0), # Mystic spring / stream
		}
		draw_order = [1, 2, 3, 5, 4]
		for cell in ground.get_used_cells():
			var a: Vector2i = ground.get_cell_atlas_coords(cell)
			var b: int = 0
			if a.y == 0 and a.x in [2, 3]:
				b = 1
			elif a.y == 0 and a.x in [4, 5]:
				b = 2
			elif a.y == 1 and a.x in [2, 3]:
				b = 3
			elif (a.y == 0 and a.x in [6, 7]) or (a.y == 1 and a.x in [0, 1]):
				b = 4
			elif a.y == 1 and a.x in [4, 5]:
				b = 5
			if b > 0:
				_append_bucket_cell(buckets, b, cell)

	elif ts_path.contains("untidar_wilds_tileset"):
		_map_theme = &"wilds"
		_base_floor_color = Color(0.32, 0.62, 0.28, 1.0) # Sunlit meadow grass
		palette = {
			1: Color(0.70, 0.56, 0.38, 1.0), # Branching explorer dirt trail & camp
			2: Color(0.64, 0.44, 0.24, 1.0), # Wooden river bridges
			3: Color(0.50, 0.53, 0.58, 1.0), # Ancient mossy stone ruins
			4: Color(0.18, 0.56, 0.84, 1.0), # Sparkling clear river water
			5: Color(0.14, 0.34, 0.20, 1.0), # Dense forest border & cliffs
		}
		draw_order = [1, 3, 4, 2, 5]
		for cell in ground.get_used_cells():
			var a: Vector2i = ground.get_cell_atlas_coords(cell)
			var b: int = 0
			if a.y == 0 and a.x in [3, 4, 7]:
				b = 1
			elif a.y == 0 and a.x == 5:
				b = 2
			elif a.y == 0 and a.x == 6:
				b = 3
			elif a.y == 1 and a.x in [0, 1]:
				b = 4
			elif a.y == 1 and a.x >= 2:
				b = 5
			if b > 0:
				_append_bucket_cell(buckets, b, cell)

	elif ts_path.contains("ro_plains_tileset"):
		_map_theme = &"ro_plains"
		_base_floor_color = Color(0.36, 0.68, 0.30, 1.0) # Bright Prontera meadow grass
		palette = {
			1: Color(0.84, 0.72, 0.44, 1.0), # Sunlit country dirt road & cobblestone
			2: Color(0.68, 0.46, 0.24, 1.0), # Wooden river bridges
			3: Color(0.94, 0.78, 0.86, 1.0), # Flower meadow patches
			4: Color(0.20, 0.62, 0.90, 1.0), # Clear stream water
			5: Color(0.16, 0.40, 0.20, 1.0), # Hedges, cliffs & fences
		}
		draw_order = [3, 1, 4, 2, 5]
		for cell in ground.get_used_cells():
			var a: Vector2i = ground.get_cell_atlas_coords(cell)
			var b: int = 0
			if a.y == 0 and a.x in [3, 4, 6, 7]:
				b = 1
			elif a.y == 0 and a.x == 5:
				b = 2
			elif a.y == 0 and a.x == 2:
				b = 3
			elif a.y == 1 and a.x in [0, 1]:
				b = 4
			elif a.y == 1 and a.x >= 2:
				b = 5
			if b > 0:
				_append_bucket_cell(buckets, b, cell)

	elif ts_path.contains("ro_forest_tileset"):
		_map_theme = &"ro_forest"
		_base_floor_color = Color(0.22, 0.46, 0.26, 1.0) # Payon moss forest floor
		palette = {
			1: Color(0.56, 0.44, 0.30, 1.0), # Woodland dirt trails & shrine stone
			2: Color(0.58, 0.38, 0.22, 1.0), # Timber bridges
			3: Color(0.42, 0.68, 0.64, 1.0), # Glowing spore glades
			4: Color(0.14, 0.44, 0.64, 1.0), # Mystic forest pond/river
			5: Color(0.10, 0.24, 0.16, 1.0), # Dense bamboo thickets & cliffs
		}
		draw_order = [3, 1, 4, 2, 5]
		for cell in ground.get_used_cells():
			var a: Vector2i = ground.get_cell_atlas_coords(cell)
			var b: int = 0
			if a.y == 0 and a.x in [3, 4, 6, 7]:
				b = 1
			elif a.y == 0 and a.x == 5:
				b = 2
			elif a.y == 0 and a.x == 2:
				b = 3
			elif a.y == 1 and a.x in [0, 1]:
				b = 4
			elif a.y == 1 and a.x >= 2:
				b = 5
			if b > 0:
				_append_bucket_cell(buckets, b, cell)

	elif ts_path.contains("ro_desert_tileset"):
		_map_theme = &"ro_desert"
		_base_floor_color = Color(0.84, 0.70, 0.42, 1.0) # Golden Morocc desert sand
		palette = {
			1: Color(0.68, 0.56, 0.38, 1.0), # Sandstone roads & ancient ruins paving
			2: Color(0.58, 0.44, 0.26, 1.0), # Oasis timber crossing
			3: Color(0.46, 0.68, 0.36, 1.0), # Oasis palm grass border
			4: Color(0.18, 0.66, 0.80, 1.0), # Sparkling oasis turquoise water
			5: Color(0.54, 0.36, 0.20, 1.0), # Sandstone cliffs, broken pillars & cacti
		}
		draw_order = [3, 1, 4, 2, 5]
		for cell in ground.get_used_cells():
			var a: Vector2i = ground.get_cell_atlas_coords(cell)
			var b: int = 0
			if a.y == 0 and a.x in [3, 4, 6, 7]:
				b = 1
			elif a.y == 0 and a.x == 5:
				b = 2
			elif a.y == 0 and a.x == 2:
				b = 3
			elif a.y == 1 and a.x in [0, 1]:
				b = 4
			elif a.y == 1 and a.x >= 2:
				b = 5
			if b > 0:
				_append_bucket_cell(buckets, b, cell)

	elif ts_path.contains("ro_crypt_tileset"):
		_map_theme = &"ro_crypt"
		_base_floor_color = Color(0.26, 0.30, 0.40, 1.0) # Cool blue-slate Payon Crypt floor
		palette = {
			1: Color(0.38, 0.36, 0.48, 1.0), # Corridor paths & altar floor
			2: Color(0.48, 0.36, 0.24, 1.0), # Old shrine timber bridge
			3: Color(0.24, 0.48, 0.56, 1.0), # Faded teal shrine carpet
			4: Color(0.12, 0.24, 0.40, 1.0), # Underground spirit pools
			5: Color(0.12, 0.14, 0.22, 1.0), # Solid cave walls & pillars
		}
		draw_order = [1, 3, 2, 4, 5]
		for cell in ground.get_used_cells():
			var a: Vector2i = ground.get_cell_atlas_coords(cell)
			var b: int = 0
			if a.y == 0 and a.x in [3, 4, 7]:
				b = 1
			elif a.y == 0 and a.x == 5:
				b = 2
			elif a.y == 0 and a.x == 6:
				b = 3
			elif a.y == 1 and a.x in [0, 1]:
				b = 4
			elif a.y == 1 and a.x >= 2:
				b = 5
			if b > 0:
				_append_bucket_cell(buckets, b, cell)

	elif ts_path.contains("ro_pyramid_tileset"):
		_map_theme = &"ro_pyramid"
		_base_floor_color = Color(0.72, 0.58, 0.36, 1.0) # Warm sandstone pyramid floor
		palette = {
			1: Color(0.82, 0.68, 0.44, 1.0), # Hieroglyph corridors & altar
			2: Color(0.68, 0.52, 0.30, 1.0), # Gilded stone bridge
			3: Color(0.68, 0.20, 0.24, 1.0), # Royal crimson-gold pharaoh carpet
			4: Color(0.14, 0.10, 0.18, 1.0), # Dark abyssal chasm
			5: Color(0.42, 0.28, 0.16, 1.0), # Heavy pyramid masonry walls
		}
		draw_order = [1, 3, 2, 4, 5]
		for cell in ground.get_used_cells():
			var a: Vector2i = ground.get_cell_atlas_coords(cell)
			var b: int = 0
			if a.y == 0 and a.x in [3, 4, 7]:
				b = 1
			elif a.y == 0 and a.x == 5:
				b = 2
			elif a.y == 0 and a.x == 6:
				b = 3
			elif a.y == 1 and a.x in [0, 1]:
				b = 4
			elif a.y == 1 and a.x >= 2:
				b = 5
			if b > 0:
				_append_bucket_cell(buckets, b, cell)

	elif ts_path.contains("endless_tower_tileset"):
		_map_theme = &"endless_tower"
		_base_floor_color = Color(0.76, 0.80, 0.90, 1.0)
		palette = {
			1: Color(0.96, 0.82, 0.34, 1.0), # Gold rune & trim
			2: Color(0.28, 0.40, 0.74, 1.0), # Royal blue central carpet
			3: Color(0.10, 0.12, 0.24, 1.0), # Sky void outer border
			4: Color(0.32, 0.38, 0.56, 1.0), # Tower walls & marble pillars
		}
		draw_order = [2, 1, 3, 4]
		for cell in ground.get_used_cells():
			var a: Vector2i = ground.get_cell_atlas_coords(cell)
			var b: int = 0
			if a.y == 0 and a.x in [1, 6, 7]:
				b = 1
			elif a.y == 0 and a.x in [2, 3]:
				b = 2
			elif a.y == 1 and a.x == 0:
				b = 3
			elif a.y == 1 and a.x >= 1:
				b = 4
			if b > 0:
				_append_bucket_cell(buckets, b, cell)

	elif ts_path.contains("campus_interior_tileset"):
		_map_theme = &"indoor"
		_base_floor_color = Color(0.84, 0.80, 0.72, 1.0) # Warm marble interior floor
		palette = {
			1: Color(0.64, 0.46, 0.28, 1.0), # Warm honey-oak library/kitchen floor & teak stage
			2: Color(0.20, 0.34, 0.64, 1.0), # Royal UNTIDAR navy-gold carpet
			3: Color(0.76, 0.22, 0.26, 1.0), # Crimson lecture hall runner
			4: Color(0.22, 0.56, 0.44, 1.0), # Emerald library/masjid rug
			5: Color(0.96, 0.82, 0.32, 1.0), # Gold emblem medallion
			6: Color(0.28, 0.30, 0.40, 1.0), # Interior walls & windows
			7: Color(0.82, 0.64, 0.46, 1.0), # Warm terracotta-cream Kantin dining tile
			8: Color(0.72, 0.78, 0.86, 1.0), # Sleek blue-slate Bank marble tile
			9: Color(0.16, 0.52, 0.38, 1.0), # Lush emerald Masjid saf prayer carpet
		}
		draw_order = [1, 7, 8, 9, 2, 3, 4, 5, 6]
		for cell in ground.get_used_cells():
			var a: Vector2i = ground.get_cell_atlas_coords(cell)
			var b: int = 0
			if (a.y == 0 and a.x in [2, 3]) or (a.y == 2 and a.x in [1, 3]):
				b = 1
			elif a.y == 0 and a.x == 4:
				b = 2
			elif a.y == 0 and a.x == 5:
				b = 3
			elif a.y == 2 and a.x == 2:
				b = 4
			elif a.y == 0 and a.x == 6:
				b = 5
			elif a.y == 1:
				b = 6
			elif a.y == 2 and a.x in [4, 5]:
				b = 7
			elif a.y == 2 and a.x == 6:
				b = 8
			elif a.y == 2 and a.x == 7:
				b = 9
			if b > 0:
				_append_bucket_cell(buckets, b, cell)

	elif ts_path.contains("training_arena_tileset"):
		_map_theme = &"training"
		_base_floor_color = Color(0.68, 0.62, 0.50, 1.0) # Warm dojo stone floor
		palette = {
			1: Color(0.76, 0.56, 0.32, 1.0), # Golden tatami wood sparring ring
			2: Color(0.78, 0.24, 0.22, 1.0), # Crimson-gold ring trim
			3: Color(0.94, 0.78, 0.28, 1.0), # Center dojo emblem
			4: Color(0.28, 0.32, 0.42, 1.0), # Perimeter stone walls
		}
		draw_order = [1, 2, 3, 4]
		for cell in ground.get_used_cells():
			var a: Vector2i = ground.get_cell_atlas_coords(cell)
			var b: int = 0
			if a.y == 0 and a.x == 3:
				b = 1
			elif a.y == 0 and a.x == 4:
				b = 2
			elif a.y == 0 and a.x == 5:
				b = 3
			elif a.y == 0 and a.x in [6, 7]:
				b = 4
			if b > 0:
				_append_bucket_cell(buckets, b, cell)

	elif ts_path.contains("arena_dungeon_tileset"):
		if scene_name.contains("combat"):
			_map_theme = &"arena"
			_base_floor_color = Color(0.74, 0.65, 0.50, 1.0) # Sandstone arena promenade
		else:
			_map_theme = &"dungeon"
			_base_floor_color = Color(0.20, 0.18, 0.30, 1.0) # Deep obsidian crypt
		palette = {
			1: Color(0.32, 0.38, 0.50, 1.0), # Slate inner arena ring
			2: Color(0.82, 0.34, 0.24, 1.0), # Crimson-gold ring border
			3: Color(0.96, 0.78, 0.28, 1.0), # Glowing amber runes
			4: Color(0.46, 0.28, 0.66, 1.0), # Royal violet boss sanctum
			5: Color(0.82, 0.46, 0.98, 1.0), # Arcane boss seals
			6: Color(0.56, 0.54, 0.66, 1.0), # Stone stairs
			7: Color(0.14, 0.14, 0.24, 1.0), # Walls
		}
		draw_order = [1, 4, 2, 6, 3, 5, 7]
		for cell in ground.get_used_cells():
			var a: Vector2i = ground.get_cell_atlas_coords(cell)
			var b: int = 0
			if a.y == 0 and a.x in [2, 3]:
				b = 1
			elif a.y == 0 and a.x == 4:
				b = 2
			elif a.y == 0 and a.x == 5:
				b = 3
			elif a.y == 1 and a.x == 3:
				b = 4
			elif a.y == 1 and a.x == 4:
				b = 5
			elif a.y == 1 and a.x == 5:
				b = 6
			elif (a.y == 0 and a.x in [6, 7]) or (a.y == 1 and a.x in [6, 7]) or (a.y == 2 and a.x in [2, 3]):
				b = 7
			if b > 0:
				_append_bucket_cell(buckets, b, cell)

	else:
		# world_tileset.tres (GKUInterior / BuildingTest / OutdoorTest)
		var is_indoor: bool = scene_name.contains("building") or scene_name.contains("gku")
		_map_theme = &"indoor" if is_indoor else &"outdoor_legacy"
		_base_floor_color = Color(0.66, 0.70, 0.78, 1.0) if is_indoor else Color(0.32, 0.62, 0.28, 1.0)
		palette = {
			1: Color(0.76, 0.70, 0.56, 1.0), # Cobble paths & steps
			2: Color(0.78, 0.22, 0.26, 1.0), # Royal crimson hall carpet
			3: Color(0.92, 0.78, 0.34, 1.0), # Gold plaza / runes
			4: Color(0.24, 0.28, 0.38, 1.0), # Walls
		}
		draw_order = [1, 2, 3, 4]
		for cell in ground.get_used_cells():
			var a: Vector2i = ground.get_cell_atlas_coords(cell)
			var b: int = 0
			if (a.y == 0 and a.x == 2) or (a.y == 1 and a.x in [4, 7]):
				b = 1
			elif a.y == 1 and a.x == 6:
				b = 2
			elif a.y == 2 and a.x in [1, 7]:
				b = 3
			elif a.y == 0 and a.x in [3, 6]:
				b = 4
			if b > 0:
				_append_bucket_cell(buckets, b, cell)

	var origin: Vector2 = ground.global_position
	for b_id in draw_order:
		if not buckets.has(b_id):
			continue
		var merged: Array[Rect2] = []
		_merge_row_spans(buckets[b_id], origin, tile_sz, merged)
		if not merged.is_empty():
			_terrain_layers.append({
				"color": palette[b_id],
				"rects": merged
			})


func _append_bucket_cell(buckets: Dictionary, b_id: int, cell: Vector2i) -> void:
	if not buckets.has(b_id):
		buckets[b_id] = {}
	var rows: Dictionary = buckets[b_id]
	if not rows.has(cell.y):
		rows[cell.y] = []
	(rows[cell.y] as Array).append(cell.x)


func _merge_row_spans(rows_dict: Dictionary, origin: Vector2, tile_sz: Vector2, out_rects: Array[Rect2]) -> void:
	for row_y_variant in rows_dict.keys():
		var row_y: int = int(row_y_variant)
		var xs: Array = rows_dict[row_y]
		if xs.is_empty():
			continue
		xs.sort()
		var run_start: int = int(xs[0])
		var run_prev: int = run_start
		for i in range(1, xs.size()):
			var cur_x: int = int(xs[i])
			if cur_x == run_prev + 1:
				run_prev = cur_x
			else:
				out_rects.append(Rect2(
					origin.x + float(run_start) * tile_sz.x,
					origin.y + float(row_y) * tile_sz.y,
					float(run_prev - run_start + 1) * tile_sz.x,
					tile_sz.y
				))
				run_start = cur_x
				run_prev = cur_x
		out_rects.append(Rect2(
			origin.x + float(run_start) * tile_sz.x,
			origin.y + float(row_y) * tile_sz.y,
			float(run_prev - run_start + 1) * tile_sz.x,
			tile_sz.y
		))


func _cache_landmark_footprints() -> void:
	for lm in get_tree().get_nodes_in_group(&"landmark"):
		if not (lm is Node2D) or not is_instance_valid(lm):
			continue
		var node := lm as Node2D
		var footprint := _extract_world_footprint(node)
		var style := _resolve_building_colors(node.name.to_lower())
		_cached_landmarks.append({
			"rect": footprint,
			"fill": style["fill"],
			"border": style["border"],
			"label": _resolve_landmark_short_label(node),
		})


func _resolve_landmark_short_label(node: Node2D) -> String:
	var raw: String = ""
	var lbl := node.get_node_or_null("NameLabel") as Label
	if lbl and not lbl.text.strip_edges().is_empty():
		raw = lbl.text.strip_edges()
	else:
		raw = node.name
	var low: String = raw.to_lower()
	if low.contains("rektorat"):
		return "Rektorat"
	if low.contains("gku") or low.contains("suparsono"):
		return "GKU"
	if low.contains("ekonomi"):
		return "Ekonomi"
	if low.contains("fkip 1") or low.contains("fkip1"):
		return "FKIP 1"
	if low.contains("fkip 2") or low.contains("fkip2"):
		return "FKIP 2"
	if low.contains("fkip 3") or low.contains("fkip3"):
		return "FKIP 3"
	if low.contains("teknik 1") or low.contains("teknik1"):
		return "Teknik 1"
	if low.contains("teknik 2") or low.contains("teknik2"):
		return "Teknik 2"
	if low.contains("teknik 3") or low.contains("teknik3"):
		return "Teknik 3"
	if low.contains("perpus"):
		return "Perpus"
	if low.contains("kantin"):
		return "Kantin"
	if low.contains("bank"):
		return "Bank"
	if low.contains("masjid") or low.contains("doa"):
		return "Masjid"
	if low.contains("satpam") or low.contains("pos"):
		return "Pos"
	if low.contains("rift"):
		return "Gerbang Rift"
	if low.contains("tent") or low.contains("camp"):
		return "Pos Guild"
	return raw.substr(0, 12)


func _resolve_building_colors(lname: String) -> Dictionary:
	if lname.contains("rektorat"):
		return {"fill": Color(0.24, 0.44, 0.80, 0.96), "border": Color(0.96, 0.82, 0.32, 1.0)}
	if lname.contains("masjid") or lname.contains("doa"):
		return {"fill": Color(0.16, 0.72, 0.58, 0.96), "border": Color(0.08, 0.24, 0.22, 1.0)}
	if lname.contains("teknik"):
		return {"fill": Color(0.42, 0.56, 0.78, 0.96), "border": Color(0.14, 0.20, 0.32, 1.0)}
	if lname.contains("kantin") or lname.contains("bank") or lname.contains("pos"):
		return {"fill": Color(0.88, 0.56, 0.26, 0.96), "border": Color(0.26, 0.14, 0.08, 1.0)}
	if lname.contains("tent") or lname.contains("camp"):
		return {"fill": Color(0.82, 0.68, 0.42, 0.96), "border": Color(0.28, 0.18, 0.10, 1.0)}
	if lname.contains("rift") or lname.contains("dungeon"):
		return {"fill": Color(0.56, 0.28, 0.88, 0.96), "border": Color(0.94, 0.76, 1.0, 1.0)}
	# GKU, FKIP, Ekonomi, Perpustakaan -> classic terracotta brick-red campus roof
	return {"fill": Color(0.76, 0.32, 0.26, 0.96), "border": Color(0.22, 0.10, 0.10, 1.0)}


func _cache_world_accents() -> void:
	if not target_world or not is_instance_valid(target_world):
		return
	var props := target_world.get_node_or_null("YSortEntities/CampusProps")
	if not props:
		props = target_world.get_node_or_null("YSortEntities/FrontierProps")
	if not props:
		props = target_world.get_node_or_null("YSortEntities/WildsProps")
	if not props:
		props = target_world.get_node_or_null("YSortEntities/FieldProps")
	if not props:
		return
	for ch in props.get_children():
		if not (ch is Node2D):
			continue
		var cname: String = ch.name
		var pos: Vector2 = (ch as Node2D).global_position
		if cname.contains("Fountain"):
			_cached_accents.append({"pos": pos, "size": 3.0, "color": Color(0.24, 0.78, 0.98, 1.0)})
		elif cname.contains("KafraTent"):
			_cached_accents.append({"pos": pos, "size": 4.0, "color": Color(0.28, 0.62, 1.0, 1.0)})
		elif cname.contains("Windmill"):
			_cached_accents.append({"pos": pos, "size": 3.5, "color": Color(0.94, 0.86, 0.68, 1.0)})
		elif cname.contains("Obelisk") or cname.contains("RuinPillar"):
			_cached_accents.append({"pos": pos, "size": 2.5, "color": Color(0.76, 0.64, 0.42, 0.95)})
		elif cname.contains("Campfire"):
			_cached_accents.append({"pos": pos, "size": 3.0, "color": Color(1.0, 0.58, 0.16, 1.0)})
		elif cname.begins_with("Banyan_") or cname.begins_with("Angsana_") or cname.begins_with("Pine_") or cname.begins_with("Tree") or cname.contains("Bamboo") or cname.contains("Palm"):
			_cached_accents.append({"pos": pos, "size": 2.0, "color": Color(0.14, 0.38, 0.18, 0.90)})
		elif cname.begins_with("Flamboyan_"):
			_cached_accents.append({"pos": pos, "size": 2.0, "color": Color(0.94, 0.62, 0.18, 0.94)})
		elif cname.begins_with("TabebuyaPink_"):
			_cached_accents.append({"pos": pos, "size": 2.0, "color": Color(0.96, 0.54, 0.72, 0.94)})


func _extract_world_footprint(node: Node2D) -> Rect2:
	var col := node.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col and col.shape is RectangleShape2D:
		var sz: Vector2 = (col.shape as RectangleShape2D).size * col.global_scale.abs()
		var center: Vector2 = col.global_position
		return Rect2(center - sz * 0.5, sz)

	var spr := node.get_node_or_null("Sprite2D") as Sprite2D
	if spr and spr.texture:
		var tex_sz: Vector2 = spr.texture.get_size() * spr.global_scale.abs()
		var top_left: Vector2 = spr.global_position + spr.offset - (tex_sz * 0.5 if spr.centered else Vector2.ZERO)
		return Rect2(top_left, tex_sz)

	return Rect2(node.global_position - Vector2(18.0, 12.0), Vector2(36.0, 24.0))


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, bg_color, true)
	draw_rect(rect, border_color, false, 1.0)

	if not is_inside_tree():
		return

	_ensure_static_cache()

	# 1. Aspect-ratio-preserving map area base fill
	var mrect: Rect2 = get_map_rect()
	draw_rect(mrect, _base_floor_color, true)

	# 2. Multi-layer vibrant cached terrain spans (parks, parking, plazas, roads, rings, sanctums)
	for layer_entry in _terrain_layers:
		var col: Color = layer_entry["color"]
		var rects: Array[Rect2] = layer_entry["rects"]
		for wr in rects:
			draw_rect(world_rect_to_minimap(wr, Vector2(1.0, 1.0)), col, true)

	# 3. Cached botanical accents (trees, fountains, campfires)
	for acc in _cached_accents:
		var ap: Vector2 = world_to_minimap(acc["pos"]).floor()
		var sz: float = float(acc["size"])
		draw_rect(Rect2(ap - Vector2(sz * 0.5, sz * 0.5), Vector2(sz, sz)), acc["color"], true)

	# 4. Crisp proportional zone-coded building footprints
	for lm in _cached_landmarks:
		var br: Rect2 = world_rect_to_minimap(lm["rect"], Vector2(3.0, 2.0))
		draw_rect(br, lm["fill"], true)
		draw_rect(br, lm["border"], false, 1.0)

	# Crisp outer map frame contour
	draw_rect(mrect, map_contour_color, false, 1.0)

	# 5. Doors, Exits, Portals & Dungeon Gates (high-contrast rimmed markers)
	var ms: float = maxf(1.0, marker_scale)
	for door_node in get_tree().get_nodes_in_group(&"minimap_door"):
		if not (door_node is Node2D) or not is_instance_valid(door_node):
			continue
		if not (door_node as Node2D).visible:
			continue
		var p: Vector2 = world_to_minimap((door_node as Node2D).global_position).floor()
		var dname_low: String = door_node.name.to_lower()
		var is_dungeon_exit: bool = dname_low.contains("dungeon") or dname_low.contains("rift")
		if door_node is DungeonDoor or is_dungeon_exit:
			var dcol: Color = Color(0.88, 0.36, 1.0)
			if door_node is DungeonDoor and not (door_node as DungeonDoor).is_locked:
				dcol = Color(0.42, 0.94, 1.0)
			var r_out: float = roundf(3.0 * ms)
			var r_in: float = roundf(2.0 * ms)
			draw_rect(Rect2(p - Vector2(r_out, r_out), Vector2(r_out * 2.0, r_out * 2.0)), Color(0.06, 0.06, 0.12), true)
			draw_rect(Rect2(p - Vector2(r_in, r_in), Vector2(r_in * 2.0, r_in * 2.0)), dcol, true)
		elif door_node is Door and (door_node as Door).is_interior_exit:
			var rw: float = roundf(3.5 * ms)
			var rh: float = roundf(1.5 * ms)
			draw_rect(Rect2(p - Vector2(rw, rh), Vector2(rw * 2.0, rh * 2.0)), Color(0.06, 0.08, 0.14), true)
			draw_rect(Rect2(p - Vector2(rw - 1.0, rh - 1.0), Vector2((rw - 1.0) * 2.0, maxf(1.5, (rh - 1.0) * 2.0))), Color(1.0, 0.90, 0.34), true)
		else:
			var rw: float = roundf(2.5 * ms)
			var rh: float = roundf(2.0 * ms)
			draw_rect(Rect2(p - Vector2(rw, rh), Vector2(rw * 2.0, rh * 2.0)), Color(0.06, 0.08, 0.14), true)
			draw_rect(Rect2(p - Vector2(rw - 1.0, rh - 1.0), Vector2((rw - 1.0) * 2.0, (rh - 1.0) * 2.0)), Color(1.0, 0.86, 0.32), true)

	# 5a. RO Warp Portals (vivid cyan-violet glowing square!)
	for wp_node in get_tree().get_nodes_in_group(&"warp_portal"):
		if not (wp_node is Node2D) or not is_instance_valid(wp_node) or not (wp_node as Node2D).visible:
			continue
		var p: Vector2 = world_to_minimap((wp_node as Node2D).global_position).floor()
		var r_out: float = roundf(3.0 * ms)
		var r_in: float = roundf(2.0 * ms)
		var pcol: Color = Color(0.32, 0.92, 1.0)
		if "portal_color" in wp_node:
			pcol = wp_node.get("portal_color") as Color
		draw_rect(Rect2(p - Vector2(r_out, r_out), Vector2(r_out * 2.0, r_out * 2.0)), Color(0.04, 0.08, 0.16), true)
		draw_rect(Rect2(p - Vector2(r_in, r_in), Vector2(r_in * 2.0, r_in * 2.0)), pcol, true)

	# 5b. Dungeon Crystal Switches (purple when unlit, glowing cyan when active!)
	for sw_node in get_tree().get_nodes_in_group(&"dungeon_switch"):
		if not (sw_node is Node2D) or not is_instance_valid(sw_node):
			continue
		var p: Vector2 = world_to_minimap((sw_node as Node2D).global_position).floor()
		var active_sw: bool = bool(sw_node.get("is_activated"))
		var scol: Color = Color(0.36, 0.96, 1.0) if active_sw else Color(0.76, 0.42, 0.98)
		var r_out: float = roundf(2.5 * ms)
		var r_in: float = roundf(1.5 * ms)
		draw_rect(Rect2(p - Vector2(r_out, r_out), Vector2(r_out * 2.0, r_out * 2.0)), Color(0.06, 0.04, 0.12), true)
		draw_rect(Rect2(p - Vector2(r_in, r_in), Vector2(r_in * 2.0, r_in * 2.0)), scol, true)

	# 6. Recover Shrines (high-contrast teal-aqua '+' with dark backing)
	for shrine_node in get_tree().get_nodes_in_group(&"minimap_shrine"):
		if not (shrine_node is Node2D) or not is_instance_valid(shrine_node):
			continue
		var p: Vector2 = world_to_minimap((shrine_node as Node2D).global_position).floor()
		var r_bg: float = roundf(2.5 * ms)
		draw_rect(Rect2(p - Vector2(r_bg, r_bg), Vector2(r_bg * 2.0, r_bg * 2.0)), Color(0.05, 0.10, 0.14, 0.85), true)
		var teal := Color(0.24, 0.98, 0.88)
		var arm: float = roundf(2.0 * ms)
		draw_rect(Rect2(p - Vector2(arm, 0.5), Vector2(arm * 2.0, 1.0)), teal, true)
		draw_rect(Rect2(p - Vector2(0.5, arm), Vector2(1.0, arm * 2.0)), teal, true)

	# 7. Unopened Treasure Chests (bright gold square with dark outline)
	for chest_node in get_tree().get_nodes_in_group(&"minimap_chest"):
		if not (chest_node is TreasureChest) or not is_instance_valid(chest_node):
			continue
		var ch := chest_node as TreasureChest
		if ch.is_opened:
			continue
		var p: Vector2 = world_to_minimap(ch.global_position).floor()
		var r_out: float = roundf(2.0 * ms)
		var r_in: float = maxf(1.0, r_out - 1.0)
		draw_rect(Rect2(p - Vector2(r_out, r_out), Vector2(r_out * 2.0, r_out * 2.0)), Color(0.08, 0.06, 0.04), true)
		draw_rect(Rect2(p - Vector2(r_in, r_in), Vector2(r_in * 2.0, r_in * 2.0)), Color(1.0, 0.88, 0.22), true)

	# 8. NPCs (bright emerald green with dark rim; golden quest halo when offering/turn-in)
	for npc in get_tree().get_nodes_in_group(&"npc"):
		if not (npc is Node2D) or not is_instance_valid(npc):
			continue
		var p: Vector2 = world_to_minimap((npc as Node2D).global_position).floor()
		var q_status: StringName = &""
		if npc is NPC:
			q_status = (npc as NPC).get_quest_indicator_status()
		if q_status != &"":
			var ring_col: Color = Color(1.0, 0.94, 0.26) if q_status == &"available" else Color(1.0, 0.68, 0.16)
			var r3: float = roundf(3.0 * ms)
			var r2: float = roundf(2.0 * ms)
			var r1: float = maxf(1.0, roundf(1.0 * ms))
			draw_rect(Rect2(p - Vector2(r3, r3), Vector2(r3 * 2.0, r3 * 2.0)), Color(0.08, 0.06, 0.04), true)
			draw_rect(Rect2(p - Vector2(r2, r2), Vector2(r2 * 2.0, r2 * 2.0)), ring_col, true)
			draw_rect(Rect2(p - Vector2(r1, r1), Vector2(r1 * 2.0, r1 * 2.0)), Color(0.24, 0.96, 0.44), true)
		else:
			var r2: float = roundf(2.0 * ms)
			var r1: float = maxf(1.0, r2 - 1.0)
			draw_rect(Rect2(p - Vector2(r2, r2), Vector2(r2 * 2.0, r2 * 2.0)), Color(0.06, 0.10, 0.08), true)
			draw_rect(Rect2(p - Vector2(r1, r1), Vector2(r1 * 2.0, r1 * 2.0)), Color(0.32, 0.98, 0.48), true)

	# 8b. Kafra Service Attendants (vivid RO sky-blue badge)
	for kaf in get_tree().get_nodes_in_group(&"kafra_npc"):
		if kaf is Node2D and is_instance_valid(kaf):
			var kp: Vector2 = world_to_minimap((kaf as Node2D).global_position).floor()
			var r2: float = roundf(2.5 * ms)
			var r1: float = maxf(1.0, r2 - 1.0)
			draw_rect(Rect2(kp - Vector2(r2, r2), Vector2(r2 * 2.0, r2 * 2.0)), Color(0.04, 0.08, 0.16), true)
			draw_rect(Rect2(kp - Vector2(r1, r1), Vector2(r1 * 2.0, r1 * 2.0)), Color(0.36, 0.80, 1.0), true)

	# 9. Training Dummies (golden-amber marker with dark outline)
	for dummy in get_tree().get_nodes_in_group(&"training_dummy"):
		if dummy is Node2D and is_instance_valid(dummy):
			var dp: Vector2 = world_to_minimap((dummy as Node2D).global_position).floor()
			var r2: float = roundf(2.0 * ms)
			var r1: float = maxf(1.0, r2 - 1.0)
			draw_rect(Rect2(dp - Vector2(r2, r2), Vector2(r2 * 2.0, r2 * 2.0)), Color(0.10, 0.08, 0.04), true)
			draw_rect(Rect2(dp - Vector2(r1, r1), Vector2(r1 * 2.0, r1 * 2.0)), Color(1.0, 0.82, 0.26), true)

	# 10. Enemies, Mini-Bosses & Bosses (crimson red / larger fiery orange boss with dark outline)
	for enemy in get_tree().get_nodes_in_group(&"enemy"):
		if not (enemy is Node2D) or not is_instance_valid(enemy):
			continue
		if enemy is BaseEnemy and not (enemy as BaseEnemy).is_dead:
			var be := enemy as BaseEnemy
			var ep: Vector2 = world_to_minimap(be.global_position).floor()
			var is_boss: bool = (enemy is BossEnemy) or enemy.is_in_group(&"mini_boss") or be.is_mvp_boss
			if is_boss:
				var r3: float = roundf(3.0 * ms)
				var r2: float = roundf(2.0 * ms)
				var bcol: Color = Color(1.0, 0.84, 0.22) if be.is_mvp_boss else Color(1.0, 0.42, 0.12)
				draw_rect(Rect2(ep - Vector2(r3, r3), Vector2(r3 * 2.0, r3 * 2.0)), Color(0.10, 0.04, 0.04), true)
				draw_rect(Rect2(ep - Vector2(r2, r2), Vector2(r2 * 2.0, r2 * 2.0)), bcol, true)
			else:
				var r2: float = roundf(2.0 * ms)
				var r1: float = maxf(1.0, r2 - 1.0)
				draw_rect(Rect2(ep - Vector2(r2, r2), Vector2(r2 * 2.0, r2 * 2.0)), Color(0.12, 0.04, 0.06), true)
				draw_rect(Rect2(ep - Vector2(r1, r1), Vector2(r1 * 2.0, r1 * 2.0)), Color(0.98, 0.24, 0.26), true)

	# 10b. Crisp Miniature Building / Zone Labels (Full Map mode only!)
	if show_landmark_labels and _label_font:
		_draw_landmark_labels(mrect)

	# 11. Player (bright cyan + crisp dark outline + optional pulsing radar ring + white directional facing nose)
	var pl := target_player
	if not pl:
		var players := get_tree().get_nodes_in_group(&"player")
		if not players.is_empty():
			pl = players[0] as Player
	if pl and is_instance_valid(pl):
		var p: Vector2 = world_to_minimap(pl.global_position).floor()
		if blink_player:
			var pulse: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.009)
			var ring_r: float = 5.0 + pulse * 4.5
			var ring_col := Color(0.32, 0.96, 1.0, 0.92 - pulse * 0.52)
			draw_arc(p, ring_r, 0.0, TAU, 20, ring_col, 1.4, false)
		var pr_out: float = roundf(2.5 * ms)
		var pr_in: float = maxf(1.5, pr_out - 1.0)
		draw_rect(Rect2(p - Vector2(pr_out, pr_out), Vector2(pr_out * 2.0, pr_out * 2.0)), Color(0.04, 0.08, 0.14), true)
		var p_fill := Color(0.95, 1.0, 0.55) if (blink_player and sin(float(Time.get_ticks_msec()) * 0.012) > 0.35) else Color(0.20, 0.96, 1.0)
		draw_rect(Rect2(p - Vector2(pr_in, pr_in), Vector2(pr_in * 2.0, pr_in * 2.0)), p_fill, true)
		var face_dir: Vector2 = pl.last_movement_direction
		if face_dir.length_squared() > 0.01:
			var tip: Vector2 = (p + face_dir.normalized() * roundf(3.0 * ms)).round()
			draw_rect(Rect2(tip - Vector2(1.0, 1.0), Vector2(2.0, 2.0)), Color(0.95, 1.0, 1.0), true)


func _draw_landmark_labels(mrect: Rect2) -> void:
	for lm in _cached_landmarks:
		var lbl_text: String = str(lm.get("label", ""))
		if lbl_text.is_empty():
			continue
		var br: Rect2 = world_rect_to_minimap(lm["rect"], Vector2(3.0, 2.0))
		_draw_pill_label(br.get_center(), lbl_text, mrect, Color(1.0, 0.96, 0.84))

	# Highlight iconic portals on Campus Tuguran & Dungeon maps
	for door_node in get_tree().get_nodes_in_group(&"minimap_door"):
		if not (door_node is Node2D) or not is_instance_valid(door_node) or not (door_node as Node2D).visible:
			continue
		var dn: String = door_node.name.to_lower()
		var dp: Vector2 = world_to_minimap((door_node as Node2D).global_position)
		if dn.contains("dungeonfrontier") or dn.contains("dungeonexit"):
			_draw_pill_label(dp + Vector2(-28.0, -10.0), "Zona Dungeon", mrect, Color(0.86, 0.64, 1.0))
		elif dn.contains("wilds") and not dn.contains("return"):
			_draw_pill_label(dp + Vector2(-30.0, -10.0), "Lembah Tidar", mrect, Color(0.62, 1.0, 0.64))
		elif dn.contains("dojo") or dn.contains("training"):
			_draw_pill_label(dp + Vector2(0.0, -10.0), "Dojo", mrect, Color(1.0, 0.88, 0.44))
		elif dn.contains("combatarena"):
			_draw_pill_label(dp + Vector2(0.0, -10.0), "Arena", mrect, Color(1.0, 0.72, 0.42))
		elif dn.contains("boss"):
			_draw_pill_label(dp + Vector2(0.0, -10.0), "Boss", mrect, Color(1.0, 0.56, 0.46))

	# Highlight RO Warp Portals & Kafra Outposts on Full Map!
	for wp_node in get_tree().get_nodes_in_group(&"warp_portal"):
		if not (wp_node is Node2D) or not is_instance_valid(wp_node) or not (wp_node as Node2D).visible:
			continue
		var wpos: Vector2 = world_to_minimap((wp_node as Node2D).global_position)
		var dlbl: String = str(wp_node.get("destination_label")) if "destination_label" in wp_node else "Warp"
		var short_lbl: String = dlbl.replace("->", "").replace("→", "").strip_edges()
		if short_lbl.length() > 18:
			short_lbl = short_lbl.substr(0, 18)
		_draw_pill_label(wpos + Vector2(0.0, -10.0), short_lbl, mrect, Color(0.46, 0.96, 1.0))

	for kaf_node in get_tree().get_nodes_in_group(&"kafra_npc"):
		if kaf_node is Node2D and is_instance_valid(kaf_node):
			var kpos: Vector2 = world_to_minimap((kaf_node as Node2D).global_position)
			_draw_pill_label(kpos + Vector2(0.0, -12.0), "Pos Kafra", mrect, Color(0.56, 0.84, 1.0))


func _draw_pill_label(center: Vector2, text_val: String, clamp_rect: Rect2, fg_color: Color) -> void:
	if not _label_font or text_val.is_empty():
		return
	var fsize: int = 8
	var tsz: Vector2 = _label_font.get_string_size(text_val, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize)
	var pw: float = ceilf(tsz.x) + 4.0
	var ph: float = 10.0
	var px: float = clampf(floorf(center.x - pw * 0.5), clamp_rect.position.x + 1.0, clamp_rect.end.x - pw - 1.0)
	var py: float = clampf(floorf(center.y - ph * 0.5), clamp_rect.position.y + 1.0, clamp_rect.end.y - ph - 1.0)
	draw_rect(Rect2(px, py, pw, ph), Color(0.04, 0.06, 0.12, 0.78), true)
	draw_string(_label_font, Vector2(px + 2.0, py + 8.0), text_val, HORIZONTAL_ALIGNMENT_LEFT, -1.0, fsize, fg_color)
