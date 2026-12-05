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
	_register_initial_wild_enemies()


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
	if _campfire_glow and is_instance_valid(_campfire_glow):
		var wave: float = sin(_flicker_time) * 0.10
		_campfire_glow.scale = Vector2(1.65 + wave, 1.65 + wave)
		_campfire_glow.modulate.a = 0.56 + wave * 0.8

	_tick_wild_respawns(delta)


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
