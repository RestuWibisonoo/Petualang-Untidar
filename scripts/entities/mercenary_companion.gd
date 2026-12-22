class_name MercenaryCompanion
extends Node2D

## MercenaryCompanion.gd
## Lightweight, non-blocking AI Party Mercenary world entity (NO solid collision body!).
## Follows Player on the opposite side of PetCompanion (28..42px) and fights autonomously:
## - Sir Aldric (merc_vanguard): Melee frontliner + Provoke taunt within 150px
## - Lyra (merc_archer): Ranged Wind Arrows every 1.15s within 200px
## - Sera (merc_cleric): Auto-Heals Player when HP < 65% (7.5s CD) + Holy Bolt (1.35x vs Undead!)

var target_player: Player = null
var merc_id: StringName = &""

var _sprite: Sprite2D = null
var _shadow: Polygon2D = null
var _name_label: Label = null
var _callout_label: Label = null
var _anim_timer: float = 0.0
var _frame_idx: int = 0
var _attack_cd: float = 0.65
var _heal_cd: float = 0.0
var _is_moving: bool = false


func _ready() -> void:
	name = "MercenaryCompanion"
	add_to_group(&"mercenary_companion")
	_build_visuals()
	if target_player and is_instance_valid(target_player):
		global_position = target_player.global_position + Vector2(30.0, 4.0)
	_refresh_appearance()


func _build_visuals() -> void:
	_shadow = Polygon2D.new()
	_shadow.name = "GroundShadow"
	var pts := PackedVector2Array()
	for i in range(12):
		var a: float = TAU * float(i) / 12.0
		pts.append(Vector2(cos(a) * 8.0, sin(a) * 3.5 + 8.0))
	_shadow.polygon = pts
	_shadow.color = Color(0.04, 0.06, 0.12, 0.36)
	_shadow.z_index = -1
	add_child(_shadow)

	_sprite = Sprite2D.new()
	_sprite.name = "MercSprite"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.hframes = 4
	_sprite.vframes = 1
	_sprite.frame = 0
	_sprite.position = Vector2(0.0, -5.0)
	add_child(_sprite)

	var fcmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	_name_label = Label.new()
	_name_label.name = "MercNameLabel"
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.position = Vector2(-46.0, -26.0)
	_name_label.custom_minimum_size = Vector2(92.0, 12.0)
	_name_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if fcmp:
		_name_label.add_theme_font_override("font", fcmp)
	_name_label.add_theme_font_size_override("font_size", 8)
	_name_label.add_theme_constant_override("outline_size", 2)
	_name_label.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12, 0.94))
	add_child(_name_label)

	_callout_label = Label.new()
	_callout_label.name = "CalloutBubble"
	_callout_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_callout_label.position = Vector2(-32.0, -39.0)
	_callout_label.custom_minimum_size = Vector2(64.0, 14.0)
	_callout_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if fcmp:
		_callout_label.add_theme_font_override("font", fcmp)
	_callout_label.add_theme_font_size_override("font_size", 8)
	_callout_label.add_theme_constant_override("outline_size", 2)
	_callout_label.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12, 0.95))
	_callout_label.visible = false
	add_child(_callout_label)


func bind_to_player(pl: Player, active_id: StringName) -> void:
	target_player = pl
	merc_id = active_id
	if target_player and is_instance_valid(target_player):
		global_position = target_player.global_position + Vector2(30.0, 4.0)
	_refresh_appearance()


func set_mercenary_type(new_id: StringName) -> void:
	merc_id = new_id
	_refresh_appearance()


func _refresh_appearance() -> void:
	if merc_id == &"":
		visible = false
		return
	visible = true
	var def := MercenaryManager.get_merc_definition(merc_id)
	var sheet_path: String = String(def.get("sheet", ""))
	if _sprite and not sheet_path.is_empty() and ResourceLoader.exists(sheet_path):
		_sprite.texture = load(sheet_path) as Texture2D
		_sprite.hframes = 4
		_sprite.frame = 0
	if _name_label:
		_name_label.text = String(def.get("name", "Mercenary"))
		_name_label.add_theme_color_override("font_color", def.get("accent", Color.WHITE) as Color)


func show_callout(msg: String, col: Color) -> void:
	if not _callout_label:
		return
	_callout_label.text = msg
	_callout_label.add_theme_color_override("font_color", col)
	_callout_label.visible = true
	_callout_label.position.y = -36.0
	_callout_label.modulate.a = 1.0
	if is_inside_tree():
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_callout_label, "position:y", -44.0, 0.75).set_ease(Tween.EASE_OUT)
		tw.tween_property(_callout_label, "modulate:a", 0.0, 1.0).set_delay(0.35)
		tw.chain().tween_callback(func() -> void:
			if _callout_label and is_instance_valid(_callout_label):
				_callout_label.visible = false
		)


func _physics_process(delta: float) -> void:
	if merc_id == &"" or not target_player or not is_instance_valid(target_player):
		return

	if _attack_cd > 0.0:
		_attack_cd = maxf(0.0, _attack_cd - delta)
	if _heal_cd > 0.0:
		_heal_cd = maxf(0.0, _heal_cd - delta)

	# Determine desired position: Sir Aldric engages enemies in melee (<=150px); Lyra & Sera flank player cleanly!
	var face: Vector2 = target_player.last_movement_direction
	if face.length_squared() < 0.01:
		face = Vector2.DOWN
	var desired_pos: Vector2 = target_player.global_position - face.normalized() * 28.0 + Vector2(face.y, -face.x).normalized() * 18.0
	var closest_en := _find_closest_enemy(150.0 if merc_id == &"merc_vanguard" else 200.0)
	if merc_id == &"merc_vanguard" and closest_en and not target_player.is_gameplay_input_blocked():
		var to_e: Vector2 = (closest_en.global_position - global_position).normalized()
		desired_pos = closest_en.global_position - to_e * 20.0

	var to_dst: Vector2 = desired_pos - global_position
	var dist_player: float = target_player.global_position.distance_to(global_position)
	if dist_player > 240.0:
		global_position = target_player.global_position + Vector2(28.0, 4.0)
		_is_moving = false
	elif to_dst.length() > 8.0:
		var spd: float = maxf(135.0, target_player.walk_speed * 1.18)
		var step: Vector2 = to_dst.normalized() * minf(to_dst.length(), spd * delta)
		global_position += step
		_is_moving = to_dst.length() > 10.0
		if _sprite and absf(step.x) > 0.15:
			_sprite.flip_h = step.x < 0.0
	else:
		_is_moving = false

	_anim_timer += delta * (8.5 if _is_moving else 4.2)
	if _anim_timer >= 1.0:
		_anim_timer -= 1.0
		_frame_idx = (_frame_idx + 1) % 4
		if _sprite:
			_sprite.frame = _frame_idx

	if not target_player.is_dead and not target_player.is_gameplay_input_blocked():
		perform_ai_action_tick(false)


func perform_ai_action_tick(force_now: bool = false) -> Dictionary:
	if merc_id == &"" or not target_player or not is_instance_valid(target_player) or not is_inside_tree():
		return {"action": &"none"}
	var pl_atk: int = target_player.character_stats.attack if target_player.character_stats else 15
	var pl_lv: int = target_player.character_stats.level if target_player.character_stats else 1

	# 1. Sera Auto-Heal priority whenever Player HP < 65%
	if merc_id == &"merc_cleric" and (force_now or _heal_cd <= 0.0):
		var cur_hp: int = target_player.health_component.current_health if target_player.health_component else (target_player.character_stats.current_health if target_player.character_stats else 100)
		var max_hp: int = target_player.health_component.max_health if target_player.health_component else (target_player.character_stats.max_health if target_player.character_stats else 100)
		if max_hp > 0 and float(cur_hp) < float(max_hp) * 0.65:
			var heal_amt: int = clampi(28 + pl_lv * 2, 28, 45)
			target_player.heal(heal_amt)
			_heal_cd = 7.5
			show_callout("HEAL! +%d" % heal_amt, Color(0.46, 1.0, 0.66))
			var eb_h := get_node_or_null("/root/EventBus")
			if eb_h and eb_h.has_signal("show_floating_text"):
				eb_h.show_floating_text.emit("HEAL! +%d (Sera)" % heal_amt, target_player.global_position + Vector2(0.0, -24.0), Color(0.46, 1.0, 0.66))
			var am_h := get_node_or_null("/root/AudioManager")
			if am_h and am_h.has_method("play_sfx_by_id"):
				am_h.play_sfx_by_id(&"potion_heal", 0.08)
			return {"action": &"heal", "amount": heal_amt}

	if not force_now and _attack_cd > 0.0:
		return {"action": &"cooldown"}

	var scan_r: float = 150.0 if merc_id == &"merc_vanguard" else 200.0
	var enemy := _find_closest_enemy(scan_r)
	if not enemy:
		return {"action": &"idle"}

	if merc_id == &"merc_vanguard":
		if not force_now and global_position.distance_to(enemy.global_position) > 46.0:
			return {"action": &"approaching"}
		_attack_cd = 1.25
		var raw_dmg: int = maxi(10, int(round(float(pl_atk) * 0.72)))
		var final_dmg: int = maxi(2, raw_dmg - enemy.defense)
		if enemy.health_component:
			enemy.health_component.take_damage(final_dmg)
		# Provoke & push enemy slightly away from player
		var push_dir: Vector2 = (enemy.global_position - target_player.global_position).normalized()
		if enemy.velocity_component and push_dir != Vector2.ZERO:
			enemy.velocity_component.apply_knockback(push_dir * 120.0)
		show_callout("TAUNT!", Color(0.56, 0.84, 1.0))
		var eb_v := get_node_or_null("/root/EventBus")
		if eb_v and eb_v.has_signal("show_floating_text"):
			eb_v.show_floating_text.emit("-%d (Aldric)" % final_dmg, enemy.global_position + Vector2(0.0, -18.0), Color(0.62, 0.86, 1.0))
		var am_v := get_node_or_null("/root/AudioManager")
		if am_v and am_v.has_method("play_sfx_by_id"):
			am_v.play_sfx_by_id(&"sword_swing", 0.14, 0.55)
		return {"action": &"melee", "damage": final_dmg, "target": enemy}

	elif merc_id == &"merc_archer":
		_attack_cd = 1.15
		var arrow_dmg: int = maxi(10, int(round(float(pl_atk) * 0.65)))
		var dir: Vector2 = (enemy.global_position - global_position).normalized()
		var proj := _spawn_merc_projectile(dir, arrow_dmg, 330.0, &"wind", Color(0.56, 1.0, 0.72), "WIND ARROW")
		show_callout("VOLLEY!", Color(0.50, 1.0, 0.66))
		return {"action": &"arrow", "damage": arrow_dmg, "projectile": proj, "target": enemy}

	elif merc_id == &"merc_cleric":
		_attack_cd = 1.80
		var holy_dmg: int = maxi(10, int(round(float(pl_atk) * 0.58)))
		var dir_c: Vector2 = (enemy.global_position - global_position).normalized()
		var proj_c := _spawn_merc_projectile(dir_c, holy_dmg, 275.0, &"holy", Color(1.0, 0.92, 0.44), "HOLY BOLT")
		show_callout("HOLY!", Color(1.0, 0.92, 0.48))
		return {"action": &"holy_bolt", "damage": holy_dmg, "projectile": proj_c, "target": enemy}

	return {"action": &"none"}


func _spawn_merc_projectile(dir: Vector2, dmg: int, spd: float, elem: StringName, col: Color, lbl: String) -> ArcaneBoltProjectile:
	var p := ArcaneBoltProjectile.new()
	p.name = "MercProjectile"
	p.direction = dir if dir != Vector2.ZERO else Vector2.RIGHT
	p.caster = target_player
	p.damage = dmg
	p.speed = spd
	p.lifetime = 0.85
	p.knockback_force = 75.0
	p.is_critical = false
	p.is_skill_hit = false
	p.attack_element = elem
	p.hit_label = lbl
	p.hitbox_radius = 7.0
	p.visual_scale = Vector2(0.95, 0.55) if elem == &"wind" else Vector2(0.82, 0.82)
	p.projectile_color = col
	p.trail_color_a = col
	p.trail_color_b = Color.WHITE
	p.global_position = global_position + p.direction * 8.0 + Vector2(0.0, -4.0)
	var host: Node = get_parent() if get_parent() else self
	host.add_child(p, true)
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"arcane_bolt" if elem == &"holy" else &"sword_swing", 0.20, 0.45)
	return p


func _find_closest_enemy(max_radius: float) -> BaseEnemy:
	if not target_player or not is_inside_tree():
		return null
	var best: BaseEnemy = null
	var best_d: float = max_radius
	for node in get_tree().get_nodes_in_group(&"enemy"):
		var en := node as BaseEnemy
		if not en or not is_instance_valid(en) or en.is_dead:
			continue
		var d: float = target_player.global_position.distance_to(en.global_position)
		if d < best_d:
			best_d = d
			best = en
	return best
