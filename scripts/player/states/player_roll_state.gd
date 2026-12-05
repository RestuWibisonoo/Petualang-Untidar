class_name PlayerRollState
extends State

## PlayerRollState.gd
## Performs a crisp 8-directional dodge/dash maneuver with:
## - True invincibility frames (i-frames) registered cleanly on HurtboxComponent
## - Visual cyan-gold i-frame shimmer + pixel-crisp afterimages + launch dust puff
## - End-of-dash attack input buffering for responsive counter-attacks!

var player: Player
var _roll_timer: float = 0.0
var _roll_direction: Vector2 = Vector2.DOWN
var _afterimage_timer: float = 0.0
var _buffered_post_attack: bool = false


func _ready() -> void:
	await owner.ready
	player = owner as Player


func enter(_msg: Dictionary = {}) -> void:
	if not player:
		return

	_buffered_post_attack = false
	_afterimage_timer = 0.0

	# Determine dash direction: live movement input -> current_input -> last facing
	var live_dir := player.get_movement_input()
	if live_dir != Vector2.ZERO:
		_roll_direction = live_dir.normalized()
	elif player.current_input_direction != Vector2.ZERO:
		_roll_direction = player.current_input_direction.normalized()
	elif player.last_movement_direction != Vector2.ZERO:
		_roll_direction = player.last_movement_direction.normalized()
	else:
		_roll_direction = Vector2.DOWN

	player.last_movement_direction = _roll_direction
	_roll_timer = player.roll_duration

	if player.velocity_component:
		player.velocity_component.knockback_velocity = Vector2.ZERO
		player.velocity_component.velocity = _roll_direction * player.roll_speed

	# Activate TRUE Dash Invincibility Frames (i-frames) on HurtboxComponent!
	var iframe_dur: float = player.combat_config.dash_iframe_duration if player.combat_config else (player.roll_duration * 0.85)
	if player.hurtbox_component and iframe_dur > 0.0:
		player.hurtbox_component.start_invulnerability(iframe_dur, false)

	if player.modular_visuals:
		player.modular_visuals.play_animation(&"roll", player.get_facing_direction_name())
		player.modular_visuals.modulate = Color(0.86, 0.96, 1.15, 0.85)
	_spawn_dash_afterimage()
	player.spawn_dash_dust_burst(_roll_direction)

	var audio_mgr := player.get_node_or_null("/root/AudioManager") if player.is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"dodge_roll", 0.08)


func exit() -> void:
	if player and player.modular_visuals:
		player.modular_visuals.modulate = Color.WHITE
	_buffered_post_attack = false


func buffer_post_dash_attack() -> void:
	var buf_win: float = player.combat_config.dash_end_attack_buffer_window if (player and player.combat_config) else 0.10
	if _roll_timer <= buf_win:
		_buffered_post_attack = true


func physics_update(delta: float) -> void:
	if not player:
		return

	_roll_timer -= delta
	_afterimage_timer += delta
	player.spawn_sprint_dust(delta * 2.2)
	if _afterimage_timer >= 0.07 and _roll_timer > 0.04:
		_afterimage_timer = 0.0
		_spawn_dash_afterimage()
	player.spawn_dash_dust_burst(_roll_direction)

	# Allow crisp attack buffering near the end of a dash
	if not player.is_action_input_blocked() and Input.is_action_just_pressed("attack"):
		buffer_post_dash_attack()

	if player.velocity_component:
		player.velocity_component.apply_to_body(player, delta)

	if _roll_timer <= 0.0:
		if _buffered_post_attack and not player.is_action_input_blocked():
			state_machine.transition_to(&"attack", {"combo_stage": 1, "is_heavy": false})
			return
		player.current_input_direction = player.get_movement_input()
		if player.current_input_direction != Vector2.ZERO:
			state_machine.transition_to(&"move")
		else:
			state_machine.transition_to(&"idle")


func _spawn_dash_afterimage() -> void:
	if not player or not player.is_inside_tree() or not player.modular_visuals:
		return
	var host := player.get_parent()
	if not host:
		return
	var body_sp := player.modular_visuals.get_layer_node(ModularVisuals.LAYER_BODY)
	var armor_sp := player.modular_visuals.get_layer_node(ModularVisuals.LAYER_ARMOR)
	var hair_sp := player.modular_visuals.get_layer_node(ModularVisuals.LAYER_HAIR)
	if not body_sp or not body_sp.texture:
		return

	var ghost_root := Node2D.new()
	ghost_root.global_position = player.global_position
	ghost_root.z_index = 0
	ghost_root.modulate = Color(0.74, 0.94, 1.0, 0.48)
	for src in [body_sp, armor_sp, hair_sp]:
		if src and src.visible and src.texture:
			var sp := Sprite2D.new()
			sp.texture = src.texture
			sp.hframes = src.hframes
			sp.vframes = src.vframes
			sp.frame = src.frame
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ghost_root.add_child(sp)
	host.add_child(ghost_root)

	var tw := ghost_root.create_tween()
	tw.tween_property(ghost_root, "modulate:a", 0.0, 0.15)
	tw.tween_callback(ghost_root.queue_free)
