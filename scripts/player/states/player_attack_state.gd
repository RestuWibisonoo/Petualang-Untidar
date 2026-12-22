class_name PlayerAttackState
extends State

## PlayerAttackState.gd
## Manages 8-directional player melee combat with:
## - 3-stage flowing combo chain (Quick Slash -> Cross Slash -> Finisher Cleave)
## - Heavy Cleave whirlwind attack (L / Right-Click, consumes Stamina)
## - Early input buffering & responsive dash-cancel window
## - Hitstop, pixel-crisp screen shake, forward micro-lunge, and staged slash VFX
## All values synchronize cleanly with Player.combat_config while preserving legacy export defaults.

@export var startup_duration: float = 0.08
@export var active_duration: float = 0.12
@export var recovery_duration: float = 0.10
@export var attack_reach: float = 18.0

@export var stage_1_damage: int = 15
@export var stage_1_knockback: float = 120.0

@export var stage_2_damage: int = 25
@export var stage_2_knockback: float = 200.0

@export var stage_3_damage: int = 35
@export var stage_3_knockback: float = 270.0

@export var heavy_damage: int = 38
@export var heavy_knockback: float = 310.0

const MAX_COMBO_STAGE: int = 3

var player: Player
var combo_stage: int = 1
var is_heavy_attack: bool = false
var _attack_elapsed: float = 0.0
var _attack_direction: Vector2 = Vector2.DOWN
var _combo_buffered: bool = false
var _combo_window_open: bool = false
var _slash_spawned: bool = false
var _slash_texture: Texture2D = null
var _default_hitbox_radius: float = 12.0
var _stage_startup: float = 0.08
var _stage_active: float = 0.12
var _stage_recovery: float = 0.10
var _stage_reach: float = 18.0
var _stage_lunge: float = 75.0
var _hit_feedback_triggered: bool = false


func _ready() -> void:
	if owner:
		if not owner.is_node_ready():
			await owner.ready
		player = owner as Player
	elif not player:
		var p := get_parent()
		while p and not (p is Player):
			p = p.get_parent()
		player = p as Player
	_sync_from_config()


func _sync_from_config() -> void:
	if not player or not player.combat_config:
		return
	var cfg := player.combat_config
	stage_1_damage = cfg.stage_1_damage
	stage_1_knockback = cfg.stage_1_knockback
	stage_2_damage = cfg.stage_2_damage
	stage_2_knockback = cfg.stage_2_knockback
	stage_3_damage = cfg.stage_3_damage
	stage_3_knockback = cfg.stage_3_knockback
	heavy_damage = cfg.heavy_damage
	heavy_knockback = cfg.heavy_knockback
	startup_duration = cfg.stage_1_startup
	active_duration = cfg.stage_1_active
	recovery_duration = cfg.stage_1_recovery
	attack_reach = cfg.stage_1_reach


func enter(_msg: Dictionary = {}) -> void:
	if not player:
		return
	_sync_from_config()

	is_heavy_attack = bool(_msg.get("is_heavy", false))
	if is_heavy_attack:
		combo_stage = 1
	elif _msg.has("combo_stage"):
		combo_stage = clampi(int(_msg["combo_stage"]), 1, MAX_COMBO_STAGE)
	else:
		combo_stage = 1

	_attack_elapsed = 0.0
	_combo_buffered = false
	_combo_window_open = false
	_slash_spawned = false
	_hit_feedback_triggered = false

	if not _slash_texture and ResourceLoader.exists("res://assets/effects/slash_arc.png"):
		_slash_texture = load("res://assets/effects/slash_arc.png") as Texture2D

	# 1. Determine attack direction (CrossCode 360-deg mouse aim in 2.5D mode, else 8-way input!)
	var fallback_dir: Vector2 = player.get_movement_input()
	if fallback_dir == Vector2.ZERO:
		fallback_dir = player.current_input_direction if player.current_input_direction != Vector2.ZERO else player.last_movement_direction
	if fallback_dir == Vector2.ZERO:
		fallback_dir = Vector2.DOWN
	_attack_direction = player.get_mouse_aim_direction(fallback_dir)
	player.last_movement_direction = _attack_direction

	# 2. Resolve per-stage timing, reach, damage, knockback, and juice
	var cfg := player.combat_config
	var base_dmg: int = stage_1_damage
	var base_kb: float = stage_1_knockback
	var is_crit: bool = false
	var target_radius: float = _default_hitbox_radius

	if is_heavy_attack:
		base_dmg = heavy_damage
		base_kb = heavy_knockback
		_stage_startup = cfg.heavy_startup if cfg else 0.18
		_stage_active = cfg.heavy_active if cfg else 0.14
		_stage_recovery = cfg.heavy_recovery if cfg else 0.16
		_stage_reach = cfg.heavy_reach if cfg else 14.0
		_stage_lunge = cfg.heavy_lunge_speed if cfg else 115.0
		target_radius = cfg.heavy_hitbox_radius if cfg else 24.0
		is_crit = true
	elif combo_stage == 3:
		base_dmg = stage_3_damage
		base_kb = stage_3_knockback
		_stage_startup = cfg.stage_3_startup if cfg else 0.09
		_stage_active = cfg.stage_3_active if cfg else 0.14
		_stage_recovery = cfg.stage_3_recovery if cfg else 0.15
		_stage_reach = cfg.stage_3_reach if cfg else 22.0
		_stage_lunge = cfg.stage_3_lunge_speed if cfg else 135.0
		target_radius = _default_hitbox_radius + 4.0
		is_crit = cfg.stage_3_is_critical if cfg else true
	elif combo_stage == 2:
		base_dmg = stage_2_damage
		base_kb = stage_2_knockback
		_stage_startup = cfg.stage_2_startup if cfg else 0.07
		_stage_active = cfg.stage_2_active if cfg else 0.12
		_stage_recovery = cfg.stage_2_recovery if cfg else 0.10
		_stage_reach = cfg.stage_2_reach if cfg else 20.0
		_stage_lunge = cfg.stage_2_lunge_speed if cfg else 95.0
		target_radius = _default_hitbox_radius + 2.0
	else:
		base_dmg = stage_1_damage
		base_kb = stage_1_knockback
		_stage_startup = startup_duration
		_stage_active = active_duration
		_stage_recovery = recovery_duration
		_stage_reach = attack_reach
		_stage_lunge = cfg.stage_1_lunge_speed if cfg else 75.0

	# 3. Apply Weapon Style & Class/Skill Tree modifiers (Greatsword cleave, Attack Speed, Crit!)
	var w_style: StringName = player.get_equipped_weapon_style()
	if w_style == &"greatsword":
		_stage_reach += 8.0
		target_radius += 7.0
		base_dmg = int(round(float(base_dmg) * 1.25))
		base_kb *= 1.30
		_stage_startup += 0.03

	var cs_b: Dictionary = player.character_stats.get_class_skill_bonuses() if player.character_stats else {}
	var atk_spd: float = player.character_stats.attack_speed_mult if player.character_stats else 1.0
	var spd_div: float = maxf(0.65, atk_spd)
	_stage_startup = maxf(0.03, _stage_startup / spd_div)
	_stage_active = maxf(0.06, _stage_active / spd_div)
	_stage_recovery = maxf(0.04, _stage_recovery / spd_div)

	if is_heavy_attack:
		base_dmg = int(round(float(base_dmg) * float(cs_b.get("heavy_damage_mult", 1.0))))
		target_radius += float(cs_b.get("heavy_radius_bonus", 0.0))
	else:
		base_dmg = int(round(float(base_dmg) * float(cs_b.get("combo_damage_mult", 1.0))))

	var bonus_atk: int = 0
	if player.character_stats:
		bonus_atk = player.character_stats.attack - player.character_stats.base_attack
	var final_dmg: int = maxi(1, base_dmg + bonus_atk)

	# Roll Critical Strike for Stage 1/2 (Stage 3 & Heavy already crit; Crit Damage Multiplier scales crits!)
	var crit_chance: float = player.character_stats.crit_chance if player.character_stats else 0.0
	var crit_mult: float = player.character_stats.crit_damage_mult if player.character_stats else 1.5
	var extra_crit: float = player.consume_bonus_crit_chance() if player.has_method("consume_bonus_crit_chance") else 0.0
	var rolled_crit: bool = false
	if not is_crit and (crit_chance + extra_crit) > 0.0:
		if randf() < clampf(crit_chance + extra_crit, 0.0, 1.0):
			is_crit = true
			rolled_crit = true
	if rolled_crit:
		final_dmg = maxi(final_dmg + 2, int(round(float(final_dmg) * crit_mult)))
	elif is_crit and crit_mult > 1.501:
		final_dmg = maxi(final_dmg, int(round(float(final_dmg) * (crit_mult / 1.5))))

	# Configure HitboxComponent & connect hit feedback once
	var hitbox := player.hitbox_component
	if hitbox:
		hitbox.damage = final_dmg
		hitbox.knockback_force = base_kb
		hitbox.is_critical = is_crit
		hitbox.attack_element = player.get_active_weapon_element()
		hitbox.hitstop_duration = (cfg.hitstop_heavy_duration if cfg else 0.068) if is_crit else (cfg.hitstop_light_duration if cfg else 0.038)
		hitbox.screen_shake_strength = (cfg.shake_heavy_strength if cfg else 5.2) if is_crit else (cfg.shake_light_strength if cfg else 2.4)
		hitbox.faction = HitboxComponent.Faction.PLAYER
		hitbox.position = _attack_direction * _stage_reach
		_set_hitbox_radius(hitbox, target_radius)
		hitbox.reset_hit_targets()
		hitbox.is_active = false
		if not hitbox.hit_landed.is_connected(_on_hitbox_landed):
			hitbox.hit_landed.connect(_on_hitbox_landed)

	# 4. Play animation & brief golden windup charge glint on Heavy Attack
	if player.modular_visuals:
		var dir_name: StringName = player.get_facing_direction_name()
		player.modular_visuals.play_animation(&"attack", dir_name)
		if is_heavy_attack:
			player.modular_visuals.modulate = Color(1.35, 1.18, 0.72, 1.0)
			if is_inside_tree():
				var tw := create_tween()
				tw.tween_property(player.modular_visuals, "modulate", Color.WHITE, _stage_startup)


func physics_update(delta: float) -> void:
	if not player or player.is_dead:
		return

	_attack_elapsed += delta

	# Open early combo buffer slightly into startup so early clicks feel snappy!
	var early_delay: float = player.combat_config.early_combo_buffer_delay if player.combat_config else 0.03
	if not is_heavy_attack and combo_stage < MAX_COMBO_STAGE and _attack_elapsed >= early_delay:
		_combo_window_open = true

	# Natural deceleration during swing
	if player.velocity_component:
		player.velocity_component.decelerate(delta)
		player.velocity_component.apply_to_body(player, delta)

	# Responsive combat input checks (strictly gated against dialogue/pause lock)
	if not player.is_action_input_blocked():
		if can_dash_cancel() and Input.is_action_just_pressed("dodge"):
			if player.trigger_dodge():
				return
		if not is_heavy_attack and (Input.is_action_just_pressed("attack") or (_combo_window_open and Input.is_action_pressed("attack"))):
			buffer_combo_input()

	var hitbox := player.hitbox_component
	var total_duration: float = _stage_startup + _stage_active + _stage_recovery

	# Phase 1: Startup / Wind-up
	if _attack_elapsed < _stage_startup:
		if hitbox and hitbox.is_active:
			hitbox.is_active = false

	# Phase 2: Active Hit Window
	elif _attack_elapsed < (_stage_startup + _stage_active):
		var w_style: StringName = player.get_equipped_weapon_style()
		var is_staff_ranged: bool = (not is_heavy_attack and w_style == &"staff")
		var is_bow_ranged: bool = (w_style == &"bow")
		var is_ranged_attack: bool = is_staff_ranged or is_bow_ranged
		if hitbox and not hitbox.is_active and not is_ranged_attack:
			hitbox.is_active = true
			# Crisp forward micro-lunge momentum on blade release!
			if player.velocity_component and _stage_lunge > 0.0:
				player.velocity_component.velocity = _attack_direction * _stage_lunge
		if not _slash_spawned:
			_slash_spawned = true
			if is_bow_ranged:
				var bow_dmg: int = player.hitbox_component.damage if player.hitbox_component else stage_1_damage
				var bow_crit: bool = player.hitbox_component.is_critical if player.hitbox_component else false
				if is_heavy_attack:
					player.fire_bow_volley(_attack_direction, int(round(float(bow_dmg) * 0.72)), true)
				else:
					player.fire_bow_arrow(_attack_direction, bow_dmg, bow_crit, false)
				if player.velocity_component and _stage_lunge > 0.0:
					player.velocity_component.velocity = -_attack_direction * (_stage_lunge * 0.22)
				_spawn_staff_cast_vfx()
			elif is_staff_ranged:
				var staff_dmg: int = player.hitbox_component.damage if player.hitbox_component else stage_1_damage
				var staff_crit: bool = player.hitbox_component.is_critical if player.hitbox_component else false
				player.fire_staff_basic_bolt(_attack_direction, staff_dmg, staff_crit)
				if player.velocity_component and _stage_lunge > 0.0:
					player.velocity_component.velocity = _attack_direction * (_stage_lunge * 0.25)
				_spawn_staff_cast_vfx()
			else:
				_spawn_slash_vfx()
				var stage_3d := World25DStage.get_active()
				if stage_3d:
					var scol: Color = Color(1.0, 0.84, 0.30, 0.92) if (is_heavy_attack or combo_stage == 3) else Color(0.86, 0.96, 1.0, 0.88)
					stage_3d.spawn_slash_arc_3d(player.global_position, _attack_direction, _stage_reach + 6.0, scol)
					stage_3d.trigger_player_squash(1.20, 0.84)
				var audio_mgr := player.get_node_or_null("/root/AudioManager") if player.is_inside_tree() else null
				if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
					var pitch_jitter: float = 0.04 if is_heavy_attack else (0.08 + combo_stage * 0.03)
					audio_mgr.play_sfx_by_id(&"sword_swing", pitch_jitter)

	# Phase 3: Recovery
	elif _attack_elapsed < total_duration:
		if hitbox and hitbox.is_active:
			hitbox.is_active = false

	# Attack Finished -> chain combo or return cleanly to Move / Idle
	else:
		if hitbox and hitbox.is_active:
			hitbox.is_active = false

		if not is_heavy_attack and combo_stage < MAX_COMBO_STAGE and _combo_buffered:
			state_machine.transition_to(&"attack", {"combo_stage": combo_stage + 1, "is_heavy": false})
			return

		combo_stage = 1
		is_heavy_attack = false
		player.current_input_direction = player.get_movement_input()
		if player.current_input_direction != Vector2.ZERO:
			state_machine.transition_to(&"move")
		else:
			state_machine.transition_to(&"idle")


func exit() -> void:
	var hitbox := player.hitbox_component if player else null
	if hitbox:
		hitbox.is_active = false
		hitbox.is_critical = false
		hitbox.attack_element = &"neutral"
		hitbox.reset_hit_targets()
		_set_hitbox_radius(hitbox, _default_hitbox_radius)
		if hitbox.hit_landed.is_connected(_on_hitbox_landed):
			hitbox.hit_landed.disconnect(_on_hitbox_landed)
	if player and player.modular_visuals:
		player.modular_visuals.modulate = Color.WHITE
	_combo_buffered = false
	_combo_window_open = false


func can_dash_cancel() -> bool:
	# Responsive emergency dash-cancel: available after a brief 0.04s commitment
	# so players are never unfairly locked inside slow Stage 3 or Heavy Cleave windups.
	return _attack_elapsed >= 0.04


func buffer_combo_input() -> void:
	if not is_heavy_attack and combo_stage < MAX_COMBO_STAGE:
		_combo_buffered = true


func clear_combo_buffer() -> void:
	_combo_buffered = false
	_combo_window_open = false


func _on_hitbox_landed(_target_hurtbox: Area2D) -> void:
	if not player:
		return
	var stage_lbl: String = "HEAVY CLEAVE!" if is_heavy_attack else ("FINISHER x3!" if combo_stage == 3 else "COMBO x%d" % combo_stage)
	var dmg: int = player.hitbox_component.damage if player.hitbox_component else stage_1_damage
	var is_c: bool = player.hitbox_component.is_critical if player.hitbox_component else false
	player.register_combat_hit(dmg, stage_lbl)
	if player.has_method("on_combat_hit_delivered"):
		player.on_combat_hit_delivered(dmg, is_c, false)
	if not _hit_feedback_triggered:
		_hit_feedback_triggered = true
		var hs_dur: float = player.hitbox_component.hitstop_duration if player.hitbox_component else 0.038
		var shake_str: float = player.hitbox_component.screen_shake_strength if player.hitbox_component else 2.4
		var shake_dur: float = player.combat_config.shake_duration if player.combat_config else 0.16
		player.trigger_hitstop(hs_dur)
		player.apply_camera_shake(shake_str, shake_dur)


func _set_hitbox_radius(hitbox: HitboxComponent, radius: float) -> void:
	for ch in hitbox.get_children():
		if ch is CollisionShape2D and (ch as CollisionShape2D).shape is CircleShape2D:
			((ch as CollisionShape2D).shape as CircleShape2D).radius = radius
			break


func _spawn_slash_vfx() -> void:
	if not _slash_texture or not player or not player.is_inside_tree():
		return
	var host := player.get_parent()
	if not host:
		return

	var is_gs: bool = player.get_equipped_weapon_style() == &"greatsword"
	if is_heavy_attack:
		# Dramatic twin opposing golden whirlwind arcs for Heavy Cleave!
		var h_sc: Vector2 = Vector2(2.05, 2.05) if is_gs else Vector2(1.55, 1.55)
		var h_col: Color = Color(1.0, 0.56, 0.28, 1.0) if is_gs else Color(1.0, 0.88, 0.38, 1.0)
		for i in range(2):
			var angle_offset: float = 0.0 if i == 0 else PI
			_spawn_single_arc(
				host,
				player.global_position + Vector2(0, -4),
				_attack_direction.angle() + angle_offset,
				i == 1,
				h_sc,
				h_col,
				_stage_active + 0.08
			)
		return

	var scale_vec := Vector2.ONE
	var tint := Color.WHITE
	if combo_stage == 2:
		scale_vec = Vector2(1.22, 1.22)
		tint = Color(0.92, 0.96, 1.0, 1.0)
	elif combo_stage == 3:
		scale_vec = Vector2(1.48, 1.48)
		tint = Color(1.0, 0.86, 0.36, 1.0)
	if is_gs:
		scale_vec *= 1.35
		tint = Color(1.0, 0.66, 0.34, 1.0) if combo_stage == 3 else Color(1.0, 0.82, 0.52, 1.0)

	_spawn_single_arc(
		host,
		player.global_position + _attack_direction * (_stage_reach * 0.82) + Vector2(0, -4),
		_attack_direction.angle(),
		combo_stage == 2,
		scale_vec,
		tint,
		_stage_active + 0.05
	)


func _spawn_single_arc(host: Node, world_pos: Vector2, rot: float, flip_v: bool, sc: Vector2, tint: Color, dur: float) -> void:
	var fx := Sprite2D.new()
	fx.texture = _slash_texture
	fx.hframes = 4
	fx.frame = 0
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.global_position = world_pos
	fx.rotation = rot
	fx.flip_v = flip_v
	fx.scale = sc
	fx.modulate = tint
	fx.z_index = 10
	host.add_child(fx)

	var tw := fx.create_tween()
	tw.tween_property(fx, "frame", 3, maxf(0.08, dur * 0.72))
	tw.parallel().tween_property(fx, "modulate:a", 0.0, maxf(0.11, dur))
	tw.tween_callback(fx.queue_free)


func _spawn_staff_cast_vfx() -> void:
	if not player or not player.is_inside_tree():
		return
	var host := player.get_parent()
	if not host:
		return
	var ring := Line2D.new()
	ring.global_position = player.global_position + _attack_direction * 10.0 + Vector2(0.0, -3.0)
	ring.z_index = 10
	ring.width = 1.8
	ring.closed = true
	ring.default_color = Color(0.56, 0.90, 1.0, 0.92) if combo_stage < 3 else Color(0.84, 0.56, 1.0, 0.96)
	var pts := PackedVector2Array()
	var r: float = 7.0 if combo_stage < 3 else 10.0
	for i in range(10):
		var a: float = TAU * float(i) / 10.0
		pts.append(Vector2(cos(a), sin(a)) * r)
	ring.points = pts
	ring.scale = Vector2(0.35, 0.35)
	host.add_child(ring)
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(1.25, 1.25), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 0.16)
	tw.chain().tween_callback(ring.queue_free)
