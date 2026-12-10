class_name PlayerIdleState
extends State

## PlayerIdleState.gd
## Active when the player entity has no movement velocity or directional input.

var player: Player


func _ready() -> void:
	await owner.ready
	player = owner as Player


func enter(_msg: Dictionary = {}) -> void:
	if player:
		player.is_sprinting = false
		if player.modular_visuals:
			player.modular_visuals.play_animation(&"idle", player.get_facing_direction_name())


func physics_update(delta: float) -> void:
	if not player:
		return

	player.is_sprinting = false

	if player.is_gameplay_input_blocked():
		player.stop_guard()
		player.current_input_direction = Vector2.ZERO
		if player.velocity_component:
			player.velocity_component.decelerate(delta)
			player.velocity_component.apply_to_body(player, delta)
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

		if InputMap.has_action("sit_rest") and Input.is_action_just_pressed("sit_rest"):
			player.toggle_sitting()
			return

	if player.current_input_direction != Vector2.ZERO:
		player.stop_sitting()
		state_machine.transition_to(&"move")
		return

	if player.velocity_component:
		player.velocity_component.decelerate(delta)
		player.velocity_component.apply_to_body(player, delta)
