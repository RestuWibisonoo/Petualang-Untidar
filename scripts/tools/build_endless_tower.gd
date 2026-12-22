extends SceneTree

## build_endless_tower.gd
## Deterministic builder for scenes/dungeon/endless_tower.tscn (44x32 tiles = 704x512 px)
## AND idempotently adds the golden-blue Endless Spire WarpPortal + safe SpawnPoint 'from_tower'
## into scenes/world/dungeon_frontier.tscn!

const TILES_W: int = 44
const TILES_H: int = 32
const TILE_PX: int = 16


func _init() -> void:
	print("=== Building Endless Spire (10-Floor Tower) & Frontier Portal ===")
	_build_endless_tower_scene()
	_patch_dungeon_frontier_portal()
	print("=== Endless Spire built cleanly! ===")
	quit(0)


func _create_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	ts.add_physics_layer()
	ts.set_physics_layer_collision_layer(0, 1)
	ts.set_physics_layer_collision_mask(0, 0)

	var atlas := TileSetAtlasSource.new()
	atlas.texture = load("res://assets/tilesets/endless_tower_tileset.png") as Texture2D
	atlas.texture_region_size = Vector2i(16, 16)
	ts.add_source(atlas, 0)
	for y in range(2):
		for x in range(8):
			atlas.create_tile(Vector2i(x, y))
			if y == 1:
				var td := atlas.get_tile_data(Vector2i(x, y), 0)
				if td:
					td.add_collision_polygon(0)
					td.set_collision_polygon_points(0, 0, PackedVector2Array([
						Vector2(-8, -8), Vector2(8, -8), Vector2(8, 8), Vector2(-8, 8)
					]))
	return ts


func _build_endless_tower_scene() -> void:
	var root := EndlessTowerWorld.new()
	root.name = "EndlessTower"
	root.level_name = "Endless Spire (10F Tower)"
	root.bgm_track_id = &"combat_arena"
	root.map_bounds = Rect2(0.0, 0.0, float(TILES_W * TILE_PX), float(TILES_H * TILE_PX))
	root.clamp_camera_to_bounds = true

	var mod := CanvasModulate.new()
	mod.name = "TowerModulate"
	mod.color = Color(0.98, 1.0, 0.96, 1.0)
	root.add_child(mod)
	mod.owner = root

	# GroundLayer (44x32)
	var ground := TileMapLayer.new()
	ground.name = "GroundLayer"
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.tile_set = _create_tileset()
	root.add_child(ground)
	ground.owner = root

	# 4 symmetric marble pillars (2x2 tiles each) cleanly inside the spacious arena
	var pillar_cells: Dictionary = {}
	for pc in [Vector2i(11, 10), Vector2i(31, 10), Vector2i(11, 20), Vector2i(31, 20)]:
		for dx in range(2):
			for dy in range(2):
				pillar_cells[Vector2i(pc.x + dx, pc.y + dy)] = true

	for y in range(TILES_H):
		for x in range(TILES_W):
			var c := Vector2i(x, y)
			if x == 0 or y == 0 or x == TILES_W - 1 or y == TILES_H - 1:
				ground.set_cell(c, 0, Vector2i(0, 1)) # Sky void outer border
			elif x == 1 or y == 1 or x == TILES_W - 2 or y == TILES_H - 2:
				ground.set_cell(c, 0, Vector2i(3 if (x + y) % 4 == 0 else 1, 1)) # Solid tower wall
			elif pillar_cells.has(c):
				ground.set_cell(c, 0, Vector2i(2, 1)) # Solid ancient marble pillar
			elif x >= 20 and x <= 23 and y >= 4 and y <= 28:
				ground.set_cell(c, 0, Vector2i(2, 0)) # Royal carpet central aisle
			elif (x == 19 or x == 24) and y >= 4 and y <= 28:
				ground.set_cell(c, 0, Vector2i(6, 0)) # Gold trim
			elif abs(x - 22) <= 4 and abs(y - 15) <= 4:
				ground.set_cell(c, 0, Vector2i(7 if (x + y) % 2 == 0 else 1, 0)) # Sanctum center mosaic
			else:
				ground.set_cell(c, 0, Vector2i(0 if (x + y) % 3 != 0 else 4, 0)) # Sky marble floor

	# WorldBoundaries (safety perimeter)
	var bounds := StaticBody2D.new()
	bounds.name = "WorldBoundaries"
	bounds.collision_layer = 1
	bounds.collision_mask = 0
	root.add_child(bounds)
	bounds.owner = root
	var w_px: float = float(TILES_W * TILE_PX)
	var h_px: float = float(TILES_H * TILE_PX)
	var wall_specs := [
		[Vector2(w_px * 0.5, 16.0), Vector2(w_px, 32.0)],
		[Vector2(w_px * 0.5, h_px - 16.0), Vector2(w_px, 32.0)],
		[Vector2(16.0, h_px * 0.5), Vector2(32.0, h_px)],
		[Vector2(w_px - 16.0, h_px * 0.5), Vector2(32.0, h_px)],
	]
	for i in range(wall_specs.size()):
		var cs := CollisionShape2D.new()
		cs.name = "Wall_%d" % i
		var r := RectangleShape2D.new()
		r.size = wall_specs[i][1]
		cs.shape = r
		cs.position = wall_specs[i][0]
		bounds.add_child(cs)
		cs.owner = root

	# SpawnPoints
	var spawns := Node2D.new()
	spawns.name = "SpawnPoints"
	root.add_child(spawns)
	spawns.owner = root
	for sp_spec in [
		["default", Vector2(352.0, 424.0)],
		["from_frontier", Vector2(352.0, 424.0)],
		["kafra_outpost", Vector2(352.0, 424.0)],
	]:
		var m := Marker2D.new()
		m.name = String(sp_spec[0])
		m.position = sp_spec[1]
		spawns.add_child(m)
		m.owner = root

	# YSortEntities + Player + TowerEnemies container
	var ysort := Node2D.new()
	ysort.name = "YSortEntities"
	ysort.y_sort_enabled = true
	root.add_child(ysort)
	ysort.owner = root

	var player_scene := load("res://scenes/player/player.tscn") as PackedScene
	var pl := player_scene.instantiate()
	pl.name = "Player"
	pl.position = Vector2(352.0, 424.0)
	ysort.add_child(pl)
	pl.owner = root

	var enemies_holder := Node2D.new()
	enemies_holder.name = "TowerEnemies"
	enemies_holder.y_sort_enabled = true
	ysort.add_child(enemies_holder)
	enemies_holder.owner = root

	# Interactables: Ascend Portal (North), Tower Guide (South-West), Exit Portal (South)
	var inter := Node2D.new()
	inter.name = "Interactables"
	root.add_child(inter)
	inter.owner = root

	# 1. Northern Ascend Portal
	var ascend := Interactable.new()
	ascend.name = "TowerAscendPortal"
	ascend.position = Vector2(352.0, 84.0)
	ascend.interaction_text = "↑ Naik ke Lantai 2 [E]"
	var ac := CollisionShape2D.new()
	var ac_s := CircleShape2D.new()
	ac_s.radius = 24.0
	ac.shape = ac_s
	ascend.add_child(ac)
	var avis := Node2D.new()
	avis.name = "PortalVisual"
	var ring := Polygon2D.new()
	var rpts := PackedVector2Array()
	for i in range(16):
		var a: float = TAU * float(i) / 16.0
		rpts.append(Vector2(cos(a) * 18.0, sin(a) * 10.0))
	ring.polygon = rpts
	ring.color = Color(0.46, 0.88, 1.0, 0.65)
	avis.add_child(ring)
	var core := Polygon2D.new()
	var cpts := PackedVector2Array()
	for i in range(16):
		var a2: float = TAU * float(i) / 16.0
		cpts.append(Vector2(cos(a2) * 10.0, sin(a2) * 6.0))
	core.polygon = cpts
	core.color = Color(1.0, 0.90, 0.36, 0.90)
	avis.add_child(core)
	ascend.add_child(avis)
	inter.add_child(ascend)
	ascend.owner = root
	ac.owner = root
	avis.owner = root
	ring.owner = root
	core.owner = root

	# 2. Tower Guide NPC (Heal + Checkpoint Selector) at South-West
	var guide := Interactable.new()
	guide.name = "TowerGuideInteractable"
	guide.position = Vector2(264.0, 412.0)
	guide.interaction_text = "Tower Guide: Pulih & Checkpoint [E]"
	var gc := CollisionShape2D.new()
	var gc_s := CircleShape2D.new()
	gc_s.radius = 22.0
	gc.shape = gc_s
	guide.add_child(gc)
	var gspr := Sprite2D.new()
	gspr.name = "GuideSprite"
	gspr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gspr.texture = load("res://assets/mercenaries/merc_cleric.png") as Texture2D
	gspr.hframes = 4
	gspr.frame = 0
	gspr.position = Vector2(0.0, -8.0)
	guide.add_child(gspr)
	inter.add_child(guide)
	guide.owner = root
	gc.owner = root
	gspr.owner = root

	# 3. Exit Warp Portal back to Dungeon Frontier (South, >= 48px below south spawn!)
	var exit_wp := WarpPortal.new()
	exit_wp.name = "ExitToFrontierPortal"
	exit_wp.position = Vector2(352.0, 468.0)
	exit_wp.target_scene_path = "res://scenes/world/dungeon_frontier.tscn"
	exit_wp.target_spawn_point = &"from_tower"
	exit_wp.destination_label = "↓ Keluar ke Zona Dungeon"
	exit_wp.portal_color = Color(0.54, 0.86, 1.0, 1.0)
	inter.add_child(exit_wp)
	exit_wp.owner = root

	# HUD & TouchControls
	var hud := CanvasLayer.new()
	hud.name = "HUD"
	root.add_child(hud)
	hud.owner = root

	var tc_scene := load("res://scenes/ui/touch_controls.tscn") as PackedScene
	if tc_scene:
		var tc := tc_scene.instantiate()
		tc.name = "TouchControls"
		root.add_child(tc)
		tc.owner = root

	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		ResourceSaver.save(packed, "res://scenes/dungeon/endless_tower.tscn")
		print("  Saved: res://scenes/dungeon/endless_tower.tscn")
	else:
		push_error("Failed to pack endless_tower.tscn (err %d)" % err)
	root.free()


func _patch_dungeon_frontier_portal() -> void:
	var fpath := "res://scenes/world/dungeon_frontier.tscn"
	if not ResourceLoader.exists(fpath):
		return
	var packed := load(fpath) as PackedScene
	var root := packed.instantiate()
	var inter := root.get_node_or_null("YSortEntities/Interactables")
	if not inter:
		inter = root.get_node_or_null("Interactables")
	var spawns := root.get_node_or_null("SpawnPoints")
	var ground := root.get_node_or_null("GroundLayer") as TileMapLayer
	if not inter or not spawns or not ground:
		root.free()
		return

	# Clean any previous tower portal / spawn for idempotency
	for old_n in [inter.get_node_or_null("EndlessSpirePortal"), spawns.get_node_or_null("from_tower")]:
		if old_n:
			old_n.get_parent().remove_child(old_n)
			old_n.free()

	# Find BFS-reachable walkable position in west-north quadrant of Dungeon Frontier
	var start_pos := (spawns.get_child(0) as Node2D).position if spawns.get_child_count() > 0 else Vector2(128.0, 320.0)
	var portal_pos := Vector2(168.0, 168.0)
	var spawn_pos := Vector2(168.0, 224.0)
	var sc: Vector2i = ground.local_to_map(ground.to_local(start_pos))
	var visited: Dictionary = {}
	var q: Array[Vector2i] = [sc]
	visited[sc] = true
	var idx: int = 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while idx < q.size():
		var c := q[idx]
		idx += 1
		for d in dirs:
			var nb := c + d
			if not visited.has(nb) and ground.get_cell_source_id(nb) >= 0:
				var td := ground.get_cell_tile_data(nb)
				var blocked: bool = td != null and ground.tile_set.get_physics_layers_count() > 0 and td.get_collision_polygons_count(0) > 0
				if not blocked:
					visited[nb] = true
					q.append(nb)

	# Snap portal to closest reachable cell near (168, 168) that also has a reachable cell 56px south for from_tower!
	var best_d: float = INF
	for c_key in visited.keys():
		var c := c_key as Vector2i
		var wp: Vector2 = ground.to_global(ground.map_to_local(c))
		var south_cell := c + Vector2i(0, 4)
		if visited.has(south_cell):
			var dist: float = wp.distance_to(Vector2(168.0, 168.0))
			if dist < best_d:
				best_d = dist
				portal_pos = wp
				spawn_pos = ground.to_global(ground.map_to_local(south_cell))

	var wp_node := WarpPortal.new()
	wp_node.name = "EndlessSpirePortal"
	wp_node.position = portal_pos
	wp_node.target_scene_path = "res://scenes/dungeon/endless_tower.tscn"
	wp_node.target_spawn_point = &"from_frontier"
	wp_node.destination_label = "↑ Endless Spire (10F Tower)"
	wp_node.portal_color = Color(1.0, 0.86, 0.34, 1.0)
	inter.add_child(wp_node)
	wp_node.owner = root

	var sp_m := Marker2D.new()
	sp_m.name = "from_tower"
	sp_m.position = spawn_pos
	spawns.add_child(sp_m)
	sp_m.owner = root

	var out_p := PackedScene.new()
	if out_p.pack(root) == OK:
		ResourceSaver.save(out_p, fpath)
		print("  Patched dungeon_frontier.tscn: EndlessSpirePortal at %s, from_tower at %s (dist=%.1fpx)" % [str(portal_pos), str(spawn_pos), portal_pos.distance_to(spawn_pos)])
	root.free()
