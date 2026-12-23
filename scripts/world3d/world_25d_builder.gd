class_name World25DBuilder
extends RefCounted

## World25DBuilder.gd — Wave 20 HD-2D Remake (Octopath Traveler x RO Classic 2002 x Eastward)
## - Physics-driven tile classification (reads TileData collision polygons + exact biome atlas coords)
## - Exact TileSet Atlas-UV 3D ground mesh (preserves 100% of original 2D pixel art with half-texel inset!)
## - Sunken 3D rivers/pits with vertical bank skirts + elevated wooden bridges with side posts
## - Exact Collider-footprint 3D Campus Buildings with true 4-sided Hip Roofs, plinths, pilasters,
##   Masjid golden dome, open-pillar Kafra/Gazebo pavilions, and clean entrance canopies (0 PrismMesh!)
## - Octopath-style pixel-art Sprite3D trees using original crisp sprites + ground shadows + gentle wind sway

const PPM: float = 16.0

const WATER_SHADER_CODE: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;
uniform sampler2D water_tex : filter_nearest, repeat_enable;
uniform sampler2D foam_tex : filter_nearest, repeat_enable;
uniform vec4 tint_color : source_color = vec4(0.88, 0.96, 1.0, 0.84);
void fragment() {
	vec2 uv1 = UV + vec2(TIME * 0.04, TIME * 0.02);
	vec2 uv2 = UV * 1.35 - vec2(TIME * 0.028, -TIME * 0.024);
	vec4 w = texture(water_tex, uv1);
	vec4 f = texture(foam_tex, uv2);
	ALBEDO = mix(w.rgb, f.rgb, 0.24) * tint_color.rgb;
	ALPHA = tint_color.a;
}
"""

const WIND_GRASS_SHADER_CODE: String = """
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D albedo_tex : source_color, filter_nearest;
void vertex() {
	float sway = sin(TIME * 2.2 + NODE_POSITION_WORLD.x * 1.9 + NODE_POSITION_WORLD.z * 1.5) * 0.055;
	if (UV.y < 0.65) {
		VERTEX.x += sway * (1.0 - UV.y);
	}
}
void fragment() {
	vec4 c = texture(albedo_tex, UV);
	if (c.a < 0.48) discard;
	ALBEDO = c.rgb;
	ROUGHNESS = 0.96;
	SPECULAR = 0.0;
}
"""

static var _tex_cache: Dictionary = {}
static var _water_shader: Shader = null
static var _wind_shader: Shader = null


static func _get_tex(name: String) -> Texture2D:
	if _tex_cache.has(name):
		return _tex_cache[name] as Texture2D
	var path: String = "res://assets/world3d/%s" % name
	if ResourceLoader.exists(path):
		var t := load(path) as Texture2D
		if t:
			_tex_cache[name] = t
			return t
	return null


static func _make_std_mat(tex_name: String, uv_scale: float = 1.0, alpha_cut: bool = false, cull_off: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_tex(tex_name)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.96
	mat.metallic = 0.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	if alpha_cut:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.45
	if cull_off:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func _make_atlas_mat(atlas_tex: Texture2D) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = atlas_tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.96
	mat.metallic = 0.0
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return mat


static func detect_biome_profile(world: WorldBase) -> Dictionary:
	var base: String = world.scene_file_path.get_file().get_basename().to_lower() if not world.scene_file_path.is_empty() else world.name.to_snake_case()
	if base.contains("interior"):
		return {
			"kind": &"interior",
			"outdoor": false,
			"bg_color": Color(0.06, 0.07, 0.11, 1.0),
			"wall": "tex_building_wall_cream.png",
			"wall_cap": "tex_roof_slate.png",
			"bank": "tex_dungeon_wall.png",
			"horizon_tex": "tex_dungeon_floor.png",
			"scatter_grass": false,
		}
	if base.contains("endless_tower"):
		return {
			"kind": &"tower",
			"outdoor": false,
			"bg_color": Color(0.07, 0.09, 0.18, 1.0),
			"wall": "tex_stone_pillar.png",
			"wall_cap": "tex_tower_marble.png",
			"bank": "tex_stone_pillar.png",
			"horizon_tex": "tex_tower_marble.png",
			"scatter_grass": false,
		}
	if base.contains("pyramid"):
		return {
			"kind": &"pyramid",
			"outdoor": false,
			"bg_color": Color(0.10, 0.07, 0.05, 1.0),
			"wall": "tex_cliff_sandstone.png",
			"wall_cap": "tex_ruin_stone.png",
			"bank": "tex_cliff_sandstone.png",
			"horizon_tex": "tex_ruin_stone.png",
			"scatter_grass": false,
		}
	if base.contains("crypt") or base.contains("dungeon_floor") or base.contains("dungeon_room"):
		return {
			"kind": &"dungeon",
			"outdoor": false,
			"bg_color": Color(0.05, 0.06, 0.10, 1.0),
			"wall": "tex_dungeon_wall.png",
			"wall_cap": "tex_dungeon_floor.png",
			"bank": "tex_dungeon_wall.png",
			"horizon_tex": "tex_dungeon_floor.png",
			"scatter_grass": false,
		}
	if base.contains("sunscorch"):
		return {
			"kind": &"desert",
			"outdoor": true,
			"wall": "tex_cliff_sandstone.png",
			"wall_cap": "tex_desert_sand.png",
			"bank": "tex_cliff_sandstone.png",
			"horizon_tex": "tex_desert_sand.png",
			"scatter_grass": false,
		}
	if base.contains("moonshade"):
		return {
			"kind": &"forest",
			"outdoor": true,
			"wall": "tex_cliff_moss.png",
			"wall_cap": "tex_forest_moss.png",
			"bank": "tex_dirt_trail.png",
			"horizon_tex": "tex_forest_moss.png",
			"scatter_grass": true,
		}
	if base.contains("greenwind") or base.contains("wilds"):
		return {
			"kind": &"plains" if base.contains("greenwind") else &"wilds",
			"outdoor": true,
			"wall": "tex_cliff_rock.png",
			"wall_cap": "tex_grass_meadow.png",
			"bank": "tex_dirt_trail.png",
			"horizon_tex": "tex_grass_meadow.png",
			"scatter_grass": true,
		}
	if base.contains("frontier") or base.contains("combat_arena") or base.contains("training"):
		return {
			"kind": &"frontier",
			"outdoor": true,
			"wall": "tex_cliff_rock.png",
			"wall_cap": "tex_grass_lush.png",
			"bank": "tex_dirt_trail.png",
			"horizon_tex": "tex_grass_lush.png",
			"scatter_grass": true,
		}
	return {
		"kind": &"campus",
		"outdoor": true,
		"wall": "tex_cliff_rock.png",
		"wall_cap": "tex_grass_lush.png",
		"bank": "tex_dirt_trail.png",
		"horizon_tex": "tex_grass_lush.png",
		"scatter_grass": true,
	}


## Physics-driven + exact biome atlas tile classifier (100% faithful to every builder script!).
static func classify_tile(atlas: Vector2i, is_solid: bool, kind: StringName) -> StringName:
	if kind == &"campus":
		if not is_solid:
			return &"ground"
		if atlas == Vector2i(4, 1):
			return &"hedge"
		if atlas == Vector2i(15, 1):
			return &"fence_pillar"
		if atlas == Vector2i(6, 1) or atlas == Vector2i(14, 1):
			return &"fence"
		return &"wall"

	if kind in [&"plains", &"forest", &"desert", &"wilds"]:
		if atlas == Vector2i(0, 1) or atlas == Vector2i(1, 1):
			return &"water"
		if atlas == Vector2i(5, 0) and not is_solid:
			return &"bridge"
		if atlas == Vector2i(4, 1):
			return &"bush_wall"
		if is_solid:
			return &"cliff"
		return &"ground"

	if kind == &"interior":
		if is_solid:
			return &"interior_wall"
		return &"ground"

	# Dungeons, Crypt, Pyramid, Endless Spire, Frontier
	if not is_solid:
		if atlas == Vector2i(5, 0) and kind in [&"frontier", &"dungeon"]:
			return &"bridge"
		return &"ground"
	if atlas == Vector2i(0, 1) or atlas == Vector2i(1, 1):
		return &"water" if kind == &"frontier" else &"pit"
	return &"wall"


static func _is_pure_grass_tile(atlas: Vector2i, kind: StringName) -> bool:
	if kind == &"campus":
		return atlas in [Vector2i(0, 0), Vector2i(8, 0), Vector2i(9, 0), Vector2i(10, 0), Vector2i(13, 0)]
	if kind in [&"plains", &"forest", &"wilds", &"frontier"]:
		return atlas == Vector2i(0, 0) or atlas == Vector2i(1, 0)
	return false


static func build_world_3d(world: WorldBase, parent_root: Node3D) -> Dictionary:
	var profile: Dictionary = detect_biome_profile(world)
	var occludables: Array[Dictionary] = []
	var night_lights: Array[OmniLight3D] = []
	var portal_rings: Array[Node3D] = []
	var wind_trees: Array[Dictionary] = []
	var grass_spots: Array[Vector2] = []

	var terrain_root := Node3D.new()
	terrain_root.name = "Terrain3D"
	parent_root.add_child(terrain_root)

	var props_root := Node3D.new()
	props_root.name = "WorldProps3D"
	parent_root.add_child(props_root)

	var t_stats: Dictionary = _build_terrain_from_tilemap(world, profile, terrain_root, grass_spots)
	var grass_count: int = 0
	if bool(profile.get("scatter_grass", false)) and not grass_spots.is_empty():
		grass_count = _build_wild_grass_multimesh(grass_spots, terrain_root)

	var prop_stats: Dictionary = _build_scene_structures_and_props(
		world, profile, props_root, occludables, night_lights, portal_rings, wind_trees
	)

	if bool(profile.get("outdoor", true)):
		_build_horizon_apron(world, profile, terrain_root)

	return {
		"profile": profile,
		"occludable_buildings": occludables,
		"night_lights": night_lights,
		"portal_rings": portal_rings,
		"wind_trees": wind_trees,
		"stats": {
			"tiles": int(t_stats.get("tiles", 0)),
			"ground_tiles": int(t_stats.get("ground", 0)),
			"water_tiles": int(t_stats.get("water", 0)),
			"hedge_tiles": int(t_stats.get("hedge", 0)),
			"fence_tiles": int(t_stats.get("fence", 0)),
			"wall_tiles": int(t_stats.get("wall", 0)),
			"grass_tufts": grass_count,
			"buildings": int(prop_stats.get("buildings", 0)),
			"trees": int(prop_stats.get("trees", 0)),
			"portals": int(prop_stats.get("portals", 0)),
		},
	}


static func _build_horizon_apron(world: WorldBase, profile: Dictionary, terrain_root: Node3D) -> void:
	var mb: Rect2 = world.map_bounds
	var cx: float = (mb.position.x + mb.size.x * 0.5) / PPM
	var cz: float = (mb.position.y + mb.size.y * 0.5) / PPM
	var apron := MeshInstance3D.new()
	apron.name = "HorizonGroundApron"
	var pm := PlaneMesh.new()
	pm.size = Vector2(maxf(160.0, mb.size.x / PPM + 110.0), maxf(160.0, mb.size.y / PPM + 110.0))
	apron.mesh = pm
	apron.position = Vector3(cx, -0.48, cz)
	var mat := _make_std_mat(String(profile.get("horizon_tex", "tex_grass_lush.png")), 34.0)
	mat.albedo_color = Color(0.86, 0.90, 0.86, 1.0)
	apron.material_override = mat
	terrain_root.add_child(apron)


static func _build_terrain_from_tilemap(
	world: WorldBase,
	profile: Dictionary,
	terrain_root: Node3D,
	out_grass_spots: Array[Vector2]
) -> Dictionary:
	var ground_layer: TileMapLayer = world.ground_layer
	if not ground_layer:
		ground_layer = world.get_node_or_null("GroundLayer") as TileMapLayer
	if not ground_layer:
		var mb := world.map_bounds
		var fallback := MeshInstance3D.new()
		fallback.name = "FallbackFloor3D"
		var pm := PlaneMesh.new()
		pm.size = Vector2(maxf(12.0, mb.size.x / PPM), maxf(12.0, mb.size.y / PPM))
		fallback.mesh = pm
		fallback.position = Vector3((mb.position.x + mb.size.x * 0.5) / PPM, 0.0, (mb.position.y + mb.size.y * 0.5) / PPM)
		fallback.material_override = _make_std_mat(String(profile.get("horizon_tex", "tex_grass_lush.png")), 8.0)
		terrain_root.add_child(fallback)
		return {"tiles": 1, "ground": 1, "water": 0, "hedge": 0, "fence": 0, "wall": 0}

	var used_cells: Array[Vector2i] = ground_layer.get_used_cells()
	if used_cells.is_empty():
		return {"tiles": 0, "ground": 0, "water": 0, "hedge": 0, "fence": 0, "wall": 0}

	var kind: StringName = profile["kind"] as StringName
	var buckets: Dictionary = {
		&"ground": [],
		&"bridge": [],
		&"water": [],
		&"pit": [],
		&"hedge": [],
		&"fence": [],
		&"fence_pillar": [],
		&"bush_wall": [],
		&"cliff": [],
		&"wall": [],
		&"interior_wall": [],
	}
	var sunken_set: Dictionary = {}
	var solid_sets: Dictionary = {
		&"hedge": {}, &"fence": {}, &"fence_pillar": {},
		&"bush_wall": {}, &"cliff": {}, &"wall": {}, &"interior_wall": {},
	}

	for cell in used_cells:
		var atlas: Vector2i = ground_layer.get_cell_atlas_coords(cell)
		var td: TileData = ground_layer.get_cell_tile_data(cell)
		var is_solid: bool = (td != null and td.get_collision_polygons_count(0) > 0)
		var cat: StringName = classify_tile(atlas, is_solid, kind)
		(buckets[cat] as Array).append(cell)
		if cat == &"water" or cat == &"pit":
			sunken_set[cell] = true
		elif solid_sets.has(cat):
			(solid_sets[cat] as Dictionary)[cell] = true
		elif cat == &"ground" and _is_pure_grass_tile(atlas, kind) and ((cell.x * 73 + cell.y * 137) % 9 == 0):
			out_grass_spots.append(Vector2((float(cell.x) + 0.5) * PPM, (float(cell.y) + 0.5) * PPM))

	# 1. EXACT ATLAS-UV GROUND MESH (Octopath Traveler HD-2D crisp original pixel art!)
	var ground_cells: Array = buckets[&"ground"] as Array
	if not ground_cells.is_empty():
		var g_mesh := _build_exact_atlas_ground_mesh(ground_layer, ground_cells, 0.0, "Surface_GroundAtlas")
		if g_mesh:
			terrain_root.add_child(g_mesh)

	# Optional secondary TileMapLayers (WallDecorationLayer, YSortEntities/SolidObjectsLayer, etc.):
	# walkable cells -> exact atlas overlay; solid cells -> 3D hedges, fences, pillars & interior walls!
	var extra_layers: Array[TileMapLayer] = []
	var deco_layer := world.wall_deco_layer if world.wall_deco_layer else (world.get_node_or_null("WallDecorationLayer") as TileMapLayer)
	if deco_layer and deco_layer != ground_layer:
		extra_layers.append(deco_layer)
	for parent_scan in [world, world.y_sort_entities if world.y_sort_entities else world.get_node_or_null("YSortEntities")]:
		if parent_scan:
			for ch in parent_scan.get_children():
				if ch is TileMapLayer and ch != ground_layer and not extra_layers.has(ch):
					extra_layers.append(ch as TileMapLayer)

	var deco_idx: int = 0
	for xl in extra_layers:
		if xl.get_used_cells().is_empty():
			continue
		var is_solid_layer_hint: bool = xl.name.to_lower().contains("solid") or xl.name.to_lower().contains("wall")
		var deco_walkable: Array = []
		for dc in xl.get_used_cells():
			var dtd: TileData = xl.get_cell_tile_data(dc)
			var dis_solid: bool = (dtd != null and dtd.get_collision_polygons_count(0) > 0)
			if not dis_solid and not (is_solid_layer_hint and xl.name.to_lower().contains("solid")):
				deco_walkable.append(dc)
			else:
				var datlas: Vector2i = xl.get_cell_atlas_coords(dc)
				var dcat: StringName = classify_tile(datlas, true, kind)
				if solid_sets.has(dcat):
					var sdict: Dictionary = solid_sets[dcat] as Dictionary
					if not sdict.has(dc):
						sdict[dc] = true
						(buckets[dcat] as Array).append(dc)
		if not deco_walkable.is_empty():
			deco_idx += 1
			var d_mesh := _build_exact_atlas_ground_mesh(xl, deco_walkable, 0.008 * float(deco_idx), "Surface_DecoAtlas_%d" % deco_idx)
			if d_mesh:
				terrain_root.add_child(d_mesh)

	# 2. SUNKEN WATER & VERTICAL RIVERBANK SKIRTS
	var water_cells: Array = buckets[&"water"] as Array
	if not water_cells.is_empty():
		var bed_mat := _make_std_mat("tex_dirt_trail.png", 1.0)
		bed_mat.albedo_color = Color(0.26, 0.42, 0.52, 1.0)
		var bed := _build_flat_tile_mesh(water_cells, -0.36, bed_mat)
		bed.name = "WaterBed3D"
		terrain_root.add_child(bed)

		if not _water_shader:
			_water_shader = Shader.new()
			_water_shader.code = WATER_SHADER_CODE
		var wmat := ShaderMaterial.new()
		wmat.shader = _water_shader
		wmat.set_shader_parameter("water_tex", _get_tex("tex_water_surface.png"))
		wmat.set_shader_parameter("foam_tex", _get_tex("tex_water_foam.png"))
		var wsurf := _build_flat_tile_mesh(water_cells, -0.12, wmat)
		wsurf.name = "WaterSurface3D"
		wsurf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		terrain_root.add_child(wsurf)

	# 3. SUNKEN DUNGEON PITS
	var pit_cells: Array = buckets[&"pit"] as Array
	if not pit_cells.is_empty():
		var pit_mat := StandardMaterial3D.new()
		pit_mat.albedo_color = Color(0.05, 0.06, 0.10, 1.0)
		pit_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var pit_floor := _build_flat_tile_mesh(pit_cells, -0.45, pit_mat)
		pit_floor.name = "PitFloor3D"
		terrain_root.add_child(pit_floor)

	if not sunken_set.is_empty():
		var bank_mat := _make_std_mat(String(profile.get("bank", "tex_dirt_trail.png")), 1.0)
		var bank_depth: float = -0.36 if not water_cells.is_empty() else -0.45
		_build_sunken_bank_skirts(sunken_set, bank_depth, bank_mat, terrain_root)

	# 4. ELEVATED WOODEN BRIDGES + UNDER-BRIDGE WATER
	var bridge_cells: Array = buckets[&"bridge"] as Array
	if not bridge_cells.is_empty():
		var br := _build_flat_tile_mesh(bridge_cells, 0.07, _make_std_mat("tex_wood_bridge.png", 1.0))
		br.name = "BridgeDeck3D"
		terrain_root.add_child(br)
		if not _water_shader:
			_water_shader = Shader.new()
			_water_shader.code = WATER_SHADER_CODE
		var wmat_b := ShaderMaterial.new()
		wmat_b.shader = _water_shader
		wmat_b.set_shader_parameter("water_tex", _get_tex("tex_water_surface.png"))
		wmat_b.set_shader_parameter("foam_tex", _get_tex("tex_water_foam.png"))
		var under_w := _build_flat_tile_mesh(bridge_cells, -0.12, wmat_b)
		under_w.name = "BridgeUnderWater3D"
		terrain_root.add_child(under_w)

	# 5. ACCURATELY HEIGHT-GRADED 3D HEDGES, FENCES, BUSHES, CLIFFS & WALLS
	var hedge_cells: Array = buckets[&"hedge"] as Array
	if not hedge_cells.is_empty():
		var hmat := _make_std_mat("tex_grass_lush.png", 1.0)
		hmat.albedo_color = Color(0.82, 0.98, 0.76, 1.0)
		_build_extruded_blocks(hedge_cells, solid_sets[&"hedge"] as Dictionary, 0.62, hmat, hmat, terrain_root, "Hedges3D")

	var fence_cells: Array = buckets[&"fence"] as Array
	if not fence_cells.is_empty():
		var fside := _make_std_mat("tex_building_wall_cream.png" if kind == &"campus" else "tex_dungeon_wall.png", 1.0)
		fside.albedo_color = Color(0.86, 0.84, 0.78, 1.0) if kind == &"campus" else Color(0.76, 0.74, 0.72, 1.0)
		var fcap := _make_std_mat("tex_roof_slate.png" if kind == &"campus" else "tex_campus_plaza.png", 1.0)
		if kind == &"campus":
			fcap.albedo_color = Color(0.46, 0.48, 0.54, 1.0)
		var fh: float = 0.78 if kind == &"campus" else 0.88
		_build_extruded_blocks(fence_cells, solid_sets[&"fence"] as Dictionary, fh, fside, fcap, terrain_root, "Fences3D")

	var pillar_cells: Array = buckets[&"fence_pillar"] as Array
	if not pillar_cells.is_empty():
		var pside := _make_std_mat("tex_stone_pillar.png", 1.0)
		var pcap := _make_std_mat("tex_roof_gold_dome.png", 1.0)
		_build_extruded_blocks(pillar_cells, solid_sets[&"fence_pillar"] as Dictionary, 1.15, pside, pcap, terrain_root, "FencePillars3D")

	var bush_cells: Array = buckets[&"bush_wall"] as Array
	if not bush_cells.is_empty():
		var bmat := _make_std_mat("tex_forest_moss.png" if kind == &"forest" else "tex_grass_lush.png", 1.0)
		bmat.albedo_color = Color(0.72, 0.92, 0.68, 1.0)
		_build_extruded_blocks(bush_cells, solid_sets[&"bush_wall"] as Dictionary, 0.85, bmat, bmat, terrain_root, "BushWalls3D")

	var cliff_cells: Array = buckets[&"cliff"] as Array
	if not cliff_cells.is_empty():
		var cside := _make_std_mat(String(profile.get("wall", "tex_cliff_rock.png")), 1.0)
		var ccap := _make_std_mat(String(profile.get("wall_cap", "tex_grass_lush.png")), 1.0)
		_build_extruded_blocks(cliff_cells, solid_sets[&"cliff"] as Dictionary, 1.55, cside, ccap, terrain_root, "Cliffs3D")

	var wall_cells: Array = buckets[&"wall"] as Array
	if not wall_cells.is_empty():
		var wside := _make_std_mat(String(profile.get("wall", "tex_dungeon_wall.png")), 1.0)
		var wcap := _make_std_mat(String(profile.get("wall_cap", "tex_dungeon_floor.png")), 1.0)
		var wh: float = 1.40 if kind == &"campus" else 2.0
		_build_extruded_blocks(wall_cells, solid_sets[&"wall"] as Dictionary, wh, wside, wcap, terrain_root, "Walls3D")

	var int_wall_cells: Array = buckets[&"interior_wall"] as Array
	if not int_wall_cells.is_empty():
		var iw_side := _make_std_mat("tex_building_wall_cream.png", 1.0)
		var iw_cap := _make_std_mat("tex_roof_slate.png", 1.0)
		iw_cap.albedo_color = Color(0.36, 0.34, 0.40, 1.0)
		_build_extruded_blocks(int_wall_cells, solid_sets[&"interior_wall"] as Dictionary, 1.55, iw_side, iw_cap, terrain_root, "InteriorWalls3D")

	return {
		"tiles": used_cells.size(),
		"ground": ground_cells.size(),
		"water": water_cells.size(),
		"hedge": hedge_cells.size(),
		"fence": fence_cells.size() + pillar_cells.size(),
		"wall": cliff_cells.size() + wall_cells.size() + int_wall_cells.size(),
	}


static func _build_exact_atlas_ground_mesh(layer: TileMapLayer, cells: Array, y_elev: float, mesh_name: String) -> MeshInstance3D:
	if not layer.tile_set:
		return null
	var first_src_id: int = layer.get_cell_source_id(cells[0] as Vector2i)
	if first_src_id < 0:
		return null
	var atlas_src := layer.tile_set.get_source(first_src_id) as TileSetAtlasSource
	if not atlas_src or not atlas_src.texture:
		return null
	var atlas_tex: Texture2D = atlas_src.texture
	var tw: float = maxf(1.0, float(atlas_tex.get_width()))
	var th: float = maxf(1.0, float(atlas_tex.get_height()))
	var eps_u: float = 0.5 / tw
	var eps_v: float = 0.5 / th

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.UP

	for c_v in cells:
		var c: Vector2i = c_v as Vector2i
		var ac: Vector2i = layer.get_cell_atlas_coords(c)
		var reg: Rect2i = atlas_src.get_tile_texture_region(ac)
		if reg.size.x <= 0 or reg.size.y <= 0:
			continue
		var u0: float = float(reg.position.x) / tw + eps_u
		var v0: float = float(reg.position.y) / th + eps_v
		var u1: float = float(reg.position.x + reg.size.x) / tw - eps_u
		var v1: float = float(reg.position.y + reg.size.y) / th - eps_v
		var x0: float = float(c.x)
		var z0: float = float(c.y)
		var x1: float = x0 + 1.0
		var z1: float = z0 + 1.0
		_add_quad(
			st,
			Vector3(x0, y_elev, z0), Vector3(x1, y_elev, z0),
			Vector3(x1, y_elev, z1), Vector3(x0, y_elev, z1),
			up,
			Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)
		)

	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = st.commit()
	mi.material_override = _make_atlas_mat(atlas_tex)
	return mi


static func _build_sunken_bank_skirts(sunken_set: Dictionary, depth_y: float, mat: Material, parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_any: bool = false
	for c_v in sunken_set.keys():
		var c: Vector2i = c_v as Vector2i
		var x0: float = float(c.x)
		var z0: float = float(c.y)
		var x1: float = x0 + 1.0
		var z1: float = z0 + 1.0
		# North bank faces +Z into sunken cell
		if not sunken_set.has(Vector2i(c.x, c.y - 1)):
			has_any = true
			_add_quad(st, Vector3(x0, 0.0, z0), Vector3(x1, 0.0, z0), Vector3(x1, depth_y, z0), Vector3(x0, depth_y, z0), Vector3(0, 0, 1), Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 0.4), Vector2(0, 0.4))
		# South bank faces -Z into sunken cell
		if not sunken_set.has(Vector2i(c.x, c.y + 1)):
			has_any = true
			_add_quad(st, Vector3(x1, 0.0, z1), Vector3(x0, 0.0, z1), Vector3(x0, depth_y, z1), Vector3(x1, depth_y, z1), Vector3(0, 0, -1), Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 0.4), Vector2(0, 0.4))
		# West bank faces +X into sunken cell
		if not sunken_set.has(Vector2i(c.x - 1, c.y)):
			has_any = true
			_add_quad(st, Vector3(x0, 0.0, z1), Vector3(x0, 0.0, z0), Vector3(x0, depth_y, z0), Vector3(x0, depth_y, z1), Vector3(1, 0, 0), Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 0.4), Vector2(0, 0.4))
		# East bank faces -X into sunken cell
		if not sunken_set.has(Vector2i(c.x + 1, c.y)):
			has_any = true
			_add_quad(st, Vector3(x1, 0.0, z0), Vector3(x1, 0.0, z1), Vector3(x1, depth_y, z1), Vector3(x1, depth_y, z0), Vector3(-1, 0, 0), Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 0.4), Vector2(0, 0.4))
	if has_any:
		var mi := MeshInstance3D.new()
		mi.name = "SunkenBankSkirts3D"
		mi.mesh = st.commit()
		mi.material_override = mat
		parent.add_child(mi)


static func _add_quad(st: SurfaceTool, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, n: Vector3, uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2) -> void:
	st.set_normal(n)
	st.set_uv(uv0)
	st.add_vertex(p0)
	st.set_uv(uv1)
	st.add_vertex(p1)
	st.set_uv(uv2)
	st.add_vertex(p2)

	st.set_uv(uv0)
	st.add_vertex(p0)
	st.set_uv(uv2)
	st.add_vertex(p2)
	st.set_uv(uv3)
	st.add_vertex(p3)


static func _build_flat_tile_mesh(cells: Array, y_elev: float, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector3.UP
	for c_v in cells:
		var c: Vector2i = c_v as Vector2i
		var x0: float = float(c.x)
		var z0: float = float(c.y)
		var x1: float = x0 + 1.0
		var z1: float = z0 + 1.0
		_add_quad(
			st,
			Vector3(x0, y_elev, z0), Vector3(x1, y_elev, z0),
			Vector3(x1, y_elev, z1), Vector3(x0, y_elev, z1),
			up,
			Vector2(x0 * 0.25, z0 * 0.25), Vector2(x1 * 0.25, z0 * 0.25),
			Vector2(x1 * 0.25, z1 * 0.25), Vector2(x0 * 0.25, z1 * 0.25)
		)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


static func _build_extruded_blocks(
	cells: Array,
	block_set: Dictionary,
	h: float,
	side_mat: Material,
	cap_mat: Material,
	parent: Node3D,
	group_name: String
) -> void:
	var st_side := SurfaceTool.new()
	st_side.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_cap := SurfaceTool.new()
	st_cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_sides: bool = false

	for c_v in cells:
		var c: Vector2i = c_v as Vector2i
		var x0: float = float(c.x)
		var z0: float = float(c.y)
		var x1: float = x0 + 1.0
		var z1: float = z0 + 1.0
		_add_quad(
			st_cap,
			Vector3(x0, h, z0), Vector3(x1, h, z0), Vector3(x1, h, z1), Vector3(x0, h, z1),
			Vector3.UP,
			Vector2(x0 * 0.25, z0 * 0.25), Vector2(x1 * 0.25, z0 * 0.25),
			Vector2(x1 * 0.25, z1 * 0.25), Vector2(x0 * 0.25, z1 * 0.25)
		)
		if not block_set.has(Vector2i(c.x, c.y + 1)):
			has_sides = true
			_add_quad(st_side, Vector3(x0, h, z1), Vector3(x1, h, z1), Vector3(x1, 0.0, z1), Vector3(x0, 0.0, z1), Vector3(0, 0, 1), Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 1))
		if not block_set.has(Vector2i(c.x, c.y - 1)):
			has_sides = true
			_add_quad(st_side, Vector3(x1, h, z0), Vector3(x0, h, z0), Vector3(x0, 0.0, z0), Vector3(x1, 0.0, z0), Vector3(0, 0, -1), Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 1))
		if not block_set.has(Vector2i(c.x + 1, c.y)):
			has_sides = true
			_add_quad(st_side, Vector3(x1, h, z1), Vector3(x1, h, z0), Vector3(x1, 0.0, z0), Vector3(x1, 0.0, z1), Vector3(1, 0, 0), Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 1))
		if not block_set.has(Vector2i(c.x - 1, c.y)):
			has_sides = true
			_add_quad(st_side, Vector3(x0, h, z0), Vector3(x0, h, z1), Vector3(x0, 0.0, z1), Vector3(x0, 0.0, z0), Vector3(-1, 0, 0), Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 1))

	var cap_mi := MeshInstance3D.new()
	cap_mi.name = "%s_Caps" % group_name
	cap_mi.mesh = st_cap.commit()
	cap_mi.material_override = cap_mat
	parent.add_child(cap_mi)

	if has_sides:
		var side_mi := MeshInstance3D.new()
		side_mi.name = "%s_Sides" % group_name
		side_mi.mesh = st_side.commit()
		side_mi.material_override = side_mat
		parent.add_child(side_mi)


static func _build_wild_grass_multimesh(spots: Array[Vector2], terrain_root: Node3D) -> int:
	var max_tufts: int = mini(spots.size(), 180)
	if max_tufts <= 0:
		return 0

	# Tasteful subtle grass tufts (hw=0.22, hh=0.26 — blends naturally without cluttering paths!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw: float = 0.22
	var hh: float = 0.26
	_add_quad(st, Vector3(-hw, hh, 0), Vector3(hw, hh, 0), Vector3(hw, 0, 0), Vector3(-hw, 0, 0), Vector3(0, 0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	_add_quad(st, Vector3(0, hh, -hw), Vector3(0, hh, hw), Vector3(0, 0, hw), Vector3(0, 0, -hw), Vector3(1, 0, 0), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	var tuft_mesh := st.commit()

	if not _wind_shader:
		_wind_shader = Shader.new()
		_wind_shader.code = WIND_GRASS_SHADER_CODE

	var grass_spots_plain: Array[Vector2] = []
	var flower_spots: Array[Vector2] = []
	var stride: int = maxi(1, int(spots.size() / max_tufts))
	for i in range(0, spots.size(), stride):
		if grass_spots_plain.size() + flower_spots.size() >= max_tufts:
			break
		if (i % 5) == 0:
			flower_spots.append(spots[i])
		else:
			grass_spots_plain.append(spots[i])

	var total_added: int = 0
	for pair in [
		[grass_spots_plain, "foliage_tall_grass.png", "WildGrassMultiMesh"],
		[flower_spots, "foliage_flowers.png", "WildFlowersMultiMesh"],
	]:
		var list_p: Array = pair[0] as Array
		if list_p.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = tuft_mesh
		mm.instance_count = list_p.size()
		for idx in range(list_p.size()):
			var p2: Vector2 = list_p[idx] as Vector2
			var hash_v: int = int(absf(p2.x * 13.0 + p2.y * 37.0))
			var ang: float = float(hash_v % 360) * PI / 180.0
			var sc: float = 0.82 + float(hash_v % 26) * 0.01
			var xf := Transform3D(Basis(Vector3.UP, ang).scaled(Vector3(sc, sc, sc)), Vector3(p2.x / PPM, 0.0, p2.y / PPM))
			mm.set_instance_transform(idx, xf)
		var mmi := MultiMeshInstance3D.new()
		mmi.name = String(pair[2])
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var smat := ShaderMaterial.new()
		smat.shader = _wind_shader
		smat.set_shader_parameter("albedo_tex", _get_tex(String(pair[1])))
		mmi.material_override = smat
		terrain_root.add_child(mmi)
		total_added += list_p.size()
	return total_added


static func _build_scene_structures_and_props(
	world: WorldBase,
	profile: Dictionary,
	props_root: Node3D,
	occludables: Array[Dictionary],
	night_lights: Array[OmniLight3D],
	portal_rings: Array[Node3D],
	wind_trees: Array[Dictionary]
) -> Dictionary:
	var buildings_cnt: int = 0
	var trees_cnt: int = 0
	var portals_cnt: int = 0
	var is_interior: bool = (profile["kind"] as StringName) == &"interior"

	var ys := world.y_sort_entities
	if not ys:
		ys = world.get_node_or_null("YSortEntities") as Node2D
	if not ys:
		return {"buildings": 0, "trees": 0, "portals": 0}

	var queue: Array[Node] = []
	for ch in ys.get_children():
		queue.append(ch)
	var inter_top := world.get_node_or_null("Interactables")
	if inter_top:
		for ch in inter_top.get_children():
			queue.append(ch)

	while not queue.is_empty():
		var n: Node = queue.pop_front()
		if n is Player or n is BaseEnemy or n is NPC or n is PetCompanion or n is MercenaryCompanion:
			continue
		if n is WorldItem or n is MiningNode or n is FishingSpot or n is TreasureChest or n is BreakableProp:
			continue
		if n is WarpPortal or n is Door:
			_spawn_3d_portal_beacon(n as Node2D, props_root, portal_rings)
			portals_cnt += 1
			continue

		var lname: String = n.name.to_lower()
		if n.get_class() == "Node2D" and (lname in ["buildings", "props", "campusprops", "interactables", "trees", "decorations", "lamps", "nature", "landmarks", "environment", "furniture"]):
			for sub in n.get_children():
				queue.append(sub)
			continue

		if not (n is Node2D):
			continue
		var n2d := n as Node2D
		var sp := _find_first_sprite(n2d)
		if not sp or not sp.texture:
			continue
		var tsz: Vector2 = sp.texture.get_size() * sp.scale.abs()
		var p3: Vector3 = OrbitCamera3D.world_2d_to_3d(n2d.global_position, 0.0)
		var tpath: String = sp.texture.resource_path.to_lower() if sp.texture else ""
		var tag: String = lname + " " + tpath

		# 1. Kafra / Static Character NPCs -> NEVER turned into buildings! Render as crisp character billboard
		var is_static_npc: bool = (
			lname.contains("npc")
			or lname.contains("attendant")
			or (lname.contains("kafra") and n2d.has_method("interact"))
		)
		if is_static_npc:
			_spawn_3d_character_billboard(n2d, sp, p3, props_root)
			continue

		# 2. Explicit Props / Furniture / Signs / Gates -> NEVER turned into buildings!
		var is_prop_excluded: bool = (
			"board" in lname or "flagpole" in lname or "signpost" in lname
			or "table" in lname or "planter" in lname or "atmbooth" in lname
			or "portalgate" in lname or "gatepillar" in lname or "pillar" in lname
			or "monument" in lname or "fountain" in lname or "busshelter" in lname
			or "windmill" in lname or "fence" in lname or "bench" in lname
			or "crate" in lname or "barrel" in lname
		)

		var is_tree: bool = ("tree" in tag or "pohon" in tag or "banyan" in tag or "beringin" in tag or "flamboyan" in tag or "pine" in tag or "palm" in tag or "bamboo" in tag or "oak" in tag or "bush" in tag or "semak" in tag or "hedge" in tag)
		var is_lamp: bool = ("lamp" in tag or "lentera" in tag or "brazier" in tag or "campfire" in tag or "torch" in tag or "api" in tag or "obor" in tag)

		# 3. Strict Building Classification (exact Campus landmarks, Buildings container, bldg_* sprites, or explicit Gazebo/KafraTent pavilions)
		var parent_is_buildings: bool = (n2d.get_parent() != null and n2d.get_parent().name == "Buildings")
		var is_explicit_pavilion: bool = (lname.begins_with("gazebo") or lname == "kafratent" or lname.begins_with("kafra_tent"))
		var is_building: bool = (
			not is_interior
			and not is_tree
			and not is_lamp
			and not is_prop_excluded
			and (
				n2d.is_in_group(&"landmark")
				or parent_is_buildings
				or "assets/buildings/" in tpath
				or is_explicit_pavilion
			)
		)

		if is_building:
			_spawn_3d_building(n2d, sp, lname, tpath, tag, tsz, p3, props_root, occludables)
			buildings_cnt += 1
		elif is_tree:
			_spawn_3d_pixel_tree(n2d, sp, p3, props_root, wind_trees)
			trees_cnt += 1
		elif is_lamp:
			_spawn_3d_lamp(tag, sp, p3, props_root, night_lights)
		else:
			_spawn_3d_static_billboard(n2d, sp, p3, props_root)

	return {"buildings": buildings_cnt, "trees": trees_cnt, "portals": portals_cnt}


static func _find_first_sprite(n: Node) -> Sprite2D:
	if n is Sprite2D:
		return n as Sprite2D
	for ch in n.get_children():
		if ch is Sprite2D:
			var cn: String = ch.name.to_lower()
			if "shadow" in cn or "glow" in cn:
				continue
			return ch as Sprite2D
	return null


## Reads exact 1:1 footprint (center_x, center_z, width, depth) from the building's CollisionShape2D!
static func _extract_building_footprint(n2d: Node2D, tsz: Vector2, fallback_p3: Vector3) -> Dictionary:
	for ch in n2d.get_children():
		if ch is CollisionShape2D:
			var csh := ch as CollisionShape2D
			if csh.shape is RectangleShape2D:
				var r := csh.shape as RectangleShape2D
				var world_center_2d: Vector2 = n2d.global_position + csh.position
				return {
					"center": OrbitCamera3D.world_2d_to_3d(world_center_2d, 0.0),
					"w": clampf(r.size.x / PPM, 2.0, 40.0),
					"d": clampf(r.size.y / PPM, 1.8, 18.0),
				}
	return {
		"center": fallback_p3,
		"w": clampf(tsz.x / PPM * 0.85, 2.2, 40.0),
		"d": clampf(tsz.y / PPM * 0.55, 1.8, 18.0),
	}


## Builds a world-space UV architectural building body mesh (ZERO squished side windows!).
static func _build_architectural_wall_mesh(w: float, h: float, d: float) -> ArrayMesh:
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var hd: float = d * 0.5
	var u_fb: float = maxf(1.0, w * 0.40)
	var u_lr: float = maxf(1.0, d * 0.40)
	var v_h: float = maxf(1.0, h * 0.42)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Front (+Z)
	_add_quad(st, Vector3(-hw, hh, hd), Vector3(hw, hh, hd), Vector3(hw, -hh, hd), Vector3(-hw, -hh, hd), Vector3(0, 0, 1), Vector2(0, 0), Vector2(u_fb, 0), Vector2(u_fb, v_h), Vector2(0, v_h))
	# Back (-Z)
	_add_quad(st, Vector3(hw, hh, -hd), Vector3(-hw, hh, -hd), Vector3(-hw, -hh, -hd), Vector3(hw, -hh, -hd), Vector3(0, 0, -1), Vector2(0, 0), Vector2(u_fb, 0), Vector2(u_fb, v_h), Vector2(0, v_h))
	# Right (+X)
	_add_quad(st, Vector3(hw, hh, hd), Vector3(hw, hh, -hd), Vector3(hw, -hh, -hd), Vector3(hw, -hh, hd), Vector3(1, 0, 0), Vector2(0, 0), Vector2(u_lr, 0), Vector2(u_lr, v_h), Vector2(0, v_h))
	# Left (-X)
	_add_quad(st, Vector3(-hw, hh, -hd), Vector3(-hw, hh, hd), Vector3(-hw, -hh, hd), Vector3(-hw, -hh, -hd), Vector3(-1, 0, 0), Vector2(0, 0), Vector2(u_lr, 0), Vector2(u_lr, v_h), Vector2(0, v_h))
	# Top (+Y)
	_add_quad(st, Vector3(-hw, hh, -hd), Vector3(hw, hh, -hd), Vector3(hw, hh, hd), Vector3(-hw, hh, hd), Vector3.UP, Vector2(0, 0), Vector2(u_fb, 0), Vector2(u_fb, u_lr), Vector2(0, u_lr))
	return st.commit()


## Builds a true 4-sided overhanging Hip Roof ArrayMesh with outward-upward normals (ZERO PrismMesh!).
static func _build_hip_roof_mesh(w: float, d: float, roof_h: float, overhang: float = 0.42) -> ArrayMesh:
	var hw: float = w * 0.5 + overhang
	var hd: float = d * 0.5 + overhang
	var ridge_hw: float = maxf(0.18, hw - minf(hw, hd) * 0.72)
	var ridge_hd: float = maxf(0.18, hd - minf(hw, hd) * 0.72)
	if hw >= hd:
		ridge_hd = 0.0
	else:
		ridge_hw = 0.0

	var fl := Vector3(-hw, 0.0, hd)
	var fr := Vector3(hw, 0.0, hd)
	var br := Vector3(hw, 0.0, -hd)
	var bl := Vector3(-hw, 0.0, -hd)
	var rl := Vector3(-ridge_hw, roof_h, ridge_hd)
	var rr := Vector3(ridge_hw, roof_h, ridge_hd)
	var rbl := Vector3(-ridge_hw, roof_h, -ridge_hd)
	var rbr := Vector3(ridge_hw, roof_h, -ridge_hd)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Godot CW front-face outward normal = (c - a).cross(b - a) -> points strictly UP & OUT (n.y > 0.1)!
	var add_tri := func(a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2) -> void:
		var n: Vector3 = (c - a).cross(b - a).normalized()
		st.set_normal(n)
		st.set_uv(ua)
		st.add_vertex(a)
		st.set_uv(ub)
		st.add_vertex(b)
		st.set_uv(uc)
		st.add_vertex(c)

	if ridge_hd == 0.0:
		# Classic East-West Ridge Hip Roof (2 trapezoids front/back + 2 triangles left/right)
		# Front slope (+Z)
		add_tri.call(rl, rr, fr, Vector2(0.15, 0), Vector2(0.85, 0), Vector2(1, 1))
		add_tri.call(rl, fr, fl, Vector2(0.15, 0), Vector2(1, 1), Vector2(0, 1))
		# Back slope (-Z)
		add_tri.call(rr, rl, bl, Vector2(0.15, 0), Vector2(0.85, 0), Vector2(1, 1))
		add_tri.call(rr, bl, br, Vector2(0.15, 0), Vector2(1, 1), Vector2(0, 1))
		# Left hip (-X)
		add_tri.call(rl, fl, bl, Vector2(0.5, 0), Vector2(1, 1), Vector2(0, 1))
		# Right hip (+X)
		add_tri.call(rr, br, fr, Vector2(0.5, 0), Vector2(1, 1), Vector2(0, 1))
	else:
		# North-South Ridge Hip Roof
		add_tri.call(rbl, rl, fl, Vector2(0.15, 0), Vector2(0.85, 0), Vector2(1, 1))
		add_tri.call(rbl, fl, bl, Vector2(0.15, 0), Vector2(1, 1), Vector2(0, 1))
		add_tri.call(rl, rbl, br, Vector2(0.15, 0), Vector2(0.85, 0), Vector2(1, 1))
		add_tri.call(rl, br, fr, Vector2(0.15, 0), Vector2(1, 1), Vector2(0, 1))
		add_tri.call(rl, fr, fl, Vector2(0.5, 0), Vector2(1, 1), Vector2(0, 1))
		add_tri.call(rbl, bl, br, Vector2(0.5, 0), Vector2(1, 1), Vector2(0, 1))

	# Clean soffit / underside eaves closure
	_add_quad(st, fl, fr, br, bl, Vector3.DOWN, Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1))
	return st.commit()


static func _build_facade_quad_mesh(w: float, h: float) -> ArrayMesh:
	var hw: float = w * 0.5
	var hh: float = h * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Crop lower architectural wall region of bldg_*.png (u: 0.03..0.97, v: 0.44..1.0)
	_add_quad(
		st,
		Vector3(-hw, hh, 0.0), Vector3(hw, hh, 0.0),
		Vector3(hw, -hh, 0.0), Vector3(-hw, -hh, 0.0),
		Vector3(0.0, 0.0, 1.0),
		Vector2(0.03, 0.44), Vector2(0.97, 0.44),
		Vector2(0.97, 1.0), Vector2(0.03, 1.0)
	)
	return st.commit()


static func _spawn_3d_building(
	n2d: Node2D,
	_sp: Sprite2D,
	lname: String,
	tpath: String,
	tag: String,
	tsz: Vector2,
	p3: Vector3,
	parent: Node3D,
	occludables: Array[Dictionary]
) -> void:
	var fp: Dictionary = _extract_building_footprint(n2d, tsz, p3)
	var center: Vector3 = fp["center"] as Vector3
	var w: float = float(fp["w"])
	var d: float = float(fp["d"])

	# CRITICAL ORDER: detect open pavilions (Gazebo*, KafraTent) BEFORE Mosque!
	var is_pavilion: bool = (lname.begins_with("gazebo") or "tent" in lname)
	var is_mosque: bool = (not is_pavilion) and ("masjid" in tag or "tempatdoa" in tag)
	var h: float = 2.0 if is_pavilion else clampf(minf(w, d) * 0.34 + 1.15, 2.3, 3.6)

	var root := Node3D.new()
	root.name = "Bldg3D_%s" % n2d.name
	root.position = center
	parent.add_child(root)

	var wall_tex: String = "tex_building_wall_cream.png"
	var roof_tex: String = "tex_roof_terracotta.png"

	if is_mosque:
		wall_tex = "tex_building_wall_mosque.png"
		roof_tex = "tex_roof_gold_dome.png"
	elif is_pavilion:
		wall_tex = "tex_building_wall_wood.png"
		roof_tex = "tex_roof_kafra_blue.png" if ("kafra" in tag or "tent" in tag) else "tex_roof_terracotta.png"
	elif "kantin" in tag or "bengkel" in tag or "teknik" in tag or "satpam" in tag or "posmasuk" in tag:
		wall_tex = "tex_building_wall_brick.png"
		roof_tex = "tex_roof_terracotta.png"
	elif "gku" in tag or "bank" in tag:
		wall_tex = "tex_building_wall_cream.png"
		roof_tex = "tex_roof_slate.png"
	elif "rektorat" in tag or "perpus" in tag:
		wall_tex = "tex_building_wall_cream.png"
		roof_tex = "tex_roof_terracotta.png"

	var wall_mat := _make_std_mat(wall_tex, 1.0)
	var roof_mat := _make_std_mat(roof_tex, 1.0)
	roof_mat.uv1_scale = Vector3(maxf(1.5, roundf(w * 0.45)), maxf(1.5, roundf(d * 0.45)), 1.0)
	var plinth_mat := _make_std_mat("tex_campus_plaza.png", 1.0)
	plinth_mat.albedo_color = Color(0.78, 0.76, 0.72, 1.0)
	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.92, 0.89, 0.82, 1.0) if not is_pavilion else Color(0.50, 0.36, 0.24, 1.0)
	trim_mat.roughness = 0.94
	trim_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED

	var mats_for_occ: Array[StandardMaterial3D] = [wall_mat, roof_mat, plinth_mat, trim_mat]

	# 1. Foundation Stone Plinth
	var plinth := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(w + 0.20, 0.26, d + 0.20)
	plinth.mesh = pm
	plinth.position = Vector3(0.0, 0.13, 0.0)
	plinth.material_override = plinth_mat
	root.add_child(plinth)

	var has_original_facade: bool = (not is_pavilion and _sp != null and _sp.texture != null and "assets/buildings/" in tpath)

	if is_pavilion:
		# Open-air 4-column pavilion / Gazebo / Kafra tent!
		var col_m := CylinderMesh.new()
		col_m.top_radius = 0.10
		col_m.bottom_radius = 0.12
		col_m.height = h
		col_m.radial_segments = 8
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var post := MeshInstance3D.new()
				post.mesh = col_m
				post.position = Vector3(sx * (w * 0.44), 0.26 + h * 0.5, sz * (d * 0.44))
				post.material_override = wall_mat
				root.add_child(post)
	else:
		# World-space UV architectural body (0 squished side windows!) + 4 corner pilasters
		var body := MeshInstance3D.new()
		body.name = "BodyWall3D"
		body.mesh = _build_architectural_wall_mesh(w, h, d)
		body.position = Vector3(0.0, 0.26 + h * 0.5, 0.0)
		body.material_override = wall_mat
		root.add_child(body)

		var pil_m := BoxMesh.new()
		pil_m.size = Vector3(0.24, h + 0.04, 0.24)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var pil := MeshInstance3D.new()
				pil.mesh = pil_m
				pil.position = Vector3(sx * (w * 0.5 - 0.06), 0.26 + h * 0.5, sz * (d * 0.5 - 0.06))
				pil.material_override = trim_mat
				root.add_child(pil)

		# Project original iconic pixel-art front facade (assets/buildings/bldg_*.png) crisply onto front wall!
		if has_original_facade:
			var facade_mat := StandardMaterial3D.new()
			facade_mat.albedo_texture = _sp.texture
			facade_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			facade_mat.roughness = 0.94
			facade_mat.metallic = 0.0
			facade_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			mats_for_occ.append(facade_mat)

			var facade := MeshInstance3D.new()
			facade.name = "FacadePixelArt3D"
			facade.mesh = _build_facade_quad_mesh(maxf(1.2, w - 0.16), h)
			facade.position = Vector3(0.0, 0.26 + h * 0.5, d * 0.5 + 0.03)
			facade.material_override = facade_mat
			root.add_child(facade)

	# Upper fascia cornice trim
	var cornice := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(w + 0.30, 0.18, d + 0.30)
	cornice.mesh = cm
	cornice.position = Vector3(0.0, 0.26 + h + 0.06, 0.0)
	cornice.material_override = trim_mat
	root.add_child(cornice)

	# 2. True Roof (Mosque Emerald Hip Roof + Emerald Main Dome + 2 Mini Domes OR 4-Sided Hip Roof ArrayMesh!)
	if is_mosque:
		var emerald_mat := _make_std_mat("tex_roof_terracotta.png", 1.0)
		emerald_mat.albedo_color = Color(0.18, 0.62, 0.38, 1.0)
		emerald_mat.uv1_scale = Vector3(maxf(1.5, roundf(w * 0.45)), maxf(1.5, roundf(d * 0.45)), 1.0)
		var gold_mat := _make_std_mat("tex_roof_gold_dome.png", 1.0)
		gold_mat.albedo_color = Color(1.0, 0.88, 0.42, 1.0)
		mats_for_occ.append(emerald_mat)
		mats_for_occ.append(gold_mat)

		# Emerald green hip roof base matching bldg_masjid.png
		var m_roof := MeshInstance3D.new()
		m_roof.name = "HipRoof3D"
		var m_roof_h: float = clampf(minf(w, d) * 0.24, 0.72, 1.25)
		m_roof.mesh = _build_hip_roof_mesh(w, d, m_roof_h, 0.42)
		m_roof.position = Vector3(0.0, 0.26 + h + 0.12, 0.0)
		m_roof.material_override = emerald_mat
		root.add_child(m_roof)

		# Main central emerald dome with golden ring drum & golden crescent spire
		var dome_base_y: float = 0.26 + h + 0.12 + m_roof_h * 0.78
		var main_r: float = clampf(minf(w, d) * 0.28, 0.95, 1.85)
		var drum := MeshInstance3D.new()
		drum.name = "MosqueMainDrum3D"
		var dm_c := CylinderMesh.new()
		dm_c.top_radius = main_r * 0.96
		dm_c.bottom_radius = main_r * 1.02
		dm_c.height = 0.36
		dm_c.radial_segments = 16
		drum.mesh = dm_c
		drum.position = Vector3(0.0, dome_base_y + 0.16, 0.0)
		drum.material_override = gold_mat
		root.add_child(drum)

		var dome := MeshInstance3D.new()
		dome.name = "MosqueMainDome3D"
		var sm := SphereMesh.new()
		sm.radius = main_r
		sm.height = main_r * 1.75
		sm.radial_segments = 18
		sm.rings = 10
		dome.mesh = sm
		dome.position = Vector3(0.0, dome_base_y + 0.34 + main_r * 0.35, 0.0)
		dome.material_override = emerald_mat
		root.add_child(dome)

		var spire := MeshInstance3D.new()
		var sp_c := CylinderMesh.new()
		sp_c.top_radius = 0.03
		sp_c.bottom_radius = 0.07
		sp_c.height = 0.62
		sp_c.radial_segments = 8
		spire.mesh = sp_c
		spire.position = Vector3(0.0, dome_base_y + 0.34 + main_r * 1.25 + 0.25, 0.0)
		spire.material_override = gold_mat
		root.add_child(spire)

		var finial := MeshInstance3D.new()
		var fin_s := SphereMesh.new()
		fin_s.radius = 0.14
		fin_s.height = 0.28
		finial.mesh = fin_s
		finial.position = Vector3(0.0, dome_base_y + 0.34 + main_r * 1.25 + 0.56, 0.0)
		finial.material_override = gold_mat
		root.add_child(finial)

		# 2 flanking emerald mini domes with golden base collars & tips
		var mini_r: float = clampf(main_r * 0.48, 0.45, 0.85)
		for sx in [-1.0, 1.0]:
			var mx: float = sx * (w * 0.30)
			var m_ring := MeshInstance3D.new()
			var mr_c := CylinderMesh.new()
			mr_c.top_radius = mini_r * 0.95
			mr_c.bottom_radius = mini_r * 1.02
			mr_c.height = 0.22
			mr_c.radial_segments = 12
			m_ring.mesh = mr_c
			m_ring.position = Vector3(mx, dome_base_y - 0.06, 0.0)
			m_ring.material_override = gold_mat
			root.add_child(m_ring)

			var m_dome := MeshInstance3D.new()
			m_dome.name = "MosqueMiniDome3D_%s" % ("L" if sx < 0.0 else "R")
			var ms := SphereMesh.new()
			ms.radius = mini_r
			ms.height = mini_r * 1.65
			ms.radial_segments = 14
			ms.rings = 8
			m_dome.mesh = ms
			m_dome.position = Vector3(mx, dome_base_y + 0.05 + mini_r * 0.35, 0.0)
			m_dome.material_override = emerald_mat
			root.add_child(m_dome)

			var m_tip := MeshInstance3D.new()
			var mt_s := SphereMesh.new()
			mt_s.radius = 0.08
			mt_s.height = 0.16
			m_tip.mesh = mt_s
			m_tip.position = Vector3(mx, dome_base_y + 0.05 + mini_r * 1.22, 0.0)
			m_tip.material_override = gold_mat
			root.add_child(m_tip)
	else:
		var roof := MeshInstance3D.new()
		roof.name = "HipRoof3D"
		var roof_h: float = clampf(minf(w, d) * 0.34, 0.88, 1.85)
		roof.mesh = _build_hip_roof_mesh(w, d, roof_h, 0.42)
		roof.position = Vector3(0.0, 0.26 + h + 0.12, 0.0)
		roof.material_override = roof_mat
		root.add_child(roof)

	# 3. Entrance Step (clean stone step only when original pixel-art facade provides doors/windows;
	#    fallback generic doorway only for non-bldg buildings)
	if not is_pavilion:
		var door_w: float = clampf(w * 0.24, 1.15, 2.10)
		var step := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(door_w + 0.40, 0.12, 0.44)
		step.mesh = sb
		step.position = Vector3(0.0, 0.06, d * 0.5 + 0.22)
		step.material_override = plinth_mat
		root.add_child(step)

		if not has_original_facade:
			var door_mat := StandardMaterial3D.new()
			door_mat.albedo_color = Color(0.24, 0.17, 0.13, 1.0)
			door_mat.roughness = 0.90
			door_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			mats_for_occ.append(door_mat)

			var door := MeshInstance3D.new()
			var db := BoxMesh.new()
			db.size = Vector3(door_w, 1.35, 0.14)
			door.mesh = db
			door.position = Vector3(0.0, 0.26 + 0.675, d * 0.5 + 0.02)
			door.material_override = door_mat
			root.add_child(door)

			var canopy := MeshInstance3D.new()
			var cb := BoxMesh.new()
			cb.size = Vector3(door_w + 0.55, 0.14, 0.65)
			canopy.mesh = cb
			canopy.position = Vector3(0.0, 0.26 + 1.46, d * 0.5 + 0.30)
			canopy.material_override = roof_mat
			root.add_child(canopy)

	# 4. Crisp 3D Building Signboard if original node has a Nameplate label
	var np_lbl := n2d.get_node_or_null("Nameplate") as Label
	if np_lbl and not np_lbl.text.strip_edges().is_empty():
		var sign3d := Label3D.new()
		sign3d.text = np_lbl.text.strip_edges()
		sign3d.font_size = 20
		sign3d.pixel_size = 0.014
		sign3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign3d.modulate = Color(1.0, 0.96, 0.84)
		sign3d.outline_modulate = Color(0.08, 0.09, 0.15)
		sign3d.outline_size = 6
		sign3d.position = Vector3(0.0, 0.26 + h + (1.6 if is_mosque else 1.25), 0.0)
		root.add_child(sign3d)

	occludables.append({
		"node": root,
		"center": center + Vector3(0.0, 0.26 + h * 0.5, 0.0),
		"half_extents": Vector3(w * 0.52, h * 0.58, d * 0.52),
		"materials": mats_for_occ,
		"wall_mat": wall_mat,
		"is_cream": (wall_tex == "tex_building_wall_cream.png"),
		"alpha": 1.0,
	})


## Octopath Traveler HD-2D Tree: renders original detailed pixel-art tree sprite as crisp Sprite3D
## (ZERO crossed-quad asterisk lines!) with real directional sun shadow + ground oval + gentle wind sway!
static func _spawn_3d_pixel_tree(n2d: Node2D, sp: Sprite2D, p3: Vector3, parent: Node3D, wind_trees: Array[Dictionary]) -> void:
	var root := Node3D.new()
	root.name = "Tree3D_%s" % n2d.name
	root.position = p3
	parent.add_child(root)

	var s3 := _make_grounded_sprite3d(sp, true)
	s3.name = "TreePixelSprite3D"
	root.add_child(s3)

	var fw: float = float(sp.texture.get_width()) / float(maxi(1, sp.hframes)) * absf(sp.scale.x)
	var shad := _make_shadow_quad(clampf((fw / PPM) * 0.78, 0.9, 3.0))
	root.add_child(shad)

	wind_trees.append({
		"sprite": s3,
		"phase": p3.x * 0.7 + p3.z * 0.5,
	})


static func _spawn_3d_lamp(tag: String, sp: Sprite2D, p3: Vector3, parent: Node3D, night_lights: Array[OmniLight3D]) -> void:
	var root := Node3D.new()
	root.position = p3
	parent.add_child(root)

	var s3 := _make_grounded_sprite3d(sp, false)
	root.add_child(s3)
	root.add_child(_make_shadow_quad(0.65))

	var is_fire: bool = ("campfire" in tag or "api" in tag or "brazier" in tag)
	if night_lights.size() < 10:
		var omni := OmniLight3D.new()
		omni.position = Vector3(0.0, 0.75 if is_fire else 1.85, 0.0)
		omni.light_color = Color(1.0, 0.72, 0.34) if is_fire else Color(1.0, 0.84, 0.48)
		omni.omni_range = 6.8
		omni.light_energy = 1.15 if is_fire else 0.25
		omni.shadow_enabled = false
		root.add_child(omni)
		night_lights.append(omni)


static func _spawn_3d_portal_beacon(portal_2d: Node2D, parent: Node3D, portal_rings: Array[Node3D]) -> void:
	var is_warp: bool = portal_2d is WarpPortal
	if not is_warp:
		var door_glow := _make_ground_ring(OrbitCamera3D.world_2d_to_3d(portal_2d.global_position, 0.03), 0.72, Color(1.0, 0.90, 0.48, 0.52))
		parent.add_child(door_glow)
		return

	var wp := portal_2d as WarpPortal
	var p3: Vector3 = OrbitCamera3D.world_2d_to_3d(wp.global_position, 0.0)
	var root := Node3D.new()
	root.name = "Portal3D_%s" % wp.name
	root.position = p3
	parent.add_child(root)

	var pcol: Color = wp.portal_color if "portal_color" in wp else Color(0.42, 0.86, 1.0)
	var pillar := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.42
	cyl.bottom_radius = 0.58
	cyl.height = 3.4
	cyl.radial_segments = 14
	pillar.mesh = cyl
	pillar.position = Vector3(0.0, 1.7, 0.0)
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pmat := StandardMaterial3D.new()
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pmat.albedo_color = Color(pcol.r, pcol.g, pcol.b, 0.34)
	pillar.material_override = pmat
	root.add_child(pillar)

	var ring := _make_ground_ring(Vector3(0.0, 0.05, 0.0), 1.35, Color(pcol.r, pcol.g, pcol.b, 0.88))
	root.add_child(ring)
	portal_rings.append(ring)


static func _spawn_3d_character_billboard(n2d: Node2D, sp_2d: Sprite2D, p3: Vector3, parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "Char3D_%s" % n2d.name
	root.position = p3
	parent.add_child(root)
	var s3 := _make_grounded_sprite3d(sp_2d, false)
	root.add_child(s3)
	root.add_child(_make_shadow_quad(0.95))
	var np_lbl := n2d.get_node_or_null("Nameplate") as Label
	if np_lbl and not np_lbl.text.strip_edges().is_empty():
		var sign3d := Label3D.new()
		sign3d.text = np_lbl.text.strip_edges()
		sign3d.font_size = 18
		sign3d.pixel_size = 0.012
		sign3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign3d.modulate = Color(0.76, 0.94, 1.0)
		sign3d.outline_modulate = Color(0.08, 0.09, 0.15)
		sign3d.outline_size = 5
		sign3d.position = Vector3(0.0, 2.05, 0.0)
		root.add_child(sign3d)


static func _spawn_3d_static_billboard(n2d: Node2D, sp_2d: Sprite2D, p3: Vector3, parent: Node3D) -> void:
	var root := Node3D.new()
	root.name = "Prop3D_%s" % n2d.name
	root.position = p3
	parent.add_child(root)
	var s3 := _make_grounded_sprite3d(sp_2d, true)
	root.add_child(s3)
	var fw: float = float(sp_2d.texture.get_width()) / float(maxi(1, sp_2d.hframes)) * absf(sp_2d.scale.x)
	root.add_child(_make_shadow_quad(clampf((fw / PPM) * 0.72, 0.55, 2.2)))


static func _make_grounded_sprite3d(sp_2d: Sprite2D, shaded_on: bool) -> Sprite3D:
	var s3 := Sprite3D.new()
	s3.texture = sp_2d.texture
	s3.hframes = sp_2d.hframes
	s3.vframes = sp_2d.vframes
	s3.frame = sp_2d.frame
	s3.flip_h = sp_2d.flip_h
	s3.modulate = sp_2d.modulate
	s3.region_enabled = sp_2d.region_enabled
	if sp_2d.region_enabled:
		s3.region_rect = sp_2d.region_rect
	s3.pixel_size = 1.0 / PPM
	s3.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s3.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s3.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s3.shaded = shaded_on
	s3.scale = Vector3(absf(sp_2d.scale.x), absf(sp_2d.scale.y), 1.0)
	var fh: float = float(sp_2d.texture.get_height()) / float(maxi(1, sp_2d.vframes))
	if sp_2d.region_enabled and sp_2d.region_rect.size.y > 0.0:
		fh = sp_2d.region_rect.size.y
	# Compute exact grounded height so sprite bottom sits cleanly at y = 0.0!
	s3.position = Vector3(0.0, (fh * 0.5 * absf(sp_2d.scale.y)) / PPM, 0.0)
	return s3


static func _make_shadow_quad(diam: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(diam, diam)
	mi.mesh = pm
	mi.position = Vector3(0.0, 0.02, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_tex("tex_ground_shadow.png")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mi.material_override = mat
	return mi


static func _make_ground_ring(pos: Vector3, diam: float, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(diam, diam)
	mi.mesh = pm
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_tex("tex_aim_reticle.png")
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mi.material_override = mat
	return mi
