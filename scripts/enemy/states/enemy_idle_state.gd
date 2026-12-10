class_name EnemyIdleState
extends State

## EnemyIdleState.gd
## Enemy scans for targets within aggro_radius, returns smoothly to home_position
## when leashed, and gently patrols around its home territory while idle.

var enemy: BaseEnemy
var _returning_home: bool = false
var _is_wandering: bool = false
var _wait_timer: float = 1.25
var _wander_timeout: float = 0.0
var _return_stuck_timer: float = 0.0
var _patrol_target: Vector2 = Vector2.ZERO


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


func enter(msg: Dictionary = {}) -> void:
	_returning_home = bool(msg.get("return_home", false))
	_is_wandering = false
	_return_stuck_timer = 0.0
	_wait_timer = randf_range(0.95, 1.85)
	if enemy:
		_patrol_target = enemy.home_position
		if enemy.velocity_component:
			enemy.velocity_component.stop()


func physics_update(delta: float) -> void:
	if not enemy or enemy.is_dead:
		return

	var target := enemy.find_target_player()
	if target and is_instance_valid(target) and not (target is Player and (target as Player).is_dead):
		if enemy.should_aggro_player():
			var dist: float = enemy.global_position.distance_to(target.global_position)
			var aggro_threshold: float = enemy.deaggro_radius if enemy.is_provoked() else (enemy.aggro_radius * 0.78 if _returning_home else enemy.aggro_radius)
			if dist <= aggro_threshold:
				_returning_home = false
				_is_wandering = false
				state_machine.transition_to(&"chase")
				return

	# Smooth leash return toward home_position after player breaks aggro
	if _returning_home:
		var to_home: Vector2 = enemy.home_position - enemy.global_position
		if to_home.length() <= 8.0 or _return_stuck_timer >= 0.75:
			_returning_home = false
			_wait_timer = randf_range(0.95, 1.65)
			if enemy.velocity_component:
				enemy.velocity_component.stop()
			return
		var h_dir: Vector2 = to_home.normalized()
		if enemy.velocity_component:
			enemy.velocity_component.accelerate_in_direction(h_dir * 0.72, delta)
			enemy.velocity_component.apply_to_body(enemy, delta)
		if enemy.sprite and absf(h_dir.x) > 0.05:
			enemy.sprite.flip_h = h_dir.x < 0.0
		if enemy.get_slide_collision_count() > 0:
			_return_stuck_timer += delta
		else:
			_return_stuck_timer = 0.0
		return

	# Gentle home-territory patrol when enabled
	if enemy.patrol_enabled and enemy.patrol_radius > 4.0:
		if not _is_wandering:
			if enemy.velocity_component:
				enemy.velocity_component.decelerate(delta)
				enemy.velocity_component.apply_to_body(enemy, delta)
			_wait_timer -= delta
			if _wait_timer <= 0.0:
				var ang: float = randf() * TAU
				var rad: float = randf_range(12.0, enemy.patrol_radius)
				_patrol_target = enemy.home_position + Vector2(cos(ang), sin(ang)) * rad
				_is_wandering = true
				_wander_timeout = 2.2
		else:
			_wander_timeout -= delta
			var to_t: Vector2 = _patrol_target - enemy.global_position
			if to_t.length() <= 6.0 or _wander_timeout <= 0.0 or enemy.get_slide_collision_count() > 0:
				_is_wandering = false
				_wait_timer = randf_range(1.25, 2.45)
				if enemy.velocity_component:
					enemy.velocity_component.stop()
			else:
				var p_dir: Vector2 = to_t.normalized()
				if enemy.velocity_component:
					enemy.velocity_component.accelerate_in_direction(p_dir * 0.48, delta)
					enemy.velocity_component.apply_to_body(enemy, delta)
				if enemy.sprite and absf(p_dir.x) > 0.05:
					enemy.sprite.flip_h = p_dir.x < 0.0
		return

	# Static idle deceleration fallback
	if enemy.velocity_component:
		enemy.velocity_component.decelerate(delta)
		enemy.velocity_component.apply_to_body(enemy, delta)

