class_name Player
extends CharacterBody2D

## Player.gd
## Central controller for the Player entity.
## Integrates 8-direction movement, Sprint, Guard & Perfect Parry, FSM, VelocityComponent,
## ModularVisuals, Camera2D, and Combat components.

signal perfect_parry_landed(attacker: Node)
signal guard_blocked(reduced_damage: int)
signal ranged_skill_cast(projectile: Node2D)
signal whirlwind_cast(origin: Vector2, radius: float, hit_count: int)

@export var combat_config: CombatConfig
@export var walk_speed: float = 120.0
@export var roll_speed: float = 240.0
@export var roll_duration: float = 0.25
@export var defense: int = 0
@export var max_stamina: float = 100.0
@export var stamina_regen_rate: float = 25.0
@export var roll_stamina_cost: float = 20.0
@export var potion_heal_amount: int = 30
@export var training_no_gameover: bool = false

@onready var velocity_component: VelocityComponent = $VelocityComponent
@onready var health_component: HealthComponent = $HealthComponent
@onready var state_machine: StateMachine = $StateMachine
@onready var modular_visuals: ModularVisuals = $ModularVisuals
@onready var camera: Camera2D = $Camera2D
@onready var interaction_component: InteractionComponent = get_node_or_null("InteractionComponent") as InteractionComponent
@onready var hurtbox_component: HurtboxComponent = get_node_or_null("HurtboxComponent") as HurtboxComponent
@onready var hitbox_component: HitboxComponent = get_node_or_null("HitboxComponent") as HitboxComponent
@onready var inventory_manager: InventoryManager = get_node_or_null("InventoryManager") as InventoryManager
@onready var equipment_manager: EquipmentManager = get_node_or_null("EquipmentManager") as EquipmentManager
@onready var character_stats: CharacterStats = get_node_or_null("CharacterStats") as CharacterStats
@onready var quest_manager: QuestManager = get_node_or_null("QuestManager") as QuestManager

var current_input_direction: Vector2 = Vector2.ZERO
var last_movement_direction: Vector2 = Vector2.DOWN
var touch_input_direction: Vector2 = Vector2.ZERO
var is_input_locked: bool = false
var is_dead: bool = false
var is_sprinting: bool = false
var is_guarding: bool = false
var parry_window_timer: float = 0.0
var _touch_guard_held: bool = false
var _guard_pressed_prev: bool = false
var _sprint_dust_timer: float = 0.0
var _footstep_sfx_timer: float = 0.0
var _guard_shield_poly: Polygon2D = null
var _guard_shield_ring: Line2D = null
var current_stamina: float = 100.0
var dash_cooldown_timer: float = 0.0
var heavy_cooldown_timer: float = 0.0
var ranged_cooldown_timer: float = 0.0
var aoe_cooldown_timer: float = 0.0
var stamina_boost_timer: float = 0.0
var combo_hit_count: int = 0
var combo_total_damage: int = 0
var _combo_decay_timer: float = 0.0
var _stamina_regen_delay_timer: float = 0.0
var _shake_strength: float = 0.0
var _shake_duration: float = 0.0
var _shake_elapsed: float = 0.0
var _hitstop_active: bool = false
var _action_suppress_timer: float = 0.0
var _action_suppress_until_physics_frame: int = -1


func _ready() -> void:
	add_to_group(&"player")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING

	if not combat_config and ResourceLoader.exists("res://resources/combat/player_combat_config.tres"):
		combat_config = load("res://resources/combat/player_combat_config.tres") as CombatConfig
	if not combat_config:
		combat_config = CombatConfig.new()
	_apply_combat_config_defaults()

	# Configure player physical body collision: Layer 2 (Player Body), Mask 1 (World) | 16 (Enemy Body) = 17
	collision_layer = 2
	collision_mask = 17

	if velocity_component:
		velocity_component.max_speed = walk_speed

	_setup_combat_nodes()
	_setup_guard_visual()
	_setup_progression_nodes()

	current_stamina = max_stamina
	if health_component and not health_component.died.is_connected(_on_health_died):
		health_component.died.connect(_on_health_died)


func _apply_combat_config_defaults() -> void:
	if not combat_config:
		return
	roll_speed = combat_config.dash_speed
	roll_duration = combat_config.dash_duration
	roll_stamina_cost = combat_config.dash_stamina_cost
	stamina_regen_rate = combat_config.stamina_regen_rate


func _process(delta: float) -> void:
	# Pixel-crisp damped camera screen shake (runs on process for buttery smooth decay)
	if camera and _shake_strength > 0.0:
		_shake_elapsed += delta
		var remaining_ratio: float = clampf(1.0 - (_shake_elapsed / maxf(0.01, _shake_duration)), 0.0, 1.0)
		if remaining_ratio <= 0.0:
			_shake_strength = 0.0
			camera.offset = Vector2.ZERO
		else:
			var cur_mag: float = _shake_strength * remaining_ratio
			camera.offset = Vector2(
				roundf(randf_range(-cur_mag, cur_mag)),
				roundf(randf_range(-cur_mag, cur_mag))
			)


func _physics_process(delta: float) -> void:
	if _action_suppress_timer > 0.0:
		_action_suppress_timer = maxf(0.0, _action_suppress_timer - delta)
	if dash_cooldown_timer > 0.0:
		dash_cooldown_timer = maxf(0.0, dash_cooldown_timer - delta)
	if heavy_cooldown_timer > 0.0:
		heavy_cooldown_timer = maxf(0.0, heavy_cooldown_timer - delta)
	if ranged_cooldown_timer > 0.0:
		ranged_cooldown_timer = maxf(0.0, ranged_cooldown_timer - delta)
	if aoe_cooldown_timer > 0.0:
		aoe_cooldown_timer = maxf(0.0, aoe_cooldown_timer - delta)
	if stamina_boost_timer > 0.0:
		stamina_boost_timer = maxf(0.0, stamina_boost_timer - delta)
	if parry_window_timer > 0.0:
		parry_window_timer = maxf(0.0, parry_window_timer - delta)
	if _stamina_regen_delay_timer > 0.0:
		_stamina_regen_delay_timer = maxf(0.0, _stamina_regen_delay_timer - delta)
	if combo_hit_count > 0:
		_combo_decay_timer -= delta
		if _combo_decay_timer <= 0.0:
			reset_combo_counter()
	if is_dead:
		stop_guard()
		is_sprinting = false
		return
	if character_stats and not is_gameplay_input_blocked():
		character_stats.tick_buffs(delta)
	_update_guard_visual()
	var is_rolling: bool = state_machine != null and state_machine.get_current_state_name() == &"roll"
	if not is_rolling and not is_sprinting and not is_guarding and _stamina_regen_delay_timer <= 0.0 and current_stamina < max_stamina:
		var regen_mult: float = 2.0 if stamina_boost_timer > 0.0 else 1.0
		if character_stats:
			regen_mult *= character_stats.get_stamina_regen_multiplier()
		current_stamina = minf(max_stamina, current_stamina + stamina_regen_rate * regen_mult * delta)
		var event_bus := get_node_or_null("/root/EventBus")
		if event_bus and event_bus.has_signal("player_stamina_changed"):
			event_bus.player_stamina_changed.emit(current_stamina, max_stamina)


func is_gameplay_input_blocked() -> bool:
	if is_dead or is_input_locked:
		return true
	if DialogueUI.instance != null and is_instance_valid(DialogueUI.instance) and DialogueUI.instance.is_active():
		return true
	if InventoryUI.is_any_open() or QuestUI.is_any_open():
		return true
	if is_inside_tree():
		for grp in [&"shop_ui", &"full_map_ui", &"customizer_ui", &"forge_ui", &"fast_travel_ui", &"victory_ui", &"bank_storage_ui"]:
			var modal_nodes := get_tree().get_nodes_in_group(grp)
			for mn in modal_nodes:
				if mn is CanvasLayer and (mn as CanvasLayer).visible:
					return true
	if is_inside_tree():
		var gm := get_node_or_null("/root/GameManager")
		if gm and "current_state" in gm:
			var st: int = int(gm.current_state)
			# Block during MAIN_MENU(1), PAUSED(3), DIALOGUE(4), GAME_OVER(5)
			if st == 1 or st == 3 or st == 4 or st == 5:
				return true
	return false


func is_action_input_blocked() -> bool:
	if is_gameplay_input_blocked():
		return true
	if _action_suppress_timer > 0.0:
		return true
	if _action_suppress_until_physics_frame >= 0 and Engine.get_physics_frames() <= _action_suppress_until_physics_frame:
		return true
	return false


func lock_gameplay_input(stop_immediately: bool = true) -> void:
	is_input_locked = true
	is_sprinting = false
	stop_guard()
	current_input_direction = Vector2.ZERO
	touch_input_direction = Vector2.ZERO
	if stop_immediately:
		velocity = Vector2.ZERO
		if velocity_component:
			velocity_component.stop()
		if hitbox_component:
			hitbox_component.is_active = false
			hitbox_component.reset_hit_targets()
		if state_machine:
			var atk := state_machine.get_node_or_null("Attack") as PlayerAttackState
			if atk:
				atk.clear_combo_buffer()
			var cur := state_machine.get_current_state_name()
			if cur == &"move" or cur == &"attack" or cur == &"roll":
				state_machine.transition_to(&"idle")


func unlock_gameplay_input(grace_seconds: float = 0.14) -> void:
	is_input_locked = false
	_action_suppress_timer = maxf(_action_suppress_timer, grace_seconds)
	_action_suppress_until_physics_frame = Engine.get_physics_frames() + 2


func _setup_combat_nodes() -> void:
	# Fallback Hurtbox setup: Layer 3 (Player Hurtbox: 4), Mask 7 (Enemy Hitbox: 64)
	if not hurtbox_component and has_node("HurtboxComponent"):
		hurtbox_component = $HurtboxComponent as HurtboxComponent

	if not hurtbox_component:
		hurtbox_component = HurtboxComponent.new()
		hurtbox_component.name = "HurtboxComponent"
		hurtbox_component.collision_layer = 4
		hurtbox_component.collision_mask = 64
		hurtbox_component.faction = HurtboxComponent.Faction.PLAYER
		hurtbox_component.health_component = health_component
		hurtbox_component.velocity_component = velocity_component
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 8.0
		shape.shape = circle
		shape.position = Vector2(0, 4)
		hurtbox_component.add_child(shape)
		add_child(hurtbox_component)

	# Fallback Hitbox setup: Layer 4 (Player Hitbox: 8), Mask 6 (Enemy Hurtbox: 32)
	if not hitbox_component and has_node("HitboxComponent"):
		hitbox_component = $HitboxComponent as HitboxComponent

	if not hitbox_component:
		hitbox_component = HitboxComponent.new()
		hitbox_component.name = "HitboxComponent"
		hitbox_component.collision_layer = 8
		hitbox_component.collision_mask = 32
		hitbox_component.faction = HitboxComponent.Faction.PLAYER
		hitbox_component.damage = 15
		hitbox_component.is_active = false
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 12.0
		shape.shape = circle
		hitbox_component.add_child(shape)
		add_child(hitbox_component)

	# Fallback Attack State in StateMachine if missing
	if state_machine and not state_machine.has_node("Attack"):
		var attack_state := PlayerAttackState.new()
		attack_state.name = "Attack"
		state_machine.add_child(attack_state)

	# Fallback Hurt State in StateMachine if missing
	if state_machine and not state_machine.has_node("Hurt"):
		var hurt_state := PlayerHurtState.new()
		hurt_state.name = "Hurt"
		state_machine.add_child(hurt_state)

	# Fallback Dead State in StateMachine if missing
	if state_machine and not state_machine.has_node("Dead"):
		var dead_state := PlayerDeadState.new()
		dead_state.name = "Dead"
		state_machine.add_child(dead_state)
		if state_machine.has_method("register_state"):
			state_machine.register_state(&"dead", dead_state)
		elif "states" in state_machine:
			state_machine.states[&"dead"] = dead_state

	if hurtbox_component:
		hurtbox_component.min_damage_floor = 1
		if combat_config:
			hurtbox_component.invulnerability_duration = combat_config.hurt_iframe_duration
			hurtbox_component.flash_duration = combat_config.hit_flash_duration

	if hurtbox_component and not hurtbox_component.hit_received.is_connected(_on_hurtbox_hit_received):
		hurtbox_component.hit_received.connect(_on_hurtbox_hit_received)


func _on_hurtbox_hit_received(_hitbox: HitboxComponent) -> void:
	var shake_mag: float = combat_config.shake_player_hurt_strength if combat_config else 4.5
	var shake_dur: float = combat_config.shake_duration if combat_config else 0.16
	apply_camera_shake(shake_mag, shake_dur)
	trigger_hitstop(combat_config.hitstop_light_duration if combat_config else 0.035)
	reset_combo_counter()
	if state_machine and not is_dead:
		var cur := state_machine.get_current_state_name()
		if cur != &"roll" and cur != &"hurt" and cur != &"dead":
			state_machine.transition_to(&"hurt")


func _setup_progression_nodes() -> void:
	if not inventory_manager and has_node("InventoryManager"):
		inventory_manager = $InventoryManager as InventoryManager
	if not inventory_manager:
		inventory_manager = InventoryManager.new()
		inventory_manager.name = "InventoryManager"
		add_child(inventory_manager)

	if not character_stats and has_node("CharacterStats"):
		character_stats = $CharacterStats as CharacterStats
	if not character_stats:
		character_stats = CharacterStats.new()
		character_stats.name = "CharacterStats"
		add_child(character_stats)

	if not equipment_manager and has_node("EquipmentManager"):
		equipment_manager = $EquipmentManager as EquipmentManager
	if not equipment_manager:
		equipment_manager = EquipmentManager.new()
		equipment_manager.name = "EquipmentManager"
		equipment_manager.inventory_manager = inventory_manager
		equipment_manager.character_stats = character_stats
		equipment_manager.modular_visuals = modular_visuals
		add_child(equipment_manager)
	else:
		equipment_manager.inventory_manager = inventory_manager
		equipment_manager.character_stats = character_stats
		equipment_manager.modular_visuals = modular_visuals

	if not quest_manager:
		var existing_qm := QuestManager.get_instance()
		if existing_qm:
			quest_manager = existing_qm
		elif has_node("QuestManager"):
			quest_manager = $QuestManager as QuestManager
		else:
			quest_manager = QuestManager.new()
			quest_manager.name = "QuestManager"
			add_child(quest_manager)

	if character_stats:
		if not character_stats.stats_changed.is_connected(_on_character_stats_changed):
			character_stats.stats_changed.connect(_on_character_stats_changed)
		character_stats.sync_with_player(self)

	if health_component and not health_component.health_changed.is_connected(_on_health_component_changed):
		health_component.health_changed.connect(_on_health_component_changed)


func _on_character_stats_changed() -> void:
	if character_stats:
		character_stats.sync_with_player(self)


func _on_health_component_changed(current: int, max_val: int) -> void:
	if character_stats:
		character_stats.set_health_from_component(current, max_val)


func _on_health_died() -> void:
	if is_dead:
		return
	is_dead = true
	is_input_locked = true
	velocity = Vector2.ZERO
	if velocity_component:
		velocity_component.stop()
	if hitbox_component:
		hitbox_component.is_active = false
		hitbox_component.reset_hit_targets()
	reset_combo_counter()
	if state_machine and state_machine.has_node("Dead"):
		state_machine.transition_to(&"dead")

	var event_bus := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if training_no_gameover:
		if event_bus and event_bus.has_signal("show_floating_text"):
			event_bus.show_floating_text.emit("KO! Auto-Recover...", global_position + Vector2(0, -22), Color(1.0, 0.85, 0.3))
		if is_inside_tree():
			var tw := create_tween()
			tw.tween_interval(0.75)
			tw.tween_callback(revive_full)
		return

	if event_bus and event_bus.has_signal("player_died"):
		event_bus.player_died.emit()

	var gm := get_node_or_null("/root/GameManager") if is_inside_tree() else null
	if gm and gm.has_method("change_state"):
		gm.change_state(5) # GameState.GAME_OVER


func revive_full(reset_pos: Vector2 = Vector2.INF) -> void:
	is_dead = false
	is_input_locked = false
	dash_cooldown_timer = 0.0
	heavy_cooldown_timer = 0.0
	ranged_cooldown_timer = 0.0
	aoe_cooldown_timer = 0.0
	_stamina_regen_delay_timer = 0.0
	if reset_pos.is_finite():
		global_position = reset_pos
	if velocity_component:
		velocity_component.stop()
	if health_component:
		health_component.is_invulnerable = false
		health_component.current_health = health_component.max_health
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)
	current_stamina = max_stamina
	var event_bus := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if event_bus and event_bus.has_signal("player_stamina_changed"):
		event_bus.player_stamina_changed.emit(current_stamina, max_stamina)
	if hurtbox_component:
		hurtbox_component.is_invulnerable = false
		hurtbox_component.set_deferred("monitoring", true)
		hurtbox_component.set_deferred("monitorable", true)
	if state_machine:
		state_machine.transition_to(&"idle")


func consume_stamina(amount: float) -> bool:
	if amount <= 0.0:
		return true
	if current_stamina < amount:
		return false
	current_stamina = maxf(0.0, current_stamina - amount)
	_stamina_regen_delay_timer = combat_config.stamina_regen_delay if combat_config else 0.25
	var event_bus := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if event_bus and event_bus.has_signal("player_stamina_changed"):
		event_bus.player_stamina_changed.emit(current_stamina, max_stamina)
	return true


func register_combat_hit(damage_amount: int, stage_label: String = "") -> void:
	combo_hit_count += 1
	combo_total_damage += maxi(0, damage_amount)
	_combo_decay_timer = combat_config.combo_counter_decay_seconds if combat_config else 2.6
	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb and eb.has_signal("combat_combo_updated"):
		eb.combat_combo_updated.emit(combo_hit_count, combo_total_damage, stage_label)


func reset_combo_counter() -> void:
	if combo_hit_count == 0 and combo_total_damage == 0:
		return
	combo_hit_count = 0
	combo_total_damage = 0
	_combo_decay_timer = 0.0
	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb and eb.has_signal("combat_combo_updated"):
		eb.combat_combo_updated.emit(0, 0, "")


func apply_camera_shake(strength: float, duration: float = 0.15) -> void:
	if strength <= 0.0:
		return
	_shake_strength = maxf(_shake_strength, strength)
	_shake_duration = maxf(0.05, duration)
	_shake_elapsed = 0.0


func trigger_hitstop(duration: float) -> void:
	if duration <= 0.0 or _hitstop_active or not is_inside_tree():
		return
	# Preserve deterministic fast physics ticks in headless automated tests while delivering
	# crisp real-time hitstop freeze in live gameplay windows!
	if DisplayServer.get_name() == "headless":
		return
	_hitstop_active = true
	Engine.time_scale = 0.06
	var timer := get_tree().create_timer(duration, true, false, true)
	timer.timeout.connect(func() -> void:
		Engine.time_scale = 1.0
		_hitstop_active = false
	)


func can_dodge() -> bool:
	if is_action_input_blocked() or dash_cooldown_timer > 0.0:
		return false
	return current_stamina >= roll_stamina_cost


func can_heavy_attack() -> bool:
	if is_action_input_blocked() or heavy_cooldown_timer > 0.0:
		return false
	var cost: float = combat_config.heavy_stamina_cost if combat_config else 25.0
	return current_stamina >= cost


func can_ranged_skill() -> bool:
	if is_action_input_blocked() or ranged_cooldown_timer > 0.0:
		return false
	var cost: float = combat_config.ranged_stamina_cost if combat_config else 18.0
	return current_stamina >= cost


func is_whirlwind_unlocked() -> bool:
	if training_no_gameover:
		return true
	if character_stats:
		if character_stats.level >= 2:
			return true
		if character_stats.guild_rank != &"E" and character_stats.guild_rank != &"":
			return true
	return false


func can_whirlwind_skill() -> bool:
	if is_action_input_blocked() or not is_whirlwind_unlocked() or aoe_cooldown_timer > 0.0:
		return false
	var cost: float = combat_config.aoe_stamina_cost if combat_config else 28.0
	return current_stamina >= cost


func trigger_whirlwind_skill() -> bool:
	if is_action_input_blocked() or not state_machine:
		return false
	var cur := state_machine.get_current_state_name()
	if cur != &"idle" and cur != &"move":
		return false
	if not is_whirlwind_unlocked():
		if is_inside_tree():
			var eb_l := get_node_or_null("/root/EventBus")
			if eb_l and eb_l.has_signal("show_floating_text"):
				eb_l.show_floating_text.emit("Whirlwind: Lv.2 / Rank D", global_position + Vector2(0, -20), Color(1.0, 0.82, 0.44))
		return false
	if aoe_cooldown_timer > 0.0:
		return false

	var cost: float = combat_config.aoe_stamina_cost if combat_config else 28.0
	if not consume_stamina(cost):
		if is_inside_tree():
			var eb_s := get_node_or_null("/root/EventBus")
			if eb_s and eb_s.has_signal("show_floating_text"):
				eb_s.show_floating_text.emit("STA kurang!", global_position + Vector2(0, -18), Color(0.68, 0.88, 1.0))
		return false

	stop_guard()
	is_sprinting = false
	aoe_cooldown_timer = combat_config.aoe_cooldown if combat_config else 3.2

	var radius: float = combat_config.aoe_radius if combat_config else 54.0
	var kb_force: float = combat_config.aoe_knockback if combat_config else 240.0
	var atk_val: int = character_stats.attack if character_stats else (combat_config.aoe_base_damage_fallback if combat_config else 24)
	var mult: float = combat_config.aoe_damage_multiplier if combat_config else 1.45
	var dmg: int = maxi(14, int(round(float(atk_val) * mult)))

	# 360-degree radial damage sweep against all enemies, training dummies, breakables, and crystal switches
	var hit_count: int = 0
	if is_inside_tree():
		var whirl_hb := HitboxComponent.new()
		whirl_hb.name = "WhirlwindPulseHitbox"
		whirl_hb.faction = HitboxComponent.Faction.PLAYER
		whirl_hb.damage = dmg
		whirl_hb.knockback_force = kb_force
		whirl_hb.is_critical = true
		whirl_hb.is_active = true
		add_child(whirl_hb)
		whirl_hb.global_position = global_position

		var tree := get_tree()
		var visited: Dictionary = {}
		for grp in [&"enemy", &"training_dummy", &"breakable_prop", &"dungeon_switch"]:
			for node in tree.get_nodes_in_group(grp):
				if not (node is Node2D) or not is_instance_valid(node):
					continue
				var nid: int = node.get_instance_id()
				if visited.has(nid):
					continue
				visited[nid] = true
				var dist: float = global_position.distance_to((node as Node2D).global_position)
				if dist > radius + 10.0:
					continue
				if node is DungeonSwitch:
					var sw := node as DungeonSwitch
					if not sw.is_activated:
						sw.activate()
						hit_count += 1
					continue
				if node is BaseEnemy and (node as BaseEnemy).is_dead:
					continue
				var hb_target: HurtboxComponent = node.get_node_or_null("HurtboxComponent") as HurtboxComponent
				if not hb_target and "hurtbox_component" in node:
					hb_target = node.hurtbox_component as HurtboxComponent
				if hb_target and is_instance_valid(hb_target):
					hb_target.receive_hit(whirl_hb)
					hit_count += 1

		whirl_hb.is_active = false
		whirl_hb.queue_free()

	_spawn_whirlwind_vfx(radius)
	if modular_visuals:
		modular_visuals.play_animation(&"attack", get_facing_direction_name())

	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"whirlwind", 0.06)

	apply_camera_shake(4.4 if hit_count > 0 else 2.6, 0.18)
	if hit_count > 0:
		trigger_hitstop(combat_config.hitstop_light_duration if combat_config else 0.042)
		register_combat_hit(dmg * hit_count, "WHIRLWIND!")

	whirlwind_cast.emit(global_position, radius, hit_count)
	return true


func _spawn_whirlwind_vfx(radius: float) -> void:
	if not is_inside_tree() or not get_parent():
		return
	var host := get_parent()
	var fx_root := Node2D.new()
	fx_root.name = "WhirlwindSlashVFX"
	fx_root.global_position = global_position + Vector2(0.0, -2.0)
	fx_root.z_index = 12
	host.add_child(fx_root)

	# Translucent azure-gold shock fill disk
	var segs: int = 24
	var disk_pts := PackedVector2Array()
	disk_pts.resize(segs)
	for i in range(segs):
		var a: float = TAU * float(i) / float(segs)
		disk_pts[i] = Vector2(cos(a), sin(a) * 0.84) * radius

	var fill := Polygon2D.new()
	fill.polygon = disk_pts
	fill.color = Color(0.32, 0.84, 1.0, 0.24)
	fx_root.add_child(fill)

	# Dual bright spinning crescent blade arcs (Cyan + Gold!)
	var arc_a := Line2D.new()
	arc_a.width = 3.2
	arc_a.default_color = Color(0.46, 0.94, 1.0, 0.96)
	var pts_a := PackedVector2Array()
	for i in range(13):
		var a: float = float(i) * (PI * 0.82 / 12.0)
		pts_a.append(Vector2(cos(a), sin(a) * 0.84) * (radius * 0.92))
	arc_a.points = pts_a
	fx_root.add_child(arc_a)

	var arc_b := Line2D.new()
	arc_b.width = 3.0
	arc_b.default_color = Color(1.0, 0.86, 0.34, 0.96)
	var pts_b := PackedVector2Array()
	for i in range(13):
		var a: float = PI + float(i) * (PI * 0.82 / 12.0)
		pts_b.append(Vector2(cos(a), sin(a) * 0.84) * (radius * 0.86))
	arc_b.points = pts_b
	fx_root.add_child(arc_b)

	# Outer crisp gold ring outline
	var ring := Line2D.new()
	ring.points = disk_pts
	ring.closed = true
	ring.width = 1.6
	ring.default_color = Color(1.0, 0.94, 0.56, 0.88)
	fx_root.add_child(ring)

	fx_root.scale = Vector2(0.35, 0.35)
	var tw := fx_root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx_root, "scale", Vector2(1.06, 1.06), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx_root, "rotation", TAU * 1.15, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx_root, "modulate:a", 0.0, 0.30).set_delay(0.06)
	tw.chain().tween_callback(fx_root.queue_free)


func trigger_ranged_skill() -> bool:
	if is_action_input_blocked() or ranged_cooldown_timer > 0.0 or not state_machine:
		return false
	var cur := state_machine.get_current_state_name()
	if cur != &"idle" and cur != &"move":
		return false
	var cost: float = combat_config.ranged_stamina_cost if combat_config else 18.0
	if not consume_stamina(cost):
		if is_inside_tree():
			var eb := get_node_or_null("/root/EventBus")
			if eb and eb.has_signal("show_floating_text"):
				eb.show_floating_text.emit("STA kurang!", global_position + Vector2(0, -18), Color(0.68, 0.88, 1.0))
		return false

	stop_guard()
	is_sprinting = false
	ranged_cooldown_timer = combat_config.ranged_cooldown if combat_config else 1.1

	var cast_dir: Vector2 = current_input_direction if current_input_direction.length_squared() > 0.01 else last_movement_direction
	if cast_dir.length_squared() <= 0.001:
		cast_dir = Vector2.DOWN
	cast_dir = resolve_ranged_aim_direction(cast_dir.normalized())
	last_movement_direction = cast_dir

	var atk_val: int = character_stats.attack if character_stats else (combat_config.ranged_base_damage_fallback if combat_config else 18)
	var mult: float = combat_config.ranged_damage_multiplier if combat_config else 1.2
	var bolt_dmg: int = maxi(8, int(round(float(atk_val) * mult)))

	var bolt := ArcaneBoltProjectile.new()
	bolt.name = "ArcaneBolt"
	bolt.direction = cast_dir
	bolt.caster = self
	bolt.damage = bolt_dmg
	bolt.speed = combat_config.ranged_projectile_speed if combat_config else 240.0
	bolt.lifetime = combat_config.ranged_projectile_lifetime if combat_config else 1.15
	bolt.knockback_force = combat_config.ranged_knockback if combat_config else 130.0
	bolt.global_position = global_position + cast_dir * 12.0 + Vector2(0.0, -2.0)

	var host: Node = get_parent() if get_parent() else self
	host.add_child(bolt)

	apply_camera_shake(1.8, 0.08)
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"arcane_bolt", 0.08)
	ranged_skill_cast.emit(bolt)
	return true


## Subtle ~20-degree forward cone soft-aim assist for Arcane Bolt ([R]):
## Gently snaps cast_dir toward the closest living enemy or unactivated DungeonSwitch
## within the forward cone so ranged combat and crystal switch puzzles feel crisp.
func resolve_ranged_aim_direction(base_dir: Vector2, max_angle_deg: float = 20.0, max_range: float = 240.0) -> Vector2:
	var dir_n: Vector2 = base_dir.normalized() if base_dir.length_squared() > 0.001 else Vector2.DOWN
	if not is_inside_tree():
		return dir_n

	var cos_limit: float = cos(deg_to_rad(max_angle_deg))
	var best_dir: Vector2 = dir_n
	var best_score: float = INF

	var tree := get_tree()
	for grp in [&"enemy", &"dungeon_switch"]:
		for node in tree.get_nodes_in_group(grp):
			if not (node is Node2D) or not is_instance_valid(node):
				continue
			if grp == &"enemy":
				if node is BaseEnemy and (node as BaseEnemy).is_dead:
					continue
			elif grp == &"dungeon_switch":
				if node is DungeonSwitch and (node as DungeonSwitch).is_activated:
					continue
			var target_pos: Vector2 = (node as Node2D).global_position
			var to_t: Vector2 = target_pos - global_position
			var dist: float = to_t.length()
			if dist < 12.0 or dist > max_range:
				continue
			var dir_to: Vector2 = to_t / dist
			var align: float = dir_n.dot(dir_to)
			if align < cos_limit:
				continue
			var score: float = (1.0 - align) * 2.5 + (dist / max_range) * 0.35
			if score < best_score:
				best_score = score
				best_dir = dir_to

	return best_dir


func use_quickslot_potion() -> bool:
	if is_action_input_blocked() or not inventory_manager:
		return false
	if not inventory_manager.has_item(&"health_potion", 1):
		return false
	var cur_hp: int = health_component.current_health if health_component else (character_stats.current_health if character_stats else 0)
	var max_hp: int = health_component.max_health if health_component else (character_stats.max_health if character_stats else 100)
	if cur_hp >= max_hp:
		var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("HP sudah penuh!", global_position + Vector2(0, -18), Color(0.8, 0.9, 1.0))
		return false
	if not inventory_manager.remove_item(&"health_potion", 1):
		return false
	heal(potion_heal_amount)
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"potion_heal", 0.04)
	var event_bus := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if event_bus and event_bus.has_signal("show_floating_text"):
		event_bus.show_floating_text.emit("+%d HP" % potion_heal_amount, global_position + Vector2(0, -18), Color(0.3, 1.0, 0.45))
	return true


func use_quickslot_stamina_tonic() -> bool:
	if is_action_input_blocked() or not inventory_manager:
		return false
	if not inventory_manager.has_item(&"stamina_tonic", 1):
		var eb_m := get_node_or_null("/root/EventBus") if is_inside_tree() else null
		if eb_m and eb_m.has_signal("show_floating_text"):
			eb_m.show_floating_text.emit("Stamina Tonic habis!", global_position + Vector2(0, -18), Color(0.96, 0.72, 0.42))
		return false
	if current_stamina >= max_stamina - 0.5 and stamina_boost_timer > 1.5:
		var eb_f := get_node_or_null("/root/EventBus") if is_inside_tree() else null
		if eb_f and eb_f.has_signal("show_floating_text"):
			eb_f.show_floating_text.emit("Stamina sudah penuh!", global_position + Vector2(0, -18), Color(0.70, 0.94, 1.0))
		return false
	if not inventory_manager.remove_item(&"stamina_tonic", 1):
		return false
	apply_stamina_boost(6.0)
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"potion_heal", 0.14)
	return true


func heal(amount: int) -> void:
	if health_component:
		health_component.heal(amount)
	elif character_stats:
		character_stats.heal(amount)


func apply_stamina_boost(duration: float = 6.0) -> void:
	current_stamina = max_stamina
	stamina_boost_timer = maxf(stamina_boost_timer, duration)
	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb:
		if eb.has_signal("player_stamina_changed"):
			eb.player_stamina_changed.emit(current_stamina, max_stamina)
		if eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("Stamina Penuh + Turbo!", global_position + Vector2(0.0, -22.0), Color(0.36, 1.0, 0.78))


func get_movement_input() -> Vector2:
	if is_gameplay_input_blocked():
		return Vector2.ZERO

	# 1. Keyboard / Gamepad input (automatically deadzoned and normalized by Godot)
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	# 2. Virtual touchscreen joystick input fallback
	if dir == Vector2.ZERO and touch_input_direction != Vector2.ZERO:
		dir = touch_input_direction.normalized()

	return dir


func get_facing_direction_name() -> StringName:
	var dir := last_movement_direction
	if absf(dir.x) > absf(dir.y):
		return &"right" if dir.x > 0.0 else &"left"
	else:
		return &"down" if dir.y >= 0.0 else &"up"


func get_facing_direction_8way() -> StringName:
	var dir := last_movement_direction
	if dir == Vector2.ZERO:
		return &"down"
	var angle := dir.angle()
	var octant := int(round(angle / (PI / 4.0)))
	if octant < 0:
		octant += 8
	octant = octant % 8
	match octant:
		0: return &"right"
		1: return &"down_right"
		2: return &"down"
		3: return &"down_left"
		4: return &"left"
		5: return &"up_left"
		6: return &"up"
		7: return &"up_right"
		_: return &"down"


func set_touch_input(touch_dir: Vector2) -> void:
	touch_input_direction = touch_dir


func set_touch_guard(held: bool) -> void:
	_touch_guard_held = held
	if held:
		if not is_action_input_blocked() and state_machine:
			var cur := state_machine.get_current_state_name()
			if cur == &"idle" or cur == &"move":
				start_guard()
	else:
		stop_guard()


func _setup_guard_visual() -> void:
	if _guard_shield_poly and is_instance_valid(_guard_shield_poly):
		return
	var segs: int = 18
	var pts := PackedVector2Array()
	pts.resize(segs)
	for i in range(segs):
		var ang: float = TAU * float(i) / float(segs)
		pts[i] = Vector2(cos(ang) * 14.0, sin(ang) * 11.0 - 2.0)

	_guard_shield_poly = Polygon2D.new()
	_guard_shield_poly.name = "GuardShieldAura"
	_guard_shield_poly.polygon = pts
	_guard_shield_poly.color = Color(0.32, 0.78, 1.0, 0.24)
	_guard_shield_poly.z_index = 4
	_guard_shield_poly.visible = false
	add_child(_guard_shield_poly)

	_guard_shield_ring = Line2D.new()
	_guard_shield_ring.name = "GuardShieldRing"
	_guard_shield_ring.points = pts
	_guard_shield_ring.closed = true
	_guard_shield_ring.width = 1.6
	_guard_shield_ring.default_color = Color(0.54, 0.92, 1.0, 0.88)
	_guard_shield_ring.z_index = 5
	_guard_shield_ring.visible = false
	add_child(_guard_shield_ring)


func _update_guard_visual() -> void:
	if not _guard_shield_poly or not _guard_shield_ring:
		return
	_guard_shield_poly.visible = is_guarding
	_guard_shield_ring.visible = is_guarding
	if is_guarding:
		if parry_window_timer > 0.0:
			# Gleaming gold aura during active 0.18s Perfect Parry window!
			_guard_shield_poly.color = Color(1.0, 0.88, 0.34, 0.36)
			_guard_shield_ring.default_color = Color(1.0, 0.96, 0.56, 0.98)
			_guard_shield_ring.width = 2.2
		else:
			_guard_shield_poly.color = Color(0.28, 0.74, 1.0, 0.22)
			_guard_shield_ring.default_color = Color(0.52, 0.90, 1.0, 0.85)
			_guard_shield_ring.width = 1.5


func start_guard() -> bool:
	if is_dead or is_action_input_blocked() or current_stamina < 4.0:
		return false
	if not is_guarding:
		is_guarding = true
		is_sprinting = false
		parry_window_timer = combat_config.parry_window_duration if combat_config else 0.18
		_update_guard_visual()
	return true


func stop_guard() -> void:
	if not is_guarding and parry_window_timer <= 0.0:
		return
	is_guarding = false
	parry_window_timer = 0.0
	_update_guard_visual()


func update_guard_input() -> void:
	if is_dead or is_action_input_blocked():
		stop_guard()
		_guard_pressed_prev = false
		return
	var want_guard: bool = _touch_guard_held or (InputMap.has_action("guard") and Input.is_action_pressed("guard"))
	if want_guard:
		if not is_guarding and not _guard_pressed_prev:
			start_guard()
		elif not is_guarding and current_stamina >= 4.0:
			start_guard()
	elif parry_window_timer <= 0.0:
		stop_guard()
	_guard_pressed_prev = want_guard


func try_defend_hit(hitbox: HitboxComponent) -> Dictionary:
	if not is_guarding or is_dead:
		return {"handled": false}

	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null

	# 1. PERFECT PARRY WINDOW (0 damage, stamina refund, golden burst, hitstop, stun attacker!)
	if parry_window_timer > 0.0:
		parry_window_timer = 0.0
		var refund: float = combat_config.parry_stamina_refund if combat_config else 15.0
		current_stamina = minf(max_stamina, current_stamina + refund)
		if eb and eb.has_signal("player_stamina_changed"):
			eb.player_stamina_changed.emit(current_stamina, max_stamina)
		if hurtbox_component:
			hurtbox_component.start_invulnerability(0.28, false)

		trigger_hitstop(combat_config.parry_hitstop_duration if combat_config else 0.075)
		apply_camera_shake(combat_config.parry_shake_strength if combat_config else 4.2, 0.16)
		if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
			audio_mgr.play_sfx_by_id(&"parry_clang", 0.05)
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("PARRY!", global_position + Vector2(0.0, -24.0), Color(1.0, 0.90, 0.26))
		_spawn_guard_spark_vfx(Color(1.0, 0.92, 0.36, 1.0), 10)

		# Stun melee attacker cleanly!
		var attacker: Node = _resolve_hitbox_attacker(hitbox)
		if attacker and attacker.has_method("apply_parry_stun"):
			var stun_dur: float = combat_config.parry_stun_duration if combat_config else 0.95
			attacker.apply_parry_stun(stun_dur)
		var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
		if dm and dm.has_method("record_parry"):
			dm.record_parry()
		perfect_parry_landed.emit(attacker)
		return {"handled": true}

	# 2. STANDARD GUARD BLOCK (~70% damage reduction, stamina cost, reduced knockback, no hurtstun!)
	var block_cost: float = combat_config.guard_block_stamina_cost if combat_config else 12.0
	var guard_broken: bool = false
	if current_stamina >= block_cost:
		consume_stamina(block_cost)
	else:
		current_stamina = 0.0
		_stamina_regen_delay_timer = combat_config.stamina_regen_delay if combat_config else 0.28
		if eb and eb.has_signal("player_stamina_changed"):
			eb.player_stamina_changed.emit(current_stamina, max_stamina)
		guard_broken = true
		stop_guard()

	var dmg_red: float = combat_config.guard_damage_reduction if combat_config else 0.70
	var dmg_mult: float = clampf(1.0 - dmg_red, 0.1, 1.0)
	var kb_mult: float = combat_config.guard_knockback_multiplier if combat_config else 0.35

	apply_camera_shake(2.2, 0.10)
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"door_locked", 0.06)
	_spawn_guard_spark_vfx(Color(0.45, 0.88, 1.0, 1.0), 6)
	if eb and eb.has_signal("show_floating_text"):
		var label_txt: String = "GUARD BREAK!" if guard_broken else "BLOCKED!"
		var label_col: Color = Color(1.0, 0.56, 0.32) if guard_broken else Color(0.52, 0.90, 1.0)
		eb.show_floating_text.emit(label_txt, global_position + Vector2(0.0, -24.0), label_col)

	var est_reduced: int = maxi(1, int(round(float(maxi(1, hitbox.get_damage() - defense)) * dmg_mult)))
	guard_blocked.emit(est_reduced)
	return {
		"handled": false,
		"damage_multiplier": dmg_mult,
		"knockback_multiplier": kb_mult,
		"suppress_hurt": not guard_broken,
	}


func _resolve_hitbox_attacker(hitbox: HitboxComponent) -> Node:
	if not hitbox:
		return null
	if hitbox.owner and hitbox.owner != hitbox:
		return hitbox.owner
	return hitbox.get_parent()


func _spawn_guard_spark_vfx(spark_color: Color, count: int) -> void:
	if not is_inside_tree() or not get_parent():
		return
	var host := get_parent()
	for i in range(count):
		var dot := ColorRect.new()
		dot.size = Vector2(2.0, 2.0)
		dot.color = spark_color
		dot.top_level = true
		dot.z_index = 14
		dot.position = global_position + Vector2(0.0, -4.0)
		host.add_child(dot)
		var ang: float = TAU * float(i) / float(maxi(1, count)) + randf_range(-0.2, 0.2)
		var dist: float = randf_range(12.0, 22.0)
		var tw := dot.create_tween()
		tw.set_parallel(true)
		tw.tween_property(dot, "position", dot.position + Vector2(cos(ang), sin(ang)) * dist, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(dot, "modulate:a", 0.0, 0.20)
		tw.chain().tween_callback(dot.queue_free)


func spawn_sprint_dust(delta: float) -> void:
	_sprint_dust_timer -= delta
	if _sprint_dust_timer > 0.0 or not is_inside_tree() or not get_parent():
		return
	_sprint_dust_timer = 0.14
	var puff := ColorRect.new()
	puff.name = "FootstepDust"
	puff.size = Vector2(3.0, 2.0)
	puff.color = Color(0.88, 0.85, 0.78, 0.68)
	puff.top_level = true
	puff.z_index = 2
	puff.position = global_position + Vector2(randf_range(-4.0, 4.0), 4.0)
	get_parent().add_child(puff)
	var tw := puff.create_tween()
	tw.set_parallel(true)
	tw.tween_property(puff, "position", puff.position + Vector2(0.0, -5.0), 0.22)
	tw.tween_property(puff, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(puff.queue_free)


func tick_footstep_sfx(delta: float, sprinting: bool) -> void:
	_footstep_sfx_timer -= delta
	if _footstep_sfx_timer > 0.0 or not is_inside_tree():
		return
	_footstep_sfx_timer = 0.23 if sprinting else 0.34
	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"footstep", 0.14, 0.50 if sprinting else 0.36)


func spawn_dash_dust_burst(dash_dir: Vector2) -> void:
	if not is_inside_tree() or not get_parent():
		return
	var host := get_parent()
	var back: Vector2 = -dash_dir.normalized() if dash_dir.length_squared() > 0.001 else Vector2.UP
	for i in range(3):
		var puff := ColorRect.new()
		puff.name = "DashDust_%d" % i
		puff.size = Vector2(3.0, 3.0) if i == 1 else Vector2(2.0, 2.0)
		puff.color = Color(0.92, 0.90, 0.82, 0.78)
		puff.top_level = true
		puff.z_index = 2
		puff.position = global_position + Vector2(randf_range(-3.0, 3.0), 4.0)
		host.add_child(puff)
		var spread: Vector2 = back.rotated(deg_to_rad(float(i - 1) * 24.0)) * randf_range(8.0, 14.0)
		var tw := puff.create_tween()
		tw.set_parallel(true)
		tw.tween_property(puff, "position", puff.position + spread + Vector2(0.0, -3.0), 0.24).set_ease(Tween.EASE_OUT)
		tw.tween_property(puff, "modulate:a", 0.0, 0.24)
		tw.chain().tween_callback(puff.queue_free)


func trigger_dodge() -> bool:
	if is_action_input_blocked() or dash_cooldown_timer > 0.0 or not state_machine:
		return false
	var cur := state_machine.get_current_state_name()
	var can_cancel_atk: bool = (cur == &"attack") and (combat_config == null or combat_config.dash_cancel_from_attack_enabled)
	if cur == &"idle" or cur == &"move" or cur == &"hurt" or can_cancel_atk:
		if cur == &"attack":
			var atk_st := state_machine.get_node_or_null("Attack") as PlayerAttackState
			if atk_st and not atk_st.can_dash_cancel():
				return false
		if consume_stamina(roll_stamina_cost):
			stop_guard()
			is_sprinting = false
			dash_cooldown_timer = combat_config.dash_cooldown if combat_config else 0.22
			state_machine.transition_to(&"roll")
			return true
		elif is_inside_tree():
			var eb := get_node_or_null("/root/EventBus")
			if eb and eb.has_signal("show_floating_text"):
				eb.show_floating_text.emit("STA kurang!", global_position + Vector2(0, -18), Color(0.65, 0.85, 1.0))
	return false


func trigger_attack() -> void:
	if is_action_input_blocked() or not state_machine:
		return
	var cur := state_machine.get_current_state_name()
	if cur == &"idle" or cur == &"move":
		stop_guard()
		is_sprinting = false
		state_machine.transition_to(&"attack", {"combo_stage": 1, "is_heavy": false})
	elif cur == &"attack":
		var attack_state := state_machine.get_node_or_null("Attack") as PlayerAttackState
		if attack_state:
			attack_state.buffer_combo_input()
	elif cur == &"roll":
		var roll_state := state_machine.get_node_or_null("Roll") as PlayerRollState
		if roll_state and roll_state.has_method("buffer_post_dash_attack"):
			roll_state.buffer_post_dash_attack()


func trigger_heavy_attack() -> bool:
	if is_action_input_blocked() or heavy_cooldown_timer > 0.0 or not state_machine:
		return false
	var cur := state_machine.get_current_state_name()
	if cur == &"idle" or cur == &"move":
		var cost: float = combat_config.heavy_stamina_cost if combat_config else 25.0
		if consume_stamina(cost):
			stop_guard()
			is_sprinting = false
			heavy_cooldown_timer = combat_config.heavy_cooldown if combat_config else 0.85
			state_machine.transition_to(&"attack", {"combo_stage": 1, "is_heavy": true})
			return true
		elif is_inside_tree():
			var eb := get_node_or_null("/root/EventBus")
			if eb and eb.has_signal("show_floating_text"):
				eb.show_floating_text.emit("STA kurang!", global_position + Vector2(0, -18), Color(1.0, 0.85, 0.45))
	return false


func trigger_interact() -> void:
	if is_action_input_blocked():
		return
	if interaction_component:
		interaction_component.interact_with_current_target()
