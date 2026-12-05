class_name OcclusionFader
extends Node

## OcclusionFader.gd
## Precision automatic occlusion-fade controller mounted by WorldBase.
## Smoothly fades ONLY tall occluders (>= 56 px: buildings, tall trees, gazebos, tents, overhead gates)
## to ~0.52 alpha strictly when the Player's torso/head is genuinely hidden BEHIND the sprite's
## inset inner silhouette — NEVER fading when the player merely walks beside the object!

@export var faded_alpha: float = 0.52
@export var fade_speed: float = 10.0
@export var min_occluder_height: float = 56.0
@export var behind_y_margin: float = 12.0
@export var hysteresis_px: float = 3.0

var target_player: Player = null

# Cached occluder descriptors:
# {
#   "node": Node2D,
#   "targets": Array[CanvasItem],
#   "base_alphas": Array[float],
#   "inner_rect": Rect2,
#   "always_overhead": bool,
#   "factor": float,
#   "occluded": bool,
# }
var _entries: Array[Dictionary] = []
var _initialized: bool = false


func _ready() -> void:
	call_deferred("rebuild_cache")


func rebuild_cache() -> void:
	_entries.clear()
	_initialized = true
	if not is_inside_tree():
		return

	var seen_ids: Dictionary = {}
	var candidates: Array[Node] = []
	for grp in [&"landmark", &"occluder"]:
		for n in get_tree().get_nodes_in_group(grp):
			if n is Node2D and is_instance_valid(n):
				var iid: int = n.get_instance_id()
				if not seen_ids.has(iid):
					seen_ids[iid] = true
					candidates.append(n)

	for c in candidates:
		var node := c as Node2D
		var entry := _build_entry(node)
		if not entry.is_empty():
			_entries.append(entry)


func _build_entry(node: Node2D) -> Dictionary:
	var spr: Sprite2D = node as Sprite2D if (node is Sprite2D) else (node.get_node_or_null("Sprite2D") as Sprite2D)
	if not spr or not spr.texture:
		return {}

	var tex_sz: Vector2 = spr.texture.get_size()
	var frame_w: float = tex_sz.x / float(maxi(1, spr.hframes))
	var frame_h: float = tex_sz.y / float(maxi(1, spr.vframes))
	var sc: Vector2 = spr.global_scale.abs()
	var vis_size := Vector2(frame_w * sc.x, frame_h * sc.y)
	if vis_size.y < min_occluder_height:
		return {}

	var origin: Vector2 = spr.global_position + spr.offset * sc
	if spr.centered:
		origin -= vis_size * 0.5

	var parent_node := node.get_parent()
	var is_overhead: bool = (parent_node != null and parent_node.name == "OverheadLayer")

	# Strict INWARD inset so walking next to the left/right edges or base NEVER triggers fade!
	var inset_x: float = 13.0 if vis_size.x >= 120.0 else 8.0
	if is_overhead:
		inset_x = 4.0
	inset_x = minf(inset_x, maxf(0.0, vis_size.x * 0.32))

	var inset_top: float = 4.0
	var inset_bottom: float = 4.0 if is_overhead else 16.0
	var inner_w: float = maxf(8.0, vis_size.x - inset_x * 2.0)
	var inner_h: float = maxf(10.0, vis_size.y - inset_top - inset_bottom)
	var inner_rect := Rect2(
		origin + Vector2(inset_x, inset_top),
		Vector2(inner_w, inner_h)
	)

	var targets: Array[CanvasItem] = [spr]
	var base_alphas: Array[float] = [spr.modulate.a]

	var nameplate := node.get_node_or_null("Nameplate") as CanvasItem
	if nameplate:
		targets.append(nameplate)
		base_alphas.append(nameplate.modulate.a)

	return {
		"node": node,
		"targets": targets,
		"base_alphas": base_alphas,
		"inner_rect": inner_rect,
		"always_overhead": is_overhead,
		"factor": 1.0,
		"occluded": false,
	}


func _process(delta: float) -> void:
	if not _initialized or _entries.is_empty():
		return

	var pl := _resolve_player()
	if not pl or not is_instance_valid(pl):
		return

	var p_pos: Vector2 = pl.global_position
	# Core chest/head anchor of the Player (strict single-point occlusion test -> zero side-bleed!)
	var core_point := Vector2(p_pos.x, p_pos.y - 10.0)
	var blend: float = clampf(delta * fade_speed, 0.0, 1.0)

	for entry in _entries:
		var node: Node2D = entry["node"]
		if not is_instance_valid(node):
			continue
		var was_occ: bool = bool(entry["occluded"])
		var test_rect: Rect2 = entry["inner_rect"]
		if was_occ:
			test_rect = test_rect.grow(hysteresis_px)

		var y_thresh: float = node.global_position.y - (behind_y_margin - (hysteresis_px if was_occ else 0.0))
		var behind: bool = bool(entry["always_overhead"]) or (p_pos.y < y_thresh)
		var is_occ: bool = behind and test_rect.has_point(core_point)
		entry["occluded"] = is_occ

		var desired: float = faded_alpha if is_occ else 1.0
		var cur: float = float(entry["factor"])
		if absf(cur - desired) <= 0.002:
			if cur != desired:
				entry["factor"] = desired
				_apply_alpha(entry, desired)
			continue

		var next_val: float = lerpf(cur, desired, blend)
		if absf(next_val - desired) <= 0.004:
			next_val = desired
		entry["factor"] = next_val
		_apply_alpha(entry, next_val)


func _apply_alpha(entry: Dictionary, factor: float) -> void:
	var targets: Array = entry["targets"]
	var bases: Array = entry["base_alphas"]
	for i in range(targets.size()):
		var ci := targets[i] as CanvasItem
		if ci and is_instance_valid(ci):
			var col: Color = ci.modulate
			col.a = float(bases[i]) * factor
			ci.modulate = col


func _resolve_player() -> Player:
	if target_player and is_instance_valid(target_player):
		return target_player
	if is_inside_tree():
		var list := get_tree().get_nodes_in_group(&"player")
		if not list.is_empty():
			target_player = list[0] as Player
			return target_player
	return null


func get_occluded_nodes() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for entry in _entries:
		if bool(entry["occluded"]) and is_instance_valid(entry["node"]):
			out.append(entry["node"] as Node2D)
	return out


func get_cached_count() -> int:
	return _entries.size()
