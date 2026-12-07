class_name SkillExecutor
extends RefCounted

## SkillExecutor.gd
## Modular combat execution engine for all 13 Active Skills across Novice, Swordsman,
## Assassin, Mage, and Collectible Skill Books (Grimoire Tomes).
## Handles stamina/cooldown scaling, critical strike rolls, passive synergies, status
## effects (burn, poison, slow, stun), crisp pixel-art VFX, and switch/breakable hits.


static func get_effective_stamina_cost(player: Player, skill: SkillData) -> float:
	if not skill:
		return 18.0
	var cost: float = skill.stamina_cost
	if player and player.character_stats:
		var bonuses: Dictionary = player.character_stats.get_class_skill_bonuses()
		cost *= float(bonuses.get("skill_cost_mult", 1.0))
	return maxf(4.0, snappedf(cost, 0.5))


static func get_effective_cooldown(player: Player, skill: SkillData) -> float:
	if not skill:
		return 1.2
	var cd: float = skill.cooldown
	if player and player.character_stats:
		var bonuses: Dictionary = player.character_stats.get_class_skill_bonuses()
		cd *= float(bonuses.get("skill_cd_mult", 1.0))
	return maxf(0.45, snappedf(cd, 0.05))


static func execute_skill(player: Player, skill_id: StringName, slot_index: int = 1) -> Dictionary:
	if not player or not is_instance_valid(player) or player.is_dead:
		return {"ok": false}
	var csm: ClassSkillManager = player.class_skill_manager
	var skill: SkillData = csm.get_skill_data(skill_id) if csm else null
	if not skill:
		return {"ok": false}

	var cost: float = get_effective_stamina_cost(player, skill)
	if not player.consume_stamina(cost):
		_emit_toast(player, "STA kurang!", Color(0.68, 0.88, 1.0))
		return {"ok": false}

	player.stop_guard()
	player.is_sprinting = false
	var cd: float = get_effective_cooldown(player, skill)
	if slot_index == 1:
		player.ranged_cooldown_timer = cd
	else:
		player.aoe_cooldown_timer = cd

	var dir: Vector2 = _resolve_aim_dir(player, skill.range_or_radius)
	player.last_movement_direction = dir

	var bonuses: Dictionary = player.character_stats.get_class_skill_bonuses() if player.character_stats else {}
	var atk_val: int = (player.character_stats.attack if player.character_stats else 15) + int(bonuses.get("skill_power", 0))
	var dmg_mult: float = skill.damage_multiplier * float(bonuses.get("skill_damage_mult", 1.0))
	var aoe_bonus: float = float(bonuses.get("aoe_radius_bonus", 0.0))
	var twin_bonus: int = int(bonuses.get("twin_cast_bonus", 0))

	var roll: Dictionary = _roll_damage(player, atk_val, dmg_mult, skill_id == &"shadow_step")
	var final_dmg: int = int(roll["damage"])
	var is_crit: bool = bool(roll["is_crit"])

	var result: Dictionary = {"ok": true, "skill_id": skill_id, "hits": 0, "projectile": null}
	match skill_id:
		&"arcane_bolt":
			result = _cast_arcane_bolt(player, skill, dir, final_dmg, is_crit, twin_bonus)
		&"whirlwind_slash":
			result = _cast_radial_burst(player, skill, final_dmg, true, skill.range_or_radius + aoe_bonus, Color(0.32, 0.84, 1.0), Color(1.0, 0.86, 0.34), &"whirlwind", "WHIRLWIND!", &"", 0.0, 0.0, 0.0)
			player.whirlwind_cast.emit(player.global_position, skill.range_or_radius + aoe_bonus, int(result.get("hits", 0)))
		&"sword_wave":
			result = _cast_sword_wave(player, skill, dir, final_dmg, is_crit, twin_bonus)
		&"shadow_step":
			result = _cast_shadow_step(player, skill, dir, final_dmg, true)
		&"phantom_flurry":
			result = _cast_phantom_flurry(player, skill, dir, final_dmg, is_crit)
		&"arcane_nova":
			result = _cast_radial_burst(player, skill, final_dmg, is_crit, skill.range_or_radius + aoe_bonus, Color(0.62, 0.42, 1.0), Color(0.46, 0.94, 1.0), &"whirlwind", "ARCANE NOVA!", &"", 0.0, 0.0, 0.0)
			player.whirlwind_cast.emit(player.global_position, skill.range_or_radius + aoe_bonus, int(result.get("hits", 0)))
		&"flame_cleave":
			result = _cast_flame_cleave(player, skill, dir, final_dmg, is_crit, aoe_bonus)
		&"aegis_shockwave":
			result = _cast_radial_burst(player, skill, final_dmg, true, skill.range_or_radius + aoe_bonus, Color(1.0, 0.82, 0.30), Color(1.0, 0.96, 0.66), &"parry_clang", "AEGIS SLAM!", &"", 0.0, 0.0, 1.0)
			player.whirlwind_cast.emit(player.global_position, skill.range_or_radius + aoe_bonus, int(result.get("hits", 0)))
		&"venom_kunai":
			result = _cast_venom_kunai(player, skill, dir, final_dmg, is_crit, twin_bonus)
		&"mirage_strike":
			result = _cast_mirage_strike(player, skill, dir, final_dmg, is_crit)
		&"meteor_flare":
			result = _cast_meteor_flare(player, skill, dir, final_dmg, is_crit, aoe_bonus)
		&"frost_lance":
			result = _cast_frost_lance(player, skill, dir, final_dmg, is_crit, twin_bonus)
		&"second_wind":
			result = _cast_second_wind(player, skill)
		_:
			result = _cast_arcane_bolt(player, skill, dir, final_dmg, is_crit, twin_bonus)

	if player.modular_visuals:
		player.modular_visuals.play_animation(&"attack", player.get_facing_direction_name())
	return result


static func _resolve_aim_dir(player: Player, max_range: float) -> Vector2:
	var dir: Vector2 = player.current_input_direction if player.current_input_direction.length_squared() > 0.01 else player.last_movement_direction
	if dir.length_squared() <= 0.001:
		dir = Vector2.DOWN
	return player.resolve_ranged_aim_direction(dir.normalized(), 24.0, maxf(120.0, max_range))


static func _roll_damage(player: Player, atk_val: int, dmg_mult: float, force_crit: bool = false) -> Dictionary:
	var base_dmg: int = maxi(8, int(round(float(atk_val) * maxf(0.1, dmg_mult))))
	var crit_chance: float = player.character_stats.crit_chance if player.character_stats else 0.05
	var crit_mult: float = player.character_stats.crit_damage_mult if player.character_stats else 1.5
	var bonus_crit: float = player.consume_bonus_crit_chance() if player.has_method("consume_bonus_crit_chance") else 0.0
	var is_crit: bool = force_crit or (randf() < clampf(crit_chance + bonus_crit, 0.0, 1.0))
	if is_crit:
		base_dmg = maxi(base_dmg + 2, int(round(float(base_dmg) * crit_mult)))
	return {"damage": base_dmg, "is_crit": is_crit}


static func _spawn_projectile(
	player: Player,
	dir: Vector2,
	dmg: int,
	speed: float,
	lifetime: float,
	kb: float,
	is_crit: bool,
	hit_label: String,
	proj_col: Color,
	trail_a: Color,
	trail_b: Color,
	vscale: Vector2,
	piercing: bool = false,
	aoe_radius: float = 0.0,
	hb_radius: float = 7.0,
	status_id: StringName = &"",
	status_dur: float = 0.0,
	status_val: float = 0.0
) -> ArcaneBoltProjectile:
	var bolt := ArcaneBoltProjectile.new()
	bolt.name = hit_label.replace(" ", "") + "Proj"
	bolt.direction = dir.normalized()
	bolt.caster = player
	bolt.damage = dmg
	bolt.speed = speed
	bolt.lifetime = lifetime
	bolt.knockback_force = kb
	bolt.is_critical = is_crit
	bolt.hit_label = hit_label
	bolt.projectile_color = proj_col
	bolt.trail_color_a = trail_a
	bolt.trail_color_b = trail_b
	bolt.visual_scale = vscale
	bolt.piercing = piercing
	bolt.aoe_explosion_radius = aoe_radius
	bolt.hitbox_radius = hb_radius
	bolt.status_effect_id = status_id
	bolt.status_duration = status_dur
	bolt.status_value = status_val
	bolt.global_position = player.global_position + dir.normalized() * 12.0 + Vector2(0.0, -2.0)
	var host: Node = player.get_parent() if player.get_parent() else player
	host.add_child(bolt)
	return bolt


# --- 1. ARCANE BOLT ---
static func _cast_arcane_bolt(player: Player, skill: SkillData, dir: Vector2, dmg: int, is_crit: bool, twin_bonus: int) -> Dictionary:
	var bolt := _spawn_projectile(
		player, dir, dmg, 240.0, 1.15, skill.knockback, is_crit, "ARCANE BOLT",
		Color.WHITE, Color(0.46, 0.88, 1.0, 0.85), Color(0.68, 0.44, 1.0, 0.80), Vector2.ONE
	)
	if twin_bonus > 0:
		for ang in [-0.16, 0.16]:
			_spawn_projectile(
				player, dir.rotated(ang), maxi(6, int(round(float(dmg) * 0.65))), 240.0, 1.05, skill.knockback * 0.7,
				is_crit, "TWIN BOLT", Color(0.76, 0.94, 1.0), Color(0.56, 0.90, 1.0, 0.85), Color(0.76, 0.48, 1.0, 0.80), Vector2(0.82, 0.82)
			)
	player.apply_camera_shake(1.8, 0.08)
	_play_sfx(player, &"arcane_bolt", 0.08)
	player.ranged_skill_cast.emit(bolt)
	return {"ok": true, "skill_id": skill.skill_id, "hits": 0, "projectile": bolt}


# --- 2. SWORD WAVE (PIERCING GOLDEN CRESCENT WAVE) ---
static func _cast_sword_wave(player: Player, skill: SkillData, dir: Vector2, dmg: int, is_crit: bool, twin_bonus: int) -> Dictionary:
	var wave := _spawn_projectile(
		player, dir, dmg, 225.0, 0.88, skill.knockback, is_crit, "SWORD WAVE!",
		Color(1.0, 0.84, 0.34), Color(1.0, 0.78, 0.28, 0.90), Color(1.0, 0.48, 0.26, 0.85),
		Vector2(1.45, 1.75), true, 0.0, 13.0
	)
	if twin_bonus > 0:
		_spawn_projectile(
			player, dir.rotated(0.18), maxi(8, int(round(float(dmg) * 0.65))), 225.0, 0.80, skill.knockback * 0.7,
			is_crit, "SWORD WAVE!", Color(1.0, 0.84, 0.34), Color(1.0, 0.78, 0.28, 0.90), Color(1.0, 0.48, 0.26, 0.85),
			Vector2(1.15, 1.35), true, 0.0, 11.0
		)
	player.apply_camera_shake(2.8, 0.12)
	_play_sfx(player, &"whirlwind", 0.14)
	player.ranged_skill_cast.emit(wave)
	return {"ok": true, "skill_id": skill.skill_id, "hits": 0, "projectile": wave}


# --- 3. SHADOW STEP (INSTANT SHADOW BLINK + CRIT SLASH + I-FRAME) ---
static func _cast_shadow_step(player: Player, skill: SkillData, dir: Vector2, dmg: int, is_crit: bool) -> Dictionary:
	var start_pos: Vector2 = player.global_position
	var blink_dist: float = skill.range_or_radius
	# If an enemy is inside cone, blink slightly behind them!
	var nearest := _find_nearest_enemy_in_cone(player, dir, blink_dist + 20.0, 42.0)
	var target_vec: Vector2 = dir * blink_dist
	if nearest:
		var to_e: Vector2 = nearest.global_position - start_pos
		target_vec = to_e + to_e.normalized() * 18.0
		if target_vec.length() > blink_dist + 16.0:
			target_vec = target_vec.normalized() * (blink_dist + 16.0)

	# Step safely against solid walls so Shadow Step NEVER clips into buildings/walls!
	var moved_pos: Vector2 = _safe_blink_position(player, target_vec)
	_spawn_shadow_trail(player, start_pos, moved_pos, Color(0.68, 0.38, 1.0, 0.78))
	player.global_position = moved_pos
	if player.hurtbox_component:
		player.hurtbox_component.start_invulnerability(0.28, false)
	if player.has_method("arm_ambush_window"):
		player.arm_ambush_window(2.5)

	# Immediate critical shadow cut around arrival point (and facing back toward target if behind them!)
	var slash_center: Vector2 = moved_pos - dir * 10.0 if nearest else moved_pos + dir * 10.0
	var hits: int = _apply_area_hit(
		player, slash_center, 44.0, dmg, skill.knockback, is_crit, "SHADOW STEP!",
		&"", 0.0, 0.0, 0.0
	)
	_spawn_cross_slash_vfx(player, slash_center, Color(0.76, 0.44, 1.0), Color(0.46, 0.96, 0.84), 28.0)
	player.apply_camera_shake(3.4, 0.14)
	_play_sfx(player, &"dash", 0.12)
	_play_sfx(player, &"sword_swing", 0.22)
	return {"ok": true, "skill_id": skill.skill_id, "hits": hits, "projectile": null}


# --- 4. PHANTOM FLURRY (4 RAPID STAGGERED SHADOW SLASHES) ---
static func _cast_phantom_flurry(player: Player, skill: SkillData, dir: Vector2, total_dmg: int, is_crit: bool) -> Dictionary:
	var strike_dmg: int = maxi(6, int(round(float(total_dmg) * 0.36)))
	var center: Vector2 = player.global_position + dir * 24.0
	var total_hits: int = _apply_area_hit(player, center, skill.range_or_radius * 0.82, strike_dmg, skill.knockback * 0.45, is_crit, "PHANTOM FLURRY!", &"", 0.0, 0.0, 0.0)
	_spawn_arc_vfx(player, center, dir.angle() - 0.35, 36.0, Color(0.56, 0.96, 0.80), Color(0.76, 0.46, 1.0))
	_play_sfx(player, &"sword_swing", 0.24)

	if player.is_inside_tree():
		for step_i in range(1, 4):
			var delay: float = float(step_i) * 0.065
			var is_finisher: bool = (step_i == 3)
			var step_ang: float = dir.angle() + (0.45 if step_i % 2 == 1 else -0.45)
			var p_ref: Player = player
			var t := player.get_tree().create_timer(delay)
			t.timeout.connect(func() -> void:
				if not p_ref or not is_instance_valid(p_ref) or p_ref.is_dead:
					return
				var c_now: Vector2 = p_ref.global_position + dir * 26.0
				var d_now: int = maxi(8, int(round(float(strike_dmg) * (1.35 if is_finisher else 1.0))))
				_apply_area_hit(p_ref, c_now, skill.range_or_radius * (0.92 if is_finisher else 0.82), d_now, skill.knockback * (0.9 if is_finisher else 0.35), is_finisher or is_crit, "PHANTOM FLURRY!", &"", 0.0, 0.0, 0.0)
				_spawn_arc_vfx(p_ref, c_now, step_ang, 40.0 if is_finisher else 34.0, Color(0.76, 0.46, 1.0) if step_i % 2 == 1 else Color(0.46, 0.96, 0.80), Color(1.0, 0.92, 0.56))
				_play_sfx(p_ref, &"sword_swing", 0.18 + float(step_i) * 0.05)
			)
	player.apply_camera_shake(3.8, 0.18)
	player.whirlwind_cast.emit(center, skill.range_or_radius, total_hits)
	return {"ok": true, "skill_id": skill.skill_id, "hits": total_hits, "projectile": null}


# --- 5. FLAME CLEAVE (HUGE FIERY FORWARD ARC + BURN DoT 3s) ---
static func _cast_flame_cleave(player: Player, skill: SkillData, dir: Vector2, dmg: int, is_crit: bool, aoe_bonus: float) -> Dictionary:
	var radius: float = skill.range_or_radius + aoe_bonus
	var center: Vector2 = player.global_position + dir * 26.0
	var burn_tick: float = maxf(5.0, float(dmg) * 0.22)
	var hits: int = _apply_area_hit(
		player, center, radius * 0.78, dmg, skill.knockback, is_crit, "FLAME CLEAVE!",
		&"burn", 3.0, burn_tick, 0.0
	)
	_spawn_arc_vfx(player, center, dir.angle(), radius * 0.85, Color(1.0, 0.42, 0.16), Color(1.0, 0.88, 0.32))
	player.apply_camera_shake(4.2, 0.16)
	_play_sfx(player, &"whirlwind", 0.02)
	return {"ok": true, "skill_id": skill.skill_id, "hits": hits, "projectile": null}


# --- 6. VENOM KUNAI (3 FANNED POISON KUNAI + POISON DoT 3s) ---
static func _cast_venom_kunai(player: Player, skill: SkillData, dir: Vector2, dmg: int, is_crit: bool, twin_bonus: int) -> Dictionary:
	var angles: Array[float] = [-0.24, 0.0, 0.24]
	if twin_bonus > 0:
		angles = [-0.30, -0.10, 0.10, 0.30]
	var poison_tick: float = maxf(4.0, float(dmg) * 0.28)
	var first_proj: ArcaneBoltProjectile = null
	for ang in angles:
		var k := _spawn_projectile(
			player, dir.rotated(ang), dmg, 285.0, 0.82, skill.knockback, is_crit, "VENOM KUNAI!",
			Color(0.46, 1.0, 0.56), Color(0.32, 0.92, 0.42, 0.90), Color(0.76, 1.0, 0.44, 0.85),
			Vector2(0.85, 0.75), false, 0.0, 6.5, &"poison", 3.0, poison_tick
		)
		if first_proj == null:
			first_proj = k
	player.apply_camera_shake(1.8, 0.08)
	_play_sfx(player, &"arcane_bolt", 0.22)
	player.ranged_skill_cast.emit(first_proj)
	return {"ok": true, "skill_id": skill.skill_id, "hits": 0, "projectile": first_proj}


# --- 7. MIRAGE STRIKE (DASH THROUGH TARGETS + 0.25s DELAYED ANIME CROSS-SLASH BURST) ---
static func _cast_mirage_strike(player: Player, skill: SkillData, dir: Vector2, dmg: int, is_crit: bool) -> Dictionary:
	var start_pos: Vector2 = player.global_position
	var moved_pos: Vector2 = _safe_blink_position(player, dir * skill.range_or_radius)
	_spawn_shadow_trail(player, start_pos, moved_pos, Color(0.54, 0.92, 1.0, 0.85))
	player.global_position = moved_pos
	if player.hurtbox_component:
		player.hurtbox_component.start_invulnerability(0.25, false)
	if player.has_method("arm_ambush_window"):
		player.arm_ambush_window(2.5)

	# Initial slash along dash path
	var initial_dmg: int = maxi(8, int(round(float(dmg) * 0.55)))
	var burst_dmg: int = maxi(10, int(round(float(dmg) * 0.65)))
	var struck_nodes: Array[Node2D] = []
	var hits: int = _apply_line_hit(player, start_pos, moved_pos, 24.0, initial_dmg, skill.knockback * 0.4, false, "MIRAGE!", struck_nodes)
	_play_sfx(player, &"dash", 0.16)
	_play_sfx(player, &"sword_swing", 0.26)

	# Delayed 0.25s anime cross-slash burst on every struck enemy (or midpoint if whiffed for crisp visual!)
	if player.is_inside_tree():
		var p_ref: Player = player
		var fallback_pt: Vector2 = start_pos.lerp(moved_pos, 0.55)
		var t := player.get_tree().create_timer(0.25)
		t.timeout.connect(func() -> void:
			if not p_ref or not is_instance_valid(p_ref):
				return
			if struck_nodes.is_empty():
				_spawn_cross_slash_vfx(p_ref, fallback_pt, Color(0.84, 0.50, 1.0), Color(0.46, 0.94, 1.0), 30.0)
				return
			for tgt in struck_nodes:
				if not tgt or not is_instance_valid(tgt):
					continue
				if tgt is BaseEnemy and (tgt as BaseEnemy).is_dead:
					continue
				_deliver_direct_hit(p_ref, tgt, burst_dmg, skill.knockback, true, "MIRAGE BURST!", &"", 0.0, 0.0, 0.0)
				_spawn_cross_slash_vfx(p_ref, tgt.global_position, Color(0.84, 0.50, 1.0), Color(0.46, 0.94, 1.0), 32.0)
			p_ref.apply_camera_shake(4.4, 0.14)
			_play_sfx(p_ref, &"parry_clang", 0.16)
		)
	return {"ok": true, "skill_id": skill.skill_id, "hits": hits, "projectile": null}


# --- 8. METEOR FLARE (GIANT EXPLOSIVE FIREBALL + AoE + BURN DoT 3s) ---
static func _cast_meteor_flare(player: Player, skill: SkillData, dir: Vector2, dmg: int, is_crit: bool, aoe_bonus: float) -> Dictionary:
	var burn_tick: float = maxf(6.0, float(dmg) * 0.24)
	var blast_r: float = 56.0 + aoe_bonus
	var orb := _spawn_projectile(
		player, dir, dmg, 195.0, 1.25, skill.knockback, true, "METEOR FLARE!",
		Color(1.0, 0.56, 0.24), Color(1.0, 0.44, 0.16, 0.92), Color(1.0, 0.86, 0.30, 0.92),
		Vector2(1.85, 1.85), false, blast_r, 11.0, &"burn", 3.0, burn_tick
	)
	player.apply_camera_shake(3.0, 0.12)
	_play_sfx(player, &"arcane_bolt", -0.18)
	player.ranged_skill_cast.emit(orb)
	return {"ok": true, "skill_id": skill.skill_id, "hits": 0, "projectile": orb}


# --- 9. FROST LANCE (HIGH-SPEED PIERCING ICE SPEAR + SLOW 45% 3s) ---
static func _cast_frost_lance(player: Player, skill: SkillData, dir: Vector2, dmg: int, is_crit: bool, twin_bonus: int) -> Dictionary:
	var lance := _spawn_projectile(
		player, dir, dmg, 335.0, 0.85, skill.knockback, is_crit, "FROST LANCE!",
		Color(0.72, 0.96, 1.0), Color(0.42, 0.86, 1.0, 0.92), Color(0.88, 0.98, 1.0, 0.92),
		Vector2(1.55, 0.95), true, 0.0, 9.0, &"slow", 3.0, 0.45
	)
	if twin_bonus > 0:
		_spawn_projectile(
			player, dir.rotated(-0.14), maxi(8, int(round(float(dmg) * 0.65))), 335.0, 0.80, skill.knockback * 0.7,
			is_crit, "FROST LANCE!", Color(0.72, 0.96, 1.0), Color(0.42, 0.86, 1.0, 0.92), Color(0.88, 0.98, 1.0, 0.92),
			Vector2(1.25, 0.80), true, 0.0, 8.0, &"slow", 3.0, 0.45
		)
	player.apply_camera_shake(2.2, 0.10)
	_play_sfx(player, &"arcane_bolt", 0.24)
	player.ranged_skill_cast.emit(lance)
	return {"ok": true, "skill_id": skill.skill_id, "hits": 0, "projectile": lance}


# --- 10. SECOND WIND (UNIVERSAL HEAL 35% MAX HP + 40 STAMINA) ---
static func _cast_second_wind(player: Player, skill: SkillData) -> Dictionary:
	var max_hp: int = player.health_component.max_health if player.health_component else (player.character_stats.max_health if player.character_stats else 100)
	var heal_amt: int = maxi(15, int(round(float(max_hp) * 0.35)))
	player.heal(heal_amt)
	player.current_stamina = minf(player.max_stamina, player.current_stamina + 40.0)
	if player.is_inside_tree():
		var eb := player.get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("player_stamina_changed"):
			eb.player_stamina_changed.emit(player.current_stamina, player.max_stamina)
	_emit_toast(player, "SECOND WIND! +%d HP +40 STA" % heal_amt, Color(0.38, 1.0, 0.66))
	_spawn_radial_vfx(player, player.global_position, 36.0, Color(0.36, 0.98, 0.62), Color(1.0, 0.94, 0.56))
	_play_sfx(player, &"potion_heal", 0.05)
	return {"ok": true, "skill_id": skill.skill_id, "hits": 0, "projectile": null}


# --- SHARED RADIAL / AREA / LINE HIT HELPERS ---
static func _cast_radial_burst(
	player: Player,
	skill: SkillData,
	dmg: int,
	is_crit: bool,
	radius: float,
	col_a: Color,
	col_b: Color,
	sfx_id: StringName,
	label: String,
	status_id: StringName,
	status_dur: float,
	status_val: float,
	stun_dur: float
) -> Dictionary:
	var hits: int = _apply_area_hit(player, player.global_position, radius, dmg, skill.knockback, is_crit, label, status_id, status_dur, status_val, stun_dur)
	_spawn_radial_vfx(player, player.global_position, radius, col_a, col_b)
	_play_sfx(player, sfx_id, 0.06)
	player.apply_camera_shake(4.4 if hits > 0 else 2.6, 0.18)
	if hits > 0:
		player.trigger_hitstop(0.042)
	return {"ok": true, "skill_id": skill.skill_id, "hits": hits, "projectile": null}


static func _apply_area_hit(
	player: Player,
	center: Vector2,
	radius: float,
	dmg: int,
	kb: float,
	is_crit: bool,
	label: String,
	status_id: StringName,
	status_dur: float,
	status_val: float,
	stun_dur: float
) -> int:
	if not player.is_inside_tree():
		return 0
	var hits: int = 0
	var tree := player.get_tree()
	var visited: Dictionary = {}
	for grp in [&"enemy", &"training_dummy", &"breakable_prop", &"dungeon_switch"]:
		for node in tree.get_nodes_in_group(grp):
			if not (node is Node2D) or not is_instance_valid(node):
				continue
			var nid: int = node.get_instance_id()
			if visited.has(nid):
				continue
			visited[nid] = true
			if center.distance_to((node as Node2D).global_position) > radius + 10.0:
				continue
			if _deliver_direct_hit(player, node as Node2D, dmg, kb, is_crit, label, status_id, status_dur, status_val, stun_dur):
				hits += 1
	return hits


static func _apply_line_hit(
	player: Player,
	p0: Vector2,
	p1: Vector2,
	width: float,
	dmg: int,
	kb: float,
	is_crit: bool,
	label: String,
	out_nodes: Array[Node2D]
) -> int:
	if not player.is_inside_tree():
		return 0
	var hits: int = 0
	var seg: Vector2 = p1 - p0
	var seg_len_sq: float = maxf(1.0, seg.length_squared())
	var tree := player.get_tree()
	var visited: Dictionary = {}
	for grp in [&"enemy", &"training_dummy", &"breakable_prop", &"dungeon_switch"]:
		for node in tree.get_nodes_in_group(grp):
			if not (node is Node2D) or not is_instance_valid(node):
				continue
			var nid: int = node.get_instance_id()
			if visited.has(nid):
				continue
			visited[nid] = true
			var pt: Vector2 = (node as Node2D).global_position
			var t_proj: float = clampf((pt - p0).dot(seg) / seg_len_sq, 0.0, 1.0)
			var closest: Vector2 = p0 + seg * t_proj
			if pt.distance_to(closest) <= width:
				if _deliver_direct_hit(player, node as Node2D, dmg, kb, is_crit, label, &"", 0.0, 0.0, 0.0):
					hits += 1
					if node is BaseEnemy or node is TrainingDummy:
						out_nodes.append(node as Node2D)
	return hits


static func _deliver_direct_hit(
	player: Player,
	node: Node2D,
	dmg: int,
	kb: float,
	is_crit: bool,
	label: String,
	status_id: StringName,
	status_dur: float,
	status_val: float,
	stun_dur: float
) -> bool:
	if node is DungeonSwitch:
		var sw := node as DungeonSwitch
		if not sw.is_activated:
			sw.activate()
			return true
		return false
	if node is BaseEnemy and (node as BaseEnemy).is_dead:
		return false

	var hb_target: HurtboxComponent = node.get_node_or_null("HurtboxComponent") as HurtboxComponent
	if not hb_target and "hurtbox_component" in node:
		hb_target = node.hurtbox_component as HurtboxComponent
	if not hb_target or not is_instance_valid(hb_target):
		return false

	var temp_hb := HitboxComponent.new()
	temp_hb.faction = HitboxComponent.Faction.PLAYER
	temp_hb.damage = dmg
	temp_hb.knockback_force = kb
	temp_hb.is_critical = is_crit
	temp_hb.is_active = true
	player.add_child(temp_hb)
	temp_hb.global_position = player.global_position
	hb_target.receive_hit(temp_hb)
	temp_hb.is_active = false
	temp_hb.queue_free()

	if status_id != &"" and status_dur > 0.0 and node.has_method("apply_status_effect"):
		node.apply_status_effect(status_id, status_dur, status_val)
	if stun_dur > 0.0 and node.has_method("apply_parry_stun"):
		node.apply_parry_stun(stun_dur)

	if node is BaseEnemy or node is TrainingDummy:
		player.register_combat_hit(dmg, label)
		if player.has_method("on_combat_hit_delivered"):
			player.on_combat_hit_delivered(dmg, is_crit, true)
	return true


static func _find_nearest_enemy_in_cone(player: Player, dir: Vector2, max_dist: float, max_deg: float) -> Node2D:
	if not player.is_inside_tree():
		return null
	var cos_lim: float = cos(deg_to_rad(max_deg))
	var best: Node2D = null
	var best_d: float = INF
	for grp in [&"enemy", &"training_dummy"]:
		for n in player.get_tree().get_nodes_in_group(grp):
			if not (n is Node2D) or not is_instance_valid(n):
				continue
			if n is BaseEnemy and (n as BaseEnemy).is_dead:
				continue
			var to_n: Vector2 = (n as Node2D).global_position - player.global_position
			var d: float = to_n.length()
			if d < 8.0 or d > max_dist:
				continue
			if dir.dot(to_n / d) >= cos_lim and d < best_d:
				best_d = d
				best = n as Node2D
	return best


static func _safe_blink_position(player: Player, delta_vec: Vector2) -> Vector2:
	# Sweep using test_move in small steps so Shadow Step & Mirage Strike pass enemies cleanly
	# yet NEVER teleport through solid walls (Layer 1)!
	var orig_mask: int = player.collision_mask
	player.collision_mask = 1 # World walls only!
	var steps: int = maxi(4, int(ceilf(delta_vec.length() / 10.0)))
	var step_vec: Vector2 = delta_vec / float(steps)
	var cur_xform: Transform2D = player.global_transform
	for _i in range(steps):
		if player.test_move(cur_xform, step_vec):
			break
		cur_xform.origin += step_vec
	player.collision_mask = orig_mask
	return cur_xform.origin


# --- CRISP PIXEL-ART SKILL VFX HELPERS ---
static func _spawn_radial_vfx(player: Player, origin: Vector2, radius: float, col_a: Color, col_b: Color) -> void:
	if not player.is_inside_tree() or not player.get_parent():
		return
	var fx := Node2D.new()
	fx.global_position = origin + Vector2(0.0, -2.0)
	fx.z_index = 12
	player.get_parent().add_child(fx)

	var pts := PackedVector2Array()
	for i in range(24):
		var a: float = TAU * float(i) / 24.0
		pts.append(Vector2(cos(a), sin(a) * 0.84) * radius)
	var fill := Polygon2D.new()
	fill.polygon = pts
	fill.color = Color(col_a.r, col_a.g, col_a.b, 0.26)
	fx.add_child(fill)

	var ring := Line2D.new()
	ring.points = pts
	ring.closed = true
	ring.width = 2.2
	ring.default_color = Color(col_b.r, col_b.g, col_b.b, 0.94)
	fx.add_child(ring)

	var arc := Line2D.new()
	arc.width = 3.2
	arc.default_color = Color(col_a.r, col_a.g, col_a.b, 0.96)
	var apts := PackedVector2Array()
	for i in range(13):
		var a: float = float(i) * (PI * 0.85 / 12.0)
		apts.append(Vector2(cos(a), sin(a) * 0.84) * (radius * 0.90))
	arc.points = apts
	fx.add_child(arc)

	fx.scale = Vector2(0.32, 0.32)
	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "scale", Vector2(1.08, 1.08), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx, "rotation", TAU * 0.9, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx, "modulate:a", 0.0, 0.30).set_delay(0.06)
	tw.chain().tween_callback(fx.queue_free)


static func _spawn_arc_vfx(player: Player, origin: Vector2, angle: float, radius: float, col_a: Color, col_b: Color) -> void:
	if not player.is_inside_tree() or not player.get_parent():
		return
	var fx := Node2D.new()
	fx.global_position = origin
	fx.rotation = angle
	fx.z_index = 13
	player.get_parent().add_child(fx)

	for pass_i in range(2):
		var line := Line2D.new()
		line.width = 5.0 if pass_i == 0 else 2.2
		line.default_color = col_a if pass_i == 0 else col_b
		var pts := PackedVector2Array()
		for i in range(11):
			var a: float = lerpf(-1.15, 1.15, float(i) / 10.0)
			pts.append(Vector2(cos(a), sin(a)) * (radius * (0.95 if pass_i == 0 else 0.82)))
		line.points = pts
		fx.add_child(line)

	fx.scale = Vector2(0.55, 0.55)
	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "scale", Vector2(1.12, 1.12), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx, "modulate:a", 0.0, 0.22).set_delay(0.04)
	tw.chain().tween_callback(fx.queue_free)


static func _spawn_cross_slash_vfx(player: Player, origin: Vector2, col_a: Color, col_b: Color, sz: float) -> void:
	if not player.is_inside_tree() or not player.get_parent():
		return
	var fx := Node2D.new()
	fx.global_position = origin
	fx.z_index = 15
	player.get_parent().add_child(fx)
	var l1 := Line2D.new()
	l1.width = 3.2
	l1.default_color = col_a
	l1.points = PackedVector2Array([Vector2(-sz, -sz * 0.7), Vector2(sz, sz * 0.7)])
	fx.add_child(l1)
	var l2 := Line2D.new()
	l2.width = 3.2
	l2.default_color = col_b
	l2.points = PackedVector2Array([Vector2(sz, -sz * 0.7), Vector2(-sz, sz * 0.7)])
	fx.add_child(l2)
	fx.scale = Vector2(0.4, 0.4)
	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "scale", Vector2(1.15, 1.15), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx, "modulate:a", 0.0, 0.24).set_delay(0.05)
	tw.chain().tween_callback(fx.queue_free)


static func _spawn_shadow_trail(player: Player, p0: Vector2, p1: Vector2, col: Color) -> void:
	if not player.is_inside_tree() or not player.get_parent():
		return
	for i in range(4):
		var ghost := ColorRect.new()
		ghost.size = Vector2(12.0, 18.0)
		ghost.color = Color(col.r, col.g, col.b, 0.55 - float(i) * 0.10)
		ghost.top_level = true
		ghost.z_index = 9
		ghost.position = p0.lerp(p1, float(i) / 4.0) - Vector2(6.0, 14.0)
		player.get_parent().add_child(ghost)
		var tw := ghost.create_tween()
		tw.tween_property(ghost, "modulate:a", 0.0, 0.22 + float(i) * 0.03)
		tw.tween_callback(ghost.queue_free)


static func _play_sfx(player: Player, sfx_id: StringName, jitter: float = 0.05) -> void:
	if not player or not player.is_inside_tree():
		return
	var am := player.get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(sfx_id, jitter)


static func _emit_toast(player: Player, msg: String, col: Color) -> void:
	if not player or not player.is_inside_tree():
		return
	var eb := player.get_node_or_null("/root/EventBus")
	if eb and eb.has_signal("show_floating_text"):
		eb.show_floating_text.emit(msg, player.global_position + Vector2(0.0, -24.0), col)
