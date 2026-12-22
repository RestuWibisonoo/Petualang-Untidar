class_name EnemyAttackState
extends State

## EnemyAttackState.gd
## Enemy executes a melee attack with startup, active hit window, and recovery.

@export var startup_duration: float = 0.36
@export var active_duration: float = 0.15
@export var recovery_duration: float = 0.20
@export var attack_reach: float = 15.0

var enemy: BaseEnemy
var _attack_elapsed: float = 0.0
var _attack_direction: Vector2 = Vector2.DOWN
var _base_sprite_modulate: Color = Color.WHITE
var _telegraph_active: bool = false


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


func enter(_msg: Dictionary = {}) -> void:
	if not enemy or enemy.is_dead:
		return

	_attack_elapsed = 0.0

	# 1. Decelerate movement during attack
	if enemy.velocity_component:
		enemy.velocity_component.stop()

	# 2. Orient attack toward target player
	var target := enemy.find_target_player()
	if target and is_instance_valid(target):
		var to_target: Vector2 = target.global_position - enemy.global_position
		if to_target.length_squared() > 0.01:
			_attack_direction = to_target.normalized()
		else:
			_attack_direction = Vector2.DOWN
	else:
		_attack_direction = Vector2.DOWN

	if enemy.sprite:
		if absf(_attack_direction.x) > 0.05:
			enemy.sprite.flip_h = _attack_direction.x < 0.0
		_base_sprite_modulate = enemy.sprite.modulate
		_telegraph_active = not (enemy is BossEnemy)

	# 3. Position and configure enemy Hitbox (aligned vertically with Player Hurtbox at y=+4)
	if enemy.hitbox_component:
		enemy.hitbox_component.damage = enemy.base_damage
		enemy.hitbox_component.knockback_force = enemy.knockback_force
		enemy.hitbox_component.position = Vector2(0.0, 4.0) + _attack_direction * attack_reach
		enemy.hitbox_component.reset_hit_targets()
		enemy.hitbox_component.is_active = false
		# CrossCode 3D Red Ground Danger Telegraph before swing!
		var stage := World25DStage.get_active()
		if stage:
			var hit_world_pos: Vector2 = enemy.global_position + enemy.hitbox_component.position
			var rad_px: float = maxf(14.0, enemy.hitbox_radius + 4.0) if "hitbox_radius" in enemy else 16.0
			stage.spawn_danger_telegraph(hit_world_pos, rad_px, startup_duration)


func physics_update(delta: float) -> void:
	if not enemy or enemy.is_dead:
		if enemy and enemy.hitbox_component:
			enemy.hitbox_component.is_active = false
		return

	_attack_elapsed += delta

	# Maintain deceleration
	if enemy.velocity_component:
		enemy.velocity_component.decelerate(delta)
		enemy.velocity_component.apply_to_body(enemy, delta)

	var hitbox := enemy.hitbox_component
	var total_duration: float = startup_duration + active_duration + recovery_duration

	# Phase 1: Startup (with crisp squash + crimson-orange telegraph wind-up for basic melee enemies!)
	if _attack_elapsed < startup_duration:
		if hitbox and hitbox.is_active:
			hitbox.is_active = false
		if _telegraph_active and enemy.sprite and enemy.parry_stun_timer <= 0.0:
			var prog: float = clampf(_attack_elapsed / maxf(0.01, startup_duration), 0.0, 1.0)
			enemy.sprite.scale = Vector2(1.0 + prog * 0.22, 1.0 - prog * 0.20)
			enemy.sprite.modulate = _base_sprite_modulate.lerp(Color(1.48, 0.50, 0.30, 1.0), prog)

	# Phase 2: Active Window
	elif _attack_elapsed < (startup_duration + active_duration):
		if _telegraph_active and enemy.sprite and enemy.parry_stun_timer <= 0.0:
			enemy.sprite.scale = Vector2(1.16, 0.88)
			enemy.sprite.modulate = _base_sprite_modulate
		if hitbox:
			if not hitbox.is_active:
				hitbox.is_active = true
			hitbox.sweep_overlapping_targets()

	# Phase 3: Recovery
	elif _attack_elapsed < total_duration:
		if _telegraph_active and enemy.sprite and enemy.parry_stun_timer <= 0.0:
			enemy.sprite.scale = Vector2.ONE
			enemy.sprite.modulate = _base_sprite_modulate
		if hitbox and hitbox.is_active:
			hitbox.is_active = false

	# Attack Cycle Finished
	else:
		if hitbox and hitbox.is_active:
			hitbox.is_active = false

		enemy.start_attack_cooldown()

		var target := enemy.find_target_player()
		if target and is_instance_valid(target):
			var dist: float = enemy.global_position.distance_to(target.global_position)
			if dist <= enemy.deaggro_radius:
				state_machine.transition_to(&"chase")
				return

		state_machine.transition_to(&"idle")


func exit() -> void:
	if _telegraph_active and enemy and enemy.sprite:
		enemy.sprite.scale = Vector2.ONE
		if enemy.parry_stun_timer <= 0.0:
			enemy.sprite.modulate = _base_sprite_modulate
	_telegraph_active = false
	if enemy and enemy.hitbox_component:
		enemy.hitbox_component.is_active = false
		enemy.hitbox_component.reset_hit_targets()

