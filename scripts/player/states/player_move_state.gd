class_name PlayerMoveState
extends State

## PlayerMoveState.gd
## Active when the player is moving in one of the 8 directions.

var player: Player


func _ready() -> void:
	await owner.ready
	player = owner as Player


func enter(_msg: Dictionary = {}) -> void:
	if player and player.modular_visuals:
		player.modular_visuals.play_animation(&"walk", player.get_facing_direction_name())


func physics_update(delta: float) -> void:
	if not player:
		return

	if player.is_gameplay_input_blocked():
		player.is_sprinting = false
		player.stop_guard()
		player.current_input_direction = Vector2.ZERO
		state_machine.transition_to(&"idle")
		return

	player.update_guard_input()
	player.current_input_direction = player.get_movement_input()

	if not player.is_action_input_blocked():
		if Input.is_action_just_pressed("attack"):
			player.trigger_attack()
			return

		if Input.is_action_just_pressed("skill_secondary"):
			if player.trigger_heavy_attack():
				return

		if Input.is_action_just_pressed("dodge"):
			if player.trigger_dodge():
				return

		if InputMap.has_action("skill_ranged") and Input.is_action_just_pressed("skill_ranged"):
			if player.trigger_ranged_skill():
				return

		if InputMap.has_action("skill_aoe") and Input.is_action_just_pressed("skill_aoe"):
			if player.trigger_whirlwind_skill():
				return

		if (InputMap.has_action("skill_slot_3") and Input.is_action_just_pressed("skill_slot_3")):
			if player.trigger_active_skill_slot(3):
				return

		if (InputMap.has_action("skill_slot_4") and Input.is_action_just_pressed("skill_slot_4")):
			if player.trigger_active_skill_slot(4):
				return

	if player.current_input_direction == Vector2.ZERO:
		player.is_sprinting = false
		state_machine.transition_to(&"idle")
		return

	player.last_movement_direction = player.current_input_direction

	var cfg: CombatConfig = player.combat_config
	var target_speed: float = player.walk_speed
	var want_sprint: bool = (
		not player.is_guarding
		and not player.is_action_input_blocked()
		and InputMap.has_action("sprint")
		and Input.is_action_pressed("sprint")
	)
	var min_sta: float = cfg.sprint_min_stamina if cfg else 5.0
	var sprint_cost: float = (cfg.sprint_stamina_cost_per_sec if cfg else 14.0) * delta

	if player.is_guarding:
		player.is_sprinting = false
		var guard_mult: float = cfg.guard_move_multiplier if cfg else 0.42
		target_speed = player.walk_speed * guard_mult
	elif want_sprint and (player.current_stamina >= min_sta or (player.is_sprinting and player.current_stamina > 0.5)):
		player.is_sprinting = true
		var sprint_mult: float = cfg.sprint_speed_multiplier if cfg else 1.45
		target_speed = player.walk_speed * sprint_mult
		player.current_stamina = maxf(0.0, player.current_stamina - sprint_cost)
		player._stamina_regen_delay_timer = maxf(player._stamina_regen_delay_timer, 0.22)
		var eb := player.get_node_or_null("/root/EventBus") if player.is_inside_tree() else null
		if eb and eb.has_signal("player_stamina_changed"):
			eb.player_stamina_changed.emit(player.current_stamina, player.max_stamina)
		player.spawn_sprint_dust(delta)
	else:
		player.is_sprinting = false

	if player.velocity_component:
		player.velocity_component.max_speed = target_speed
		player.velocity_component.accelerate_in_direction(player.current_input_direction, delta)
		player.velocity_component.apply_to_body(player, delta)

	player.tick_footstep_sfx(delta, player.is_sprinting)

	if player.modular_visuals:
		player.modular_visuals.play_animation(&"walk", player.get_facing_direction_name())
