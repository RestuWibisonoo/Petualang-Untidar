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
var _outdoor_modulate: CanvasModulate = null
var _anim_time: float = 0.0
var _campfire_accum: float = 0.0


func _ready() -> void:
	level_name = "Zona Gerbang Dungeon"
	bgm_track_id = &"combat_arena"
	super._ready()
	_cache_animated_props()
	_outdoor_modulate = CanvasModulate.new()
	_outdoor_modulate.name = "FrontierOutdoorLight"
	add_child(_outdoor_modulate)
	_apply_frontier_time_of_day(1.0)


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
	_apply_frontier_time_of_day(clampf(delta * 4.0, 0.0, 1.0))


func _apply_frontier_time_of_day(blend: float) -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var tint: Color = Color(1.0, 0.99, 0.955, 1.0)
	var lamp_alpha: float = 0.54
	var lamp_scale: float = 1.0
	if dm and dm.has_method("get_outdoor_lighting_state"):
		var st: Dictionary = dm.get_outdoor_lighting_state()
		tint = st["tint"] as Color
		lamp_alpha = maxf(0.46, float(st["lamp_alpha"]))
		lamp_scale = maxf(0.95, float(st["lamp_scale"]))

	if _outdoor_modulate and is_instance_valid(_outdoor_modulate):
		_outdoor_modulate.color = _outdoor_modulate.color.lerp(tint, blend)
	if _campfire_glow and is_instance_valid(_campfire_glow):
		var cwave: float = sin(_anim_time * 1.4) * 0.12
		var sc: float = 1.65 * lamp_scale + cwave
		_campfire_glow.scale = Vector2(sc, sc)
		_campfire_glow.modulate.a = clampf(lamp_alpha * 0.95 + cwave * 0.7, 0.40, 1.0)
	if _rift_glow and is_instance_valid(_rift_glow):
		var rwave: float = sin(_anim_time * 0.9) * 0.16
		var rsc: float = 2.35 * lamp_scale + rwave
		_rift_glow.scale = Vector2(rsc, rsc)
		_rift_glow.modulate.a = clampf(lamp_alpha * 0.92 + rwave * 0.6, 0.42, 1.0)
	for i in range(_brazier_glows.size()):
		var g := _brazier_glows[i]
		if g and is_instance_valid(g):
			var wave: float = sin(_anim_time + float(i) * 1.5) * 0.10
			var bsc: float = 1.42 * lamp_scale + wave
			g.scale = Vector2(bsc, bsc)
			g.modulate.a = clampf(lamp_alpha * 0.92 + wave * 0.7, 0.40, 1.0)
