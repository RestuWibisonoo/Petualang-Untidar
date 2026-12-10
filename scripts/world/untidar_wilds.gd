class_name UntidarWilds
extends WorldBase

## UntidarWilds.gd
## Open-World Exploration & Hunting Field ("Lembah & Hutan Pinggiran Tidar").
## Features branching woodland trails, river bridges, a nomad camp (RecoverShrine + Quest Giver +
## Traveling Merchant), hidden chests, smashable loot props, and organic periodic enemy respawn
## (only respawning ~24s after defeat when Player is safely away from the spawn point!).

const BASE_ENEMY_SCENE := "res://scenes/enemy/base_enemy.tscn"
const LOOT_SLIME := "res://resources/enemies/dummy_slime_loot.tres"
const LOOT_BOAR := "res://resources/enemies/wild_charger_loot.tres"

@export var respawn_delay_seconds: float = 24.0
@export var min_respawn_player_distance: float = 210.0

var _campfire_glow: Sprite2D = null
var _outdoor_modulate: CanvasModulate = null
var _firefly_emitters: Array[CPUParticles2D] = []
var _flicker_time: float = 0.0

# Managed wild territory spawners:
# { "kind": StringName, "pos": Vector2, "enemy_id": StringName, "enemy_name": String,
#   "node": BaseEnemy, "timer": float }
var _spawners: Array[Dictionary] = []


func _ready() -> void:
	level_name = "Lembah & Hutan Pinggiran Tidar"
	bgm_track_id = &"wilds"
	super._ready()
	_cache_campfire_glow()
	_setup_wilds_atmosphere()
	_register_initial_wild_enemies()


func _setup_wilds_atmosphere() -> void:
	_outdoor_modulate = CanvasModulate.new()
	_outdoor_modulate.name = "WildsOutdoorLight"
	add_child(_outdoor_modulate)

	var ff_root := Node2D.new()
	ff_root.name = "WildsFireflies"
	ff_root.z_index = 8
	add_child(ff_root)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for i in range(4):
		var centers: Array[Vector2] = [
			Vector2(260.0, 220.0), Vector2(460.0, 480.0),
			Vector2(820.0, 260.0), Vector2(880.0, 560.0),
		]
		var ff := CPUParticles2D.new()
		ff.name = "WildsFirefly_%d" % i
		ff.position = centers[i]
		ff.material = add_mat
		ff.amount = 9
		ff.lifetime = 3.8
		ff.emitting = false
		ff.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		ff.emission_rect_extents = Vector2(170.0, 120.0)
		ff.direction = Vector2(0.0, -1.0)
		ff.spread = 180.0
		ff.gravity = Vector2(0.0, -2.5)
		ff.initial_velocity_min = 4.0
		ff.initial_velocity_max = 12.0
		ff.scale_amount_min = 1.8
		ff.scale_amount_max = 2.8
		ff.color = Color(1.0, 0.94, 0.46, 0.92)
		ff_root.add_child(ff)
		_firefly_emitters.append(ff)
	_apply_wilds_time_of_day(1.0)


func _cache_campfire_glow() -> void:
	var camp := get_node_or_null("YSortEntities/Interactables/WildsCampfire")
	if camp:
		_campfire_glow = camp.get_node_or_null("Glow") as Sprite2D


func _register_initial_wild_enemies() -> void:
	_spawners.clear()
	var enemies_root := get_node_or_null("YSortEntities/Enemies")
	if not enemies_root:
		return
	for ch in enemies_root.get_children():
		if ch is BaseEnemy:
			var en := ch as BaseEnemy
			var kind: StringName = &"slime"
			if en is WildCharger:
				kind = &"wild_charger"
			elif en is SpitterSlime:
				kind = &"spitter_slime"
			var entry := {
				"kind": kind,
				"pos": en.position,
				"enemy_id": en.enemy_id,
				"enemy_name": en.enemy_name,
				"node": en,
				"timer": 0.0,
			}
			_spawners.append(entry)


func _process(delta: float) -> void:
	super._process(delta)
	_flicker_time += delta * 4.5
	_apply_wilds_time_of_day(clampf(delta * 4.0, 0.0, 1.0))
	_tick_wild_respawns(delta)


func _apply_wilds_time_of_day(blend: float) -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var tint: Color = Color(1.0, 0.99, 0.955, 1.0)
	var lamp_alpha: float = 0.55
	var lamp_scale: float = 1.0
	var fireflies_on: bool = false
	if dm and dm.has_method("get_outdoor_lighting_state"):
		var st: Dictionary = dm.get_outdoor_lighting_state()
		tint = st["tint"] as Color
		lamp_alpha = maxf(0.45, float(st["lamp_alpha"]))
		lamp_scale = maxf(0.95, float(st["lamp_scale"]))
		fireflies_on = bool(st["fireflies"])

	if _outdoor_modulate and is_instance_valid(_outdoor_modulate):
		_outdoor_modulate.color = _outdoor_modulate.color.lerp(tint, blend)
	if _campfire_glow and is_instance_valid(_campfire_glow):
		var wave: float = sin(_flicker_time) * 0.10
		var sc: float = 1.65 * lamp_scale + wave
		_campfire_glow.scale = Vector2(sc, sc)
		_campfire_glow.modulate.a = clampf(lamp_alpha * 0.95 + wave * 0.6, 0.35, 1.0)
	for ff in _firefly_emitters:
		if is_instance_valid(ff) and ff.emitting != fireflies_on:
			ff.emitting = fireflies_on


func _tick_wild_respawns(delta: float) -> void:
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
		if cur_t < respawn_delay_seconds:
			continue

		var spawn_pos: Vector2 = sp["pos"]
		if player and is_instance_valid(player):
			if player.global_position.distance_to(spawn_pos) < min_respawn_player_distance:
				continue

		var fresh := _spawn_wild_enemy(
			sp["kind"] as StringName,
			spawn_pos,
			sp["enemy_id"] as StringName,
			String(sp["enemy_name"])
		)
		if fresh:
			enemies_root.add_child(fresh)
			sp["node"] = fresh
			sp["timer"] = 0.0
			_spawn_respawn_puff(enemies_root, spawn_pos)


func _spawn_wild_enemy(kind: StringName, pos: Vector2, eid: StringName, ename: String) -> BaseEnemy:
	var en: BaseEnemy = null
	match kind:
		&"wild_charger":
			en = WildCharger.new()
			en.enemy_id = eid
			en.enemy_type_id = &"wild_charger"
			en.enemy_name = ename
			en.loot_table = load(LOOT_BOAR) as LootTable
		&"spitter_slime":
			en = SpitterSlime.new()
			en.enemy_id = eid
			en.enemy_type_id = &"spitter_slime"
			en.enemy_name = ename
			en.loot_table = load(LOOT_SLIME) as LootTable
		_:
			var ps := load(BASE_ENEMY_SCENE) as PackedScene
			if ps:
				en = ps.instantiate() as BaseEnemy
				en.enemy_id = eid
				en.enemy_type_id = &"dummy_slime"
				en.enemy_name = ename
				en.loot_table = load(LOOT_SLIME) as LootTable
	if en:
		en.name = "%s_%d" % [String(eid), Time.get_ticks_msec() % 10000]
		en.position = pos
	return en


func _spawn_respawn_puff(host: Node, origin: Vector2) -> void:
	for i in range(6):
		var dot := ColorRect.new()
		dot.size = Vector2(3.0, 3.0)
		dot.color = Color(0.82, 0.96, 0.72, 0.85)
		dot.top_level = true
		dot.z_index = 6
		dot.position = origin
		host.add_child(dot)
		var ang: float = TAU * float(i) / 6.0
		var tw := dot.create_tween()
		tw.set_parallel(true)
		tw.tween_property(dot, "position", origin + Vector2(cos(ang), sin(ang)) * 12.0, 0.28)
		tw.tween_property(dot, "modulate:a", 0.0, 0.28)
		tw.chain().tween_callback(dot.queue_free)


func get_spawner_count() -> int:
	return _spawners.size()


func get_random_safe_walkable_pos(min_dist_from: Vector2 = Vector2(INF, INF)) -> Vector2:
	if not ground_layer:
		return player.global_position if player else Vector2(180.0, 376.0)
	var candidates: Array[Vector2] = []
	for cell in ground_layer.get_used_cells():
		if cell.x < 4 or cell.y < 4 or cell.x > 66 or cell.y > 42:
			continue
		if ground_layer.get_cell_atlas_coords(cell).y != 0:
			continue
		var ok: bool = true
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if ground_layer.get_cell_atlas_coords(cell + Vector2i(dx, dy)).y != 0:
					ok = false
					break
			if not ok:
				break
		if not ok:
			continue
		var wp: Vector2 = ground_layer.to_global(ground_layer.map_to_local(cell))
		if not min_dist_from.is_finite() or wp.distance_to(min_dist_from) >= 96.0:
			candidates.append(wp)
	if candidates.is_empty():
		return Vector2(240.0, 376.0)
	return candidates[randi() % candidates.size()]
