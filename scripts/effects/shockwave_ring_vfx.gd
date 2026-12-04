class_name ShockwaveRingVFX
extends Node2D

## ShockwaveRingVFX.gd
## Lightweight procedural 2D shockwave ring effect for Boss Phase 2 Enrage Slam.
## Expands smoothly to target_radius with crisp double-ring pixel contrast and auto-frees.

@export var start_radius: float = 6.0
@export var target_radius: float = 28.0
@export var duration: float = 0.28
@export var outer_color: Color = Color(1.0, 0.28, 0.22, 0.95)
@export var inner_color: Color = Color(1.0, 0.85, 0.32, 0.9)

var _current_radius: float = 6.0
var _alpha: float = 1.0


func _ready() -> void:
	z_index = 4
	_current_radius = start_radius
	if is_inside_tree():
		var tween := create_tween()
		if tween:
			tween.set_parallel(true)
			tween.tween_method(_set_radius, start_radius, target_radius, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
			tween.tween_method(_set_alpha, 1.0, 0.0, duration).set_ease(Tween.EASE_IN)
			tween.chain().tween_callback(queue_free)
		else:
			queue_free()


func _set_radius(val: float) -> void:
	_current_radius = val
	queue_redraw()


func _set_alpha(val: float) -> void:
	_alpha = val
	queue_redraw()


func _draw() -> void:
	var c_out := Color(outer_color.r, outer_color.g, outer_color.b, outer_color.a * _alpha)
	var c_in := Color(inner_color.r, inner_color.g, inner_color.b, inner_color.a * _alpha)
	draw_arc(Vector2.ZERO, _current_radius, 0.0, TAU, 24, c_out, 2.0, false)
	if _current_radius > 4.0:
		draw_arc(Vector2.ZERO, _current_radius - 2.5, 0.0, TAU, 24, c_in, 1.2, false)
