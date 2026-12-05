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

var _telegraph_poly: Polygon2D = null
var _telegraph_border: Line2D = null
var _telegraph_warning: Label = null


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
	gold_reward = 150
	show_world_hp_bar = false
	patrol_enabled = false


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

	if sprite:
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_setup_telegraph_visuals()

	# Verify if already below threshold (e.g., if spawned with reduced health)
	if health_component and health_component.get_health_ratio() <= phase_2_health_threshold:
		trigger_enrage()


func _setup_telegraph_visuals() -> void:
	if _telegraph_poly and is_instance_valid(_telegraph_poly):
		return
	# Mounted at child indices 0..1 with z_index = 0 so danger zones always draw ABOVE GroundLayer and BELOW Boss sprite!
	_telegraph_poly = Polygon2D.new()
	_telegraph_poly.name = "BossTelegraphFill"
	_telegraph_poly.z_index = 0
	_telegraph_poly.visible = false
	add_child(_telegraph_poly)
	move_child(_telegraph_poly, 0)

	_telegraph_border = Line2D.new()
	_telegraph_border.name = "BossTelegraphBorder"
	_telegraph_border.z_index = 0
	_telegraph_border.width = 1.5
	_telegraph_border.closed = true
	_telegraph_border.visible = false
	add_child(_telegraph_border)
	move_child(_telegraph_border, 1)

	_telegraph_warning = Label.new()
	_telegraph_warning.name = "BossWarningLabel"
	_telegraph_warning.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_telegraph_warning.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_telegraph_warning.position = Vector2(-46.0, -34.0)
	_telegraph_warning.custom_minimum_size = Vector2(92.0, 0.0)
	_telegraph_warning.z_index = 12
	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	if font_bold:
		_telegraph_warning.add_theme_font_override("font", font_bold)
	_telegraph_warning.add_theme_font_size_override("font_size", 8)
	_telegraph_warning.add_theme_color_override("font_color", Color(1.0, 0.88, 0.28, 1.0))
	_telegraph_warning.add_theme_color_override("font_outline_color", Color(0.18, 0.04, 0.06, 1.0))
	_telegraph_warning.add_theme_constant_override("outline_size", 2)
	_telegraph_warning.visible = false
	add_child(_telegraph_warning)


func show_line_telegraph(dir: Vector2, length: float, half_width: float, warning_text: String, progress: float, enraged_tint: bool = false) -> void:
	if not _telegraph_poly or not _telegraph_border:
		_setup_telegraph_visuals()
	var n_dir: Vector2 = dir.normalized() if dir.length_squared() > 0.001 else Vector2.DOWN
	var perp: Vector2 = Vector2(-n_dir.y, n_dir.x) * half_width
	var p0: Vector2 = -perp + n_dir * 4.0
	var p1: Vector2 = perp + n_dir * 4.0
	var p2: Vector2 = perp + n_dir * length
	var p3: Vector2 = -perp + n_dir * length
	var pts := PackedVector2Array([p0, p1, p2, p3])
	var pulse: float = 0.28 + clampf(progress, 0.0, 1.0) * 0.34
	_telegraph_poly.polygon = pts
	_telegraph_poly.color = Color(1.0, 0.16, 0.12, pulse) if enraged_tint else Color(1.0, 0.32, 0.14, pulse)
	_telegraph_poly.visible = true
	_telegraph_border.points = pts
	_telegraph_border.default_color = Color(1.0, 0.78, 0.28, 0.96) if enraged_tint else Color(1.0, 0.45, 0.22, 0.92)
	_telegraph_border.visible = true
	if _telegraph_warning:
		_telegraph_warning.text = warning_text
		_telegraph_warning.add_theme_color_override("font_color", Color(1.0, 0.42, 0.26) if enraged_tint else Color(1.0, 0.88, 0.30))
		_telegraph_warning.visible = not warning_text.is_empty()


func show_circle_telegraph(radius: float, warning_text: String, progress: float) -> void:
	if not _telegraph_poly or not _telegraph_border:
		_setup_telegraph_visuals()
	var segs: int = 24
	var pts := PackedVector2Array()
	pts.resize(segs)
	for i in range(segs):
		var ang: float = TAU * float(i) / float(segs)
		pts[i] = Vector2(cos(ang), sin(ang)) * radius
	var pulse: float = 0.26 + clampf(progress, 0.0, 1.0) * 0.38
	_telegraph_poly.polygon = pts
	_telegraph_poly.color = Color(1.0, 0.18, 0.14, pulse)
	_telegraph_poly.visible = true
	_telegraph_border.points = pts
	_telegraph_border.default_color = Color(1.0, 0.82, 0.26, 0.98)
	_telegraph_border.visible = true
	if _telegraph_warning:
		_telegraph_warning.text = warning_text
		_telegraph_warning.add_theme_color_override("font_color", Color(1.0, 0.38, 0.24))
		_telegraph_warning.visible = not warning_text.is_empty()


func hide_telegraph() -> void:
	if _telegraph_poly:
		_telegraph_poly.visible = false
	if _telegraph_border:
		_telegraph_border.visible = false
	if _telegraph_warning:
		_telegraph_warning.visible = false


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

	# Visual & tactile enrage feedback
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

	if is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("GORGON MENGAMUK! (PHASE 2)", global_position + Vector2(0, -30), Color(1.0, 0.38, 0.22))
		var pl := find_target_player() as Player
		if pl and pl.has_method("apply_camera_shake"):
			pl.apply_camera_shake(4.5, 0.28)

	enraged.emit()
	phase_changed.emit(current_phase)


func _on_slam_shockwave_triggered(origin: Vector2, radius: float) -> void:
	if not is_inside_tree() or not get_parent():
		return
	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"boss_slam", 0.06)
	var pl := find_target_player() as Player
	if pl and pl.has_method("apply_camera_shake"):
		pl.apply_camera_shake(5.5, 0.24)
	var ring := ShockwaveRingVFX.new()
	ring.target_radius = radius
	ring.global_position = origin
	get_parent().add_child(ring)


func apply_parry_stun(duration: float = 0.95) -> void:
	hide_telegraph()
	super.apply_parry_stun(minf(duration, 0.78))


func _on_parry_stun_ended() -> void:
	super._on_parry_stun_ended()
	if sprite and is_enraged:
		sprite.modulate = phase_2_modulate


func _on_died() -> void:
	hide_telegraph()
	if not is_dead and is_inside_tree():
		var data_mgr := get_node_or_null("/root/DataManager")
		if data_mgr and data_mgr.has_method("mark_boss_defeated"):
			data_mgr.mark_boss_defeated(enemy_id)
		if data_mgr and data_mgr.has_method("resolve_item_resource"):
			var core_res: ItemData = data_mgr.resolve_item_resource(&"crystal_core")
			var pl := find_target_player() as Player
			var inv: InventoryManager = pl.inventory_manager if (pl and pl.inventory_manager) else InventoryManager.get_default()
			if core_res and inv:
				inv.add_item(core_res, 3)
	super._on_died()
