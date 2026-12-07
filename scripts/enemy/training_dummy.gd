class_name TrainingDummy
extends CharacterBody2D

## TrainingDummy.gd
## Indestructible static combat dummy for testing hitboxes, 3-hit combos, heavy cleave,
## damage scaling, knockback recoil, and live DPS in the Training Arena.
## Auto-resets HP and combo/DPS stats cleanly after brief idle.

signal dummy_hit(damage: int, is_critical: bool, dps: float)

@export var max_health: int = 999
@export var defense: int = 0
@export var auto_reset_delay: float = 3.5
@export var home_spring_speed: float = 165.0
@export var max_knockback_drift: float = 28.0

var home_position: Vector2 = Vector2.ZERO
var total_damage_taken: int = 0
var hits_taken: int = 0
var last_hit_damage: int = 0
var _idle_since_hit: float = 0.0
var _dps_window_elapsed: float = 0.0
var _tracking_dps: bool = false
var _wobble_tween: Tween = null
var _status_effects: Dictionary = {}

var sprite: Sprite2D = null
var health_component: HealthComponent = null
var velocity_component: VelocityComponent = null
var hurtbox_component: HurtboxComponent = null
var stats_label: Label = null


func _ready() -> void:
	add_to_group(&"training_dummy")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	y_sort_enabled = true
	collision_layer = 16
	collision_mask = 19
	home_position = global_position
	_build_nodes()
	_refresh_label()


func _build_nodes() -> void:
	sprite = get_node_or_null("Sprite2D") as Sprite2D
	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		sprite.texture = load("res://assets/characters/enemy/training_dummy.png") as Texture2D
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.offset = Vector2(0, -14)
		add_child(sprite)

	if not has_node("CollisionShape2D"):
		var col := CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var cshape := CircleShape2D.new()
		cshape.radius = 7.0
		col.shape = cshape
		add_child(col)

	health_component = get_node_or_null("HealthComponent") as HealthComponent
	if not health_component:
		health_component = HealthComponent.new()
		health_component.name = "HealthComponent"
		health_component.max_health = max_health
		health_component.current_health = max_health
		add_child(health_component)

	velocity_component = get_node_or_null("VelocityComponent") as VelocityComponent
	if not velocity_component:
		velocity_component = VelocityComponent.new()
		velocity_component.name = "VelocityComponent"
		velocity_component.max_speed = home_spring_speed
		velocity_component.knockback_friction = 1400.0
		add_child(velocity_component)

	hurtbox_component = get_node_or_null("HurtboxComponent") as HurtboxComponent
	if not hurtbox_component:
		hurtbox_component = HurtboxComponent.new()
		hurtbox_component.name = "HurtboxComponent"
		hurtbox_component.collision_layer = 32
		hurtbox_component.collision_mask = 8
		hurtbox_component.faction = HurtboxComponent.Faction.ENEMY
		hurtbox_component.defense = defense
		hurtbox_component.health_component = health_component
		hurtbox_component.velocity_component = velocity_component
		# Short invulnerability so rapid 3-hit combos never get dropped!
		hurtbox_component.invulnerability_duration = 0.06
		var hcol := CollisionShape2D.new()
		var hc := CircleShape2D.new()
		hc.radius = 11.0
		hcol.shape = hc
		hcol.position = Vector2(0, -6)
		hurtbox_component.add_child(hcol)
		add_child(hurtbox_component)

	if not hurtbox_component.hit_received.is_connected(_on_hit_received):
		hurtbox_component.hit_received.connect(_on_hit_received)
	if not health_component.died.is_connected(_on_dummy_hp_depleted):
		health_component.died.connect(_on_dummy_hp_depleted)

	stats_label = get_node_or_null("StatsLabel") as Label
	if not stats_label:
		stats_label = Label.new()
		stats_label.name = "StatsLabel"
		stats_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stats_label.position = Vector2(-64, -54)
		stats_label.custom_minimum_size = Vector2(128, 0)
		var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
		if font_cmp:
			stats_label.add_theme_font_override("font", font_cmp)
		stats_label.add_theme_font_size_override("font_size", 8)
		stats_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72))
		stats_label.add_theme_color_override("font_outline_color", Color(0.06, 0.08, 0.14, 1.0))
		stats_label.add_theme_constant_override("outline_size", 2)
		add_child(stats_label)


func _physics_process(delta: float) -> void:
	_tick_status_effects(delta)
	if _tracking_dps:
		_idle_since_hit += delta
		_dps_window_elapsed += delta
		if _idle_since_hit >= auto_reset_delay:
			reset_dummy()

	# Process knockback cleanly, then spring gently back toward home anchor once knockback fades
	if velocity_component:
		if velocity_component.knockback_velocity.length_squared() > 4.0:
			velocity_component.decelerate(delta)
		else:
			var to_home := home_position - global_position
			if to_home.length() > 1.5:
				velocity_component.velocity = to_home.normalized() * minf(home_spring_speed, to_home.length() * 6.0)
			else:
				velocity_component.velocity = Vector2.ZERO
				global_position = home_position
		velocity_component.apply_to_body(self, delta)
		var drift := global_position - home_position
		if drift.length() > max_knockback_drift:
			global_position = home_position + drift.normalized() * max_knockback_drift
			velocity_component.knockback_velocity = Vector2.ZERO


func _on_hit_received(hitbox: HitboxComponent) -> void:
	var dmg: int = maxi(1, hitbox.get_damage() - defense)
	last_hit_damage = dmg
	hits_taken += 1
	total_damage_taken += dmg
	_idle_since_hit = 0.0
	if not _tracking_dps:
		_tracking_dps = true
		_dps_window_elapsed = 0.35 # Avoid divide-by-near-zero spike on first hit

	var dps: float = float(total_damage_taken) / maxf(0.35, _dps_window_elapsed)
	_play_recoil_wobble(hitbox)
	_refresh_label(dps)
	dummy_hit.emit(dmg, hitbox.is_critical, dps)


func apply_status_effect(status_id: StringName, duration: float, value: float = 0.0) -> void:
	if status_id == &"" or duration <= 0.0:
		return
	var eff_val: float = value if value > 0.0 else (0.45 if status_id == &"slow" else 5.0)
	_status_effects[status_id] = {
		"remaining": duration,
		"value": eff_val,
		"tick_timer": 0.55,
	}
	_refresh_status_tint()
	if is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			var col: Color = Color(1.0, 0.52, 0.18) if status_id == &"burn" else (Color(0.38, 0.96, 0.46) if status_id == &"poison" else Color(0.46, 0.88, 1.0))
			eb.show_floating_text.emit("%s!" % String(status_id).to_upper(), global_position + Vector2(0.0, -28.0), col)


func has_status_effect(status_id: StringName) -> bool:
	return _status_effects.has(status_id)


func _tick_status_effects(delta: float) -> void:
	if _status_effects.is_empty():
		return
	var expired: Array[StringName] = []
	for sid in _status_effects.keys():
		var st: Dictionary = _status_effects[sid]
		st["remaining"] = float(st["remaining"]) - delta
		if sid == &"burn" or sid == &"poison":
			st["tick_timer"] = float(st["tick_timer"]) - delta
			if float(st["tick_timer"]) <= 0.0:
				st["tick_timer"] = 0.60
				var dot_dmg: int = maxi(2, int(round(float(st["value"]))))
				total_damage_taken += dot_dmg
				last_hit_damage = dot_dmg
				hits_taken += 1
				_idle_since_hit = 0.0
				if not _tracking_dps:
					_tracking_dps = true
					_dps_window_elapsed = 0.35
				var dps: float = float(total_damage_taken) / maxf(0.35, _dps_window_elapsed)
				_refresh_label(dps)
				var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
				if eb and eb.has_signal("show_floating_text"):
					var col: Color = Color(1.0, 0.54, 0.20) if sid == &"burn" else Color(0.42, 0.96, 0.48)
					eb.show_floating_text.emit("-%d" % dot_dmg, global_position + Vector2(randf_range(-6.0, 6.0), -22.0), col)
		if float(st["remaining"]) <= 0.0:
			expired.append(sid)
	if not expired.is_empty():
		for sid in expired:
			_status_effects.erase(sid)
		_refresh_status_tint()


func _refresh_status_tint() -> void:
	if not sprite:
		return
	if _status_effects.has(&"slow"):
		sprite.modulate = Color(0.62, 0.88, 1.15, 1.0)
	elif _status_effects.has(&"burn"):
		sprite.modulate = Color(1.18, 0.72, 0.52, 1.0)
	elif _status_effects.has(&"poison"):
		sprite.modulate = Color(0.68, 1.14, 0.68, 1.0)
	else:
		sprite.modulate = Color.WHITE


func _on_dummy_hp_depleted() -> void:
	if health_component:
		health_component.current_health = health_component.max_health
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)
	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb and eb.has_signal("show_floating_text"):
		eb.show_floating_text.emit("DUMMY RESET!", global_position + Vector2(0, -24), Color(0.55, 0.95, 1.0))


func reset_dummy() -> void:
	_tracking_dps = false
	_idle_since_hit = 0.0
	_dps_window_elapsed = 0.0
	total_damage_taken = 0
	hits_taken = 0
	last_hit_damage = 0
	global_position = home_position
	if velocity_component:
		velocity_component.stop()
	if health_component:
		health_component.current_health = health_component.max_health
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)
	_refresh_label(0.0)


func _play_recoil_wobble(hitbox: HitboxComponent) -> void:
	if not sprite or not is_inside_tree():
		return
	if _wobble_tween and is_instance_valid(_wobble_tween):
		_wobble_tween.kill()
	var dir_x: float = signf(global_position.x - hitbox.global_position.x)
	if is_zero_approx(dir_x):
		dir_x = 1.0
	sprite.rotation = dir_x * (0.28 if hitbox.is_critical else 0.16)
	_wobble_tween = create_tween()
	_wobble_tween.tween_property(sprite, "rotation", -dir_x * 0.08, 0.09)
	_wobble_tween.tween_property(sprite, "rotation", 0.0, 0.11)


func _refresh_label(dps: float = 0.0) -> void:
	if not stats_label:
		return
	if hits_taken <= 0:
		stats_label.text = "DUMMY LATIHAN\n[Pukul untuk tes]"
	else:
		stats_label.text = "HIT:%d | LAST:%d\nDPS:%d | TOT:%d" % [hits_taken, last_hit_damage, int(round(dps)), total_damage_taken]
