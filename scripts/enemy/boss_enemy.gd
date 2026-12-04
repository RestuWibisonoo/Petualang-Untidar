class_name BossEnemy
extends BaseEnemy

## BossEnemy.gd
## Two-phase boss encounter entity for Petualang Untidar.
## Extends BaseEnemy, adding an Enrage mechanic when health drops <= 50%
## with a distinct Phase 2 attack pattern (Enrage Lunge + 360° Radial Slam).
## Emits enraged, phase_changed, attack_pattern_started, and slam_shockwave_triggered signals.

enum AttackPattern {
	SINGLE_STRIKE = 0,
	ENRAGE_LUNGE_SLAM = 1
}

signal phase_changed(new_phase: int)
signal enraged()
signal attack_pattern_started(pattern: int)
signal slam_shockwave_triggered(origin: Vector2, radius: float)

@export var phase_2_health_threshold: float = 0.5
@export var phase_2_speed: float = 75.0
@export var phase_2_damage: int = 30
@export var phase_2_attack_cooldown: float = 0.7
@export var phase_2_modulate: Color = Color(1.3, 0.45, 0.45, 1.0)
@export var phase_2_lunge_speed: float = 190.0
@export var phase_2_slam_radius: float = 28.0
@export var phase_2_slam_damage: int = 35
@export var phase_2_slam_knockback: float = 200.0

var current_phase: int = 1
var is_enraged: bool = false
var active_attack_pattern: AttackPattern = AttackPattern.SINGLE_STRIKE
var last_executed_pattern: AttackPattern = AttackPattern.SINGLE_STRIKE


func _init() -> void:
	enemy_id = &"boss_gorgon"
	enemy_name = "Gorgon Penjaga Labirin"
	max_health = 200
	defense = 4
	move_speed = 50.0
	aggro_radius = 200.0
	deaggro_radius = 320.0
	attack_range = 36.0
	attack_cooldown = 1.2
	base_damage = 20
	knockback_force = 140.0
	exp_reward = 500


func _setup_components() -> void:
	super._setup_components()

	# Ensure Boss uses BossAttackState even when instantiated programmatically without .tscn
	if state_machine:
		var existing_attack := state_machine.get_node_or_null("Attack")
		if existing_attack and not (existing_attack is BossAttackState):
			state_machine.remove_child(existing_attack)
			existing_attack.free()
			var boss_attack := BossAttackState.new()
			boss_attack.name = "Attack"
			state_machine.add_child(boss_attack)
			if state_machine.has_method("_register_states"):
				state_machine._register_states()


func _ready() -> void:
	super._ready()

	# Ensure state machine Attack state map points to BossAttackState
	if state_machine and state_machine.has_node("Attack"):
		var atk_node := state_machine.get_node("Attack")
		if atk_node is BossAttackState:
			state_machine.states[&"attack"] = atk_node

	# Connect to health_changed to detect enrage threshold
	if health_component and not health_component.health_changed.is_connected(_on_boss_health_changed):
		health_component.health_changed.connect(_on_boss_health_changed)

	# Connect Phase 2 slam shockwave signal to procedural ring VFX
	if not slam_shockwave_triggered.is_connected(_on_slam_shockwave_triggered):
		slam_shockwave_triggered.connect(_on_slam_shockwave_triggered)

	# Verify if already below threshold (e.g., if spawned with reduced health)
	if health_component and health_component.get_health_ratio() <= phase_2_health_threshold:
		trigger_enrage()


func get_preferred_attack_pattern() -> AttackPattern:
	if current_phase >= 2 or is_enraged:
		return AttackPattern.ENRAGE_LUNGE_SLAM
	return AttackPattern.SINGLE_STRIKE


func _on_boss_health_changed(cur_hp: int, max_hp: int) -> void:
	if is_dead or is_enraged or max_hp <= 0:
		return

	var ratio: float = float(cur_hp) / float(max_hp)
	if ratio <= phase_2_health_threshold:
		trigger_enrage()


func trigger_enrage() -> void:
	if is_enraged:
		return

	is_enraged = true
	current_phase = 2
	active_attack_pattern = AttackPattern.ENRAGE_LUNGE_SLAM

	# Stat boosts
	move_speed = phase_2_speed
	if velocity_component:
		velocity_component.max_speed = phase_2_speed

	base_damage = phase_2_damage
	if hitbox_component:
		hitbox_component.damage = phase_2_damage

	attack_cooldown = phase_2_attack_cooldown

	# Visual enrage feedback
	if sprite:
		if is_inside_tree():
			var tween: Tween = create_tween()
			if tween:
				tween.tween_property(sprite, "modulate", phase_2_modulate, 0.3)
			else:
				sprite.modulate = phase_2_modulate
		else:
			sprite.modulate = phase_2_modulate
	else:
		modulate = phase_2_modulate

	enraged.emit()
	phase_changed.emit(current_phase)


func _on_slam_shockwave_triggered(origin: Vector2, radius: float) -> void:
	if not is_inside_tree() or not get_parent():
		return
	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"boss_slam", 0.06)
	var ring := ShockwaveRingVFX.new()
	ring.target_radius = radius
	ring.global_position = origin
	get_parent().add_child(ring)


func _on_died() -> void:
	if not is_dead and is_inside_tree():
		var data_mgr := get_node_or_null("/root/DataManager")
		if data_mgr and data_mgr.has_method("mark_boss_defeated"):
			data_mgr.mark_boss_defeated(enemy_id)
	super._on_died()
