class_name MinimapWidget
extends Control

## MinimapWidget.gd
## Lightweight 2D radar minimap for 640x360 pixel-art HUD.
## Plots player, NPCs, enemies/bosses, chests, and doors within world bounds.

@export var world_bounds: Rect2 = Rect2(-330.0, -250.0, 660.0, 500.0)
@export var bg_color: Color = Color(0.06, 0.08, 0.12, 0.85)
@export var border_color: Color = Color(0.45, 0.65, 0.85, 0.9)

var target_world: Node2D = null
var target_player: Player = null


func _ready() -> void:
	custom_minimum_size = Vector2(84, 64)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	if visible and is_inside_tree():
		queue_redraw()


func world_to_minimap(world_pos: Vector2) -> Vector2:
	var norm_x: float = clampf((world_pos.x - world_bounds.position.x) / maxf(1.0, world_bounds.size.x), 0.0, 1.0)
	var norm_y: float = clampf((world_pos.y - world_bounds.position.y) / maxf(1.0, world_bounds.size.y), 0.0, 1.0)
	var pad := 4.0
	var inner_w := maxf(1.0, size.x - pad * 2.0)
	var inner_h := maxf(1.0, size.y - pad * 2.0)
	return Vector2(pad + norm_x * inner_w, pad + norm_y * inner_h)


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, bg_color, true)
	draw_rect(rect, border_color, false, 1.0)

	if not is_inside_tree():
		return

	# Plot Campus Buildings / Landmarks (subtle slate-gold blocks)
	for lm in get_tree().get_nodes_in_group(&"landmark"):
		if lm is Node2D and is_instance_valid(lm):
			var p := world_to_minimap((lm as Node2D).global_position)
			draw_rect(Rect2(p - Vector2(2.5, 1.5), Vector2(5, 3)), Color(0.72, 0.78, 0.88, 0.55))

	# Plot NPCs (green)
	for npc in get_tree().get_nodes_in_group(&"npc"):
		if npc is Node2D and is_instance_valid(npc):
			var p := world_to_minimap((npc as Node2D).global_position)
			draw_rect(Rect2(p - Vector2(1.5, 1.5), Vector2(3, 3)), Color(0.3, 0.95, 0.45))

	# Plot Enemies & Bosses (red / orange-gold)
	for enemy in get_tree().get_nodes_in_group(&"enemy"):
		if enemy is BaseEnemy and is_instance_valid(enemy) and not (enemy as BaseEnemy).is_dead:
			var p := world_to_minimap((enemy as Node2D).global_position)
			var is_boss: bool = enemy is BossEnemy
			var dot_size: float = 4.0 if is_boss else 3.0
			var dot_color: Color = Color(1.0, 0.45, 0.1) if is_boss else Color(0.95, 0.25, 0.25)
			draw_rect(Rect2(p - Vector2(dot_size * 0.5, dot_size * 0.5), Vector2(dot_size, dot_size)), dot_color)

	# Plot Player (bright cyan on top)
	var pl := target_player
	if not pl:
		var players := get_tree().get_nodes_in_group(&"player")
		if not players.is_empty():
			pl = players[0] as Player
	if pl and is_instance_valid(pl):
		var p := world_to_minimap(pl.global_position)
		draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color(0.25, 0.9, 1.0))
