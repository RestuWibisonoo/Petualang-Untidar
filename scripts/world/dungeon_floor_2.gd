class_name DungeonFloor2
extends WorldBase

## DungeonFloor2.gd
## Level controller for Dungeon Floor 2 — Ruang Ujian Ksatria.
## Features rhythmic FloorSpikeTrap corridors, a Dual-Switch Arcane Bolt ([R]) chasm puzzle,
## smashable crates/crystals, the DungeonSentinel Heavy Charger Mini-Boss, a Rank-B armor chest,
## and the northern doorway into Boss Gorgon's Sanctum.

var _brazier_glows: Array[Sprite2D] = []
var _flicker_time: float = 0.0


func _ready() -> void:
	level_name = "Dungeon Lantai 2 — Ruang Ujian Ksatria"
	bgm_track_id = &"dungeon_boss"
	super._ready()
	_cache_brazier_glows()


func _cache_brazier_glows() -> void:
	var props := get_node_or_null("YSortEntities/DungeonProps")
	if not props:
		return
	for ch in props.get_children():
		var g := ch.get_node_or_null("Glow") as Sprite2D
		if g:
			_brazier_glows.append(g)


func _process(delta: float) -> void:
	super._process(delta)
	_flicker_time += delta * 4.5
	for i in range(_brazier_glows.size()):
		var g := _brazier_glows[i]
		if g and is_instance_valid(g):
			var wave: float = sin(_flicker_time + float(i) * 1.8) * 0.10
			g.scale = Vector2(1.45 + wave, 1.45 + wave)
			g.modulate.a = 0.56 + wave * 0.88
