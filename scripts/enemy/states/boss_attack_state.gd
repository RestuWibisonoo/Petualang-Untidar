class_name BossAttackState
extends EnemyAttackState

## BossAttackState.gd
## Boss-specific attack FSM state extending EnemyAttackState.
## - Phase 1 (SINGLE_STRIKE): Standard directional melee attack via EnemyAttackState.
## - Phase 2 (ENRAGE_LUNGE_SLAM): Two-stage enrage pattern consisting of a physics-safe
##   dash-lunge strike followed by an expanded 360-degree radial slam shockwave.

@export var p1_windup_duration: float = 0.26
@export var p2_windup_duration: float = 0.20
@export var p2_lunge_duration: float = 0.15
@export var p2_pause_duration: float = 0.14
@export var p2_slam_duration: float = 0.15
@export var p2_recovery_duration: float = 0.14

var _boss: BossEnemy = null
var _pattern: BossEnemy.AttackPattern = BossEnemy.AttackPattern.SINGLE_STRIKE
var _hitbox_shape: CircleShape2D = null
var _base_hitbox_radius: float = 16.0
var _lunge_reset_done: bool = false
var _slam_triggered: bool = false


func _ready() -> void:
	super._ready()
	_boss = enemy as BossEnemy
	_cache_hitbox_shape()


func _cache_hitbox_shape() -> void:
	if not enemy or not enemy.hitbox_component:
		return
	for child in enemy.hitbox_component.get_children():
		if child is CollisionShape2D:
			var col := child as CollisionShape2D
			if col.shape is CircleShape2D:
				# Duplicate shape once per instance to avoid mutating shared SubResources
				var local_shape := col.shape.duplicate() as CircleShape2D
				col.shape = local_shape
				_hitbox_shape = local_shape
				_base_hitbox_radius = local_shape.radius
				return


func _set_hitbox_radius(radius: float) -> void:
	if _hitbox_shape:
		_hitbox_shape.radius = radius


func _restore_hitbox_defaults() -> void:
	_set_hitbox_radius(_base_hitbox_radius)
	if enemy and enemy.hitbox_component:
		enemy.hitbox_component.is_active = false
		enemy.hitbox_component.position = Vector2.ZERO
		enemy.hitbox_component.damage = enemy.base_damage
		enemy.hitbox_component.knockback_force = enemy.knockback_force


func enter(_msg: Dictionary = {}) -> void:
	if not _boss and enemy is BossEnemy:
		_boss = enemy as BossEnemy
	if not _hitbox_shape:
		_cache_hitbox_shape()

	_lunge_reset_done = false
	_slam_triggered = false

	if _boss:
		_pattern = _boss.get_preferred_attack_pattern()
		_boss.active_attack_pattern = _pattern
		_boss.last_executed_pattern = _pattern
		_boss.attack_pattern_started.emit(int(_pattern))
	else:
		_pattern = BossEnemy.AttackPattern.SINGLE_STRIKE

	super.enter(_msg)
	if _pattern == BossEnemy.AttackPattern.SINGLE_STRIKE:
		startup_duration = p1_windup_duration
		recovery_duration = 0.16
		if _boss:
			_boss.show_line_telegraph(_attack_direction, attack_reach + 16.0, 13.0, "! SERANG !", 0.0, false)
	elif _boss:
		_boss.show_line_telegraph(_attack_direction, 48.0, 14.0, "! TERJANG !", 0.0, true)


func physics_update(delta: float) -> void:
	if not enemy or enemy.is_dead:
		if _boss:
			_boss.hide_telegraph()
		_restore_hitbox_defaults()
		return

	# Phase 1 delegates to standard single melee strike WITH crisp ground telegraph during windup!
	if _pattern == BossEnemy.AttackPattern.SINGLE_STRIKE or not _boss:
		if _boss:
			if _attack_elapsed < startup_duration:
				var p1_prog: float = clampf(_attack_elapsed / maxf(0.01, startup_duration), 0.0, 1.0)
				_boss.show_line_telegraph(_attack_direction, attack_reach + 16.0, 13.0, "! SERANG !", p1_prog, false)
			else:
				_boss.hide_telegraph()
		super.physics_update(delta)
		return

	# Phase 2: Two-stage Enrage Lunge + 360° Radial Slam with readable ground telegraphs!
	_attack_elapsed += delta

	var t_windup: float = p2_windup_duration
	var t_lunge_end: float = t_windup + p2_lunge_duration
	var t_pause_end: float = t_lunge_end + p2_pause_duration
	var t_slam_end: float = t_pause_end + p2_slam_duration
	var t_total: float = t_slam_end + p2_recovery_duration

	var hitbox := _boss.hitbox_component

	# Stage 0: Windup Telegraph (Red-Orange Lunge Lane)
	if _attack_elapsed < t_windup:
		var prog: float = clampf(_attack_elapsed / maxf(0.01, t_windup), 0.0, 1.0)
		_boss.show_line_telegraph(_attack_direction, 48.0, 14.0, "! TERJANG !", prog, true)
		if _boss.velocity_component:
			_boss.velocity_component.decelerate(delta)
			_boss.velocity_component.apply_to_body(_boss, delta)
		if hitbox and hitbox.is_active:
			hitbox.is_active = false

	# Stage 1: Forward Dash-Lunge Strike (physics-safe via VelocityComponent + move_and_slide)
	elif _attack_elapsed < t_lunge_end:
		_boss.hide_telegraph()
		if _boss.velocity_component:
			_boss.velocity_component.velocity = _attack_direction * _boss.phase_2_lunge_speed
			_boss.velocity_component.apply_to_body(_boss, delta)
		if hitbox:
			hitbox.position = Vector2(0.0, 4.0) + _attack_direction * attack_reach
			hitbox.damage = _boss.phase_2_damage
			hitbox.knockback_force = _boss.knockback_force
			if not hitbox.is_active:
				hitbox.is_active = true
			hitbox.sweep_overlapping_targets()

	# Mid-Combo Pause & Radial Slam Telegraph Preview (360° Red Ring on Floor!)
	elif _attack_elapsed < t_pause_end:
		var slam_prog: float = clampf((_attack_elapsed - t_lunge_end) / maxf(0.01, p2_pause_duration), 0.0, 1.0)
		_boss.show_circle_telegraph(_boss.phase_2_slam_radius, "! SLAM !", slam_prog)
		if _boss.velocity_component:
			_boss.velocity_component.decelerate(delta)
			_boss.velocity_component.apply_to_body(_boss, delta)
		if not _lunge_reset_done:
			_lunge_reset_done = true
			if hitbox:
				hitbox.is_active = false
				hitbox.reset_hit_targets()

	# Stage 2: Expanded 360° Radial Enrage Slam
	elif _attack_elapsed < t_slam_end:
		_boss.hide_telegraph()
		if _boss.velocity_component:
			_boss.velocity_component.decelerate(delta)
			_boss.velocity_component.apply_to_body(_boss, delta)
		if not _slam_triggered:
			_slam_triggered = true
			if hitbox:
				hitbox.position = Vector2(0.0, 4.0)
				_set_hitbox_radius(_boss.phase_2_slam_radius)
				hitbox.damage = _boss.phase_2_slam_damage
				hitbox.knockback_force = _boss.phase_2_slam_knockback
				hitbox.reset_hit_targets()
				hitbox.is_active = true
			_boss.slam_shockwave_triggered.emit(_boss.global_position, _boss.phase_2_slam_radius)
		elif hitbox and hitbox.is_active:
			hitbox.sweep_overlapping_targets()

	# Recovery
	elif _attack_elapsed < t_total:
		_restore_hitbox_defaults()
		if _boss.velocity_component:
			_boss.velocity_component.decelerate(delta)
			_boss.velocity_component.apply_to_body(_boss, delta)

	# Pattern Complete
	else:
		_restore_hitbox_defaults()
		_boss.start_attack_cooldown()

		var target := _boss.find_target_player()
		if target and is_instance_valid(target):
			var dist: float = _boss.global_position.distance_to(target.global_position)
			if dist <= _boss.deaggro_radius:
				state_machine.transition_to(&"chase")
				return

		state_machine.transition_to(&"idle")


func exit() -> void:
	if _boss:
		_boss.hide_telegraph()
	_restore_hitbox_defaults()
	super.exit()
