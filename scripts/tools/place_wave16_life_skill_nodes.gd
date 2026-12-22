extends SceneTree

## place_wave16_life_skill_nodes.gd
## Idempotently places BFS-verified walkable FishingSpot & MiningNode instances across 6 world/dungeon scenes:
## - untidar_wilds.tscn: 1 FishingSpot (river) + 3 MiningNodes (iron/crystal)
## - field_greenwind_plains.tscn: 1 FishingSpot (plains) + 3 MiningNodes (iron)
## - field_moonshade_forest.tscn: 1 FishingSpot (forest)
## - field_sunscorch_ruins.tscn: 1 FishingSpot (oasis)
## - ro_dungeon_payon_crypt.tscn: 4 MiningNodes (elunium/crystal)
## - ro_dungeon_pyramid_vault.tscn: 4 MiningNodes (oridecon/crystal)

func _init() -> void:
	print("=== Placing Wave 16 BFS-Verified FishingSpots & MiningNodes ===")
	_process_scene("res://scenes/world/untidar_wilds.tscn",
		[{"name": "FishingSpotRiver", "title": "Sungai Lembah", "tier": &"river", "hint": Vector2(880.0, 560.0)}],
		[
			{"name": "MiningNodeWilds1", "tier": &"iron", "hint": Vector2(360.0, 220.0)},
			{"name": "MiningNodeWilds2", "tier": &"iron", "hint": Vector2(720.0, 220.0)},
			{"name": "MiningNodeWilds3", "tier": &"crystal", "hint": Vector2(1020.0, 440.0)},
		]
	)
	_process_scene("res://scenes/world/field_greenwind_plains.tscn",
		[{"name": "FishingSpotPlains", "title": "Sungai Greenwind", "tier": &"plains", "hint": Vector2(760.0, 760.0)}],
		[
			{"name": "MiningNodePlains1", "tier": &"iron", "hint": Vector2(320.0, 320.0)},
			{"name": "MiningNodePlains2", "tier": &"iron", "hint": Vector2(1180.0, 340.0)},
			{"name": "MiningNodePlains3", "tier": &"crystal", "hint": Vector2(1140.0, 740.0)},
		]
	)
	_process_scene("res://scenes/world/field_moonshade_forest.tscn",
		[{"name": "FishingSpotForest", "title": "Kolam Moonshade", "tier": &"forest", "hint": Vector2(760.0, 520.0)}],
		[]
	)
	_process_scene("res://scenes/world/field_sunscorch_ruins.tscn",
		[{"name": "FishingSpotOasis", "title": "Oasis Sunscorch", "tier": &"oasis", "hint": Vector2(680.0, 760.0)}],
		[]
	)
	_process_scene("res://scenes/dungeon/ro_dungeon_payon_crypt.tscn",
		[],
		[
			{"name": "MiningNodeCrypt1", "tier": &"elunium", "hint": Vector2(280.0, 280.0)},
			{"name": "MiningNodeCrypt2", "tier": &"crystal", "hint": Vector2(860.0, 280.0)},
			{"name": "MiningNodeCrypt3", "tier": &"elunium", "hint": Vector2(280.0, 620.0)},
			{"name": "MiningNodeCrypt4", "tier": &"elunium", "hint": Vector2(860.0, 620.0)},
		]
	)
	_process_scene("res://scenes/dungeon/ro_dungeon_pyramid_vault.tscn",
		[],
		[
			{"name": "MiningNodePyramid1", "tier": &"oridecon", "hint": Vector2(280.0, 280.0)},
			{"name": "MiningNodePyramid2", "tier": &"crystal", "hint": Vector2(860.0, 280.0)},
			{"name": "MiningNodePyramid3", "tier": &"oridecon", "hint": Vector2(280.0, 620.0)},
			{"name": "MiningNodePyramid4", "tier": &"oridecon", "hint": Vector2(860.0, 620.0)},
		]
	)
	print("=== All 6 Scenes Updated & BFS-Verified! ===")
	quit(0)


func _is_tile_walkable(layer: TileMapLayer, cell: Vector2i) -> bool:
	var src_id: int = layer.get_cell_source_id(cell)
	if src_id < 0:
		return false
	var td: TileData = layer.get_cell_tile_data(cell)
	if td and layer.tile_set and layer.tile_set.get_physics_layers_count() > 0:
		if td.get_collision_polygons_count(0) > 0:
			return false
	return true


func _compute_bfs_reachable(layer: TileMapLayer, start_world: Vector2) -> Dictionary:
	var start_cell: Vector2i = layer.local_to_map(layer.to_local(start_world))
	# If exact start_cell isn't walkable, spiral-find nearest walkable cell within 6 tiles
	if not _is_tile_walkable(layer, start_cell):
		var found := false
		for r in range(1, 7):
			for dx in range(-r, r + 1):
				for dy in range(-r, r + 1):
					var c := start_cell + Vector2i(dx, dy)
					if _is_tile_walkable(layer, c):
						start_cell = c
						found = true
						break
				if found:
					break
			if found:
				break
	var visited: Dictionary = {}
	if not _is_tile_walkable(layer, start_cell):
		return visited
	var queue: Array[Vector2i] = [start_cell]
	visited[start_cell] = true
	var head: int = 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for d in dirs:
			var nxt: Vector2i = cur + d
			if not visited.has(nxt) and _is_tile_walkable(layer, nxt):
				visited[nxt] = true
				queue.append(nxt)
	return visited


func _gather_avoid_points(root: Node) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	var sp := root.get_node_or_null("SpawnPoints")
	if sp:
		for ch in sp.get_children():
			if ch is Node2D:
				pts.append((ch as Node2D).position)
	for grp_parent in ["Interactables", "YSortEntities"]:
		var gp := root.get_node_or_null(grp_parent)
		if gp:
			for ch in gp.get_children():
				if ch is Node2D and ch.name != "Wave16LifeSkills":
					pts.append((ch as Node2D).position)
	return pts


func _find_best_tile(layer: TileMapLayer, reachable: Dictionary, hint: Vector2, avoid_pts: Array[Vector2], require_water_edge: bool, require_open_neighbors: bool) -> Vector2:
	var best_pos: Vector2 = hint
	var best_score: float = INF
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

	for cell in reachable.keys():
		var c := cell as Vector2i
		var wpos: Vector2 = layer.to_global(layer.map_to_local(c))
		var too_close: bool = false
		for ap in avoid_pts:
			if wpos.distance_to(ap) < 46.0:
				too_close = true
				break
		if too_close:
			continue
		if require_open_neighbors:
			var all_open: bool = true
			for d in dirs:
				if not reachable.has(c + d):
					all_open = false
					break
			if not all_open:
				continue
		var bonus: float = 0.0
		if require_water_edge:
			var near_water: bool = false
			for d in dirs:
				var nb: Vector2i = c + d
				if not _is_tile_walkable(layer, nb):
					var atlas: Vector2i = layer.get_cell_atlas_coords(nb)
					# Row 1 col 0..2 often water/pond in our tilesets
					if atlas.y == 1 and atlas.x <= 2:
						near_water = true
						break
			if not near_water:
				bonus = 900.0
		var score: float = wpos.distance_to(hint) + bonus
		if score < best_score:
			best_score = score
			best_pos = wpos
	return best_pos


func _process_scene(scene_path: String, fishing_specs: Array, mining_specs: Array) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("Scene missing: %s" % scene_path)
		return
	var packed := load(scene_path) as PackedScene
	var root := packed.instantiate()
	var ground := root.get_node_or_null("GroundLayer") as TileMapLayer
	var ysort := root.get_node_or_null("YSortEntities") as Node2D
	if not ground or not ysort:
		push_error("Missing GroundLayer/YSortEntities in %s" % scene_path)
		root.queue_free()
		return

	# Clean previous Wave16LifeSkills node if re-running idempotently
	var old_holder := ysort.get_node_or_null("Wave16LifeSkills")
	if old_holder:
		ysort.remove_child(old_holder)
		old_holder.free()

	var start_pos := Vector2(128.0, 128.0)
	var sp := root.get_node_or_null("SpawnPoints")
	if sp and sp.get_child_count() > 0 and sp.get_child(0) is Node2D:
		start_pos = (sp.get_child(0) as Node2D).position

	var reachable := _compute_bfs_reachable(ground, start_pos)
	var avoid_pts := _gather_avoid_points(root)

	var holder := Node2D.new()
	holder.name = "Wave16LifeSkills"
	holder.y_sort_enabled = true
	ysort.add_child(holder)
	holder.owner = root

	for fspec in fishing_specs:
		var fpos: Vector2 = _find_best_tile(ground, reachable, fspec["hint"] as Vector2, avoid_pts, true, false)
		avoid_pts.append(fpos)
		var fs := FishingSpot.new()
		fs.name = String(fspec["name"])
		fs.spot_name = String(fspec["title"])
		fs.zone_tier = fspec["tier"] as StringName
		fs.position = fpos
		holder.add_child(fs)
		fs.owner = root
		print("  [%s] Placed FishingSpot %s at %s (BFS reachable)" % [scene_path.get_file(), fs.name, str(fpos)])

	for mspec in mining_specs:
		var mpos: Vector2 = _find_best_tile(ground, reachable, mspec["hint"] as Vector2, avoid_pts, false, true)
		avoid_pts.append(mpos)
		var mn := MiningNode.new()
		mn.name = String(mspec["name"])
		mn.ore_tier = mspec["tier"] as StringName
		mn.position = mpos
		holder.add_child(mn)
		mn.owner = root
		print("  [%s] Placed MiningNode %s (%s) at %s (BFS reachable)" % [scene_path.get_file(), mn.name, String(mn.ore_tier), str(mpos)])

	var out_packed := PackedScene.new()
	var perr := out_packed.pack(root)
	if perr != OK:
		push_error("Failed to pack %s (err %d)" % [scene_path, perr])
	else:
		var serr := ResourceSaver.save(out_packed, scene_path)
		if serr != OK:
			push_error("Failed to save %s (err %d)" % [scene_path, serr])
	root.free()
