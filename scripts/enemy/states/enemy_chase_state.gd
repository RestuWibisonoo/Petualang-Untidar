class_name EnemyChaseState
extends State

## EnemyChaseState.gd
## Enemy pursues target player while within deaggro_radius.
## Transitions to attack when within attack_range and attack cooldown is ready.

var enemy: BaseEnemy


func _ready() -> void:
	if owner:
		if not owner.is_node_ready():
			await owner.ready
		enemy = owner as BaseEnemy
	elif not enemy:
		var p := get_parent()
		while p and not (p is BaseEnemy):
			p = p.get_parent()
		enemy = p as BaseEnemy


func physics_update(delta: float) -> void:
	if not enemy or enemy.is_dead:
		return

	var target := enemy.find_target_player()
	if not target or not is_instance_valid(target) or (target is Player and (target as Player).is_dead):
		state_machine.transition_to(&"idle", {"return_home": enemy.patrol_enabled})
		return

	var dist: float = enemy.global_position.distance_to(target.global_position)
	var leash_limit: float = maxf(enemy.deaggro_radius * 1.65, 290.0)
	var dist_from_home: float = enemy.global_position.distance_to(enemy.home_position)

	# 1. Target escaped beyond de-aggro threshold or enemy dragged too far from home territory
	if dist > enemy.deaggro_radius or (enemy.patrol_enabled and dist_from_home > leash_limit):
		enemy.clear_provocation()
		state_machine.transition_to(&"idle", {"return_home": enemy.patrol_enabled})
		return

	# 2. Within attack range and cooldown ready
	if dist <= enemy.attack_range and enemy.can_attack():
		state_machine.transition_to(&"attack")
		return

	# 3. Pursue target cleanly without shoving/locking onto the Player's body collider
	var diff: Vector2 = target.global_position - enemy.global_position
	var dir: Vector2 = diff.normalized() if diff.length_squared() > 0.001 else Vector2.DOWN
	if enemy.velocity_component:
		if dist < 14.5:
			# Softly hold spacing during cooldown instead of pushing into Player
			enemy.velocity_component.accelerate_in_direction(-dir * 0.45, delta)
		elif dist < 17.5:
			enemy.velocity_component.decelerate(delta)
		else:
			enemy.velocity_component.accelerate_in_direction(dir, delta)
		enemy.velocity_component.apply_to_body(enemy, delta)

	if enemy.sprite and absf(dir.x) > 0.05:
		enemy.sprite.flip_h = dir.x < 0.0

