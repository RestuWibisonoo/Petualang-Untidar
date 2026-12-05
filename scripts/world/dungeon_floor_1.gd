class_name DungeonFloor1
extends WorldBase

## DungeonFloor1.gd
## Multi-chamber Dungeon Floor 1 preceding Boss Gorgon's Sanctum.
## Features smashable crates/barrels/crystals (BreakableProp), a crystal switch
## (DungeonSwitch) unlocking the northern iron portcullis (DungeonGate), mixed
## melee & ranged enemies, a side treasure chamber, and the northern boss stairway.

var _brazier_glows: Array[Sprite2D] = []
var _flicker_time: float = 0.0


func _ready() -> void:
	level_name = "Dungeon Lantai 1 — Koridor Kristal"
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
	_flicker_time += delta * 4.2
	for i in range(_brazier_glows.size()):
		var g := _brazier_glows[i]
		if g and is_instance_valid(g):
			var wave: float = sin(_flicker_time + float(i) * 1.6) * 0.09
			g.scale = Vector2(1.42 + wave, 1.42 + wave)
			g.modulate.a = 0.54 + wave * 0.85
