class_name SpitterSlime
extends BaseEnemy

## SpitterSlime.gd
## Ranged toxic-violet slime variant for CombatArena.
## Keeps mid-range spacing, shows a crisp glowing aim-line telegraph + "! LUDAH !" warning
## before launching a SlimeProjectile, training player dodge timing & spacing.

@export var preferred_min_range: float = 62.0
@export var preferred_max_range: float = 132.0
@export var telegraph_duration: float = 0.48
@export var shot_cooldown: float = 1.65
@export var initial_attack_delay: float = 1.35
@export var projectile_speed: float = 148.0
@export var projectile_damage: int = 12

var _ai_phase: StringName = &"idle"
var _phase_timer: float = 0.0
var _aim_direction: Vector2 = Vector2.DOWN
var _strafe_sign: float = 1.0
var _hurt_timer: float = 0.0

var _aim_line: Line2D = null
var _warning_label: Label = null


func _init() -> void:
	enemy_id = &"spitter_slime"
	enemy_type_id = &"dummy_slime"
	enemy_name = "Slime Peludah"
	max_health = 45
	defense = 1
	move_speed = 46.0
	aggro_radius = 175.0
	deaggro_radius = 250.0
	attack_range = 138.0
	attack_cooldown = 1.65
	base_damage = 12
	knockback_force = 85.0
	exp_reward = 45
	gold_reward = 18


func _ready() -> void:
	super._ready()
	attack_cooldown_timer = initial_attack_delay

	if state_machine:
		state_machine.set_physics_process(false)

	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		add_child(sprite)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/enemies/spitter_slime.png"):
		sprite.texture = load("res://assets/enemies/spitter_slime.png") as Texture2D

	if not collision_shape:
		collision_shape = CollisionShape2D.new()
		collision_shape.name = "CollisionShape2D"
		var cshape := CircleShape2D.new()
		cshape.radius = 7.0
		collision_shape.shape = cshape
		add_child(collision_shape)

	# Keep melee contact hitbox off — SpitterSlime fights with telegraphed ranged orbs!
	if hitbox_component:
		hitbox_component.is_active = false

	_setup_telegraph_visuals()


func _setup_telegraph_visuals() -> void:
	_aim_line = Line2D.new()
	_aim_line.name = "SpitAimTelegraph"
	_aim_line.z_index = 0
	_aim_line.width = 2.0
	_aim_line.default_color = Color(0.68, 0.98, 0.30, 0.72)
	_aim_line.visible = false
	add_child(_aim_line)
	move_child(_aim_line, 0)

	_warning_label = Label.new()
	_warning_label.name = "SpitWarningLabel"
	_warning_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warning_label.position = Vector2(-38.0, -26.0)
	_warning_label.custom_minimum_size = Vector2(76.0, 0.0)
	_warning_label.z_index = 12
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	if font_bold:
		_warning_label.add_theme_font_override("font", font_bold)
	_warning_label.add_theme_font_size_override("font_size", 8)
	_warning_label.add_theme_color_override("font_color", Color(0.76, 1.0, 0.38))
	_warning_label.add_theme_color_override("font_outline_color", Color(0.10, 0.04, 0.16))
	_warning_label.add_theme_constant_override("outline_size", 2)
	_warning_label.text = "! LUDAH !"
	_warning_label.visible = false
	add_child(_warning_label)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead:
		_hide_telegraph()
		return

	if parry_stun_timer > 0.0:
		_hide_telegraph()
		return

	if _hurt_timer > 0.0:
		_hurt_timer = maxf(0.0, _hurt_timer - delta)
		if velocity_component:
			velocity_component.decelerate(delta)
			velocity_component.apply_to_body(self, delta)
		return

	var pl := find_target_player()
	if not pl or not is_instance_valid(pl):
		_ai_phase = &"idle"
		_hide_telegraph()
		if velocity_component:
			velocity_component.decelerate(delta)
			velocity_component.apply_to_body(self, delta)
		return

	var to_player: Vector2 = pl.global_position - global_position
	var dist: float = to_player.length()
	var dir_to_player: Vector2 = to_player / maxf(0.001, dist)

	if sprite and absf(dir_to_player.x) > 0.05:
		sprite.flip_h = dir_to_player.x < 0.0

	match _ai_phase:
		&"idle":
			_hide_telegraph()
			if dist <= aggro_radius and not (pl is Player and (pl as Player).is_dead):
				_ai_phase = &"reposition"
				return
			var to_home: Vector2 = home_position - global_position
			if patrol_enabled and to_home.length() > 14.0:
				var hdir: Vector2 = to_home.normalized()
				if sprite and absf(hdir.x) > 0.05:
					sprite.flip_h = hdir.x < 0.0
				if velocity_component:
					velocity_component.accelerate_in_direction(hdir * 0.65, delta)
					velocity_component.apply_to_body(self, delta)
			elif velocity_component:
				velocity_component.decelerate(delta)
				velocity_component.apply_to_body(self, delta)

		&"reposition":
			_hide_telegraph()
			if dist > deaggro_radius or (pl is Player and (pl as Player).is_dead):
				_ai_phase = &"idle"
				return

			# Maintain mid-range kiting distance & gentle lateral strafe
			var move_dir := Vector2.ZERO
			if dist < preferred_min_range:
				move_dir = -dir_to_player
			elif dist > preferred_max_range:
				move_dir = dir_to_player
			else:
				move_dir = Vector2(-dir_to_player.y, dir_to_player.x) * _strafe_sign * 0.55

			if velocity_component:
				if move_dir.length_squared() > 0.01:
					velocity_component.accelerate_in_direction(move_dir.normalized(), delta)
				else:
					velocity_component.decelerate(delta)
				velocity_component.apply_to_body(self, delta)

			if attack_cooldown_timer <= 0.0 and dist <= attack_range:
				_ai_phase = &"telegraph"
				_phase_timer = 0.0
				_aim_direction = dir_to_player
				_strafe_sign = -_strafe_sign

		&"telegraph":
			_phase_timer += delta
			if velocity_component:
				velocity_component.decelerate(delta)
				velocity_component.apply_to_body(self, delta)

			# Track target slightly during first 55% of windup, then lock aim cleanly so player can sidestep/dash!
			var prog: float = clampf(_phase_timer / maxf(0.01, telegraph_duration), 0.0, 1.0)
			if prog < 0.55:
				_aim_direction = dir_to_player
			_show_telegraph(prog)
			if sprite:
				var puff: float = 1.0 + prog * 0.18
				sprite.scale = Vector2(puff, 1.0 / sqrt(puff))

			if _phase_timer >= telegraph_duration:
				_fire_projectile()
				_hide_telegraph()
				if sprite:
					sprite.scale = Vector2.ONE
				attack_cooldown_timer = shot_cooldown
				_ai_phase = &"reposition"


func _show_telegraph(progress: float) -> void:
	if _aim_line:
		var line_len: float = 110.0
		_aim_line.points = PackedVector2Array([Vector2.ZERO, _aim_direction * line_len])
		var col := Color(0.72, 0.98, 0.28, 0.42 + progress * 0.48) if progress < 0.72 else Color(1.0, 0.45, 0.22, 0.92)
		_aim_line.default_color = col
		_aim_line.width = 1.5 + progress * 1.2
		_aim_line.visible = true
	if _warning_label:
		_warning_label.visible = true


func _hide_telegraph() -> void:
	if _aim_line:
		_aim_line.visible = false
	if _warning_label:
		_warning_label.visible = false


func _fire_projectile() -> void:
	if not is_inside_tree() or not get_parent():
		return
	var proj := SlimeProjectile.new()
	proj.name = "SlimeOrb_%d" % Time.get_ticks_msec()
	proj.direction = _aim_direction
	proj.speed = projectile_speed
	proj.damage = projectile_damage
	proj.knockback_force = knockback_force
	proj.global_position = global_position + _aim_direction * 10.0
	get_parent().add_child(proj)

	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"sword_swing", 0.22)


func _on_hit_received(_hitbox: HitboxComponent) -> void:
	if is_dead:
		return
	_hurt_timer = 0.24
	if _ai_phase == &"telegraph":
		_hide_telegraph()
		if sprite:
			sprite.scale = Vector2.ONE
		_ai_phase = &"reposition"
		attack_cooldown_timer = maxf(attack_cooldown_timer, 0.55)


func _on_died() -> void:
	_hide_telegraph()
	super._on_died()
