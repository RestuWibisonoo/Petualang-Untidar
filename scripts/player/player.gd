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
@onready var class_skill_manager: ClassSkillManager = get_node_or_null("ClassSkillManager") as ClassSkillManager

var current_input_direction: Vector2 = Vector2.ZERO
var last_movement_direction: Vector2 = Vector2.DOWN
var touch_input_direction: Vector2 = Vector2.ZERO
var is_input_locked: bool = false
var is_dead: bool = false
var is_sprinting: bool = false
var is_guarding: bool = false
var pet_manager: PetManager = null
var mercenary_manager: MercenaryManager = null
var is_sitting: bool = false
var _last_damage_time_ago: float = 99.0
var _sit_hp_accum: float = 0.0
var _sit_visual_node: Node2D = null
var _base_visuals_y: float = 0.0
var _base_visuals_y_captured: bool = false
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
var skill_slot_3_cooldown_timer: float = 0.0
var skill_slot_4_cooldown_timer: float = 0.0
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
var _riposte_crit_ready: bool = false
var _ambush_timer: float = 0.0
var _aura_root: Node2D = null
var _aura_floor_root: Node2D = null
var _aura_floor_inner: Node2D = null
var _aura_refine_particles: CPUParticles2D = null
var _aura_elapsed: float = 0.0
var _aura_state_cache: Dictionary = {
	"enabled": true,
	"refine_tier": 0,
	"floor_aura_active": false,
	"visible": false,
}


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
	_setup_player_aura_fx()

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
	if _aura_floor_root and is_instance_valid(_aura_floor_root) and _aura_floor_root.visible:
		_aura_elapsed += delta
		if _aura_floor_inner and is_instance_valid(_aura_floor_inner):
			_aura_floor_inner.rotation = fposmod(_aura_elapsed * 1.15, TAU)
		_aura_floor_root.modulate.a = 0.78 + 0.18 * sin(_aura_elapsed * 3.4)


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
	if skill_slot_3_cooldown_timer > 0.0:
		skill_slot_3_cooldown_timer = maxf(0.0, skill_slot_3_cooldown_timer - delta)
	if skill_slot_4_cooldown_timer > 0.0:
		skill_slot_4_cooldown_timer = maxf(0.0, skill_slot_4_cooldown_timer - delta)
	if stamina_boost_timer > 0.0:
		stamina_boost_timer = maxf(0.0, stamina_boost_timer - delta)
	if _ambush_timer > 0.0:
		_ambush_timer = maxf(0.0, _ambush_timer - delta)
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
		stop_sitting()
		is_sprinting = false
		return
	_last_damage_time_ago += delta
	if is_sitting:
		_tick_sitting_regen(delta)
	if character_stats and not is_gameplay_input_blocked():
		character_stats.tick_buffs(delta)
	# CrossCode Hold-to-Auto-Combo: holding Attack ([J] / LMB) smoothly initiates attacks from Idle/Move!
	if not is_action_input_blocked() and Input.is_action_pressed("attack") and state_machine:
		var cur_st: StringName = state_machine.get_current_state_name()
		if cur_st == &"idle" or cur_st == &"move":
			trigger_attack()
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
		for grp in [&"shop_ui", &"full_map_ui", &"customizer_ui", &"forge_ui", &"fast_travel_ui", &"victory_ui", &"bank_storage_ui", &"skill_tree_ui", &"intro_cutscene_ui", &"kafra_ui", &"pet_ui", &"fishing_ui", &"codex_ui", &"bounty_board_ui"]:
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
	stop_sitting()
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
	_last_damage_time_ago = 0.0
	stop_sitting()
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

	if not class_skill_manager and has_node("ClassSkillManager"):
		class_skill_manager = $ClassSkillManager as ClassSkillManager
	if not class_skill_manager:
		class_skill_manager = ClassSkillManager.new()
		class_skill_manager.name = "ClassSkillManager"
		class_skill_manager.character_stats = character_stats
		add_child(class_skill_manager)
	else:
		class_skill_manager.bind_character_stats(character_stats)

	if not pet_manager and has_node("PetManager"):
		pet_manager = $PetManager as PetManager
	if not pet_manager:
		pet_manager = PetManager.new()
		pet_manager.name = "PetManager"
		pet_manager.character_stats = character_stats
		add_child(pet_manager)
	else:
		pet_manager.character_stats = character_stats

	if not mercenary_manager and has_node("MercenaryManager"):
		mercenary_manager = $MercenaryManager as MercenaryManager
	if not mercenary_manager:
		mercenary_manager = MercenaryManager.new()
		mercenary_manager.name = "MercenaryManager"
		mercenary_manager.character_stats = character_stats
		add_child(mercenary_manager)
	else:
		mercenary_manager.character_stats = character_stats

	# Auto-discover Monster Cards into permanent Codex album when acquired or socketed!
	if inventory_manager and not inventory_manager.item_added.is_connected(_on_item_added_codex_track):
		inventory_manager.item_added.connect(_on_item_added_codex_track)
	if equipment_manager and equipment_manager.has_signal("card_changed") and not equipment_manager.card_changed.is_connected(_on_card_socketed_codex_track):
		equipment_manager.card_changed.connect(_on_card_socketed_codex_track)
	_sync_codex_bonuses_to_stats()

	if character_stats:
		if not character_stats.stats_changed.is_connected(_on_character_stats_changed):
			character_stats.stats_changed.connect(_on_character_stats_changed)
		character_stats.sync_with_player(self)

	if health_component and not health_component.health_changed.is_connected(_on_health_component_changed):
		health_component.health_changed.connect(_on_health_component_changed)


func _on_character_stats_changed() -> void:
	if character_stats:
		character_stats.sync_with_player(self)
	refresh_player_aura()


func _setup_player_aura_fx() -> void:
	if _aura_root and is_instance_valid(_aura_root):
		refresh_player_aura()
		return
	_aura_root = Node2D.new()
	_aura_root.name = "PlayerAuraFX"
	_aura_root.position = Vector2(0.0, 4.0)
	add_child(_aura_root)

	# 1. Classic RO Lv.10+ / Active 2/2 Armor Set rotating floor halo (z_index = -1 under feet)
	_aura_floor_root = Node2D.new()
	_aura_floor_root.name = "FloorAura"
	_aura_floor_root.z_index = -1
	_aura_floor_root.scale = Vector2(1.0, 0.56) # Top-down perspective ellipse!
	_aura_floor_root.visible = false
	_aura_root.add_child(_aura_floor_root)

	var disc := Polygon2D.new()
	disc.name = "AuraDisc"
	var disc_pts := PackedVector2Array()
	for i in range(16):
		var ang: float = (float(i) / 16.0) * TAU
		disc_pts.append(Vector2(cos(ang), sin(ang)) * 15.0)
	disc.polygon = disc_pts
	disc.color = Color(0.42, 0.80, 1.0, 0.22)
	_aura_floor_root.add_child(disc)

	var outer_ring := Line2D.new()
	outer_ring.name = "OuterRing"
	outer_ring.width = 1.4
	outer_ring.default_color = Color(1.0, 0.88, 0.36, 0.82)
	outer_ring.closed = true
	for i in range(16):
		var ang: float = (float(i) / 16.0) * TAU
		outer_ring.add_point(Vector2(cos(ang), sin(ang)) * 16.0)
	_aura_floor_root.add_child(outer_ring)

	_aura_floor_inner = Node2D.new()
	_aura_floor_inner.name = "InnerSpin"
	_aura_floor_root.add_child(_aura_floor_inner)

	var star_ring := Line2D.new()
	star_ring.name = "RuneDiamond"
	star_ring.width = 1.2
	star_ring.default_color = Color(0.56, 0.90, 1.0, 0.88)
	star_ring.closed = true
	for i in range(8):
		var ang: float = (float(i) / 8.0) * TAU
		var rad: float = 13.5 if (i % 2 == 0) else 7.5
		star_ring.add_point(Vector2(cos(ang), sin(ang)) * rad)
	_aura_floor_inner.add_child(star_ring)

	# 2. Over-Refine (+5 / +6 / +7) weapon sparkle emitter (lightweight CPUParticles2D)
	_aura_refine_particles = CPUParticles2D.new()
	_aura_refine_particles.name = "RefineSparkles"
	_aura_refine_particles.z_index = 2
	_aura_refine_particles.position = Vector2(0.0, -8.0)
	_aura_refine_particles.emitting = false
	_aura_refine_particles.amount = 10
	_aura_refine_particles.lifetime = 0.85
	_aura_refine_particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_aura_refine_particles.emission_sphere_radius = 11.0
	_aura_refine_particles.direction = Vector2(0.0, -1.0)
	_aura_refine_particles.spread = 50.0
	_aura_refine_particles.gravity = Vector2(0.0, -18.0)
	_aura_refine_particles.initial_velocity_min = 6.0
	_aura_refine_particles.initial_velocity_max = 16.0
	_aura_refine_particles.scale_amount_min = 1.4
	_aura_refine_particles.scale_amount_max = 2.2
	_aura_refine_particles.color = Color(0.36, 0.72, 1.0, 0.92)
	_aura_root.add_child(_aura_refine_particles)

	if equipment_manager:
		if not equipment_manager.equipment_changed.is_connected(_on_equipment_aura_refresh):
			equipment_manager.equipment_changed.connect(_on_equipment_aura_refresh)
		if equipment_manager.has_signal("equipment_upgraded") and not equipment_manager.equipment_upgraded.is_connected(_on_upgrade_aura_refresh):
			equipment_manager.equipment_upgraded.connect(_on_upgrade_aura_refresh)
	if is_inside_tree():
		var dm := get_node_or_null("/root/DataManager")
		if dm and dm.has_signal("aura_setting_changed") and not dm.aura_setting_changed.is_connected(_on_aura_setting_changed):
			dm.aura_setting_changed.connect(_on_aura_setting_changed)
	refresh_player_aura()


func _on_equipment_aura_refresh(_slot: EquipmentData.EquipmentSlot, _item: EquipmentData) -> void:
	refresh_player_aura()


func _on_upgrade_aura_refresh(_item_id: StringName, _new_level: int) -> void:
	refresh_player_aura()


func _on_aura_setting_changed(_enabled: bool) -> void:
	refresh_player_aura()


func refresh_player_aura() -> void:
	var enabled: bool = true
	if is_inside_tree():
		var dm := get_node_or_null("/root/DataManager")
		if dm and "aura_enabled" in dm:
			enabled = bool(dm.aura_enabled)

	var refine_lv: int = 0
	var has_armor_set: bool = false
	if equipment_manager:
		var wep := equipment_manager.get_equipped_item(EquipmentData.EquipmentSlot.WEAPON)
		if wep and wep.item_id != &"":
			refine_lv = equipment_manager.get_item_upgrade_level(wep.item_id)
		has_armor_set = equipment_manager.get_active_armor_set_id() != &""

	var player_lv: int = character_stats.level if character_stats else 1
	var floor_active: bool = enabled and (player_lv >= 10 or has_armor_set)
	var refine_tier: int = refine_lv if (enabled and refine_lv >= 5) else 0

	if _aura_floor_root and is_instance_valid(_aura_floor_root):
		_aura_floor_root.visible = floor_active
	if _aura_refine_particles and is_instance_valid(_aura_refine_particles):
		if refine_tier >= 7:
			_aura_refine_particles.color = Color(1.0, 0.88, 0.30, 0.96)
			_aura_refine_particles.amount = 16
			_aura_refine_particles.emitting = true
		elif refine_tier == 6:
			_aura_refine_particles.color = Color(0.76, 0.46, 1.0, 0.94)
			_aura_refine_particles.amount = 13
			_aura_refine_particles.emitting = true
		elif refine_tier == 5:
			_aura_refine_particles.color = Color(0.36, 0.74, 1.0, 0.92)
			_aura_refine_particles.amount = 10
			_aura_refine_particles.emitting = true
		else:
			_aura_refine_particles.emitting = false

	_aura_state_cache = {
		"enabled": enabled,
		"refine_tier": refine_tier,
		"floor_aura_active": floor_active,
		"visible": floor_active or refine_tier >= 5,
	}


func get_player_aura_state() -> Dictionary:
	return _aura_state_cache.duplicate()


func _on_item_added_codex_track(item_data: ItemData, _qty: int, _slot_idx: int) -> void:
	if item_data and item_data.item_type == ItemData.ItemType.MONSTER_CARD and is_inside_tree():
		var dm := get_node_or_null("/root/DataManager")
		if dm and dm.has_method("discover_card") and dm.discover_card(item_data.item_id):
			_sync_codex_bonuses_to_stats()


func _on_card_socketed_codex_track(_slot: EquipmentData.EquipmentSlot, card_data: ItemData) -> void:
	if card_data and card_data.item_type == ItemData.ItemType.MONSTER_CARD and is_inside_tree():
		var dm := get_node_or_null("/root/DataManager")
		if dm and dm.has_method("discover_card") and dm.discover_card(card_data.item_id):
			_sync_codex_bonuses_to_stats()


func _sync_codex_bonuses_to_stats() -> void:
	if not character_stats or not is_inside_tree():
		return
	var dm := get_node_or_null("/root/DataManager")
	if dm and dm.has_method("get_codex_passive_bonuses"):
		character_stats.set_codex_bonuses(dm.get_codex_passive_bonuses(), true)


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
	return current_stamina >= _get_effective_dash_stamina_cost()


func _get_effective_dash_stamina_cost() -> float:
	var mult: float = 1.0
	if character_stats:
		mult = float(character_stats.get_class_skill_bonuses().get("dash_stamina_mult", 1.0))
	return maxf(6.0, roll_stamina_cost * mult)


func _get_effective_dash_cooldown() -> float:
	var base_cd: float = combat_config.dash_cooldown if combat_config else 0.22
	var mult: float = 1.0
	if character_stats:
		mult = float(character_stats.get_class_skill_bonuses().get("dash_cd_mult", 1.0))
	return maxf(0.10, base_cd * mult)


func arm_ambush_window(duration: float = 2.5) -> void:
	_ambush_timer = maxf(_ambush_timer, duration)


func consume_bonus_crit_chance() -> float:
	var bonus: float = 0.0
	var cs_b: Dictionary = character_stats.get_class_skill_bonuses() if character_stats else {}
	if _riposte_crit_ready:
		_riposte_crit_ready = false
		bonus += float(cs_b.get("parry_crit_bonus", 1.0))
	if _ambush_timer > 0.0:
		var amb: float = float(cs_b.get("ambush_crit_bonus", 0.0))
		if amb > 0.0:
			bonus += amb
			_ambush_timer = 0.0
	return bonus


func on_combat_hit_delivered(_damage: int, is_critical: bool, is_skill_hit: bool) -> void:
	if is_dead or not character_stats:
		return
	var cs_b: Dictionary = character_stats.get_class_skill_bonuses()
	if is_skill_hit:
		var sta_restore: float = float(cs_b.get("arcane_hit_stamina_restore", 0.0))
		if sta_restore > 0.0:
			current_stamina = minf(max_stamina, current_stamina + sta_restore)
			var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
			if eb and eb.has_signal("player_stamina_changed"):
				eb.player_stamina_changed.emit(current_stamina, max_stamina)
	if is_critical:
		var ls: int = int(cs_b.get("lifesteal_on_crit_or_kill", 0))
		if ls > 0:
			heal(ls)


func on_enemy_killed_passive() -> void:
	if is_dead or not character_stats:
		return
	var ls: int = int(character_stats.get_class_skill_bonuses().get("lifesteal_on_crit_or_kill", 0))
	if ls > 0:
		heal(ls)


func get_equipped_weapon_style() -> StringName:
	if equipment_manager and equipment_manager.has_method("get_equipped_weapon_style"):
		return equipment_manager.get_equipped_weapon_style()
	return &"sword"


func get_active_weapon_element() -> StringName:
	if character_stats and character_stats.has_method("get_active_weapon_element"):
		return character_stats.get_active_weapon_element()
	return &"neutral"


func apply_elemental_converter(elem: StringName, duration: float = 90.0) -> bool:
	if is_dead or not character_stats:
		return false
	character_stats.apply_weapon_element(elem, duration)
	var aura_col := Color(1.0, 0.52, 0.22)
	var elem_title: String = "API (FIRE)"
	match elem:
		&"ice":
			aura_col = Color(0.42, 0.88, 1.0)
			elem_title = "ES (FROST)"
		&"holy":
			aura_col = Color(1.0, 0.90, 0.36)
			elem_title = "HOLY"
	_spawn_wing_teleport_vfx(global_position, aura_col)
	if is_inside_tree():
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_sfx_by_id"):
			am.play_sfx_by_id(&"arcane_bolt", 0.06)
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("ENDOW %s (%dd)!" % [elem_title, int(round(duration))], global_position + Vector2(0.0, -26.0), aura_col)
	return true


func fire_staff_basic_bolt(dir: Vector2, bolt_dmg: int, is_crit: bool) -> void:
	var aim_dir: Vector2 = resolve_ranged_aim_direction(dir.normalized(), 22.0, 170.0)
	var endow_elem: StringName = get_active_weapon_element()
	var bolt := ArcaneBoltProjectile.new()
	bolt.name = "StaffMagicBolt"
	bolt.direction = aim_dir
	bolt.caster = self
	bolt.damage = maxi(8, bolt_dmg)
	bolt.speed = 265.0
	bolt.lifetime = 0.62
	bolt.knockback_force = 95.0
	bolt.is_critical = is_crit
	bolt.is_skill_hit = false
	bolt.attack_element = endow_elem
	bolt.hit_label = "MAGIC BOLT"
	if endow_elem == &"fire":
		bolt.projectile_color = Color(1.0, 0.56, 0.24)
		bolt.trail_color_a = Color(1.0, 0.60, 0.24, 0.85)
		bolt.trail_color_b = Color(1.0, 0.28, 0.14, 0.80)
	elif endow_elem == &"ice":
		bolt.projectile_color = Color(0.52, 0.92, 1.0)
		bolt.trail_color_a = Color(0.56, 0.94, 1.0, 0.85)
		bolt.trail_color_b = Color(0.32, 0.64, 1.0, 0.80)
	elif endow_elem == &"holy":
		bolt.projectile_color = Color(1.0, 0.92, 0.42)
		bolt.trail_color_a = Color(1.0, 0.94, 0.56, 0.85)
		bolt.trail_color_b = Color(1.0, 0.78, 0.24, 0.80)
	else:
		bolt.projectile_color = Color(0.68, 0.90, 1.0)
		bolt.trail_color_a = Color(0.52, 0.88, 1.0, 0.85)
		bolt.trail_color_b = Color(0.76, 0.50, 1.0, 0.80)
	bolt.hitbox_radius = 8.0
	bolt.visual_scale = Vector2(0.86, 0.86)
	bolt.global_position = global_position + aim_dir * 8.0 + Vector2(0.0, -2.0)
	var host: Node = get_parent() if get_parent() else self
	host.add_child(bolt, true)
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"arcane_bolt", 0.16)


func fire_bow_arrow(dir: Vector2, arrow_dmg: int, is_crit: bool, piercing: bool = false, angle_offset_deg: float = 0.0) -> ArcaneBoltProjectile:
	var base_aim: Vector2 = resolve_ranged_aim_direction(dir.normalized(), 20.0, 260.0) if is_zero_approx(angle_offset_deg) else dir.normalized().rotated(deg_to_rad(angle_offset_deg))
	var endow_elem: StringName = get_active_weapon_element()
	var arrow := ArcaneBoltProjectile.new()
	arrow.name = "HunterArrow"
	arrow.direction = base_aim
	arrow.caster = self
	arrow.damage = maxi(8, arrow_dmg)
	arrow.speed = 360.0
	arrow.lifetime = 0.78
	arrow.knockback_force = 110.0 if piercing else 85.0
	arrow.is_critical = is_crit
	arrow.is_skill_hit = false
	arrow.piercing = piercing
	arrow.attack_element = endow_elem
	arrow.hit_label = "VOLLEY ARROW" if piercing else "ARROW SHOT"
	arrow.hitbox_radius = 7.0
	arrow.visual_scale = Vector2(1.15, 0.45)
	if endow_elem == &"fire":
		arrow.projectile_color = Color(1.0, 0.58, 0.24)
		arrow.trail_color_a = Color(1.0, 0.64, 0.28, 0.88)
		arrow.trail_color_b = Color(1.0, 0.30, 0.14, 0.76)
	elif endow_elem == &"ice":
		arrow.projectile_color = Color(0.56, 0.94, 1.0)
		arrow.trail_color_a = Color(0.62, 0.96, 1.0, 0.88)
		arrow.trail_color_b = Color(0.32, 0.66, 1.0, 0.76)
	elif endow_elem == &"holy":
		arrow.projectile_color = Color(1.0, 0.94, 0.46)
		arrow.trail_color_a = Color(1.0, 0.96, 0.62, 0.88)
		arrow.trail_color_b = Color(1.0, 0.78, 0.24, 0.76)
	else:
		arrow.projectile_color = Color(1.0, 0.96, 0.74) if not piercing else Color(0.66, 1.0, 0.76)
		arrow.trail_color_a = Color(1.0, 0.92, 0.56, 0.85) if not piercing else Color(0.46, 0.98, 0.66, 0.88)
		arrow.trail_color_b = Color(0.86, 0.94, 1.0, 0.72)
	arrow.global_position = global_position + base_aim * 10.0 + Vector2(0.0, -3.0)
	var host: Node = get_parent() if get_parent() else self
	host.add_child(arrow, true)
	if is_zero_approx(angle_offset_deg):
		var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		if am and am.has_method("play_sfx_by_id"):
			am.play_sfx_by_id(&"sword_swing", 0.22)
	return arrow


func fire_bow_volley(dir: Vector2, arrow_dmg: int, is_crit: bool = true) -> Array[ArcaneBoltProjectile]:
	var center_aim: Vector2 = resolve_ranged_aim_direction(dir.normalized(), 20.0, 260.0)
	var spawned: Array[ArcaneBoltProjectile] = []
	for deg in [-12.0, 0.0, 12.0]:
		var arr := fire_bow_arrow(center_aim, arrow_dmg, is_crit, true, deg)
		if arr:
			spawned.append(arr)
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"arcane_bolt", 0.10)
	return spawned


func trigger_weapon_swap() -> bool:
	if is_dead or is_action_input_blocked() or not equipment_manager:
		return false
	if state_machine:
		var cur := state_machine.get_current_state_name()
		if cur != &"idle" and cur != &"move":
			return false
	if not equipment_manager.swap_active_weapon():
		if is_inside_tree():
			var eb_n := get_node_or_null("/root/EventBus")
			if eb_n and eb_n.has_signal("show_floating_text"):
				eb_n.show_floating_text.emit("Pasang Senjata di Slot 2 [I] untuk tukar [Tab]!", global_position + Vector2(0.0, -22.0), Color(0.86, 0.90, 0.98))
		return false
	stop_sitting()
	var active_w := equipment_manager.get_equipped_item(EquipmentData.EquipmentSlot.WEAPON)
	var style_label: String = String(get_equipped_weapon_style()).capitalize()
	var w_name: String = active_w.item_name if active_w else "Tangan Kosong"
	if is_inside_tree():
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_sfx_by_id"):
			am.play_sfx_by_id(&"equip_item", 0.05)
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("⇄ %s (%s)" % [w_name, style_label], global_position + Vector2(0.0, -24.0), Color(0.56, 0.96, 1.0))
	return true


func can_heavy_attack() -> bool:
	if is_action_input_blocked() or heavy_cooldown_timer > 0.0:
		return false
	var cost: float = combat_config.heavy_stamina_cost if combat_config else 25.0
	return current_stamina >= cost


func get_active_skill_cooldown(slot_index: int) -> float:
	match slot_index:
		1:
			return ranged_cooldown_timer
		2:
			return aoe_cooldown_timer
		3:
			return skill_slot_3_cooldown_timer
		4:
			return skill_slot_4_cooldown_timer
		_:
			return 0.0


func can_ranged_skill() -> bool:
	return can_active_skill_slot(1)


func is_whirlwind_unlocked() -> bool:
	if training_no_gameover:
		return true
	# Investing into Whirlwind / custom Skill Tree skill in Slot 2 [V] unlocks it immediately!
	if class_skill_manager and class_skill_manager.has_any_invested_skill_in_slot_2():
		return true
	if character_stats:
		if character_stats.level >= 2:
			return true
		if character_stats.guild_rank != &"E" and character_stats.guild_rank != &"":
			return true
	return false


func can_whirlwind_skill() -> bool:
	return can_active_skill_slot(2)


func can_active_skill_slot(slot_index: int) -> bool:
	if is_action_input_blocked() or slot_index < 1 or slot_index > 4:
		return false
	if slot_index == 2 and not is_whirlwind_unlocked():
		return false
	if get_active_skill_cooldown(slot_index) > 0.0:
		return false
	var sid: StringName = class_skill_manager.get_equipped_active_skill_id(slot_index) if class_skill_manager else (&"arcane_bolt" if slot_index == 1 else (&"whirlwind_slash" if slot_index == 2 else &""))
	if sid == &"":
		return false
	var skill: SkillData = class_skill_manager.get_skill_data(sid) if class_skill_manager else null
	if not skill:
		return false
	var cost: float = SkillExecutor.get_effective_stamina_cost(self, skill)
	return current_stamina >= cost


func trigger_active_skill_slot(slot_index: int) -> bool:
	if is_action_input_blocked() or not state_machine or slot_index < 1 or slot_index > 4:
		return false
	stop_sitting()
	var cur := state_machine.get_current_state_name()
	if cur != &"idle" and cur != &"move":
		return false
	if slot_index == 2 and not is_whirlwind_unlocked():
		if is_inside_tree():
			var eb_l := get_node_or_null("/root/EventBus")
			if eb_l and eb_l.has_signal("show_floating_text"):
				eb_l.show_floating_text.emit("Skill [V]: Lv.2 / Rank D / Skill Tree [T]", global_position + Vector2(0, -20), Color(1.0, 0.82, 0.44))
		return false
	if get_active_skill_cooldown(slot_index) > 0.0:
		return false
	var sid: StringName = class_skill_manager.get_equipped_active_skill_id(slot_index) if class_skill_manager else (&"arcane_bolt" if slot_index == 1 else (&"whirlwind_slash" if slot_index == 2 else &""))
	if sid == &"":
		return false
	if class_skill_manager and class_skill_manager.get_skill_data(sid) != null:
		var res := SkillExecutor.execute_skill(self, sid, slot_index)
		return bool(res.get("ok", false))
	return false


func trigger_whirlwind_skill() -> bool:
	return trigger_active_skill_slot(2)


func trigger_ranged_skill() -> bool:
	return trigger_active_skill_slot(1)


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


# ==============================================================================
# RAGNAROK ONLINE CLASSIC: SIT-TO-REGEN ([X]), FLY WING & BUTTERFLY WING
# ==============================================================================

const BUTTERFLY_WING_TARGET_SCENE: String = "res://scenes/world/campus_tuguran.tscn"


func toggle_sitting() -> bool:
	if is_sitting:
		stop_sitting()
		return false
	return start_sitting()


func start_sitting() -> bool:
	if is_dead or is_action_input_blocked() or is_sitting:
		return false
	if state_machine and state_machine.get_current_state_name() != &"idle":
		return false
	stop_guard()
	is_sprinting = false
	is_sitting = true
	_sit_hp_accum = 0.0
	if velocity_component:
		velocity_component.stop()
	velocity = Vector2.ZERO
	if modular_visuals:
		if not _base_visuals_y_captured:
			_base_visuals_y = modular_visuals.position.y
			_base_visuals_y_captured = true
		modular_visuals.position.y = _base_visuals_y + 3.0
		modular_visuals.play_animation(&"idle", get_facing_direction_name())
	_ensure_sit_visual(true)
	if is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("Istirahat (HP/STA++)", global_position + Vector2(0.0, -24.0), Color(0.54, 0.96, 0.68))
		var am := get_node_or_null("/root/AudioManager")
		if am and am.has_method("play_sfx_by_id"):
			am.play_sfx_by_id(&"ui_click", 0.08, 0.65)
	return true


func stop_sitting() -> void:
	if not is_sitting:
		return
	is_sitting = false
	_sit_hp_accum = 0.0
	if modular_visuals and _base_visuals_y_captured:
		modular_visuals.position.y = _base_visuals_y
	_ensure_sit_visual(false)


func _ensure_sit_visual(active: bool) -> void:
	if not active:
		if _sit_visual_node and is_instance_valid(_sit_visual_node):
			_sit_visual_node.visible = false
		return
	if not _sit_visual_node or not is_instance_valid(_sit_visual_node):
		_sit_visual_node = Node2D.new()
		_sit_visual_node.name = "SitRestVisual"
		_sit_visual_node.z_index = -1
		var pts := PackedVector2Array()
		for i in range(16):
			var a: float = TAU * float(i) / 16.0
			pts.append(Vector2(cos(a) * 11.0, sin(a) * 5.5 + 7.0))
		var cushion := Polygon2D.new()
		cushion.polygon = pts
		cushion.color = Color(0.42, 0.92, 0.62, 0.30)
		_sit_visual_node.add_child(cushion)
		var ring := Line2D.new()
		ring.points = pts
		ring.closed = true
		ring.width = 1.2
		ring.default_color = Color(0.68, 1.0, 0.78, 0.78)
		_sit_visual_node.add_child(ring)
		add_child(_sit_visual_node)
	_sit_visual_node.visible = true


func _tick_sitting_regen(delta: float) -> void:
	if is_dead or is_gameplay_input_blocked():
		return
	if _last_damage_time_ago < 1.5:
		return
	# Regenerate +7 HP/s & +42 Stamina/s while peacefully seated!
	var cur_hp: int = health_component.current_health if health_component else (character_stats.current_health if character_stats else 0)
	var max_hp: int = health_component.max_health if health_component else (character_stats.max_health if character_stats else 100)
	if cur_hp < max_hp:
		_sit_hp_accum += 7.0 * delta
		if _sit_hp_accum >= 1.0:
			var whole_hp: int = int(floorf(_sit_hp_accum))
			_sit_hp_accum -= float(whole_hp)
			heal(whole_hp)
	if current_stamina < max_stamina:
		current_stamina = minf(max_stamina, current_stamina + 42.0 * delta)
		if is_inside_tree():
			var eb := get_node_or_null("/root/EventBus")
			if eb and eb.has_signal("player_stamina_changed"):
				eb.player_stamina_changed.emit(current_stamina, max_stamina)


func use_quickslot_fly_wing() -> bool:
	if is_dead or is_action_input_blocked() or not inventory_manager:
		return false
	if not inventory_manager.has_item(&"fly_wing", 1):
		var eb_m := get_node_or_null("/root/EventBus") if is_inside_tree() else null
		if eb_m and eb_m.has_signal("show_floating_text"):
			eb_m.show_floating_text.emit("Fly Wing habis!", global_position + Vector2(0.0, -20.0), Color(0.96, 0.72, 0.42))
		return false
	if use_fly_wing():
		inventory_manager.remove_item(&"fly_wing", 1)
		return true
	return false


func use_fly_wing() -> bool:
	if is_dead or not is_inside_tree():
		return false
	stop_sitting()
	var world: Node = _resolve_current_world_node()
	if not world or not world.has_method("get_random_safe_walkable_pos"):
		var eb_no := get_node_or_null("/root/EventBus")
		if eb_no and eb_no.has_signal("show_floating_text"):
			eb_no.show_floating_text.emit("Fly Wing hanya bisa dipakai di Field terbuka!", global_position + Vector2(0.0, -24.0), Color(1.0, 0.78, 0.42))
		return false
	var target_pos: Vector2 = world.get_random_safe_walkable_pos(global_position)
	if not target_pos.is_finite():
		return false
	_spawn_wing_teleport_vfx(global_position, Color(0.84, 0.96, 1.0))
	global_position = target_pos
	velocity = Vector2.ZERO
	if velocity_component:
		velocity_component.stop()
	_spawn_wing_teleport_vfx(target_pos, Color(0.56, 0.90, 1.0))
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"arcane_bolt", 0.14)
	var eb := get_node_or_null("/root/EventBus")
	if eb and eb.has_signal("show_floating_text"):
		eb.show_floating_text.emit("Fly Wing!", target_pos + Vector2(0.0, -24.0), Color(0.68, 0.94, 1.0))
	return true


func use_butterfly_wing(execute_transition: bool = true) -> bool:
	if is_dead or not is_inside_tree():
		return false
	stop_sitting()
	_spawn_wing_teleport_vfx(global_position, Color(0.46, 0.78, 1.0))
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"arcane_bolt", -0.06)
	var eb := get_node_or_null("/root/EventBus")
	if eb and eb.has_signal("show_floating_text"):
		eb.show_floating_text.emit("Butterfly Wing → Kampus!", global_position + Vector2(0.0, -26.0), Color(0.52, 0.88, 1.0))
	if execute_transition:
		var world := _resolve_current_world_node()
		var dm := get_node_or_null("/root/DataManager")
		if dm and dm.has_method("capture_session_from_world") and world is WorldBase:
			dm.capture_session_from_world(world as WorldBase)
		var sm := get_node_or_null("/root/SceneManager")
		if sm and sm.has_method("transition_to_scene"):
			sm.transition_to_scene(BUTTERFLY_WING_TARGET_SCENE, &"default")
	return true


func _resolve_current_world_node() -> Node:
	var n: Node = get_parent()
	while n:
		if n is WorldBase:
			return n
		n = n.get_parent()
	if is_inside_tree() and get_tree().current_scene:
		return get_tree().current_scene
	return null


func _spawn_wing_teleport_vfx(origin: Vector2, col: Color) -> void:
	if not is_inside_tree() or not get_parent():
		return
	var host := get_parent()
	for i in range(8):
		var dot := ColorRect.new()
		dot.size = Vector2(3.0, 3.0)
		dot.color = col
		dot.top_level = true
		dot.z_index = 15
		dot.position = origin + Vector2(0.0, -6.0)
		host.add_child(dot)
		var ang: float = TAU * float(i) / 8.0
		var tw := dot.create_tween()
		tw.set_parallel(true)
		tw.tween_property(dot, "position", origin + Vector2(cos(ang) * 18.0, sin(ang) * 14.0 - 16.0), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(dot, "modulate:a", 0.0, 0.34)
		tw.chain().tween_callback(dot.queue_free)


static func rotate_input_by_camera_yaw(raw_dir: Vector2, camera_yaw: float) -> Vector2:
	if raw_dir.length_squared() <= 0.0001 or absf(camera_yaw) < 0.0001:
		return raw_dir
	return raw_dir.rotated(-camera_yaw)


func get_movement_input() -> Vector2:
	if is_gameplay_input_blocked():
		return Vector2.ZERO

	# 1. Keyboard / Gamepad input (automatically deadzoned and normalized by Godot)
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	# 2. Virtual touchscreen joystick input fallback
	if dir == Vector2.ZERO and touch_input_direction != Vector2.ZERO:
		dir = touch_input_direction.normalized()

	if dir != Vector2.ZERO:
		var stage := World25DStage.get_active()
		if stage:
			dir = rotate_input_by_camera_yaw(dir, stage.get_camera_yaw())

	return dir


func get_mouse_aim_direction(fallback_dir: Vector2 = Vector2.DOWN) -> Vector2:
	var stage := World25DStage.get_active()
	if stage and stage.has_valid_mouse_aim():
		var target_2d: Vector2 = stage.get_mouse_aim_world_2d()
		var diff: Vector2 = target_2d - global_position
		if diff.length_squared() > 16.0:
			return diff.normalized()
	return fallback_dir.normalized() if fallback_dir.length_squared() > 0.001 else Vector2.DOWN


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
	stop_sitting()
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
		# Riposte Mastery passive: arm guaranteed Crit on next attack + heal HP!
		if character_stats:
			var cs_b: Dictionary = character_stats.get_class_skill_bonuses()
			if float(cs_b.get("parry_crit_bonus", 0.0)) > 0.0:
				_riposte_crit_ready = true
			var p_heal: int = int(cs_b.get("parry_heal", 0))
			if p_heal > 0:
				heal(p_heal)
		perfect_parry_landed.emit(attacker)
		return {"handled": true}

	# 2. STANDARD GUARD BLOCK (~70% damage reduction + Iron Guard passive bonuses!)
	var cs_guard: Dictionary = character_stats.get_class_skill_bonuses() if character_stats else {}
	var block_cost: float = (combat_config.guard_block_stamina_cost if combat_config else 12.0) * float(cs_guard.get("guard_stamina_mult", 1.0))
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

	var dmg_red: float = clampf((combat_config.guard_damage_reduction if combat_config else 0.70) + float(cs_guard.get("guard_damage_reduction_bonus", 0.0)), 0.1, 0.90)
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
	stop_sitting()
	var cur := state_machine.get_current_state_name()
	var can_cancel_atk: bool = (cur == &"attack") and (combat_config == null or combat_config.dash_cancel_from_attack_enabled)
	if cur == &"idle" or cur == &"move" or cur == &"hurt" or can_cancel_atk:
		if cur == &"attack":
			var atk_st := state_machine.get_node_or_null("Attack") as PlayerAttackState
			if atk_st and not atk_st.can_dash_cancel():
				return false
		if consume_stamina(_get_effective_dash_stamina_cost()):
			stop_guard()
			is_sprinting = false
			dash_cooldown_timer = _get_effective_dash_cooldown()
			arm_ambush_window(2.5)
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
	stop_sitting()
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
	var stage := World25DStage.get_active()
	if stage and stage.is_rmb_orbit_dragging():
		return false
	if is_action_input_blocked() or heavy_cooldown_timer > 0.0 or not state_machine:
		return false
	stop_sitting()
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
