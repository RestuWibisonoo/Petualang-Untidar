class_name BaseEnemy
extends CharacterBody2D

## BaseEnemy.gd
## Base entity class for enemy units in Petualang Untidar.
## Implements AI StateMachine, health, hurtbox, hitbox, velocity, and death lifecycle.

signal defeated(enemy_id: StringName, position: Vector2)

@export var enemy_id: StringName = &"dummy_slime"
@export var enemy_type_id: StringName = &""
@export var enemy_name: String = "Dummy Slime"
@export var max_health: int = 50
@export var defense: int = 2
@export var move_speed: float = 50.0
@export var aggro_radius: float = 120.0
@export var deaggro_radius: float = 180.0
@export var attack_range: float = 24.0
@export var attack_cooldown: float = 1.0
@export var base_damage: int = 10
@export var knockback_force: float = 100.0
@export var exp_reward: int = 0
@export var gold_reward: int = 12
@export var loot_table: LootTable = null
@export var patrol_enabled: bool = true
@export var patrol_radius: float = 42.0
@export var show_world_hp_bar: bool = true
@export var monster_level: int = 1
@export var element_type: StringName = &"neutral" # &"neutral", &"water", &"earth", &"fire", &"wind", &"undead"
@export var is_aggressive: bool = true
@export var is_pack_assist: bool = false
@export var is_mvp_boss: bool = false

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
@onready var health_component: HealthComponent = get_node_or_null("HealthComponent") as HealthComponent
@onready var velocity_component: VelocityComponent = get_node_or_null("VelocityComponent") as VelocityComponent
@onready var hurtbox_component: HurtboxComponent = get_node_or_null("HurtboxComponent") as HurtboxComponent
@onready var hitbox_component: HitboxComponent = get_node_or_null("HitboxComponent") as HitboxComponent
@onready var state_machine: StateMachine = get_node_or_null("StateMachine") as StateMachine

var home_position: Vector2 = Vector2.ZERO
var target_player: CharacterBody2D = null
var attack_cooldown_timer: float = 0.0
var parry_stun_timer: float = 0.0
var is_dead: bool = false
var _pre_stun_modulate: Color = Color.WHITE
var _world_hp_bar_root: Control = null
var _world_hp_bar_fill: ColorRect = null
var _world_hp_bar_trail: ColorRect = null
var _world_hp_bar_width: float = 22.0
var _world_hp_trail_tween: Tween = null
var _world_nameplate_label: Label = null
var _status_effects: Dictionary = {} # StringName -> { "remaining": float, "value": float, "tick_timer": float }
var _base_move_speed: float = 50.0
var _provoked: bool = false
var _far_idle_tick_accum: float = 0.0


func _ready() -> void:
	add_to_group(&"enemy")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	home_position = global_position

	# Physics Layer: Layer 5 (Enemy Body: 16), Mask 1 (World: 1) | 2 (Player Body: 2) | 16 (Enemy Body: 16) = 19
	collision_layer = 16
	collision_mask = 19

	y_sort_enabled = true

	_setup_components()

	if health_component:
		health_component.max_health = max_health
		health_component.current_health = max_health
		if not health_component.died.is_connected(_on_died):
			health_component.died.connect(_on_died)
		if not health_component.health_changed.is_connected(_on_world_hp_changed):
			health_component.health_changed.connect(_on_world_hp_changed)

	if velocity_component:
		_base_move_speed = move_speed
		velocity_component.max_speed = move_speed

	if hurtbox_component and not hurtbox_component.hit_received.is_connected(_on_hit_received):
		hurtbox_component.hit_received.connect(_on_hit_received)

	if show_world_hp_bar:
		_setup_world_hp_bar()
		if is_mvp_boss and _world_hp_bar_root:
			_world_hp_bar_root.visible = true


func _physics_process(delta: float) -> void:
	if is_dead:
		return

	if attack_cooldown_timer > 0.0:
		attack_cooldown_timer = maxf(0.0, attack_cooldown_timer - delta)

	_tick_status_effects(delta)
	if is_dead:
		return

	if parry_stun_timer > 0.0:
		parry_stun_timer = maxf(0.0, parry_stun_timer - delta)
		if velocity_component:
			velocity_component.decelerate(delta)
			velocity_component.apply_to_body(self, delta)
		if parry_stun_timer <= 0.0:
			_on_parry_stun_ended()
		return

	# 60 FPS Large-Field Optimization: skip separation & heavy AI ticks when player is > 480 px away and enemy is calm
	var pl := find_target_player()
	if pl and is_instance_valid(pl):
		var dist_sq: float = global_position.distance_squared_to(pl.global_position)
		if dist_sq > 480.0 * 480.0 and not _provoked and _status_effects.is_empty():
			var in_chase: bool = state_machine != null and state_machine.get_current_state_name() == &"chase"
			if not in_chase:
				if state_machine and state_machine.is_physics_processing():
					state_machine.set_physics_process(false)
				return
		elif state_machine and not state_machine.is_physics_processing() and parry_stun_timer <= 0.0 and not (self is SparringEnemy):
			state_machine.set_physics_process(true)

	_apply_soft_separation(delta)


func _should_apply_soft_separation() -> bool:
	return true


func _apply_soft_separation(delta: float) -> void:
	if is_dead or not _should_apply_soft_separation():
		return
	var pl := find_target_player()
	if not pl or not is_instance_valid(pl):
		return
	if pl is Player and (pl as Player).is_dead:
		return
	var diff: Vector2 = global_position - pl.global_position
	var dist: float = diff.length()
	const MIN_SEP_DIST: float = 13.5
	if dist < MIN_SEP_DIST:
		var push_dir: Vector2 = (diff / dist) if dist > 0.01 else Vector2.RIGHT
		var push_strength: float = lerpf(85.0, 28.0, clampf(dist / MIN_SEP_DIST, 0.0, 1.0))
		var saved_vel: Vector2 = velocity
		velocity = push_dir * push_strength
		move_and_slide()
		velocity = saved_vel
		if velocity_component and dist < 11.0:
			velocity_component.velocity = velocity_component.velocity.move_toward(push_dir * 30.0, 220.0 * delta)


func _setup_components() -> void:
	# Fallback HealthComponent
	if not health_component:
		health_component = HealthComponent.new()
		health_component.name = "HealthComponent"
		health_component.max_health = max_health
		health_component.current_health = max_health
		add_child(health_component)

	# Fallback VelocityComponent
	if not velocity_component:
		velocity_component = VelocityComponent.new()
		velocity_component.name = "VelocityComponent"
		velocity_component.max_speed = move_speed
		velocity_component.knockback_friction = 800.0
		add_child(velocity_component)

	# Fallback Hurtbox: Layer 6 (Enemy Hurtbox: 32), Mask 4 (Player Hitbox: 8)
	if not hurtbox_component:
		hurtbox_component = HurtboxComponent.new()
		hurtbox_component.name = "HurtboxComponent"
		hurtbox_component.collision_layer = 32
		hurtbox_component.collision_mask = 8
		hurtbox_component.faction = HurtboxComponent.Faction.ENEMY
		hurtbox_component.defense = defense
		hurtbox_component.invulnerability_duration = 0.2
		var h_shape := CollisionShape2D.new()
		var h_circle := CircleShape2D.new()
		h_circle.radius = 9.0
		h_shape.shape = h_circle
		hurtbox_component.add_child(h_shape)
		add_child(hurtbox_component)
	if hurtbox_component:
		hurtbox_component.health_component = health_component
		hurtbox_component.velocity_component = velocity_component
		hurtbox_component.defense = defense

	# Fallback Hitbox: Layer 7 (Enemy Hitbox: 64), Mask 3 (Player Hurtbox: 4)
	if not hitbox_component:
		hitbox_component = HitboxComponent.new()
		hitbox_component.name = "HitboxComponent"
		hitbox_component.collision_layer = 64
		hitbox_component.collision_mask = 4
		hitbox_component.faction = HitboxComponent.Faction.ENEMY
		hitbox_component.damage = base_damage
		hitbox_component.knockback_force = knockback_force
		hitbox_component.is_active = false
		var a_shape := CollisionShape2D.new()
		var a_circle := CircleShape2D.new()
		a_circle.radius = 11.0
		a_shape.shape = a_circle
		hitbox_component.add_child(a_shape)
		add_child(hitbox_component)

	# Fallback StateMachine (add states BEFORE add_child so StateMachine._ready registers all states!)
	if not state_machine:
		state_machine = StateMachine.new()
		state_machine.name = "StateMachine"

		var idle := EnemyIdleState.new()
		idle.name = "Idle"
		state_machine.add_child(idle)

		var chase := EnemyChaseState.new()
		chase.name = "Chase"
		state_machine.add_child(chase)

		var attack := EnemyAttackState.new()
		attack.name = "Attack"
		state_machine.add_child(attack)

		var hurt := EnemyHurtState.new()
		hurt.name = "Hurt"
		state_machine.add_child(hurt)

		state_machine.initial_state = idle
		add_child(state_machine)


func find_target_player() -> CharacterBody2D:
	if is_instance_valid(target_player):
		return target_player

	if not is_inside_tree():
		return null

	var players := get_tree().get_nodes_in_group(&"player")
	if not players.is_empty():
		target_player = players[0] as CharacterBody2D
		return target_player

	var p := get_parent()
	if p:
		for child in p.get_children():
			if child is Player:
				target_player = child
				return target_player

	return null


func get_quest_target_id() -> StringName:
	return enemy_type_id if enemy_type_id != &"" else enemy_id


static func compute_elemental_multiplier(attack_element: StringName, defender_element: StringName) -> float:
	if attack_element == &"" or attack_element == &"neutral" or defender_element == &"" or defender_element == &"neutral":
		return 1.0
	if attack_element == &"fire" and (defender_element == &"earth" or defender_element == &"undead"):
		return 1.5
	if (attack_element == &"water" or attack_element == &"ice") and defender_element == &"fire":
		return 1.5
	if (attack_element == &"wind" or attack_element == &"holy") and (defender_element == &"water" or defender_element == &"undead"):
		return 1.35
	return 1.0


func get_elemental_multiplier(attack_element: StringName) -> float:
	return BaseEnemy.compute_elemental_multiplier(attack_element, element_type)


func is_provoked() -> bool:
	return _provoked


func should_aggro_player() -> bool:
	return is_aggressive or _provoked


func provoke(source_player: CharacterBody2D = null) -> void:
	if is_dead:
		return
	_provoked = true
	if source_player and is_instance_valid(source_player):
		target_player = source_player
	if _world_hp_bar_root and is_instance_valid(_world_hp_bar_root):
		_world_hp_bar_root.visible = true
	if state_machine and not state_machine.is_physics_processing() and parry_stun_timer <= 0.0 and not (self is SparringEnemy):
		state_machine.set_physics_process(true)
	if state_machine and state_machine.get_current_state_name() == &"idle":
		state_machine.transition_to(&"chase")


func clear_provocation() -> void:
	_provoked = false


func _alert_pack_allies() -> void:
	if not is_pack_assist or not is_inside_tree():
		return
	var my_type: StringName = get_quest_target_id()
	var pl := find_target_player()
	for node in get_tree().get_nodes_in_group(&"enemy"):
		if node == self or not (node is BaseEnemy) or not is_instance_valid(node):
			continue
		var ally := node as BaseEnemy
		if ally.is_dead or ally.is_provoked():
			continue
		if ally.get_quest_target_id() != my_type:
			continue
		if global_position.distance_to(ally.global_position) <= 115.0:
			ally.provoke(pl)


func can_attack() -> bool:
	return attack_cooldown_timer <= 0.0


func start_attack_cooldown() -> void:
	attack_cooldown_timer = attack_cooldown


func is_parry_stunned() -> bool:
	return parry_stun_timer > 0.0


func apply_parry_stun(duration: float = 0.95) -> void:
	if is_dead or duration <= 0.0:
		return
	var eff_duration: float = minf(duration, 0.45) if is_mvp_boss else duration
	var was_stunned: bool = parry_stun_timer > 0.0
	parry_stun_timer = maxf(parry_stun_timer, eff_duration)
	if hitbox_component:
		hitbox_component.is_active = false
	if velocity_component:
		velocity_component.stop()
	if state_machine and state_machine.is_physics_processing():
		state_machine.transition_to(&"idle")
		state_machine.set_physics_process(false)
	if sprite and not was_stunned:
		_pre_stun_modulate = sprite.modulate
		sprite.modulate = Color(1.25, 1.08, 0.56, 1.0)
	if is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("STUNNED!", global_position + Vector2(0.0, -24.0), Color(1.0, 0.88, 0.28))


func _on_parry_stun_ended() -> void:
	if is_dead:
		return
	if sprite:
		sprite.modulate = _pre_stun_modulate
		_refresh_status_visuals()
	if state_machine and not (self is SparringEnemy):
		state_machine.set_physics_process(true)


func apply_status_effect(status_id: StringName, duration: float, value: float = 0.0) -> void:
	if is_dead or status_id == &"" or duration <= 0.0:
		return
	var eff_val: float = value
	if status_id == &"slow" and eff_val <= 0.0:
		eff_val = 0.45
	elif (status_id == &"burn" or status_id == &"poison") and eff_val <= 0.0:
		eff_val = 5.0
	var existing: Dictionary = _status_effects.get(status_id, {})
	var tick_t: float = float(existing.get("tick_timer", 0.55)) if not existing.is_empty() else 0.55
	_status_effects[status_id] = {
		"remaining": maxf(duration, float(existing.get("remaining", 0.0))),
		"value": maxf(eff_val, float(existing.get("value", 0.0))),
		"tick_timer": tick_t,
	}
	_refresh_status_speed()
	_refresh_status_visuals()
	if is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			match status_id:
				&"burn":
					eb.show_floating_text.emit("BURN!", global_position + Vector2(0.0, -24.0), Color(1.0, 0.52, 0.18))
				&"poison":
					eb.show_floating_text.emit("POISON!", global_position + Vector2(0.0, -24.0), Color(0.38, 0.96, 0.46))
				&"slow":
					eb.show_floating_text.emit("SLOW!", global_position + Vector2(0.0, -24.0), Color(0.46, 0.88, 1.0))


func has_status_effect(status_id: StringName) -> bool:
	return _status_effects.has(status_id)


func get_active_status_effects() -> Dictionary:
	return _status_effects


func _tick_status_effects(delta: float) -> void:
	if _status_effects.is_empty() or is_dead:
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
				if health_component and not is_dead:
					var was_inv: bool = health_component.is_invulnerable
					health_component.is_invulnerable = false
					health_component.take_damage(dot_dmg)
					health_component.is_invulnerable = was_inv
					_spawn_status_tick_feedback(sid, dot_dmg)
		if float(st["remaining"]) <= 0.0:
			expired.append(sid)
	if not expired.is_empty():
		for sid in expired:
			_status_effects.erase(sid)
		_refresh_status_speed()
		_refresh_status_visuals()


func _refresh_status_speed() -> void:
	if _base_move_speed <= 0.0:
		_base_move_speed = maxf(10.0, move_speed)
	var slow_ratio: float = 0.0
	if _status_effects.has(&"slow"):
		slow_ratio = clampf(float(_status_effects[&"slow"].get("value", 0.45)), 0.1, 0.75)
	var eff_spd: float = _base_move_speed * (1.0 - slow_ratio)
	move_speed = eff_spd
	if velocity_component:
		velocity_component.max_speed = eff_spd


func _refresh_status_visuals() -> void:
	if not sprite or parry_stun_timer > 0.0:
		return
	if _status_effects.has(&"slow"):
		sprite.modulate = Color(0.62, 0.88, 1.15, 1.0)
	elif _status_effects.has(&"burn"):
		sprite.modulate = Color(1.18, 0.72, 0.52, 1.0)
	elif _status_effects.has(&"poison"):
		sprite.modulate = Color(0.68, 1.14, 0.68, 1.0)
	else:
		sprite.modulate = Color.WHITE


func _spawn_status_tick_feedback(sid: StringName, dmg: int) -> void:
	if not is_inside_tree():
		return
	var col: Color = Color(1.0, 0.54, 0.20) if sid == &"burn" else Color(0.42, 0.96, 0.48)
	var eb := get_node_or_null("/root/EventBus")
	if eb and eb.has_signal("show_floating_text"):
		eb.show_floating_text.emit("-%d" % dmg, global_position + Vector2(randf_range(-6.0, 6.0), -18.0), col)
	if get_parent():
		var dot := ColorRect.new()
		dot.size = Vector2(3.0, 3.0)
		dot.color = col
		dot.top_level = true
		dot.z_index = 14
		dot.position = global_position + Vector2(randf_range(-5.0, 5.0), -8.0)
		get_parent().add_child(dot)
		var tw := dot.create_tween()
		tw.set_parallel(true)
		tw.tween_property(dot, "position", dot.position + Vector2(0.0, -10.0), 0.26)
		tw.tween_property(dot, "modulate:a", 0.0, 0.28)
		tw.chain().tween_callback(dot.queue_free)


func _on_hit_received(_hitbox: HitboxComponent) -> void:
	if is_dead:
		return
	var pl := find_target_player()
	provoke(pl)
	if is_pack_assist:
		_alert_pack_allies()

	if state_machine:
		var cur_name := state_machine.get_current_state_name()
		if cur_name != &"hurt":
			state_machine.transition_to(&"hurt")


func _on_died() -> void:
	if is_dead:
		return
	is_dead = true
	if _world_hp_bar_root and is_instance_valid(_world_hp_bar_root):
		_world_hp_bar_root.visible = false

	# Disable AI processing
	if state_machine:
		state_machine.set_physics_process(false)
		state_machine.set_process(false)

	# Disable collision physics
	if collision_shape:
		collision_shape.set_deferred("disabled", true)

	# Disable Hitbox & Hurtbox
	if hitbox_component:
		hitbox_component.is_active = false
		hitbox_component.set_deferred("monitoring", false)
		hitbox_component.set_deferred("monitorable", false)

	if hurtbox_component:
		hurtbox_component.set_deferred("monitoring", false)
		hurtbox_component.set_deferred("monitorable", false)

	# Single emission of enemy_defeated
	var pos := global_position
	var inst_id := get_instance_id()
	defeated.emit(enemy_id, pos)
	var event_bus: Node = null
	if is_inside_tree():
		event_bus = get_node_or_null("/root/EventBus")
	if event_bus:
		if event_bus.has_signal("enemy_defeated_at"):
			event_bus.enemy_defeated_at.emit(enemy_id, pos, exp_reward, loot_table, inst_id)
		if event_bus.has_signal("enemy_defeated"):
			event_bus.enemy_defeated.emit(enemy_id)

	# Grant gold reward (respecting Fortune Seeker gold multiplier!) + Vampiric Edge kill lifesteal
	if is_inside_tree():
		var stats: CharacterStats = CharacterStats.get_default()
		if gold_reward > 0:
			var g_mult: float = stats.get_gold_multiplier() if (stats and stats.has_method("get_gold_multiplier")) else 1.0
			var final_gold: int = maxi(1, int(round(float(gold_reward) * g_mult)))
			if stats:
				stats.add_gold(final_gold)
			if event_bus and event_bus.has_signal("show_floating_text"):
				event_bus.show_floating_text.emit("+%d Koin" % final_gold, pos + Vector2(10.0, -24.0), Color(1.0, 0.86, 0.24))
		var pl := find_target_player()
		if pl and pl is Player and pl.has_method("on_enemy_killed_passive"):
			(pl as Player).on_enemy_killed_passive()
		if is_mvp_boss:
			_trigger_mvp_victory_fanfare(pl, pos)

	# Visual death feedback
	if is_inside_tree():
		var tween := create_tween()
		if tween:
			tween.set_parallel(true)
			tween.tween_property(self, "modulate:a", 0.0, 0.3)
			tween.tween_property(self, "scale", Vector2(0.5, 0.5), 0.3)
			tween.chain().tween_callback(queue_free)
		else:
			queue_free()


func _setup_world_hp_bar() -> void:
	if _world_hp_bar_root and is_instance_valid(_world_hp_bar_root):
		return
	_world_hp_bar_root = Control.new()
	_world_hp_bar_root.name = "WorldHPBar"
	_world_hp_bar_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_hp_bar_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world_hp_bar_root.z_index = 14
	_world_hp_bar_root.visible = false

	var border := ColorRect.new()
	border.name = "Border"
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.position = Vector2(-12.0, 0.0)
	border.size = Vector2(_world_hp_bar_width + 2.0, 4.0)
	border.color = Color(0.06, 0.05, 0.09, 0.92)
	_world_hp_bar_root.add_child(border)

	var track := ColorRect.new()
	track.name = "Track"
	track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	track.position = Vector2(-11.0, 1.0)
	track.size = Vector2(_world_hp_bar_width, 2.0)
	track.color = Color(0.20, 0.08, 0.11, 0.96)
	_world_hp_bar_root.add_child(track)

	_world_hp_bar_trail = ColorRect.new()
	_world_hp_bar_trail.name = "HitTrail"
	_world_hp_bar_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_hp_bar_trail.position = Vector2(-11.0, 1.0)
	_world_hp_bar_trail.size = Vector2(_world_hp_bar_width, 2.0)
	_world_hp_bar_trail.color = Color(1.0, 0.84, 0.42, 0.92)
	_world_hp_bar_root.add_child(_world_hp_bar_trail)

	_world_hp_bar_fill = ColorRect.new()
	_world_hp_bar_fill.name = "Fill"
	_world_hp_bar_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_hp_bar_fill.position = Vector2(-11.0, 1.0)
	_world_hp_bar_fill.size = Vector2(_world_hp_bar_width, 2.0)
	_world_hp_bar_fill.color = Color(0.92, 0.22, 0.28, 1.0)
	_world_hp_bar_root.add_child(_world_hp_bar_fill)

	# RO-style Overhead Level & Nameplate (gold crown tag for MVPs!)
	_world_nameplate_label = Label.new()
	_world_nameplate_label.name = "NameplateLabel"
	_world_nameplate_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_world_nameplate_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_world_nameplate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_nameplate_label.position = Vector2(-52.0, -11.0)
	_world_nameplate_label.custom_minimum_size = Vector2(104.0, 10.0)
	var fcmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	if fcmp:
		_world_nameplate_label.add_theme_font_override("font", fcmp)
	_world_nameplate_label.add_theme_font_size_override("font_size", 8)
	_world_nameplate_label.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.10, 1.0))
	_world_nameplate_label.add_theme_constant_override("outline_size", 2)
	if is_mvp_boss:
		_world_nameplate_label.text = "★ MVP %s" % enemy_name
		_world_nameplate_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.24))
		if _world_hp_bar_fill:
			_world_hp_bar_fill.color = Color(1.0, 0.72, 0.16, 1.0)
	else:
		_world_nameplate_label.text = "Lv.%d %s" % [maxi(1, monster_level), enemy_name]
		_world_nameplate_label.add_theme_color_override("font_color", Color(0.96, 0.94, 0.86) if is_aggressive else Color(0.76, 0.96, 0.80))
	_world_hp_bar_root.add_child(_world_nameplate_label)

	add_child(_world_hp_bar_root)
	_position_world_hp_bar()


func _trigger_mvp_victory_fanfare(pl: CharacterBody2D, death_pos: Vector2) -> void:
	if not is_inside_tree():
		return
	var dm := get_node_or_null("/root/DataManager")
	if dm and dm.has_method("record_mvp_defeat"):
		dm.record_mvp_defeat(get_quest_target_id())
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"quest_complete", 0.03)
	var eb := get_node_or_null("/root/EventBus")
	var banner_pos: Vector2 = pl.global_position if (pl and is_instance_valid(pl)) else death_pos
	if eb and eb.has_signal("show_floating_text"):
		eb.show_floating_text.emit("★ MVP! ★ %s Kalah!" % enemy_name, banner_pos + Vector2(0.0, -38.0), Color(1.0, 0.90, 0.24))
	# Iconic RO Golden MVP Crown Halo VFX floating above Player!
	var host: Node = get_parent()
	if not host:
		return
	var fx := Node2D.new()
	fx.name = "MvpCrownFanfare"
	fx.global_position = banner_pos + Vector2(0.0, -24.0)
	fx.z_index = 18
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fx.material = add_mat
	var pillar := ColorRect.new()
	pillar.position = Vector2(-12.0, -90.0)
	pillar.size = Vector2(24.0, 114.0)
	pillar.color = Color(1.0, 0.86, 0.28, 0.52)
	pillar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.add_child(pillar)
	var crown_lbl := Label.new()
	crown_lbl.text = "★ MVP ★"
	crown_lbl.position = Vector2(-34.0, -24.0)
	crown_lbl.custom_minimum_size = Vector2(68.0, 14.0)
	crown_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var fbold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	if fbold:
		crown_lbl.add_theme_font_override("font", fbold)
	crown_lbl.add_theme_font_size_override("font_size", 10)
	crown_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.30))
	crown_lbl.add_theme_color_override("font_outline_color", Color(0.18, 0.08, 0.02))
	crown_lbl.add_theme_constant_override("outline_size", 2)
	fx.add_child(crown_lbl)
	host.add_child(fx)
	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "position:y", fx.position.y - 18.0, 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx, "modulate:a", 0.0, 0.55).set_delay(0.65)
	tw.chain().tween_callback(fx.queue_free)


func _position_world_hp_bar() -> void:
	if not _world_hp_bar_root or not is_instance_valid(_world_hp_bar_root):
		return
	var top_y: float = -16.0
	if sprite and sprite.texture:
		var tex_h: float = float(sprite.texture.get_height()) * absf(sprite.scale.y)
		if sprite.vframes > 1:
			tex_h /= float(sprite.vframes)
		top_y = clampf(sprite.offset.y - tex_h * 0.5 - 6.0, -30.0, -14.0)
	_world_hp_bar_root.position = Vector2(0.0, round(top_y))


func _on_world_hp_changed(cur: int, max_hp: int) -> void:
	if not show_world_hp_bar:
		return
	if not _world_hp_bar_root or not is_instance_valid(_world_hp_bar_root):
		_setup_world_hp_bar()
	if not _world_hp_bar_root:
		return
	if is_dead or cur <= 0 or cur >= max_hp or max_hp <= 0:
		_world_hp_bar_root.visible = false
		return
	_position_world_hp_bar()
	_world_hp_bar_root.visible = true
	var ratio: float = clampf(float(cur) / float(max_hp), 0.0, 1.0)
	var target_w: float = maxf(1.0, round(_world_hp_bar_width * ratio))
	if _world_hp_bar_fill:
		_world_hp_bar_fill.size.x = target_w
	if _world_hp_bar_trail:
		if _world_hp_bar_trail.size.x < target_w:
			_world_hp_bar_trail.size.x = target_w
		elif is_inside_tree():
			if _world_hp_trail_tween and _world_hp_trail_tween.is_valid():
				_world_hp_trail_tween.kill()
			_world_hp_trail_tween = create_tween()
			_world_hp_trail_tween.tween_property(_world_hp_bar_trail, "size:x", target_w, 0.24).set_ease(Tween.EASE_OUT)
		else:
			_world_hp_bar_trail.size.x = target_w


func get_world_hp_bar() -> Control:
	return _world_hp_bar_root
