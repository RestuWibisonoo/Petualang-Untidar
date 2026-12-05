class_name DungeonFrontier
extends WorldBase

## DungeonFrontier.gd
## Anime-style highland frontier hub outside the Eastern Campus Gate.
## Hosts the Adventurer Guild Expedition Camp, flickering campfire RecoverShrine,
## Guild Scout NPC, warm-up roaming enemies, hidden chest, and the monumental
## Anime Dungeon Rift Gate leading into Dungeon Floor 1.

var _campfire_sprite: Sprite2D = null
var _campfire_glow: Sprite2D = null
var _rift_glow: Sprite2D = null
var _brazier_glows: Array[Sprite2D] = []
var _anim_time: float = 0.0
var _campfire_accum: float = 0.0


func _ready() -> void:
	level_name = "Zona Gerbang Dungeon"
	bgm_track_id = &"combat_arena"
	super._ready()
	_cache_animated_props()


func _cache_animated_props() -> void:
	var props := get_node_or_null("YSortEntities/FrontierProps")
	if props:
		for ch in props.get_children():
			var g := ch.get_node_or_null("Glow") as Sprite2D
			if g:
				_brazier_glows.append(g)
	var camp := get_node_or_null("YSortEntities/Interactables/CampfireRecover")
	if camp:
		_campfire_sprite = camp.get_node_or_null("Sprite2D") as Sprite2D
		_campfire_glow = camp.get_node_or_null("Glow") as Sprite2D
	var rift := get_node_or_null("YSortEntities/Interactables/DungeonRiftDoor")
	if rift:
		_rift_glow = rift.get_node_or_null("RiftGlow") as Sprite2D


func _process(delta: float) -> void:
	super._process(delta)
	_anim_time += delta * 3.8
	_campfire_accum += delta
	if _campfire_accum >= 0.24:
		_campfire_accum = 0.0
		if _campfire_sprite and is_instance_valid(_campfire_sprite) and _campfire_sprite.hframes >= 2:
			_campfire_sprite.frame = (_campfire_sprite.frame + 1) % _campfire_sprite.hframes
	if _campfire_glow and is_instance_valid(_campfire_glow):
		var cwave: float = sin(_anim_time * 1.4) * 0.12
		_campfire_glow.scale = Vector2(1.65 + cwave, 1.65 + cwave)
		_campfire_glow.modulate.a = 0.56 + cwave * 0.85
	if _rift_glow and is_instance_valid(_rift_glow):
		var rwave: float = sin(_anim_time * 0.9) * 0.16
		_rift_glow.scale = Vector2(2.35 + rwave, 2.35 + rwave)
		_rift_glow.modulate.a = 0.52 + rwave * 0.7
	for i in range(_brazier_glows.size()):
		var g := _brazier_glows[i]
		if g and is_instance_valid(g):
			var wave: float = sin(_anim_time + float(i) * 1.5) * 0.10
			g.scale = Vector2(1.42 + wave, 1.42 + wave)
			g.modulate.a = 0.54 + wave * 0.85
