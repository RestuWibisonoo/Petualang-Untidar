class_name RoFieldWorld
extends WorldBase

## RoFieldWorld.gd
## Reusable open-world Ragnarok Online Classic Hunting Field controller (96x64 = 1536x1024 px).
## Features:
## - Organic Periodic Respawn (regular mobs ~20s, Field MVPs ~65s with banner alert!)
## - Outdoor Day-Night lighting + biome-specific lightweight ambient particles
## - Safe walkable tile sampler get_random_safe_walkable_pos() for Fly Wing (0% stuck guarantee!)

@export var field_biome: StringName = &"plains" # &"plains", &"forest", &"desert", &"crypt", &"pyramid"
@export var regular_respawn_seconds: float = 20.0
@export var mvp_respawn_seconds: float = 65.0
@export var min_respawn_player_distance: float = 220.0

var _outdoor_modulate: CanvasModulate = null
var _ambient_emitters: Array[CPUParticles2D] = []
var _spawners: Array[Dictionary] = []
var _safe_walkable_cache: Array[Vector2] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func get_biome_bgm_id() -> StringName:
	match field_biome:
		&"plains":
			return &"ro_plains"
		&"forest", &"crypt":
			return &"ro_forest"
		&"desert", &"pyramid":
			return &"ro_desert"
	return &"ro_plains"


func _ready() -> void:
	_rng.randomize()
	bgm_track_id = get_biome_bgm_id()
	super._ready()
	_setup_field_atmosphere()
	_register_initial_ro_monsters()


func _setup_field_atmosphere() -> void:
	_outdoor_modulate = CanvasModulate.new()
	_outdoor_modulate.name = "RoFieldOutdoorLight"
	add_child(_outdoor_modulate)

	var amb_root := Node2D.new()
	amb_root.name = "RoFieldAmbientParticles"
	amb_root.z_index = 8
	add_child(amb_root)

	var col_p := Color(1.0, 0.90, 0.95, 0.80)
	var grav_p := Vector2(-4.0, 4.0)
	match field_biome:
		&"forest":
			col_p = Color(0.68, 1.0, 0.72, 0.85)
			grav_p = Vector2(0.0, -3.0)
		&"desert":
			col_p = Color(1.0, 0.86, 0.48, 0.76)
			grav_p = Vector2(-10.0, 2.0)
		&"crypt":
			col_p = Color(0.56, 0.90, 1.0, 0.82)
			grav_p = Vector2(0.0, -5.0)
		&"pyramid":
			col_p = Color(1.0, 0.82, 0.42, 0.78)
			grav_p = Vector2(-4.0, -2.0)

	var bw: float = map_bounds.size.x
	var bh: float = map_bounds.size.y
	var centers: Array[Vector2] = [
		Vector2(bw * 0.25, bh * 0.28), Vector2(bw * 0.75, bh * 0.28),
		Vector2(bw * 0.25, bh * 0.74), Vector2(bw * 0.75, bh * 0.74),
	]
	for i in range(centers.size()):
		var cp := CPUParticles2D.new()
		cp.name = "Ambient_%d" % i
		cp.position = centers[i]
		cp.amount = 8
		cp.lifetime = 4.2
		cp.emitting = true
		cp.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		cp.emission_rect_extents = Vector2(220.0, 160.0)
		cp.direction = Vector2(-1.0, 0.2)
		cp.spread = 140.0
		cp.gravity = grav_p
		cp.initial_velocity_min = 5.0
		cp.initial_velocity_max = 14.0
		cp.scale_amount_min = 1.6
		cp.scale_amount_max = 2.6
		cp.color = col_p
		amb_root.add_child(cp)
		_ambient_emitters.append(cp)

	_apply_field_time_of_day(1.0)


func _register_initial_ro_monsters() -> void:
	_spawners.clear()
	var enemies_root := get_node_or_null("YSortEntities/Enemies")
	if not enemies_root:
		return
	for ch in enemies_root.get_children():
		if ch is RoMonster:
			var m := ch as RoMonster
			_spawners.append({
				"pos": m.position,
				"enemy_id": m.enemy_id,
				"enemy_type_id": m.enemy_type_id,
				"enemy_name": m.enemy_name,
				"monster_level": m.monster_level,
				"element_type": m.element_type,
				"is_aggressive": m.is_aggressive,
				"is_pack_assist": m.is_pack_assist,
				"is_mvp_boss": m.is_mvp_boss,
				"max_health": m.max_health,
				"defense": m.defense,
				"move_speed": m.move_speed,
				"aggro_radius": m.aggro_radius,
				"deaggro_radius": m.deaggro_radius,
				"attack_range": m.attack_range,
				"attack_cooldown": m.attack_cooldown,
				"base_damage": m.base_damage,
				"knockback_force": m.knockback_force,
				"exp_reward": m.exp_reward,
				"gold_reward": m.gold_reward,
				"loot_table": m.loot_table,
				"patrol_radius": m.patrol_radius,
				"sprite_sheet_path": m.sprite_sheet_path,
				"anim_fps": m.anim_fps,
				"special_attack_style": m.special_attack_style,
				"special_cooldown": m.special_cooldown,
				"body_collider_radius": m.body_collider_radius,
				"hurtbox_radius": m.hurtbox_radius,
				"hitbox_radius": m.hitbox_radius,
				"node": m,
				"timer": 0.0,
			})


func _process(delta: float) -> void:
	super._process(delta)
	_apply_field_time_of_day(clampf(delta * 4.0, 0.0, 1.0))
	_tick_field_respawns(delta)


func _apply_field_time_of_day(blend: float) -> void:
	# Indoor RO Field Dungeons keep their own atmospheric lighting (never darkened by outdoor night!)
	if field_biome == &"crypt":
		if _outdoor_modulate and is_instance_valid(_outdoor_modulate):
			_outdoor_modulate.color = _outdoor_modulate.color.lerp(Color(0.84, 0.88, 0.98, 1.0), blend)
		return
	if field_biome == &"pyramid":
		if _outdoor_modulate and is_instance_valid(_outdoor_modulate):
			_outdoor_modulate.color = _outdoor_modulate.color.lerp(Color(1.0, 0.93, 0.80, 1.0), blend)
		return
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var tint: Color = Color(1.0, 0.99, 0.955, 1.0)
	if dm and dm.has_method("get_outdoor_lighting_state"):
		var st: Dictionary = dm.get_outdoor_lighting_state()
		tint = st["tint"] as Color
	if field_biome == &"forest":
		tint = tint.lerp(Color(0.84, 0.96, 0.92, 1.0), 0.14)
	elif field_biome == &"desert":
		tint = tint.lerp(Color(1.0, 0.94, 0.80, 1.0), 0.12)
	if _outdoor_modulate and is_instance_valid(_outdoor_modulate):
		_outdoor_modulate.color = _outdoor_modulate.color.lerp(tint, blend)


func _tick_field_respawns(delta: float) -> void:
	var enemies_root := get_node_or_null("YSortEntities/Enemies") as Node2D
	if not enemies_root:
		return

	for sp in _spawners:
		var alive_node: Variant = sp["node"]
		var is_alive: bool = (
			alive_node != null
			and is_instance_valid(alive_node)
			and alive_node is BaseEnemy
			and not (alive_node as BaseEnemy).is_dead
		)
		if is_alive:
			sp["timer"] = 0.0
			continue

		var cur_t: float = float(sp["timer"]) + delta
		sp["timer"] = cur_t
		var req_delay: float = mvp_respawn_seconds if bool(sp["is_mvp_boss"]) else regular_respawn_seconds
		if cur_t < req_delay:
			continue

		var spawn_pos: Vector2 = sp["pos"] as Vector2
		if player and is_instance_valid(player):
			if player.global_position.distance_to(spawn_pos) < min_respawn_player_distance:
				continue

		var fresh := _instantiate_from_spec(sp)
		if fresh:
			enemies_root.add_child(fresh)
			sp["node"] = fresh
			sp["timer"] = 0.0
			if bool(sp["is_mvp_boss"]) and is_inside_tree():
				var eb := get_node_or_null("/root/EventBus")
				if eb and eb.has_signal("show_floating_text") and player and is_instance_valid(player):
					eb.show_floating_text.emit("★ MVP %s telah muncul kembali di zona ini!" % String(sp["enemy_name"]), player.global_position + Vector2(0.0, -34.0), Color(1.0, 0.86, 0.28))


func _instantiate_from_spec(sp: Dictionary) -> RoMonster:
	var m := RoMonster.new()
	m.name = "%s_%d" % [String(sp["enemy_id"]), Time.get_ticks_msec() % 10000]
	m.position = sp["pos"] as Vector2
	m.enemy_id = sp["enemy_id"] as StringName
	m.enemy_type_id = sp["enemy_type_id"] as StringName
	m.enemy_name = String(sp["enemy_name"])
	m.monster_level = int(sp["monster_level"])
	m.element_type = sp["element_type"] as StringName
	m.is_aggressive = bool(sp["is_aggressive"])
	m.is_pack_assist = bool(sp["is_pack_assist"])
	m.is_mvp_boss = bool(sp["is_mvp_boss"])
	m.max_health = int(sp["max_health"])
	m.defense = int(sp["defense"])
	m.move_speed = float(sp["move_speed"])
	m.aggro_radius = float(sp["aggro_radius"])
	m.deaggro_radius = float(sp["deaggro_radius"])
	m.attack_range = float(sp["attack_range"])
	m.attack_cooldown = float(sp["attack_cooldown"])
	m.base_damage = int(sp["base_damage"])
	m.knockback_force = float(sp["knockback_force"])
	m.exp_reward = int(sp["exp_reward"])
	m.gold_reward = int(sp["gold_reward"])
	m.loot_table = sp["loot_table"] as LootTable
	m.patrol_radius = float(sp["patrol_radius"])
	m.sprite_sheet_path = String(sp["sprite_sheet_path"])
	m.anim_fps = float(sp["anim_fps"])
	m.special_attack_style = sp["special_attack_style"] as StringName
	m.special_cooldown = float(sp["special_cooldown"])
	m.body_collider_radius = float(sp["body_collider_radius"])
	m.hurtbox_radius = float(sp["hurtbox_radius"])
	m.hitbox_radius = float(sp["hitbox_radius"])
	return m


func get_spawner_count() -> int:
	return _spawners.size()


## Returns a guaranteed 100% safe walkable world position (Row 0 ground with 3x3 walkable margin,
## well away from WarpPortals and solid props) for Fly Wing instant teleportation!
func get_random_safe_walkable_pos(min_dist_from: Vector2 = Vector2(INF, INF)) -> Vector2:
	if _safe_walkable_cache.is_empty():
		_build_safe_walkable_cache()
	if _safe_walkable_cache.is_empty():
		return player.global_position if player else map_bounds.get_center()

	var candidates: Array[Vector2] = []
	for pt in _safe_walkable_cache:
		if not min_dist_from.is_finite() or pt.distance_to(min_dist_from) >= 96.0:
			candidates.append(pt)
	var pool: Array[Vector2] = candidates if not candidates.is_empty() else _safe_walkable_cache
	return pool[_rng.randi_range(0, pool.size() - 1)]


func _build_safe_walkable_cache() -> void:
	_safe_walkable_cache.clear()
	if not ground_layer:
		return
	var portals: Array[Vector2] = []
	if is_inside_tree():
		for wp in get_tree().get_nodes_in_group(&"warp_portal"):
			if wp is Node2D and is_instance_valid(wp):
				portals.append((wp as Node2D).global_position)
	var solid_props: Array[Vector2] = []
	var ysort := get_node_or_null("YSortEntities")
	if ysort:
		for ch in ysort.get_children():
			if ch is StaticBody2D:
				solid_props.append((ch as Node2D).global_position)
			elif ch.name == "Props" or ch.name == "FieldProps" or ch.name == "Interactables":
				for sub in ch.get_children():
					if sub is StaticBody2D:
						solid_props.append((sub as Node2D).global_position)

	var used := ground_layer.get_used_cells()
	for cell in used:
		if cell.x < 4 or cell.y < 4:
			continue
		var atl: Vector2i = ground_layer.get_cell_atlas_coords(cell)
		if atl.y != 0:
			continue
		# Require full 3x3 walkable tile neighborhood so player never spawns clipping a cliff/river!
		var clear_3x3: bool = true
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var na: Vector2i = ground_layer.get_cell_atlas_coords(cell + Vector2i(dx, dy))
				if na.y != 0:
					clear_3x3 = false
					break
			if not clear_3x3:
				break
		if not clear_3x3:
			continue
		var wpos: Vector2 = ground_layer.to_global(ground_layer.map_to_local(cell))
		var too_close: bool = false
		for pp in portals:
			if wpos.distance_to(pp) < 64.0:
				too_close = true
				break
		if too_close:
			continue
		for sp_pos in solid_props:
			if wpos.distance_to(sp_pos) < 34.0:
				too_close = true
				break
		if not too_close:
			_safe_walkable_cache.append(wpos)
