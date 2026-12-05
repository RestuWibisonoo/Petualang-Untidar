class_name PlayerDeadState
extends State

## PlayerDeadState.gd
## Dedicated incapacitated/KO state ensuring combat hitboxes, velocity, and actions
## stop cleanly without leaving the FSM stuck in Attack/Move/Roll.
## Supports clean revival (e.g., Training Arena auto-recovery or checkpoint respawn).

var player: Player


func _ready() -> void:
	if owner:
		if not owner.is_node_ready():
			await owner.ready
		player = owner as Player
	elif not player:
		var p := get_parent()
		while p and not (p is Player):
			p = p.get_parent()
		player = p as Player


func enter(_msg: Dictionary = {}) -> void:
	if not player:
		return
	player.current_input_direction = Vector2.ZERO
	player.velocity = Vector2.ZERO
	if player.velocity_component:
		player.velocity_component.stop()
	if player.hitbox_component:
		player.hitbox_component.is_active = false
		player.hitbox_component.reset_hit_targets()
	if player.hurtbox_component:
		player.hurtbox_component.set_deferred("monitoring", false)
		player.hurtbox_component.set_deferred("monitorable", false)
	if player.modular_visuals:
		player.modular_visuals.play_animation(&"hurt", player.get_facing_direction_name())
		player.modular_visuals.modulate = Color(0.65, 0.55, 0.62, 0.85)


func exit() -> void:
	if not player:
		return
	if player.hurtbox_component:
		player.hurtbox_component.set_deferred("monitoring", true)
		player.hurtbox_component.set_deferred("monitorable", true)
	if player.modular_visuals:
		player.modular_visuals.modulate = Color.WHITE


func physics_update(delta: float) -> void:
	if not player:
		return
	if player.velocity_component:
		player.velocity_component.decelerate(delta)
		player.velocity_component.apply_to_body(player, delta)
