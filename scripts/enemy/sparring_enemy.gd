class_name SparringEnemy
extends BaseEnemy

## SparringEnemy.gd
## Dedicated sparring AI for the Combat Training Arena.
## Features 3 switchable modes (PASSIVE / ACTIVE_TELEGRAPH / AGGRESSIVE) and a
## crystal-clear visual ground telegraph + exclamation warning before lunging,
## allowing players to practice dash i-frames ("DODGED!" feedback), spacing, and punishes!

enum TrainingMode {
	PASSIVE = 0,
	ACTIVE_TELEGRAPH = 1,
	AGGRESSIVE = 2
}

signal mode_changed(new_mode: TrainingMode)
signal telegraph_started(direction: Vector2)
signal player_perfect_dodged

@export var training_mode: TrainingMode = TrainingMode.ACTIVE_TELEGRAPH:
	set(val):
		training_mode = val
		_apply_mode_tuning()
		mode_changed.emit(val)

@export var telegraph_duration: float = 0.52
@export var lunge_duration: float = 0.16
@export var recovery_duration: float = 0.48
@export var lunge_speed: float = 210.0
@export var lunge_reach: float = 44.0

var _ai_phase: StringName = &"idle" # idle, chase, telegraph, lunge, recovery, hurt
var _phase_timer: float = 0.0
var _attack_dir: Vector2 = Vector2.RIGHT
var _perfect_dodge_awarded: bool = false

var _telegraph_poly: Polygon2D = null
var _telegraph_border: Line2D = null
var _warn_label: Label = null
var _hp_bar_bg: ColorRect = null
var _hp_bar_fill: ColorRect = null
var _slash_texture: Texture2D = null


func _ready() -> void:
	enemy_id = &"sparring_bot"
	enemy_name = "Sparring Bot"
	max_health = 140
	defense = 2
	move_speed = 62.0
	aggro_radius = 280.0
	deaggro_radius = 420.0
	attack_range = 48.0
	attack_cooldown = 1.15
	base_damage = 14
	knockback_force = 165.0
	exp_reward = 0
	gold_reward = 0
	show_world_hp_bar = false
	patrol_enabled = false
	home_position = global_position

	_ensure_visual_and_shapes()
	super._ready()

	# We drive our own crisp telegraphed sparring FSM cleanly instead of generic BaseEnemy states
	if state_machine:
		state_machine.set_physics_process(false)
		state_machine.set_process(false)

	if hurtbox_component:
		hurtbox_component.invulnerability_duration = 0.10

	if health_component and not health_component.health_changed.is_connected(_on_hp_changed):
		health_component.health_changed.connect(_on_hp_changed)

	if ResourceLoader.exists("res://assets/effects/slash_arc.png"):
		_slash_texture = load("res://assets/effects/slash_arc.png") as Texture2D

	_build_telegraph_and_hud()
	_apply_mode_tuning()
	_on_hp_changed(health_component.current_health, health_component.max_health)


func _ensure_visual_and_shapes() -> void:
	if not has_node("Sprite2D"):
		var sp := Sprite2D.new()
		sp.name = "Sprite2D"
		sp.texture = load("res://assets/characters/enemy/sparring_bot.png") as Texture2D
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.offset = Vector2(0, -14)
		add_child(sp)
	if not has_node("CollisionShape2D"):
		var col := CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var c := CircleShape2D.new()
		c.radius = 7.0
		col.shape = c
		add_child(col)


func _build_telegraph_and_hud() -> void:
	# Ground danger telegraph rectangle (z_index=0 before Sprite2D so it renders ABOVE floor and BELOW bot!)
	_telegraph_poly = Polygon2D.new()
	_telegraph_poly.name = "TelegraphZone"
	_telegraph_poly.color = Color(0.98, 0.18, 0.18, 0.42)
	_telegraph_poly.z_index = 0
	_telegraph_poly.visible = false
	add_child(_telegraph_poly)
	move_child(_telegraph_poly, 0)

	_telegraph_border = Line2D.new()
	_telegraph_border.name = "TelegraphBorder"
	_telegraph_border.width = 2.0
	_telegraph_border.default_color = Color(1.0, 0.42, 0.20, 0.96)
	_telegraph_border.z_index = 0
	_telegraph_border.visible = false
	add_child(_telegraph_border)
	move_child(_telegraph_border, 1)

	# Crisp overhead HP bar
	_hp_bar_bg = ColorRect.new()
	_hp_bar_bg.size = Vector2(28, 4)
	_hp_bar_bg.position = Vector2(-14, -34)
	_hp_bar_bg.color = Color(0.08, 0.10, 0.16, 0.92)
	add_child(_hp_bar_bg)

	_hp_bar_fill = ColorRect.new()
	_hp_bar_fill.size = Vector2(26, 2)
	_hp_bar_fill.position = Vector2(-13, -33)
	_hp_bar_fill.color = Color(0.95, 0.28, 0.30, 1.0)
	add_child(_hp_bar_fill)

	# Telegraph exclamation / mode tag above HP bar
	_warn_label = Label.new()
	_warn_label.name = "WarnLabel"
	_warn_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warn_label.position = Vector2(-42, -46)
	_warn_label.custom_minimum_size = Vector2(84, 0)
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	if font_bold:
		_warn_label.add_theme_font_override("font", font_bold)
	_warn_label.add_theme_font_size_override("font_size", 8)
	_warn_label.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.10, 1.0))
	_warn_label.add_theme_constant_override("outline_size", 2)
	add_child(_warn_label)


func _apply_mode_tuning() -> void:
	match training_mode:
		TrainingMode.PASSIVE:
			move_speed = 0.0
			_cancel_telegraph()
			_ai_phase = &"idle"
			if _warn_label:
				_warn_label.text = "[PASIF]"
				_warn_label.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
		TrainingMode.ACTIVE_TELEGRAPH:
			move_speed = 62.0
			telegraph_duration = 0.52
			attack_cooldown = 1.15
			base_damage = 14
			if _warn_label:
				_warn_label.text = ""
		TrainingMode.AGGRESSIVE:
			move_speed = 82.0
			telegraph_duration = 0.38
			attack_cooldown = 0.70
			base_damage = 18
			if _warn_label:
				_warn_label.text = "[AGRESIF]"
				_warn_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.35))
	if velocity_component:
		velocity_component.max_speed = move_speed
	if hitbox_component:
		hitbox_component.damage = base_damage


func _should_apply_soft_separation() -> bool:
	return _ai_phase != &"lunge"


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead:
		return

	_phase_timer += delta
	var target := find_target_player()

	match _ai_phase:
		&"stunned":
			if velocity_component:
				velocity_component.decelerate(delta)
				velocity_component.apply_to_body(self, delta)
			if sprite:
				sprite.position.x = sin(_phase_timer * 42.0) * 1.2
			if parry_stun_timer <= 0.0:
				if sprite:
					sprite.position = Vector2.ZERO
					sprite.modulate = Color.WHITE
				_ai_phase = &"idle"
				_phase_timer = 0.0
				_apply_mode_label_idle()

		&"hurt":
			if velocity_component:
				velocity_component.decelerate(delta)
				velocity_component.apply_to_body(self, delta)
			if _phase_timer >= 0.22:
				_ai_phase = &"idle"
				_phase_timer = 0.0

		&"telegraph":
			if velocity_component:
				velocity_component.decelerate(delta)
				velocity_component.apply_to_body(self, delta)
			# Flash bright warning pulse & scale danger zone brightness as strike nears!
			var t: float = clampf(_phase_timer / maxf(0.05, telegraph_duration), 0.0, 1.0)
			if sprite:
				sprite.position.x = sin(_phase_timer * 55.0) * 1.5
				sprite.modulate = Color(1.0, 0.82 - t * 0.45, 0.35, 1.0)
			if _telegraph_poly:
				_telegraph_poly.color = Color(1.0, 0.16, 0.16, 0.22 + t * 0.38)
			if _phase_timer >= telegraph_duration:
				_enter_lunge()

		&"lunge":
			if velocity_component:
				velocity_component.velocity = _attack_dir * lunge_speed
				velocity_component.apply_to_body(self, delta)
			_check_perfect_dodge(target)
			if _phase_timer >= lunge_duration:
				_enter_recovery()

		&"recovery":
			if velocity_component:
				velocity_component.decelerate(delta)
				velocity_component.apply_to_body(self, delta)
			if _phase_timer >= recovery_duration:
				if sprite:
					sprite.modulate = Color.WHITE
				_ai_phase = &"idle"
				_phase_timer = 0.0
				_apply_mode_label_idle()

		_:
			# IDLE / CHASE
			if training_mode == TrainingMode.PASSIVE or not target or not is_instance_valid(target):
				if velocity_component:
					velocity_component.decelerate(delta)
					velocity_component.apply_to_body(self, delta)
				return
			if target is Player and (target as Player).is_dead:
				if velocity_component:
					velocity_component.decelerate(delta)
					velocity_component.apply_to_body(self, delta)
				return

			var to_player: Vector2 = target.global_position - global_position
			var dist: float = to_player.length()
			if dist <= attack_range and can_attack():
				_enter_telegraph(to_player.normalized())
			elif dist <= aggro_radius and dist > 14.0:
				var dir := to_player.normalized()
				if sprite and absf(dir.x) > 0.05:
					sprite.flip_h = dir.x < 0.0
				if velocity_component:
					velocity_component.max_speed = move_speed
					velocity_component.accelerate_in_direction(dir, delta)
					velocity_component.apply_to_body(self, delta)
			else:
				if velocity_component:
					velocity_component.decelerate(delta)
					velocity_component.apply_to_body(self, delta)


func _enter_telegraph(dir: Vector2) -> void:
	_ai_phase = &"telegraph"
	_phase_timer = 0.0
	_attack_dir = dir if dir != Vector2.ZERO else Vector2.RIGHT
	_perfect_dodge_awarded = false

	if velocity_component:
		velocity_component.stop()
	if sprite and absf(_attack_dir.x) > 0.05:
		sprite.flip_h = _attack_dir.x < 0.0
	if hitbox_component:
		hitbox_component.is_active = false
		hitbox_component.reset_hit_targets()

	_update_telegraph_geometry()
	if _telegraph_poly:
		_telegraph_poly.visible = true
	if _telegraph_border:
		_telegraph_border.visible = true
	if _warn_label:
		_warn_label.text = "! SERANG !"
		_warn_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.24))

	telegraph_started.emit(_attack_dir)


func _enter_lunge() -> void:
	_ai_phase = &"lunge"
	_phase_timer = 0.0
	_cancel_telegraph()
	if sprite:
		sprite.position = Vector2.ZERO
		sprite.modulate = Color(1.25, 0.72, 0.72, 1.0)
	if hitbox_component:
		hitbox_component.damage = base_damage
		hitbox_component.knockback_force = knockback_force
		hitbox_component.position = Vector2(0.0, 4.0) + _attack_dir * 15.0
		hitbox_component.reset_hit_targets()
		hitbox_component.is_active = true
		hitbox_component.sweep_overlapping_targets()
	_spawn_enemy_slash_vfx()
	start_attack_cooldown()


func _enter_recovery() -> void:
	_ai_phase = &"recovery"
	_phase_timer = 0.0
	if hitbox_component:
		hitbox_component.is_active = false
	if sprite:
		sprite.modulate = Color(0.84, 0.88, 0.96, 1.0)
	if _warn_label:
		_warn_label.text = "[TERBUKA]"


func apply_parry_stun(duration: float = 0.95) -> void:
	if is_dead or duration <= 0.0:
		return
	_cancel_telegraph()
	_ai_phase = &"stunned"
	_phase_timer = 0.0
	parry_stun_timer = maxf(parry_stun_timer, duration)
	if hitbox_component:
		hitbox_component.is_active = false
	if velocity_component:
		velocity_component.stop()
	if sprite:
		sprite.modulate = Color(1.25, 1.06, 0.45, 1.0)
	if _warn_label:
		_warn_label.text = "[STUNNED!]"
		_warn_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28))
	if is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("STUNNED!", global_position + Vector2(0.0, -26.0), Color(1.0, 0.88, 0.28))
		_warn_label.add_theme_color_override("font_color", Color(0.55, 0.96, 0.65))


func _cancel_telegraph() -> void:
	if _telegraph_poly:
		_telegraph_poly.visible = false
	if _telegraph_border:
		_telegraph_border.visible = false
	if sprite:
		sprite.position = Vector2.ZERO
		sprite.modulate = Color.WHITE


func _update_telegraph_geometry() -> void:
	if not _telegraph_poly or not _telegraph_border:
		return
	var perp := Vector2(-_attack_dir.y, _attack_dir.x) * 11.0
	var start_pt := _attack_dir * 4.0
	var end_pt := _attack_dir * lunge_reach
	var pts := PackedVector2Array([
		start_pt - perp,
		end_pt - perp,
		end_pt + perp,
		start_pt + perp,
	])
	_telegraph_poly.polygon = pts
	var loop_pts := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
	_telegraph_border.points = loop_pts


func _check_perfect_dodge(target: CharacterBody2D) -> void:
	if _perfect_dodge_awarded or not (target is Player):
		return
	var pl := target as Player
	if pl.hurtbox_component and pl.hurtbox_component.is_invulnerable:
		if pl.state_machine and pl.state_machine.get_current_state_name() == &"roll":
			if global_position.distance_to(pl.global_position) <= 34.0:
				_perfect_dodge_awarded = true
				player_perfect_dodged.emit()
				var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
				if eb and eb.has_signal("show_floating_text"):
					eb.show_floating_text.emit("DODGED!", pl.global_position + Vector2(0, -22), Color(0.42, 0.95, 1.0))


func _on_hit_received(_hitbox: HitboxComponent) -> void:
	if is_dead:
		return
	# Override BaseEnemy._on_hit_received directly (no unused generic hurt state warning!)
	_cancel_telegraph()
	if hitbox_component:
		hitbox_component.is_active = false
	_ai_phase = &"hurt"
	_phase_timer = 0.0
	if _warn_label:
		_warn_label.text = "[STUN]"
		_warn_label.add_theme_color_override("font_color", Color(1.0, 0.72, 0.45))


func _on_hp_changed(cur: int, max_val: int) -> void:
	if _hp_bar_fill and max_val > 0:
		var ratio: float = clampf(float(cur) / float(max_val), 0.0, 1.0)
		_hp_bar_fill.size.x = roundf(26.0 * ratio)


func _apply_mode_label_idle() -> void:
	if not _warn_label:
		return
	match training_mode:
		TrainingMode.PASSIVE:
			_warn_label.text = "[PASIF]"
			_warn_label.add_theme_color_override("font_color", Color(0.65, 0.88, 1.0))
		TrainingMode.AGGRESSIVE:
			_warn_label.text = "[AGRESIF]"
			_warn_label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.35))
		_:
			_warn_label.text = ""


func _spawn_enemy_slash_vfx() -> void:
	if not _slash_texture or not is_inside_tree():
		return
	var host := get_parent()
	if not host:
		return
	var fx := Sprite2D.new()
	fx.texture = _slash_texture
	fx.hframes = 4
	fx.frame = 0
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.global_position = global_position + _attack_dir * 16.0 + Vector2(0, -4)
	fx.rotation = _attack_dir.angle()
	fx.scale = Vector2(1.25, 1.25)
	fx.modulate = Color(1.0, 0.32, 0.28, 0.95)
	fx.z_index = 10
	host.add_child(fx)

	var tw := fx.create_tween()
	tw.tween_property(fx, "frame", 3, 0.12)
	tw.parallel().tween_property(fx, "modulate:a", 0.0, 0.16)
	tw.tween_callback(fx.queue_free)
