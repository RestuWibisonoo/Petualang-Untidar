class_name World25DBuilder
extends RefCounted

## World25DBuilder.gd
## Procedurally projects ANY existing 2D Petualang Untidar WorldBase (TileMapLayer + Buildings +
## Props + Portals + Lamps) into a rich, batched 3D HD-2D environment (RO Classic 2002 x Eastward).
## Uses batched SurfaceTool ArrayMeshes + MultiMeshInstance3D foliage for low draw calls & 60 FPS lock.

const PPM: float = 16.0
const WATER_SHADER_CODE: String = """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, unshaded;
uniform sampler2D water_tex : filter_nearest, repeat_enable;
uniform sampler2D foam_tex : filter_nearest, repeat_enable;
uniform vec4 tint_color : source_color = vec4(0.86, 0.96, 1.0, 0.84);
void fragment() {
	vec2 uv1 = UV + vec2(TIME * 0.045, TIME * 0.022);
	vec2 uv2 = UV * 1.4 - vec2(TIME * 0.032, -TIME * 0.028);
	vec4 w = texture(water_tex, uv1);
	vec4 f = texture(foam_tex, uv2);
	vec3 col = mix(w.rgb, f.rgb, 0.28) * tint_color.rgb;
	ALBEDO = col;
	ALPHA = tint_color.a;
}
"""

const WIND_GRASS_SHADER_CODE: String = """
shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D albedo_tex : source_color, filter_nearest;
void vertex() {
	float sway = sin(TIME * 2.4 + NODE_POSITION_WORLD.x * 1.7 + NODE_POSITION_WORLD.z * 1.3) * 0.08;
	if (UV.y < 0.65) {
		VERTEX.x += sway * (1.0 - UV.y);
	}
}
void fragment() {
	vec4 c = texture(albedo_tex, UV);
	if (c.a < 0.45) discard;
	ALBEDO = c.rgb;
	ROUGHNESS = 0.92;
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


static func _make_std_mat(tex_name: String, uv_scale: float = 0.5, alpha_cut: bool = false, cull_off: bool = false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_tex(tex_name)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.92
	mat.metallic = 0.0
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	if alpha_cut:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		mat.alpha_scissor_threshold = 0.45
	if cull_off:
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func _detect_biome_profile(world: WorldBase) -> Dictionary:
	var base: String = world.scene_file_path.get_file().get_basename().to_lower() if not world.scene_file_path.is_empty() else world.name.to_snake_case()
	if base.contains("interior"):
		return {
			"kind": &"interior",
			"outdoor": false,
			"ground1": "tex_wood_bridge.png",
			"ground2": "tex_campus_plaza.png",
			"path": "tex_campus_plaza.png",
			"wall": "tex_building_wall_cream.png",
			"wall_cap": "tex_roof_slate.png",
			"wall_height": 2.4,
			"scatter_grass": false,
		}
	if base.contains("endless_tower"):
		return {
			"kind": &"tower",
			"outdoor": false,
			"ground1": "tex_tower_marble.png",
			"ground2": "tex_ruin_stone.png",
			"path": "tex_tower_marble.png",
			"wall": "tex_stone_pillar.png",
			"wall_cap": "tex_tower_marble.png",
			"wall_height": 2.3,
			"scatter_grass": false,
		}
	if base.contains("pyramid"):
		return {
			"kind": &"pyramid",
			"outdoor": false,
			"ground1": "tex_ruin_stone.png",
			"ground2": "tex_desert_sand.png",
			"path": "tex_ruin_stone.png",
			"wall": "tex_cliff_sandstone.png",
			"wall_cap": "tex_ruin_stone.png",
			"wall_height": 2.4,
			"scatter_grass": false,
		}
	if base.contains("crypt") or base.contains("dungeon_floor") or base.contains("dungeon_room"):
		return {
			"kind": &"dungeon",
			"outdoor": false,
			"ground1": "tex_dungeon_floor.png",
			"ground2": "tex_dungeon_floor.png",
			"path": "tex_ruin_stone.png",
			"wall": "tex_dungeon_wall.png",
			"wall_cap": "tex_dungeon_floor.png",
			"wall_height": 2.3,
			"scatter_grass": false,
		}
	if base.contains("sunscorch"):
		return {
			"kind": &"desert",
			"outdoor": true,
			"ground1": "tex_desert_sand.png",
			"ground2": "tex_ruin_stone.png",
			"path": "tex_dirt_trail.png",
			"wall": "tex_cliff_sandstone.png",
			"wall_cap": "tex_desert_sand.png",
			"wall_height": 1.85,
			"scatter_grass": false,
		}
	if base.contains("moonshade"):
		return {
			"kind": &"forest",
			"outdoor": true,
			"ground1": "tex_forest_moss.png",
			"ground2": "tex_grass_lush.png",
			"path": "tex_dirt_trail.png",
			"wall": "tex_cliff_moss.png",
			"wall_cap": "tex_forest_moss.png",
			"wall_height": 2.0,
			"scatter_grass": true,
		}
	if base.contains("greenwind") or base.contains("wilds"):
		return {
			"kind": &"plains",
			"outdoor": true,
			"ground1": "tex_grass_meadow.png",
			"ground2": "tex_grass_lush.png",
			"path": "tex_dirt_trail.png",
			"wall": "tex_cliff_rock.png",
			"wall_cap": "tex_grass_lush.png",
			"wall_height": 1.75,
			"scatter_grass": true,
		}
	if base.contains("frontier") or base.contains("combat_arena") or base.contains("training"):
		return {
			"kind": &"frontier",
			"outdoor": true,
			"ground1": "tex_grass_lush.png",
			"ground2": "tex_campus_plaza.png",
			"path": "tex_dirt_trail.png",
			"wall": "tex_cliff_rock.png",
			"wall_cap": "tex_grass_lush.png",
			"wall_height": 1.8,
			"scatter_grass": true,
		}
	# Default: Kampus Tuguran UNTIDAR
	return {
		"kind": &"campus",
		"outdoor": true,
		"ground1": "tex_grass_lush.png",
		"ground2": "tex_campus_plaza.png",
		"field": "tex_campus_field.png",
		"path": "tex_campus_road.png",
		"wall": "tex_cliff_rock.png",
		"wall_cap": "tex_grass_lush.png",
		"wall_height": 1.65,
		"scatter_grass": true,
	}


## Main entry: builds batched 3D terrain, sunken water, elevated bridges, walls/cliffs,
## wind-swaying wild grass MultiMesh, 3D Campus Buildings, 3D Trees, Lamps & Portals.
## Returns metadata dict: { "profile", "occludable_buildings", "night_lights", "portal_rings", "stats" }
static func build_world_3d(world: WorldBase, parent_root: Node3D) -> Dictionary:
	var profile: Dictionary = _detect_biome_profile(world)
	var occludables: Array[Dictionary] = []
	var night_lights: Array[OmniLight3D] = []
	var portal_rings: Array[Node3D] = []
	var grass_spots: Array[Vector2] = []

	var terrain_root := Node3D.new()
	terrain_root.name = "Terrain3D"
	parent_root.add_child(terrain_root)

	var props_root := Node3D.new()
	props_root.name = "WorldProps3D"
	parent_root.add_child(props_root)

	var tile_count: int = _build_terrain_from_tilemap(world, profile, terrain_root, grass_spots)
	var grass_count: int = 0
	if bool(profile.get("scatter_grass", false)) and not grass_spots.is_empty():
		grass_count = _build_wild_grass_multimesh(grass_spots, terrain_root, profile)

	var prop_stats: Dictionary = _build_scene_structures_and_props(
		world, profile, props_root, occludables, night_lights, portal_rings
	)

	# Distant seamless outer ground apron so 360-degree horizon never shows empty void!
	_build_horizon_apron(world, profile, terrain_root)

	return {
		"profile": profile,
		"occludable_buildings": occludables,
		"night_lights": night_lights,
		"portal_rings": portal_rings,
		"stats": {
			"tiles": tile_count,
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
	pm.size = Vector2(maxf(140.0, mb.size.x / PPM + 90.0), maxf(140.0, mb.size.y / PPM + 90.0))
	apron.mesh = pm
	apron.position = Vector3(cx, -0.52, cz)
	var tex_name: String = String(profile.get("ground1", "tex_grass_lush.png"))
	var mat := _make_std_mat(tex_name, 28.0)
	if not bool(profile.get("outdoor", true)):
		mat.albedo_color = Color(0.18, 0.20, 0.28, 1.0)
	else:
		mat.albedo_color = Color(0.76, 0.80, 0.78, 1.0)
	apron.material_override = mat
	terrain_root.add_child(apron)


static func _classify_cell(atlas: Vector2i, kind: StringName, cell: Vector2i, bounds_tiles: Rect2i) -> StringName:
	# Standard convention across all Petualang Untidar tilesets:
	# Row 1+ (y >= 1) = solid cliffs/walls/fences (except bridge/water special indices checked below)
	if kind == &"campus":
		# Campus tileset (8x2): (0,0)/(1,0)=grass, (2,0)=plaza, (3,0)=road, (4,0)=field, (5,0)=water, (6,0)=bridge, (7,0)=dirt
		if atlas.y >= 1:
			if atlas.x == 5:
				return &"water"
			return &"wall"
		match atlas.x:
			2:
				return &"ground2"
			3:
				return &"path"
			4:
				return &"field"
			5:
				return &"water"
			6:
				return &"bridge"
			7:
				return &"path"
			_:
				return &"ground1"
	elif kind in [&"plains", &"forest", &"desert"]:
		# RO Field tilesets (8x2): Row 0: 0/1=grass/sand, 2=trail/path, 3=flower/plaza, 4=water, 5=bridge, 6/7=deco; Row 1: solid walls/cliffs
		if atlas.y >= 1:
			if atlas.x == 4:
				return &"water"
			return &"wall"
		match atlas.x:
			2, 3:
				return &"path" if atlas.x == 2 else &"ground2"
			4:
				return &"water"
			5:
				return &"bridge"
			_:
				return &"ground1"
	elif kind == &"interior":
		if atlas.y >= 1:
			return &"wall"
		if atlas.x >= 4:
			return &"ground2"
		return &"ground1"
	else:
		# Dungeons, Crypt, Pyramid, Endless Spire, Frontier
		if atlas.y >= 1:
			return &"wall"
		if atlas.x == 2 or atlas.x == 3:
			return &"path"
		if atlas.x == 5:
			return &"water" if kind == &"frontier" else &"ground2"
		return &"ground1"


static func _build_terrain_from_tilemap(
	world: WorldBase,
	profile: Dictionary,
	terrain_root: Node3D,
	out_grass_spots: Array[Vector2]
) -> int:
	var ground_layer: TileMapLayer = world.ground_layer
	if not ground_layer:
		ground_layer = world.get_node_or_null("GroundLayer") as TileMapLayer
	if not ground_layer:
		# Fallback flat floor from map_bounds
		var mb := world.map_bounds
		var fallback := MeshInstance3D.new()
		fallback.name = "FallbackFloor3D"
		var pm := PlaneMesh.new()
		pm.size = Vector2(maxf(12.0, mb.size.x / PPM), maxf(12.0, mb.size.y / PPM))
		fallback.mesh = pm
		fallback.position = Vector3((mb.position.x + mb.size.x * 0.5) / PPM, 0.0, (mb.position.y + mb.size.y * 0.5) / PPM)
		fallback.material_override = _make_std_mat(String(profile.get("ground1", "tex_grass_lush.png")), 8.0)
		terrain_root.add_child(fallback)
		return 1

	var used_cells: Array[Vector2i] = ground_layer.get_used_cells()
	if used_cells.is_empty():
		return 0

	var kind: StringName = profile["kind"] as StringName
	var bounds_tiles: Rect2i = ground_layer.get_used_rect()
	var buckets: Dictionary = {
		&"ground1": [],
		&"ground2": [],
		&"field": [],
		&"path": [],
		&"water": [],
		&"bridge": [],
		&"wall": [],
	}
	var wall_set: Dictionary = {}

	for cell in used_cells:
		var atlas: Vector2i = ground_layer.get_cell_atlas_coords(cell)
		var cat: StringName = _classify_cell(atlas, kind, cell, bounds_tiles)
		(buckets[cat] as Array).append(cell)
		if cat == &"wall":
			wall_set[cell] = true
		elif cat == &"ground1" and ((cell.x * 73 + cell.y * 137) % 5 == 0):
			out_grass_spots.append(Vector2((float(cell.x) + 0.5) * PPM, (float(cell.y) + 0.5) * PPM))

	# Build each flat walkable surface bucket into 1 batched ArrayMesh!
	var tex_map: Dictionary = {
		&"ground1": String(profile.get("ground1", "tex_grass_lush.png")),
		&"ground2": String(profile.get("ground2", "tex_campus_plaza.png")),
		&"field": String(profile.get("field", profile.get("ground1", "tex_campus_field.png"))),
		&"path": String(profile.get("path", "tex_dirt_trail.png")),
	}
	for bkey in [&"ground1", &"ground2", &"field", &"path"]:
		var cells: Array = buckets[bkey] as Array
		if cells.is_empty():
			continue
		var y_elev: float = 0.01 if bkey == &"path" else 0.0
		var mi := _build_flat_tile_mesh(cells, y_elev, _make_std_mat(String(tex_map[bkey]), 1.0))
		mi.name = "Surface_%s" % String(bkey)
		terrain_root.add_child(mi)

	# Sunken Water riverbed + animated shimmering surface!
	var water_cells: Array = buckets[&"water"] as Array
	if not water_cells.is_empty():
		var bed_mat := _make_std_mat("tex_dirt_trail.png", 1.0)
		bed_mat.albedo_color = Color(0.28, 0.42, 0.52, 1.0)
		var bed := _build_flat_tile_mesh(water_cells, -0.42, bed_mat)
		bed.name = "WaterBed3D"
		terrain_root.add_child(bed)

		if not _water_shader:
			_water_shader = Shader.new()
			_water_shader.code = WATER_SHADER_CODE
		var wmat := ShaderMaterial.new()
		wmat.shader = _water_shader
		wmat.set_shader_parameter("water_tex", _get_tex("tex_water_surface.png"))
		wmat.set_shader_parameter("foam_tex", _get_tex("tex_water_foam.png"))
		var wsurf := _build_flat_tile_mesh(water_cells, -0.18, wmat)
		wsurf.name = "WaterSurface3D"
		wsurf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		terrain_root.add_child(wsurf)

	# Elevated wooden bridges!
	var bridge_cells: Array = buckets[&"bridge"] as Array
	if not bridge_cells.is_empty():
		var br_mat := _make_std_mat("tex_wood_bridge.png", 1.0)
		var br := _build_flat_tile_mesh(bridge_cells, 0.07, br_mat)
		br.name = "BridgeDeck3D"
		terrain_root.add_child(br)
		# Water underneath bridge for cohesive river flow!
		if not _water_shader:
			_water_shader = Shader.new()
			_water_shader.code = WATER_SHADER_CODE
		var wmat_b := ShaderMaterial.new()
		wmat_b.shader = _water_shader
		wmat_b.set_shader_parameter("water_tex", _get_tex("tex_water_surface.png"))
		wmat_b.set_shader_parameter("foam_tex", _get_tex("tex_water_foam.png"))
		var under_w := _build_flat_tile_mesh(bridge_cells, -0.18, wmat_b)
		under_w.name = "BridgeUnderWater3D"
		terrain_root.add_child(under_w)

	# Extruded 3D Walls / Cliffs (culled internal faces for ultra-fast GPU rendering!)
	var wall_cells: Array = buckets[&"wall"] as Array
	if not wall_cells.is_empty():
		var wh: float = float(profile.get("wall_height", 1.8))
		var wall_side_mat := _make_std_mat(String(profile.get("wall", "tex_cliff_rock.png")), 1.0)
		var wall_cap_mat := _make_std_mat(String(profile.get("wall_cap", "tex_grass_lush.png")), 1.0)
		_build_extruded_walls(wall_cells, wall_set, wh, wall_side_mat, wall_cap_mat, terrain_root)

	return used_cells.size()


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
		var u0: float = x0 * 0.25
		var v0: float = z0 * 0.25
		var u1: float = x1 * 0.25
		var v1: float = z1 * 0.25
		_add_quad(
			st,
			Vector3(x0, y_elev, z0),
			Vector3(x1, y_elev, z0),
			Vector3(x1, y_elev, z1),
			Vector3(x0, y_elev, z1),
			up,
			Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)
		)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


static func _build_extruded_walls(
	cells: Array,
	wall_set: Dictionary,
	h: float,
	side_mat: Material,
	cap_mat: Material,
	parent: Node3D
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
		# Top cap
		_add_quad(
			st_cap,
			Vector3(x0, h, z0), Vector3(x1, h, z0), Vector3(x1, h, z1), Vector3(x0, h, z1),
			Vector3.UP,
			Vector2(x0 * 0.25, z0 * 0.25), Vector2(x1 * 0.25, z0 * 0.25),
			Vector2(x1 * 0.25, z1 * 0.25), Vector2(x0 * 0.25, z1 * 0.25)
		)
		# South face (+Z)
		if not wall_set.has(Vector2i(c.x, c.y + 1)):
			has_sides = true
			_add_quad(st_side, Vector3(x0, h, z1), Vector3(x1, h, z1), Vector3(x1, 0.0, z1), Vector3(x0, 0.0, z1), Vector3(0, 0, 1), Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 1))
		# North face (-Z)
		if not wall_set.has(Vector2i(c.x, c.y - 1)):
			has_sides = true
			_add_quad(st_side, Vector3(x1, h, z0), Vector3(x0, h, z0), Vector3(x0, 0.0, z0), Vector3(x1, 0.0, z0), Vector3(0, 0, -1), Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 1))
		# East face (+X)
		if not wall_set.has(Vector2i(c.x + 1, c.y)):
			has_sides = true
			_add_quad(st_side, Vector3(x1, h, z1), Vector3(x1, h, z0), Vector3(x1, 0.0, z0), Vector3(x1, 0.0, z1), Vector3(1, 0, 0), Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 1))
		# West face (-X)
		if not wall_set.has(Vector2i(c.x - 1, c.y)):
			has_sides = true
			_add_quad(st_side, Vector3(x0, h, z0), Vector3(x0, h, z1), Vector3(x0, 0.0, z1), Vector3(x0, 0.0, z0), Vector3(-1, 0, 0), Vector2(0, 0), Vector2(0.5, 0), Vector2(0.5, 1), Vector2(0, 1))

	var cap_mi := MeshInstance3D.new()
	cap_mi.name = "WallCaps3D"
	cap_mi.mesh = st_cap.commit()
	cap_mi.material_override = cap_mat
	parent.add_child(cap_mi)

	if has_sides:
		var side_mi := MeshInstance3D.new()
		side_mi.name = "WallSides3D"
		side_mi.mesh = st_side.commit()
		side_mi.material_override = side_mat
		parent.add_child(side_mi)


static func _build_wild_grass_multimesh(spots: Array[Vector2], terrain_root: Node3D, profile: Dictionary) -> int:
	var max_tufts: int = mini(spots.size(), 260)
	if max_tufts <= 0:
		return 0

	# Crossed 2-plane tuft mesh (volumetric from all 360 angles!)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw: float = 0.36
	var hh: float = 0.44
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
		if (i % 4) == 0:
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
			var sc: float = 0.85 + float(hash_v % 35) * 0.01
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
	portal_rings: Array[Node3D]
) -> Dictionary:
	var buildings_cnt: int = 0
	var trees_cnt: int = 0
	var portals_cnt: int = 0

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
		# Recurse into container folders (Buildings, Props, CampusProps, Interactables, Trees, Lamps)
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

		# Classify: Large Campus Building vs Volumetric 3D Tree vs Lamp/Brazier vs Generic 3D Prop
		var is_tree: bool = ("tree" in tag or "pohon" in tag or "banyan" in tag or "beringin" in tag or "flamboyan" in tag or "pine" in tag or "palm" in tag or "bamboo" in tag or "oak" in tag or "bush" in tag or "semak" in tag or "hedge" in tag)
		var is_lamp: bool = ("lamp" in tag or "lentera" in tag or "brazier" in tag or "campfire" in tag or "torch" in tag or "api" in tag or "obor" in tag)
		var is_building: bool = (not is_tree and not is_lamp and (tsz.x >= 72.0 or tsz.y >= 72.0 or "building" in tag or "gedung" in tag or "rektorat" in tag or "kantin" in tag or "bank" in tag or "masjid" in tag or "gku" in tag or "perpus" in tag or "kafra" in tag or "gazebo" in tag or "tent" in tag or "temple" in tag or "windmill" in tag or "gate" in tag or "gerbang" in tag or "arch" in tag or "pos" in tag or "dojo" in tag))

		if is_building:
			_spawn_3d_building(n2d, tag, tsz, p3, props_root, occludables)
			buildings_cnt += 1
		elif is_tree:
			_spawn_3d_tree(tag, p3, tsz, props_root)
			trees_cnt += 1
		elif is_lamp:
			_spawn_3d_lamp(tag, p3, props_root, night_lights)
		else:
			# Render crisp upright 3D billboard prop with shadow (tables, benches, signs, statues, pillars!)
			_spawn_3d_static_billboard(sp, p3, props_root)

	return {"buildings": buildings_cnt, "trees": trees_cnt, "portals": portals_cnt}


static func _find_first_sprite(n: Node) -> Sprite2D:
	if n is Sprite2D:
		return n as Sprite2D
	for ch in n.get_children():
		if ch is Sprite2D:
			return ch as Sprite2D
	return null


static func _spawn_3d_building(n2d: Node2D, lname: String, tsz: Vector2, p3: Vector3, parent: Node3D, occludables: Array[Dictionary]) -> void:
	var root := Node3D.new()
	root.name = "Bldg3D_%s" % n2d.name
	root.position = p3
	parent.add_child(root)

	var w: float = clampf(tsz.x / PPM * 0.86, 2.6, 13.0)
	var d: float = clampf(tsz.y / PPM * 0.56, 2.2, 7.2)
	var h: float = clampf(maxf(w, d) * 0.55, 2.4, 4.6)

	var wall_tex: String = "tex_building_wall_cream.png"
	var roof_tex: String = "tex_roof_terracotta.png"
	var is_mosque: bool = ("masjid" in lname or "doa" in lname)
	var is_kafra: bool = ("kafra" in lname or "tent" in lname or "gazebo" in lname)
	if is_mosque:
		wall_tex = "tex_building_wall_mosque.png"
		roof_tex = "tex_roof_gold_dome.png"
	elif is_kafra:
		wall_tex = "tex_building_wall_wood.png"
		roof_tex = "tex_roof_kafra_blue.png"
		h = 2.0
	elif "kantin" in lname or "bengkel" in lname or "ft" in lname or "satpam" in lname:
		wall_tex = "tex_building_wall_brick.png"
		roof_tex = "tex_roof_terracotta.png"
	elif "gku" in lname or "rektorat" in lname or "bank" in lname or "perpus" in lname:
		wall_tex = "tex_building_wall_cream.png"
		roof_tex = "tex_roof_slate.png" if ("bank" in lname or "gku" in lname) else "tex_roof_terracotta.png"

	var wall_mat := _make_std_mat(wall_tex, 1.0)
	wall_mat.uv1_scale = Vector3(maxf(1.0, roundf(w * 0.45)), maxf(1.0, roundf(h * 0.35)), 1.0)
	var roof_mat := _make_std_mat(roof_tex, 1.0)
	roof_mat.uv1_scale = Vector3(maxf(1.0, roundf(w * 0.5)), maxf(1.0, roundf(d * 0.5)), 1.0)

	# Building main volume
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(w, h, d)
	body.mesh = bm
	body.position = Vector3(0.0, h * 0.5, -d * 0.35)
	body.material_override = wall_mat
	root.add_child(body)

	# Roof: Golden Dome for Masjid, 4-sided pyramid/hip roof for all other buildings!
	if is_mosque:
		var dome := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = minf(w, d) * 0.42
		sm.height = sm.radius * 1.45
		sm.radial_segments = 14
		sm.rings = 8
		dome.mesh = sm
		dome.position = Vector3(0.0, h + sm.radius * 0.28, -d * 0.35)
		dome.material_override = roof_mat
		root.add_child(dome)
	else:
		var roof := MeshInstance3D.new()
		var pr := PrismMesh.new()
		pr.size = Vector3(w + 0.55, maxf(1.0, h * 0.46), d + 0.55)
		roof.mesh = pr
		roof.position = Vector3(0.0, h + pr.size.y * 0.5, -d * 0.35)
		roof.material_override = roof_mat
		root.add_child(roof)

	# Warm entrance doorway glow strip on front (+Z) face
	var door_strip := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(minf(1.4, w * 0.28), 1.25, 0.14)
	door_strip.mesh = dm
	door_strip.position = Vector3(0.0, 0.62, -d * 0.35 + d * 0.5 + 0.04)
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color(0.24, 0.18, 0.14, 1.0)
	dmat.emission_enabled = true
	dmat.emission = Color(1.0, 0.80, 0.40, 1.0)
	dmat.emission_energy_multiplier = 0.65
	door_strip.material_override = dmat
	root.add_child(door_strip)

	occludables.append({
		"node": root,
		"center": p3 + Vector3(0.0, h * 0.5, -d * 0.35),
		"half_extents": Vector3(w * 0.52, h * 0.55, d * 0.55),
		"materials": [wall_mat, roof_mat],
		"wall_mat": wall_mat,
		"is_cream": (wall_tex == "tex_building_wall_cream.png"),
		"alpha": 1.0,
	})


static func _spawn_3d_tree(lname: String, p3: Vector3, tsz: Vector2, parent: Node3D) -> void:
	var root := Node3D.new()
	root.position = p3
	parent.add_child(root)

	var is_bush: bool = ("bush" in lname or "semak" in lname)
	var fol_tex: String = "foliage_banyan.png"
	if is_bush:
		fol_tex = "foliage_bush.png"
	elif "flamboyan" in lname or "sakura" in lname or "flower" in lname:
		fol_tex = "foliage_flamboyan.png"
	elif "pine" in lname or "bamboo" in lname or "cemara" in lname:
		fol_tex = "foliage_pine.png"
	elif "palm" in lname or "oasis" in lname or "kelapa" in lname:
		fol_tex = "foliage_palm.png"

	var scale_h: float = clampf(tsz.y / 34.0, 0.85, 1.85) if not is_bush else 0.72
	var fol_mat := _make_std_mat(fol_tex, 1.0, true, true)

	if not is_bush:
		var trunk := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.14 * scale_h
		cm.bottom_radius = 0.22 * scale_h
		cm.height = 1.45 * scale_h
		cm.radial_segments = 7
		trunk.mesh = cm
		trunk.position = Vector3(0.0, cm.height * 0.5, 0.0)
		trunk.material_override = _make_std_mat("tex_bark.png", 1.0)
		root.add_child(trunk)

	# 3 crossed volumetric foliage planes (looks full from any 360 degree camera angle!)
	var canopy_y: float = 0.55 * scale_h if is_bush else 1.75 * scale_h
	var canopy_sz: float = 1.35 * scale_h if is_bush else 2.25 * scale_h
	var qm := QuadMesh.new()
	qm.size = Vector2(canopy_sz, canopy_sz)
	for i in range(3):
		var plane := MeshInstance3D.new()
		plane.mesh = qm
		plane.position = Vector3(0.0, canopy_y, 0.0)
		plane.rotation.y = float(i) * (PI / 3.0)
		plane.material_override = fol_mat
		root.add_child(plane)

	# Soft ground shadow disc
	var shad := _make_shadow_quad(canopy_sz * 0.85)
	root.add_child(shad)


static func _spawn_3d_lamp(lname: String, p3: Vector3, parent: Node3D, night_lights: Array[OmniLight3D]) -> void:
	var root := Node3D.new()
	root.position = p3
	parent.add_child(root)

	var is_fire: bool = ("campfire" in lname or "api" in lname or "brazier" in lname)
	var post := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.22 if is_fire else 0.06
	cm.bottom_radius = 0.28 if is_fire else 0.10
	cm.height = 0.45 if is_fire else 1.85
	cm.radial_segments = 6
	post.mesh = cm
	post.position = Vector3(0.0, cm.height * 0.5, 0.0)
	post.material_override = _make_std_mat("tex_dungeon_wall.png" if is_fire else "tex_bark.png", 1.0)
	root.add_child(post)

	var bulb := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.22 if is_fire else 0.16
	sm.radial_segments = 8
	sm.rings = 6
	bulb.mesh = sm
	bulb.position = Vector3(0.0, cm.height + 0.14, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color(1.0, 0.82, 0.36) if not is_fire else Color(1.0, 0.56, 0.20)
	bmat.emission_enabled = true
	bmat.emission = bmat.albedo_color
	bmat.emission_energy_multiplier = 2.2
	bulb.material_override = bmat
	root.add_child(bulb)

	# Cap active OmniLight3D count to <= 10 for GL Compatibility WebGL/Android 60 FPS!
	if night_lights.size() < 10:
		var omni := OmniLight3D.new()
		omni.position = bulb.position + Vector3(0.0, 0.25, 0.0)
		omni.light_color = Color(1.0, 0.78, 0.42)
		omni.omni_range = 6.5
		omni.light_energy = 1.1 if is_fire else 0.35
		omni.shadow_enabled = false
		root.add_child(omni)
		night_lights.append(omni)


static func _spawn_3d_portal_beacon(portal_2d: Node2D, parent: Node3D, portal_rings: Array[Node3D]) -> void:
	var is_warp: bool = portal_2d is WarpPortal
	if not is_warp:
		# Subtle golden doorway ground glow for standard doors
		var door_glow := _make_ground_ring(OrbitCamera3D.world_2d_to_3d(portal_2d.global_position, 0.04), 0.75, Color(1.0, 0.88, 0.44, 0.55))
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
	cyl.top_radius = 0.45
	cyl.bottom_radius = 0.62
	cyl.height = 3.6
	cyl.radial_segments = 12
	pillar.mesh = cyl
	pillar.position = Vector3(0.0, 1.8, 0.0)
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pmat := StandardMaterial3D.new()
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	pmat.albedo_color = Color(pcol.r, pcol.g, pcol.b, 0.34)
	pillar.material_override = pmat
	root.add_child(pillar)

	var ring := _make_ground_ring(Vector3(0.0, 0.08, 0.0), 1.35, Color(pcol.r, pcol.g, pcol.b, 0.88))
	root.add_child(ring)
	portal_rings.append(ring)


static func _spawn_3d_static_billboard(sp_2d: Sprite2D, p3: Vector3, parent: Node3D) -> void:
	var s3 := Sprite3D.new()
	s3.texture = sp_2d.texture
	s3.hframes = sp_2d.hframes
	s3.vframes = sp_2d.vframes
	s3.frame = sp_2d.frame
	s3.region_enabled = sp_2d.region_enabled
	if sp_2d.region_enabled:
		s3.region_rect = sp_2d.region_rect
	s3.pixel_size = 1.0 / PPM
	s3.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s3.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s3.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s3.shaded = true
	var fh: float = float(sp_2d.texture.get_height()) / float(maxi(1, sp_2d.vframes))
	if sp_2d.region_enabled and sp_2d.region_rect.size.y > 0.0:
		fh = sp_2d.region_rect.size.y
	s3.position = p3 + Vector3(0.0, (fh * 0.5) / PPM, 0.0)
	parent.add_child(s3)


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
