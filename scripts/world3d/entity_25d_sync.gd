class_name Entity25DSync
extends Node3D

## Entity25DSync.gd
## Live 2D -> 3D Billboard synchronization for Petualang Untidar Hybrid 2.5D Engine:
## - 10-Layer Modular Player 3D Rig (SubViewport composite preserving skin/hair/outfit shader,
##   all weapons, armor, headgear, and flapping Aether Valkyrie Wings!)
## - RO Classic 2002 Camera-Relative 4-Way Facing (orbit 360 deg around character to see front/sides/back!)
## - Eastward Breathing Idle + Squash-and-Stretch juice + 3D Over-Refine/Lv.10 Aura Ring
## - Auto-sync for Enemies, MVPs, NPCs, Pets, Mercenaries, WorldItems (+3D Card Beam!), Chests, Mining/Fishing
## - CrossCode 3D Ground Aim Reticle, Red Danger Telegraphs, 3D Slash Arcs & Directional Hit-Sparks

const PPM: float = 16.0
const CARD_BEAM_HEIGHT: float = 5.5

var _world_2d: WorldBase = null
var _player_2d: Player = null
var _orbit_cam: OrbitCamera3D = null

# Player 3D Rig
var _player_root_3d: Node3D = null
var _player_sprite_3d: Sprite3D = null
var _player_shadow_3d: MeshInstance3D = null
var _player_aura_ring_3d: MeshInstance3D = null
var _player_refine_motes_3d: Array[MeshInstance3D] = []
var _player_vp: SubViewport = null
var _player_vp_layers: Dictionary = {} # StringName -> Sprite2D
var _player_squash: Vector2 = Vector2.ONE
var _player_last_pos: Vector2 = Vector2.ZERO
var _anim_clock: float = 0.0

# Dynamic mirrored entities: instance_id (int) -> Dictionary
var _mirrored: Dictionary = {}
var _scan_accum: float = 0.0

# CrossCode 3D Ground Aim Reticle
var _aim_reticle_3d: MeshInstance3D = null

# Active 3D FX lists (danger telegraphs, hit sparks, slash arcs)
var _telegraphs: Array[Dictionary] = []
var _sparks: Array[Dictionary] = []
var _slashes: Array[Dictionary] = []

static var _shadow_tex: Texture2D = null
static var _reticle_tex: Texture2D = null
static var _danger_tex: Texture2D = null


## Pure mathematical RO Classic camera-relative 4-way facing helper.
## Given a 2D world facing vector (Down=(0,1), Up=(0,-1), Right=(1,0), Left=(-1,0)) and camera_yaw (radians),
## returns which sprite row (&"down", &"up", &"right", &"left") faces the viewer!
static func compute_camera_relative_facing(world_facing_2d: Vector2, camera_yaw: float) -> StringName:
	var dir: Vector2 = world_facing_2d if world_facing_2d.length_squared() > 0.0001 else Vector2.DOWN
	dir = dir.normalized()
	# In 3D world space: +X = world right, +Z = world down.
	# Rotating camera by +yaw around Y rotates camera right/forward by -yaw in screen view space:
	var c: float = cos(camera_yaw)
	var s: float = sin(camera_yaw)
	var view_x: float = dir.x * c - dir.y * s
	var view_z: float = dir.x * s + dir.y * c
	if absf(view_x) > absf(view_z):
		return &"right" if view_x >= 0.0 else &"left"
	return &"down" if view_z >= 0.0 else &"up"


func setup(world: WorldBase, orbit_cam: OrbitCamera3D) -> void:
	_world_2d = world
	_player_2d = world.player if world else null
	_orbit_cam = orbit_cam

	if not _shadow_tex and ResourceLoader.exists("res://assets/world3d/tex_ground_shadow.png"):
		_shadow_tex = load("res://assets/world3d/tex_ground_shadow.png") as Texture2D
	if not _reticle_tex and ResourceLoader.exists("res://assets/world3d/tex_aim_reticle.png"):
		_reticle_tex = load("res://assets/world3d/tex_aim_reticle.png") as Texture2D
	if not _danger_tex and ResourceLoader.exists("res://assets/world3d/tex_danger_ring.png"):
		_danger_tex = load("res://assets/world3d/tex_danger_ring.png") as Texture2D

	_setup_player_3d_rig()
	_setup_aim_reticle()
	_scan_dynamic_entities()

	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb and eb.has_signal("damage_dealt") and not eb.damage_dealt.is_connected(_on_damage_dealt_3d):
		eb.damage_dealt.connect(_on_damage_dealt_3d)


func _exit_tree() -> void:
	if is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("damage_dealt") and eb.damage_dealt.is_connected(_on_damage_dealt_3d):
			eb.damage_dealt.disconnect(_on_damage_dealt_3d)


func _setup_player_3d_rig() -> void:
	if not _player_2d:
		return
	_player_root_3d = Node3D.new()
	_player_root_3d.name = "Player3D"
	add_child(_player_root_3d)
	_player_last_pos = _player_2d.global_position

	# Composite 10-layer ModularVisuals into a 96x96 transparent SubViewport (zero clipping for Wings/Halberd!)
	_player_vp = SubViewport.new()
	_player_vp.name = "PlayerCompositeVP"
	_player_vp.size = Vector2i(96, 96)
	_player_vp.transparent_bg = true
	_player_vp.disable_3d = true
	_player_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_player_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_player_vp)

	# Bottom of 32x32 centered sprite sits cleanly at y = 80 + 16 = 96 (exact ground baseline!)
	var rig_center := Node2D.new()
	rig_center.position = Vector2(48.0, 80.0)
	_player_vp.add_child(rig_center)

	_player_vp_layers.clear()
	for lname in ModularVisuals.ALL_LAYERS:
		var sp := Sprite2D.new()
		sp.name = String(lname)
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.hframes = 4
		sp.vframes = 4
		rig_center.add_child(sp)
		_player_vp_layers[lname] = sp

	_player_sprite_3d = Sprite3D.new()
	_player_sprite_3d.name = "PlayerBillboard"
	_player_sprite_3d.texture = _player_vp.get_texture()
	_player_sprite_3d.pixel_size = 1.0 / PPM
	_player_sprite_3d.position = Vector3(0.0, 48.0 / PPM - 0.12, 0.0)
	_player_sprite_3d.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	_player_sprite_3d.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_player_sprite_3d.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_player_sprite_3d.shaded = false
	_player_root_3d.add_child(_player_sprite_3d)

	_player_shadow_3d = _create_shadow_mesh(1.10)
	_player_root_3d.add_child(_player_shadow_3d)

	# 3D RO Classic Lv.10 / 2-Piece Armor Set Golden-Azure Foot Ring
	_player_aura_ring_3d = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.0, 2.0)
	_player_aura_ring_3d.mesh = pm
	_player_aura_ring_3d.position = Vector3(0.0, 0.04, 0.0)
	_player_aura_ring_3d.visible = false
	_player_aura_ring_3d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var amat := StandardMaterial3D.new()
	amat.albedo_texture = _reticle_tex
	amat.albedo_color = Color(1.0, 0.90, 0.42, 0.85)
	amat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	amat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	amat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_player_aura_ring_3d.material_override = amat
	_player_root_3d.add_child(_player_aura_ring_3d)

	# 4 orbiting 3D Over-Refine (+5/+6/+7) sparkle motes
	_player_refine_motes_3d.clear()
	for i in range(4):
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.11, 0.11, 0.11)
		m.mesh = bm
		m.visible = false
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mmat := StandardMaterial3D.new()
		mmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mmat.albedo_color = Color(0.45, 0.82, 1.0)
		m.material_override = mmat
		_player_root_3d.add_child(m)
		_player_refine_motes_3d.append(m)


func _setup_aim_reticle() -> void:
	_aim_reticle_3d = MeshInstance3D.new()
	_aim_reticle_3d.name = "AimReticle3D"
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.05, 1.05)
	_aim_reticle_3d.mesh = pm
	_aim_reticle_3d.position = Vector3(0.0, 0.035, 0.0)
	_aim_reticle_3d.visible = false
	_aim_reticle_3d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _reticle_tex
	mat.albedo_color = Color(0.48, 0.96, 1.0, 0.82)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_aim_reticle_3d.material_override = mat
	add_child(_aim_reticle_3d)


func update_aim_reticle(world_2d_pos: Vector2, is_visible: bool) -> void:
	if not _aim_reticle_3d:
		return
	_aim_reticle_3d.visible = is_visible
	if is_visible:
		_aim_reticle_3d.position = OrbitCamera3D.world_2d_to_3d(world_2d_pos, 0.035)
		_aim_reticle_3d.rotation.y = fposmod(_anim_clock * 2.2, TAU)


func trigger_player_squash(sx: float = 1.18, sy: float = 0.84) -> void:
	_player_squash = Vector2(sx, sy)


func spawn_danger_telegraph(world_pos_2d: Vector2, radius_px: float, duration_sec: float = 0.36) -> void:
	var mi := MeshInstance3D.new()
	var diam: float = maxf(0.9, (radius_px * 2.0) / PPM)
	var pm := PlaneMesh.new()
	pm.size = Vector2(diam, diam)
	mi.mesh = pm
	mi.position = OrbitCamera3D.world_2d_to_3d(world_pos_2d, 0.045)
	mi.scale = Vector3(0.35, 1.0, 0.35)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _danger_tex
	mat.albedo_color = Color(1.0, 0.32, 0.24, 0.86)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mi.material_override = mat
	add_child(mi)
	_telegraphs.append({"node": mi, "mat": mat, "elapsed": 0.0, "dur": maxf(0.10, duration_sec)})


func spawn_slash_arc_3d(origin_2d: Vector2, dir_2d: Vector2, radius_px: float = 22.0, col: Color = Color(1.0, 0.92, 0.56, 0.88)) -> void:
	var mi := MeshInstance3D.new()
	var sz: float = clampf(radius_px / PPM * 1.45, 1.1, 3.2)
	var pm := PlaneMesh.new()
	pm.size = Vector2(sz, sz)
	mi.mesh = pm
	var fwd: Vector2 = dir_2d.normalized() if dir_2d.length_squared() > 0.001 else Vector2.DOWN
	mi.position = OrbitCamera3D.world_2d_to_3d(origin_2d + fwd * (radius_px * 0.65), 0.72)
	mi.rotation.y = atan2(-fwd.x, -fwd.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	if ResourceLoader.exists("res://assets/effects/slash_arc.png"):
		mat.albedo_texture = load("res://assets/effects/slash_arc.png") as Texture2D
	else:
		mat.albedo_texture = _reticle_tex
	mat.albedo_color = col
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mi.material_override = mat
	add_child(mi)
	_slashes.append({"node": mi, "mat": mat, "elapsed": 0.0, "dur": 0.16})


func spawn_hit_sparks_3d(pos_2d: Vector2, is_crit: bool = false, dir_2d: Vector2 = Vector2.ZERO) -> void:
	var count: int = 10 if is_crit else 6
	var origin: Vector3 = OrbitCamera3D.world_2d_to_3d(pos_2d, 0.75)
	var base_dir := Vector3(dir_2d.x, 0.35, dir_2d.y).normalized() if dir_2d.length_squared() > 0.01 else Vector3.UP
	var col: Color = Color(1.0, 0.88, 0.28) if is_crit else Color(1.0, 0.96, 0.80)
	for _i in range(count):
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var s: float = 0.12 if is_crit else 0.085
		bm.size = Vector3(s, s, s)
		m.mesh = bm
		m.position = origin
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = col
		m.material_override = mat
		add_child(m)
		var vel := (base_dir + Vector3(randf_range(-1.2, 1.2), randf_range(0.4, 1.6), randf_range(-1.2, 1.2))).normalized() * randf_range(3.2, 6.4)
		_sparks.append({"node": m, "vel": vel, "elapsed": 0.0, "dur": 0.28})


func _on_damage_dealt_3d(target: Node2D, _amount: int, is_critical: bool) -> void:
	if not target or not is_instance_valid(target):
		return
	var dir_2d: Vector2 = Vector2.ZERO
	if _player_2d and is_instance_valid(_player_2d) and target != _player_2d:
		dir_2d = (target.global_position - _player_2d.global_position).normalized()
		trigger_player_squash(1.16, 0.86)
	spawn_hit_sparks_3d(target.global_position, is_critical, dir_2d)


func get_player_3d_position() -> Vector3:
	return _player_root_3d.global_position if _player_root_3d else Vector3.ZERO


func sync_frame(delta: float) -> void:
	_anim_clock += delta
	_sync_player_3d(delta)
	_scan_accum += delta
	if _scan_accum >= 0.25:
		_scan_accum = 0.0
		_scan_dynamic_entities()
	_sync_dynamic_entities(delta)
	_tick_fx(delta)


func _sync_player_3d(delta: float) -> void:
	if not _player_2d or not is_instance_valid(_player_2d) or not _player_root_3d:
		return

	var sit_drop: float = -0.18 if _player_2d.is_sitting else 0.0
	var p3: Vector3 = OrbitCamera3D.world_2d_to_3d(_player_2d.global_position, sit_drop)
	var moved_dist: float = _player_2d.global_position.distance_to(_player_last_pos)
	_player_last_pos = _player_2d.global_position

	# Subtle Eastward bouncy walk hop + breathing idle!
	var is_moving: bool = moved_dist > 0.35
	var hop_y: float = absf(sin(_anim_clock * 12.0)) * 0.09 if is_moving else 0.0
	_player_root_3d.position = p3 + Vector3(0.0, hop_y, 0.0)

	# Smooth squash-and-stretch recovery + gentle breathing idle
	_player_squash = _player_squash.lerp(Vector2.ONE, clampf(delta * 14.0, 0.0, 1.0))
	var breath: float = 1.0 + sin(_anim_clock * 3.2) * 0.03 if (not is_moving and not _player_2d.is_dead) else 1.0
	if _player_sprite_3d:
		_player_sprite_3d.scale = Vector3(_player_squash.x, _player_squash.y * breath, 1.0)
		_player_sprite_3d.modulate = _player_2d.modular_visuals.modulate if _player_2d.modular_visuals else Color.WHITE

	# Mirror all 10 ModularVisuals layers with RO Classic Camera-Relative 4-way facing!
	var mv: ModularVisuals = _player_2d.modular_visuals
	if mv and _player_vp:
		var yaw: float = _orbit_cam.get_camera_yaw() if _orbit_cam else 0.0
		var rel_dir: StringName = compute_camera_relative_facing(_player_2d.last_movement_direction, yaw)
		var row_offset: int = 0
		match rel_dir:
			&"down": row_offset = 0
			&"up": row_offset = 4
			&"right": row_offset = 8
			&"left": row_offset = 12

		# Reorder AccessoryBack when viewing the character from behind (showing Valkyrie Wings / Backpack!)
		var rig_center := _player_vp.get_child(0) if _player_vp.get_child_count() > 0 else null
		if rig_center:
			var ordered: Array[StringName] = ModularVisuals.ALL_LAYERS
			if rel_dir == &"up":
				ordered = [
					ModularVisuals.LAYER_BODY, ModularVisuals.LAYER_LEGWEAR, ModularVisuals.LAYER_CLOTHING,
					ModularVisuals.LAYER_ARMOR, ModularVisuals.LAYER_ACCESSORY_BACK, ModularVisuals.LAYER_HEADGEAR,
					ModularVisuals.LAYER_HAIR, ModularVisuals.LAYER_ACCESSORY_FRONT, ModularVisuals.LAYER_WEAPON,
					ModularVisuals.LAYER_EFFECTS,
				]
			var idx: int = 0
			for ln in ordered:
				var dst := _player_vp_layers.get(ln, null) as Sprite2D
				if dst and dst.get_parent() == rig_center:
					rig_center.move_child(dst, idx)
					idx += 1

		for ln in ModularVisuals.ALL_LAYERS:
			var src := mv.get_layer_node(ln)
			var dst := _player_vp_layers.get(ln, null) as Sprite2D
			if not src or not dst:
				continue
			dst.texture = src.texture
			dst.visible = src.visible
			dst.material = src.material
			dst.modulate = src.modulate
			dst.hframes = src.hframes
			dst.vframes = src.vframes
			var anim_col: int = src.frame % maxi(1, src.hframes)
			var max_f: int = maxi(1, src.hframes * src.vframes)
			dst.frame = clampi(row_offset + anim_col, 0, max_f - 1)

	# Sync 3D RO Player Aura (Lv.10 Foot Halo + Over-Refine +5/+6/+7 motes!)
	var aura := _player_2d.get_player_aura_state()
	if _player_aura_ring_3d:
		var floor_on: bool = bool(aura.get("floor_aura_active", false))
		_player_aura_ring_3d.visible = floor_on
		if floor_on:
			_player_aura_ring_3d.rotation.y = fposmod(_anim_clock * 1.4, TAU)
	var rtier: int = int(aura.get("refine_tier", 0))
	var rcol := Color(0.36, 0.74, 1.0)
	if rtier >= 7:
		rcol = Color(1.0, 0.88, 0.30)
	elif rtier == 6:
		rcol = Color(0.76, 0.46, 1.0)
	for i in range(_player_refine_motes_3d.size()):
		var m := _player_refine_motes_3d[i]
		m.visible = rtier >= 5
		if rtier >= 5:
			var a: float = _anim_clock * 2.8 + float(i) * (TAU * 0.25)
			var ry: float = 0.5 + fposmod(_anim_clock * 0.9 + float(i) * 0.25, 1.1)
			m.position = Vector3(cos(a) * 0.65, ry, sin(a) * 0.65)
			(m.material_override as StandardMaterial3D).albedo_color = rcol


func _scan_dynamic_entities() -> void:
	if not _world_2d or not is_inside_tree():
		return
	var ys := _world_2d.y_sort_entities
	if not ys:
		ys = _world_2d.get_node_or_null("YSortEntities") as Node2D

	var candidates: Array[Node2D] = []
	for grp in [&"enemy", &"world_item", &"pet_companion", &"mercenary_companion"]:
		for n in get_tree().get_nodes_in_group(grp):
			if n is Node2D and is_instance_valid(n):
				candidates.append(n as Node2D)
	if ys:
		_collect_dynamic_under(ys, candidates)
	# Also check direct projectile children of world_2d (ArcaneBoltProjectile / EnemyProjectile)
	for ch in _world_2d.get_children():
		if ch is Area2D and not (ch is Interactable):
			candidates.append(ch as Node2D)

	var seen: Dictionary = {}
	for n2d in candidates:
		if not is_instance_valid(n2d) or n2d == _player_2d:
			continue
		var iid: int = n2d.get_instance_id()
		seen[iid] = true
		if not _mirrored.has(iid):
			_register_mirrored_entity(n2d)

	# Cleanup freed or removed nodes
	for iid_k in _mirrored.keys():
		var iid: int = int(iid_k)
		var entry: Dictionary = _mirrored[iid] as Dictionary
		var src: Variant = entry.get("src", null)
		if src == null or not is_instance_valid(src) or not (src as Node).is_inside_tree():
			var root3d: Node3D = entry.get("root", null) as Node3D
			if root3d and is_instance_valid(root3d):
				root3d.queue_free()
			_mirrored.erase(iid)


func _collect_dynamic_under(container: Node, out: Array[Node2D]) -> void:
	for ch in container.get_children():
		if ch is BaseEnemy or ch is NPC or ch is PetCompanion or ch is MercenaryCompanion or ch is WorldItem or ch is TreasureChest or ch is MiningNode or ch is FishingSpot or ch is BreakableProp:
			out.append(ch as Node2D)
		elif ch.get_class() == "Node2D" and ch.name.to_lower() in ["enemies", "towerenemies", "npcs", "interactables", "props", "campusprops", "wave16lifeskills", "projectiles"]:
			_collect_dynamic_under(ch, out)


func _register_mirrored_entity(n2d: Node2D) -> void:
	var sp2d: Sprite2D = _find_entity_sprite(n2d)
	var root := Node3D.new()
	root.name = "M3D_%s" % n2d.name
	root.position = OrbitCamera3D.world_2d_to_3d(n2d.global_position, 0.0)
	add_child(root)

	var s3 := Sprite3D.new()
	s3.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s3.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s3.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s3.shaded = false
	var px_sz: float = 1.0 / PPM
	if n2d is BaseEnemy and (n2d as BaseEnemy).is_mvp_boss:
		px_sz = 1.0 / 13.5
	elif n2d is WorldItem:
		px_sz = 1.0 / 20.0
	s3.pixel_size = px_sz
	root.add_child(s3)

	var shad_diam: float = 1.1 if (n2d is BaseEnemy or n2d is NPC) else 0.72
	if n2d is BaseEnemy and (n2d as BaseEnemy).is_mvp_boss:
		shad_diam = 1.65
	var shad := _create_shadow_mesh(shad_diam)
	root.add_child(shad)

	# Iconic 3D Golden-Pink Light Pillar for dropped Monster Cards!
	var card_beam: MeshInstance3D = null
	if n2d is WorldItem:
		var wi := n2d as WorldItem
		if wi.item_data and wi.item_data.item_type == ItemData.ItemType.MONSTER_CARD:
			card_beam = MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.22
			cyl.bottom_radius = 0.36
			cyl.height = CARD_BEAM_HEIGHT
			cyl.radial_segments = 10
			card_beam.mesh = cyl
			card_beam.position = Vector3(0.0, CARD_BEAM_HEIGHT * 0.5, 0.0)
			card_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var cmat := StandardMaterial3D.new()
			cmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			cmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			cmat.albedo_color = Color(1.0, 0.86, 0.28, 0.52) if wi.item_data.is_mvp_card else Color(1.0, 0.56, 0.86, 0.48)
			card_beam.material_override = cmat
			root.add_child(card_beam)

	# Optional crisp 3D nameplate for MVPs & NPCs
	var label3d: Label3D = null
	if n2d is BaseEnemy and (n2d as BaseEnemy).is_mvp_boss:
		label3d = Label3D.new()
		label3d.text = "👑 MVP %s" % (n2d as BaseEnemy).enemy_name
		label3d.font_size = 22
		label3d.pixel_size = 0.012
		label3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label3d.modulate = Color(1.0, 0.90, 0.34)
		label3d.outline_modulate = Color(0.08, 0.06, 0.14)
		label3d.outline_size = 6
		label3d.position = Vector3(0.0, 2.2, 0.0)
		root.add_child(label3d)

	_mirrored[n2d.get_instance_id()] = {
		"src": n2d,
		"sp2d": sp2d,
		"root": root,
		"s3": s3,
		"card_beam": card_beam,
		"label3d": label3d,
	}


func _find_entity_sprite(n: Node) -> Sprite2D:
	if "sprite" in n and n.sprite is Sprite2D:
		return n.sprite as Sprite2D
	for ch in n.get_children():
		if ch is Sprite2D:
			var cn: String = ch.name.to_lower()
			if "shadow" in cn or "glow" in cn:
				continue
			return ch as Sprite2D
	return null


func _sync_dynamic_entities(_delta: float) -> void:
	for iid_k in _mirrored.keys():
		var e: Dictionary = _mirrored[iid_k] as Dictionary
		var src_v: Variant = e.get("src", null)
		var root_v: Variant = e.get("root", null)
		var s3_v: Variant = e.get("s3", null)
		if src_v == null or not is_instance_valid(src_v) or not (src_v as Node).is_inside_tree():
			if root_v != null and is_instance_valid(root_v):
				(root_v as Node).queue_free()
			_mirrored.erase(iid_k)
			continue
		if root_v == null or not is_instance_valid(root_v) or s3_v == null or not is_instance_valid(s3_v):
			_mirrored.erase(iid_k)
			continue
		var src := src_v as Node2D
		var root := root_v as Node3D
		var s3 := s3_v as Sprite3D
		var sp2d_v: Variant = e.get("sp2d", null)
		var sp2d: Sprite2D = (sp2d_v as Sprite2D) if (sp2d_v != null and is_instance_valid(sp2d_v)) else null
		if not sp2d:
			sp2d = _find_entity_sprite(src)
			e["sp2d"] = sp2d

		root.visible = src.visible
		var elev: float = 0.45 if (src is Area2D and not (src is WorldItem)) else 0.0
		root.position = OrbitCamera3D.world_2d_to_3d(src.global_position, elev)

		if sp2d and sp2d.texture:
			s3.visible = sp2d.visible
			s3.texture = sp2d.texture
			s3.hframes = sp2d.hframes
			s3.vframes = sp2d.vframes
			s3.frame = clampi(sp2d.frame, 0, maxi(0, sp2d.hframes * sp2d.vframes - 1))
			s3.flip_h = sp2d.flip_h
			s3.modulate = sp2d.modulate
			s3.region_enabled = sp2d.region_enabled
			if sp2d.region_enabled:
				s3.region_rect = sp2d.region_rect
			var fh: float = float(sp2d.texture.get_height()) / float(maxi(1, sp2d.vframes))
			if sp2d.region_enabled and sp2d.region_rect.size.y > 0.0:
				fh = sp2d.region_rect.size.y
			var bob: float = sin(_anim_clock * 4.5 + float(int(iid_k) % 17)) * 0.07 if (src is WorldItem) else 0.0
			s3.position = Vector3(0.0, (fh * 0.5) * s3.pixel_size * sp2d.scale.y + bob, 0.0)
			s3.scale = Vector3(absf(sp2d.scale.x), absf(sp2d.scale.y), 1.0)
		else:
			s3.visible = false

		var cbeam_v: Variant = e.get("card_beam", null)
		if cbeam_v != null and is_instance_valid(cbeam_v):
			(cbeam_v as MeshInstance3D).rotation.y = fposmod(_anim_clock * 2.0, TAU)


func _tick_fx(delta: float) -> void:
	# Danger telegraphs
	for i in range(_telegraphs.size() - 1, -1, -1):
		var d: Dictionary = _telegraphs[i]
		d["elapsed"] = float(d["elapsed"]) + delta
		var t: float = clampf(float(d["elapsed"]) / float(d["dur"]), 0.0, 1.0)
		var mi := d["node"] as MeshInstance3D
		var mat := d["mat"] as StandardMaterial3D
		if is_instance_valid(mi):
			var sc: float = lerpf(0.38, 1.0, t)
			mi.scale = Vector3(sc, 1.0, sc)
			mi.rotation.y = t * 1.5
			if mat:
				mat.albedo_color.a = 0.88 if t < 0.85 else lerpf(0.88, 0.0, (t - 0.85) / 0.15)
		if t >= 1.0:
			if is_instance_valid(mi):
				mi.queue_free()
			_telegraphs.remove_at(i)

	# 3D Slash arcs
	for i in range(_slashes.size() - 1, -1, -1):
		var sl: Dictionary = _slashes[i]
		sl["elapsed"] = float(sl["elapsed"]) + delta
		var t: float = clampf(float(sl["elapsed"]) / float(sl["dur"]), 0.0, 1.0)
		var mi := sl["node"] as MeshInstance3D
		var mat := sl["mat"] as StandardMaterial3D
		if is_instance_valid(mi):
			var sc: float = lerpf(0.75, 1.25, t)
			mi.scale = Vector3(sc, 1.0, sc)
			if mat:
				mat.albedo_color.a = (1.0 - t) * 0.90
		if t >= 1.0:
			if is_instance_valid(mi):
				mi.queue_free()
			_slashes.remove_at(i)

	# 3D Hit sparks
	for i in range(_sparks.size() - 1, -1, -1):
		var sp: Dictionary = _sparks[i]
		sp["elapsed"] = float(sp["elapsed"]) + delta
		var t: float = clampf(float(sp["elapsed"]) / float(sp["dur"]), 0.0, 1.0)
		var mi := sp["node"] as MeshInstance3D
		var v: Vector3 = sp["vel"] as Vector3
		v.y -= 13.5 * delta
		sp["vel"] = v
		if is_instance_valid(mi):
			mi.position += v * delta
			var sc: float = maxf(0.05, 1.0 - t)
			mi.scale = Vector3(sc, sc, sc)
		if t >= 1.0:
			if is_instance_valid(mi):
				mi.queue_free()
			_sparks.remove_at(i)


func _create_shadow_mesh(diam: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(diam, diam)
	mi.mesh = pm
	mi.position = Vector3(0.0, 0.025, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _shadow_tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mi.material_override = mat
	return mi
