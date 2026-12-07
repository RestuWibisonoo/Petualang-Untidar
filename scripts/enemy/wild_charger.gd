class_name WildCharger
extends BaseEnemy

## WildCharger.gd
## Agile Open-World Wild Boar (Babi Hutan Tidar) for Untidar Wilds.
## Patrols around its home glade, chases intruders, telegraphs a crisp orange-red charge lane
## ("! SERUDUK !"), then lunges forward leaving dust puffs. Rewards Dash ([Space]) & Perfect Parry ([F])!

signal charge_telegraph_started(charge_dir: Vector2)
signal charge_started(charge_dir: Vector2)

@export var charge_trigger_range: float = 116.0
@export var telegraph_duration: float = 0.48
@export var charge_duration: float = 0.36
@export var charge_speed: float = 204.0
@export var recovery_duration: float = 0.56
@export var charge_cooldown: float = 1.65

var ai_phase: StringName = &"patrol" # patrol, chase, telegraph, charge, recovery, return_home
var _phase_timer: float = 0.0
var _patrol_wait_timer: float = 0.8
var _patrol_target: Vector2 = Vector2.ZERO
var _charge_dir: Vector2 = Vector2.RIGHT
var _dust_timer: float = 0.0
var _hurt_timer: float = 0.0

var _lane_poly: Polygon2D = null
var _lane_line: Line2D = null
var _warn_label: Label = null


func _init() -> void:
	enemy_id = &"wild_charger"
	enemy_type_id = &"wild_charger"
	enemy_name = "Babi Hutan Tidar"
	max_health = 65
	defense = 2
	move_speed = 64.0
	aggro_radius = 152.0
	deaggro_radius = 235.0
	attack_range = 116.0
	attack_cooldown = 1.65
	base_damage = 20
	knockback_force = 145.0
	exp_reward = 60
	gold_reward = 28
	patrol_radius = 52.0


func _ready() -> void:
	super._ready()
	attack_cooldown_timer = 0.85
	_patrol_target = home_position

	if state_machine:
		state_machine.set_physics_process(false)

	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		add_child(sprite)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/enemies/wild_charger.png"):
		sprite.texture = load("res://assets/enemies/wild_charger.png") as Texture2D
	sprite.offset = Vector2(0.0, -3.0)

	if not collision_shape:
		collision_shape = CollisionShape2D.new()
		collision_shape.name = "CollisionShape2D"
		var cshape := CircleShape2D.new()
		cshape.radius = 8.0
		collision_shape.shape = cshape
		collision_shape.position = Vector2(0.0, 5.0)
		add_child(collision_shape)

	if hurtbox_component:
		for ch in hurtbox_component.get_children():
			if ch is CollisionShape2D and ch.shape is CircleShape2D:
				(ch.shape as CircleShape2D).radius = 11.0
	if hitbox_component:
		hitbox_component.damage = base_damage
		hitbox_component.knockback_force = knockback_force
		hitbox_component.position = Vector2(0.0, 4.0)
		hitbox_component.is_active = false
		for ch in hitbox_component.get_children():
			if ch is CollisionShape2D and ch.shape is CircleShape2D:
				(ch.shape as CircleShape2D).radius = 13.0

	_setup_telegraph_visuals()


func _setup_telegraph_visuals() -> void:
	_lane_poly = Polygon2D.new()
	_lane_poly.name = "BoarChargePoly"
	_lane_poly.z_index = 0
	_lane_poly.color = Color(1.0, 0.44, 0.16, 0.28)
	_lane_poly.visible = false
	add_child(_lane_poly)
	move_child(_lane_poly, 0)

	_lane_line = Line2D.new()
	_lane_line.name = "BoarChargeLine"
	_lane_line.z_index = 0
	_lane_line.width = 2.0
	_lane_line.default_color = Color(1.0, 0.62, 0.22, 0.90)
	_lane_line.visible = false
	add_child(_lane_line)
	move_child(_lane_line, 1)

	_warn_label = Label.new()
	_warn_label.name = "BoarWarnLabel"
	_warn_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warn_label.position = Vector2(-42.0, -32.0)
	_warn_label.custom_minimum_size = Vector2(84.0, 0.0)
	_warn_label.z_index = 12
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	if font_bold:
		_warn_label.add_theme_font_override("font", font_bold)
	_warn_label.add_theme_font_size_override("font_size", 8)
	_warn_label.add_theme_color_override("font_color", Color(1.0, 0.66, 0.24))
	_warn_label.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.04))
	_warn_label.add_theme_constant_override("outline_size", 2)
	_warn_label.text = "! SERUDUK !"
	_warn_label.visible = false
	add_child(_warn_label)


func _should_apply_soft_separation() -> bool:
	return ai_phase != &"charge"


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead:
		_hide_telegraph()
		if hitbox_component:
			hitbox_component.is_active = false
		return

	if parry_stun_timer > 0.0:
		_hide_telegraph()
		if hitbox_component:
			hitbox_component.is_active = false
		ai_phase = &"recovery"
		_phase_timer = 0.0
		return

	if _hurt_timer > 0.0:
		_hurt_timer = maxf(0.0, _hurt_timer - delta)
		if velocity_component:
			velocity_component.decelerate(delta)
			velocity_component.apply_to_body(self, delta)
		return

	var pl := find_target_player()
	var dist_to_player: float = INF
	var dir_to_player: Vector2 = Vector2.RIGHT
	if pl and is_instance_valid(pl) and not (pl is Player and (pl as Player).is_dead):
		var to_p: Vector2 = pl.global_position - global_position
		dist_to_player = to_p.length()
		dir_to_player = to_p / maxf(0.001, dist_to_player)

	var dist_from_home: float = global_position.distance_to(home_position)

	match ai_phase:
		&"patrol":
			_hide_telegraph()
			if hitbox_component:
				hitbox_component.is_active = false
			if dist_to_player <= aggro_radius:
				ai_phase = &"chase"
				return
			_tick_patrol(delta)

		&"return_home":
			_hide_telegraph()
			if hitbox_component:
				hitbox_component.is_active = false
			if dist_to_player <= aggro_radius * 0.72 and dist_from_home <= deaggro_radius * 0.85:
				ai_phase = &"chase"
				return
			var to_home: Vector2 = home_position - global_position
			if to_home.length() <= 10.0:
				ai_phase = &"patrol"
				_patrol_wait_timer = 1.0
			else:
				var hd: Vector2 = to_home.normalized()
				if sprite and absf(hd.x) > 0.05:
					sprite.flip_h = hd.x < 0.0
				if velocity_component:
					velocity_component.accelerate_in_direction(hd * 0.75, delta)
					velocity_component.apply_to_body(self, delta)

		&"chase":
			_hide_telegraph()
			if hitbox_component:
				hitbox_component.is_active = false
			if dist_to_player > deaggro_radius or dist_from_home > deaggro_radius * 1.25:
				ai_phase = &"return_home"
				return
			if sprite and absf(dir_to_player.x) > 0.05:
				sprite.flip_h = dir_to_player.x < 0.0
			if velocity_component:
				if dist_to_player < 16.0:
					velocity_component.decelerate(delta)
				else:
					velocity_component.accelerate_in_direction(dir_to_player, delta)
				velocity_component.apply_to_body(self, delta)
			if attack_cooldown_timer <= 0.0 and dist_to_player <= charge_trigger_range:
				_begin_telegraph(dir_to_player)

		&"telegraph":
			_phase_timer += delta
			if velocity_component:
				velocity_component.decelerate(delta)
				velocity_component.apply_to_body(self, delta)
			var prog: float = clampf(_phase_timer / maxf(0.01, telegraph_duration), 0.0, 1.0)
			if prog < 0.42 and dist_to_player < INF:
				_charge_dir = dir_to_player
				if sprite and absf(_charge_dir.x) > 0.05:
					sprite.flip_h = _charge_dir.x < 0.0
			_update_telegraph(prog)
			if sprite:
				sprite.scale = Vector2(1.0 + prog * 0.14, 1.0 - prog * 0.14)
			if _phase_timer >= telegraph_duration:
				_begin_charge()

		&"charge":
			_phase_timer += delta
			if hitbox_component:
				hitbox_component.position = Vector2(0.0, 4.0) + _charge_dir * 6.0
			velocity = _charge_dir * charge_speed
			move_and_slide()
			_dust_timer -= delta
			if _dust_timer <= 0.0:
				_dust_timer = 0.055
				_spawn_charge_dust()
			var hit_wall_or_player: bool = false
			for ci in range(get_slide_collision_count()):
				var col := get_slide_collision(ci)
				var collider: Object = col.get_collider()
				if collider is Player:
					var target_pl := collider as Player
					if hitbox_component and hitbox_component.is_active and target_pl.hurtbox_component:
						target_pl.hurtbox_component.receive_hit(hitbox_component)
					hit_wall_or_player = true
				elif collider is StaticBody2D or collider is TileMapLayer:
					hit_wall_or_player = true
			if hitbox_component and hitbox_component.is_active:
				hitbox_component.sweep_overlapping_targets()
			if parry_stun_timer > 0.0:
				return
			if hit_wall_or_player or _phase_timer >= charge_duration:
				_end_charge()

		&"recovery":
			_phase_timer += delta
			_hide_telegraph()
			if hitbox_component:
				hitbox_component.is_active = false
			if velocity_component:
				velocity_component.decelerate(delta)
				velocity_component.apply_to_body(self, delta)
			if _phase_timer >= recovery_duration:
				attack_cooldown_timer = charge_cooldown
				ai_phase = &"chase" if dist_to_player <= deaggro_radius else &"return_home"


func _tick_patrol(delta: float) -> void:
	if _patrol_wait_timer > 0.0:
		_patrol_wait_timer -= delta
		if velocity_component:
			velocity_component.decelerate(delta)
			velocity_component.apply_to_body(self, delta)
		if _patrol_wait_timer <= 0.0:
			var ang: float = randf() * TAU
			var rad: float = randf_range(16.0, patrol_radius)
			_patrol_target = home_position + Vector2(cos(ang), sin(ang)) * rad
		return

	var to_t: Vector2 = _patrol_target - global_position
	if to_t.length() <= 8.0 or get_slide_collision_count() > 0:
		_patrol_wait_timer = randf_range(1.1, 2.2)
		return
	var dir: Vector2 = to_t.normalized()
	if sprite and absf(dir.x) > 0.05:
		sprite.flip_h = dir.x < 0.0
	if velocity_component:
		velocity_component.accelerate_in_direction(dir * 0.55, delta)
		velocity_component.apply_to_body(self, delta)


func _begin_telegraph(dir: Vector2) -> void:
	ai_phase = &"telegraph"
	_phase_timer = 0.0
	_charge_dir = dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
	if hitbox_component:
		hitbox_component.is_active = false
	_update_telegraph(0.0)
	charge_telegraph_started.emit(_charge_dir)


func _begin_charge() -> void:
	ai_phase = &"charge"
	_phase_timer = 0.0
	_dust_timer = 0.0
	_hide_telegraph()
	if sprite:
		sprite.scale = Vector2(1.14, 0.90)
	if hitbox_component:
		hitbox_component.position = Vector2(0.0, 4.0) + _charge_dir * 6.0
		hitbox_component.reset_hit_targets()
		hitbox_component.damage = base_damage
		hitbox_component.knockback_force = knockback_force
		hitbox_component.is_active = true
	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"dash", 0.08)
	charge_started.emit(_charge_dir)


func _end_charge() -> void:
	if hitbox_component:
		hitbox_component.is_active = false
	if sprite:
		sprite.scale = Vector2.ONE
	velocity = Vector2.ZERO
	ai_phase = &"recovery"
	_phase_timer = 0.0


func _update_telegraph(progress: float) -> void:
	var lane_len: float = charge_speed * charge_duration * 0.92
	var perp := Vector2(-_charge_dir.y, _charge_dir.x) * 8.0
	var tip: Vector2 = _charge_dir * lane_len
	if _lane_poly:
		_lane_poly.polygon = PackedVector2Array([-perp, perp, tip + perp, tip - perp])
		_lane_poly.color = Color(1.0, 0.42, 0.14, 0.16 + progress * 0.30)
		_lane_poly.visible = true
	if _lane_line:
		_lane_line.points = PackedVector2Array([Vector2.ZERO, tip])
		_lane_line.default_color = Color(1.0, 0.78, 0.24, 0.88) if progress > 0.7 else Color(1.0, 0.48, 0.20, 0.85)
		_lane_line.visible = true
	if _warn_label:
		_warn_label.visible = true


func _hide_telegraph() -> void:
	if _lane_poly:
		_lane_poly.visible = false
	if _lane_line:
		_lane_line.visible = false
	if _warn_label:
		_warn_label.visible = false


func _spawn_charge_dust() -> void:
	if not is_inside_tree() or not get_parent():
		return
	var puff := ColorRect.new()
	puff.size = Vector2(3.0, 3.0)
	puff.color = Color(0.86, 0.76, 0.58, 0.78)
	puff.top_level = true
	puff.z_index = 2
	puff.position = global_position + Vector2(randf_range(-5.0, 5.0), 4.0)
	get_parent().add_child(puff)
	var tw := puff.create_tween()
	tw.set_parallel(true)
	tw.tween_property(puff, "position", puff.position + Vector2(0.0, -5.0), 0.22)
	tw.tween_property(puff, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(puff.queue_free)


func apply_parry_stun(duration: float = 1.15) -> void:
	_hide_telegraph()
	if sprite:
		sprite.scale = Vector2.ONE
	super.apply_parry_stun(maxf(duration, 1.15))
	ai_phase = &"recovery"
	_phase_timer = 0.0


func _on_parry_stun_ended() -> void:
	if is_dead:
		return
	if sprite:
		sprite.modulate = _pre_stun_modulate
	ai_phase = &"chase"
	attack_cooldown_timer = 0.75


func _on_hit_received(_hitbox: HitboxComponent) -> void:
	if is_dead:
		return
	if ai_phase != &"charge":
		_hurt_timer = 0.20
		if ai_phase == &"telegraph":
			_hide_telegraph()
			if sprite:
				sprite.scale = Vector2.ONE
			ai_phase = &"chase"
			attack_cooldown_timer = maxf(attack_cooldown_timer, 0.45)


func _on_died() -> void:
	_hide_telegraph()
	super._on_died()
