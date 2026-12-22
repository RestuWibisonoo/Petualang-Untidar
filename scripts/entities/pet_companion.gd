class_name PetCompanion
extends Node2D

## PetCompanion.gd
## Lightweight, non-blocking RO Classic Pet Companion world entity.
## Follows Player smoothly (NO solid physics collision!), animates 4-frame 128x32 pixel-crisp sheet,
## auto-loots nearby WorldItems safely, displays cute emotes (♥, ♪, !, zZz), and executes
## Timber Wolf Pup Combat Assist bite every 3.5s.

var target_player: Player = null
var pet_id: StringName = &""

var _sprite: Sprite2D = null
var _shadow: Polygon2D = null
var _name_label: Label = null
var _emote_label: Label = null
var _anim_timer: float = 0.0
var _frame_idx: int = 0
var _loot_scan_timer: float = 0.0
var _emote_timer: float = 4.5
var _combat_assist_timer: float = 2.0
var _happy_jump_timer: float = 0.0
var _is_moving: bool = false


func _ready() -> void:
	name = "PetCompanion"
	add_to_group(&"pet_companion")
	y_sort_enabled = false
	_build_visuals()
	if target_player and is_instance_valid(target_player):
		global_position = target_player.global_position + Vector2(-24.0, 6.0)
	_refresh_appearance()


func _build_visuals() -> void:
	_shadow = Polygon2D.new()
	_shadow.name = "GroundShadow"
	var pts := PackedVector2Array()
	for i in range(12):
		var a: float = TAU * float(i) / 12.0
		pts.append(Vector2(cos(a) * 8.0, sin(a) * 3.5 + 8.0))
	_shadow.polygon = pts
	_shadow.color = Color(0.04, 0.06, 0.12, 0.34)
	_shadow.z_index = -1
	add_child(_shadow)

	_sprite = Sprite2D.new()
	_sprite.name = "PetSprite"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.hframes = 4
	_sprite.vframes = 1
	_sprite.frame = 0
	_sprite.position = Vector2(0.0, -4.0)
	add_child(_sprite)

	var fcmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font
	_name_label = Label.new()
	_name_label.name = "PetNameLabel"
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.position = Vector2(-42.0, -24.0)
	_name_label.custom_minimum_size = Vector2(84.0, 12.0)
	_name_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if fcmp:
		_name_label.add_theme_font_override("font", fcmp)
	_name_label.add_theme_font_size_override("font_size", 8)
	_name_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.80))
	_name_label.add_theme_constant_override("outline_size", 2)
	_name_label.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.12, 0.92))
	add_child(_name_label)

	_emote_label = Label.new()
	_emote_label.name = "EmoteBubble"
	_emote_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_emote_label.position = Vector2(-18.0, -36.0)
	_emote_label.custom_minimum_size = Vector2(36.0, 14.0)
	_emote_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if fcmp:
		_emote_label.add_theme_font_override("font", fcmp)
	_emote_label.add_theme_font_size_override("font_size", 8)
	_emote_label.add_theme_constant_override("outline_size", 2)
	_emote_label.add_theme_color_override("font_outline_color", Color(0.05, 0.06, 0.12, 0.95))
	_emote_label.visible = false
	add_child(_emote_label)


func bind_to_player(pl: Player, active_id: StringName) -> void:
	target_player = pl
	pet_id = active_id
	if target_player and is_instance_valid(target_player):
		global_position = target_player.global_position + Vector2(-24.0, 6.0)
	_refresh_appearance()


func set_pet_type(new_pet_id: StringName) -> void:
	pet_id = new_pet_id
	_refresh_appearance()


func _refresh_appearance() -> void:
	if pet_id == &"":
		visible = false
		return
	visible = true
	var def := PetManager.get_pet_definition(pet_id)
	var sheet_path: String = String(def.get("sheet", ""))
	if _sprite and not sheet_path.is_empty() and ResourceLoader.exists(sheet_path):
		_sprite.texture = load(sheet_path) as Texture2D
		_sprite.hframes = 4
		_sprite.frame = 0
	var pm := _get_pet_manager()
	if _name_label:
		var nick: String = pm.get_pet_nickname(pet_id) if pm else String(def.get("name", "Pet"))
		var is_loyal: bool = pm != null and pm.get_pet_loyalty(pet_id) >= 90
		_name_label.text = ("★ " + nick) if is_loyal else nick
		_name_label.add_theme_color_override("font_color", def.get("accent", Color(1.0, 0.94, 0.72)) as Color)


func play_happy_hop(emote_text: String = "♥") -> void:
	_happy_jump_timer = 0.65
	show_emote(emote_text, Color(1.0, 0.46, 0.72), 1.6)


func show_emote(text_str: String, color: Color = Color(1.0, 0.92, 0.44), duration: float = 1.4) -> void:
	if not _emote_label:
		return
	_emote_label.text = text_str
	_emote_label.add_theme_color_override("font_color", color)
	_emote_label.visible = true
	_emote_label.position.y = -34.0
	_emote_label.modulate.a = 1.0
	if is_inside_tree():
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_emote_label, "position:y", -42.0, duration * 0.65).set_ease(Tween.EASE_OUT)
		tw.tween_property(_emote_label, "modulate:a", 0.0, duration).set_delay(duration * 0.45)
		tw.chain().tween_callback(func() -> void:
			if _emote_label and is_instance_valid(_emote_label):
				_emote_label.visible = false
		)


func _physics_process(delta: float) -> void:
	if pet_id == &"" or not target_player or not is_instance_valid(target_player):
		return

	# 1. Smooth follow behind player (teleport cleanly if > 220px away)
	var face: Vector2 = target_player.last_movement_direction
	if face.length_squared() < 0.01:
		face = Vector2.DOWN
	var desired_pos: Vector2 = target_player.global_position - face.normalized() * 24.0 + Vector2(-face.y, face.x).normalized() * 8.0
	var to_target: Vector2 = desired_pos - global_position
	var dist: float = to_target.length()
	if dist > 220.0:
		global_position = desired_pos
		_is_moving = false
	elif dist > 6.0:
		var move_spd: float = maxf(130.0, target_player.walk_speed * 1.15)
		var step: Vector2 = to_target.normalized() * minf(dist, move_spd * delta)
		global_position += step
		_is_moving = dist > 10.0
		if _sprite and absf(step.x) > 0.15:
			_sprite.flip_h = step.x < 0.0
	else:
		_is_moving = false

	# 2. 4-frame animation & joyful hop bounce
	_anim_timer += delta * (9.0 if _is_moving else 4.5)
	if _anim_timer >= 1.0:
		_anim_timer -= 1.0
		_frame_idx = (_frame_idx + 1) % 4
		if _sprite:
			_sprite.frame = _frame_idx
	if _happy_jump_timer > 0.0:
		_happy_jump_timer = maxf(0.0, _happy_jump_timer - delta)
		if _sprite:
			_sprite.position.y = -4.0 - absf(sin(_happy_jump_timer * 14.0)) * 7.0
	elif _sprite:
		_sprite.position.y = -4.0 - sin(Time.get_ticks_msec() * 0.006) * (1.8 if _is_moving else 0.9)

	# 3. Auto-Loot Magnet (checks bag space first so items are NEVER lost!)
	_loot_scan_timer -= delta
	if _loot_scan_timer <= 0.0:
		_loot_scan_timer = 0.18
		perform_auto_loot_tick()

	# 4. Cute periodic emotes (zZz when player sits, ♥ when Loyal, ♪ occasionally)
	_emote_timer -= delta
	if _emote_timer <= 0.0:
		_emote_timer = randf_range(6.5, 11.0)
		var pm := _get_pet_manager()
		if target_player.is_sitting:
			show_emote("zZz", Color(0.68, 0.88, 1.0), 1.6)
		elif pm and pm.get_pet_loyalty(pet_id) >= 90:
			show_emote("♥", Color(1.0, 0.46, 0.72), 1.4)
		else:
			show_emote("♪", Color(1.0, 0.92, 0.44), 1.2)

	# 5. Timber Wolf Pup Combat Assist (bite every 3.5s within 95px)
	var def := PetManager.get_pet_definition(pet_id)
	if bool(def.get("combat_assist", false)):
		_combat_assist_timer -= delta
		if _combat_assist_timer <= 0.0:
			if _try_wolf_combat_assist():
				_combat_assist_timer = 3.5
			else:
				_combat_assist_timer = 0.45


func perform_auto_loot_tick() -> int:
	if pet_id == &"" or not target_player or not is_instance_valid(target_player) or not is_inside_tree():
		return 0
	if target_player.is_dead or not target_player.inventory_manager:
		return 0
	var pm := _get_pet_manager()
	var radius: float = pm.get_active_pet_loot_radius() if pm else 68.0
	if radius <= 0.0:
		return 0

	var picked: int = 0
	var inv := target_player.inventory_manager
	for node in get_tree().get_nodes_in_group(&"world_item"):
		var wi := node as WorldItem
		if not wi or not is_instance_valid(wi) or wi.is_queued_for_deletion():
			continue
		if wi._is_picked_up or wi.item_data == null or wi.quantity <= 0:
			continue
		var d_player: float = target_player.global_position.distance_to(wi.global_position)
		var d_pet: float = global_position.distance_to(wi.global_position)
		if minf(d_player, d_pet) > radius:
			continue
		# Strictly respect bag space so items are NEVER lost when inventory is full!
		if not inv.can_fit_item(wi.item_data, 1):
			continue
		wi.pickup(target_player)
		picked += 1
		var def := PetManager.get_pet_definition(pet_id)
		var dig_gold: int = int(def.get("dig_gold_bonus", 0))
		if dig_gold > 0 and target_player.character_stats and randf() < 0.45:
			target_player.character_stats.add_gold(dig_gold)
			var eb := get_node_or_null("/root/EventBus")
			if eb and eb.has_signal("show_floating_text"):
				eb.show_floating_text.emit("+%dG (Scarab!)" % dig_gold, global_position + Vector2(0.0, -20.0), Color(1.0, 0.88, 0.30))
	return picked


func _try_wolf_combat_assist() -> bool:
	if not target_player or target_player.is_dead or not is_inside_tree():
		return false
	if target_player.is_gameplay_input_blocked():
		return false
	var closest: BaseEnemy = null
	var best_d: float = 95.0
	for node in get_tree().get_nodes_in_group(&"enemy"):
		var en := node as BaseEnemy
		if not en or not is_instance_valid(en) or en.is_dead:
			continue
		var d: float = target_player.global_position.distance_to(en.global_position)
		if d < best_d:
			best_d = d
			closest = en
	if not closest or not closest.health_component:
		return false
	var base_atk: int = target_player.character_stats.attack if target_player.character_stats else 15
	var bite_dmg: int = maxi(4, int(round(float(base_atk) * 0.45)))
	var final_dmg: int = maxi(1, bite_dmg - closest.defense)
	closest.health_component.take_damage(final_dmg)
	show_emote("!", Color(1.0, 0.62, 0.34), 0.7)
	var eb := get_node_or_null("/root/EventBus")
	if eb and eb.has_signal("show_floating_text"):
		eb.show_floating_text.emit("-%d (Pet!)" % final_dmg, closest.global_position + Vector2(0.0, -16.0), Color(1.0, 0.78, 0.42))
	var am := get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"sword_swing", 0.28, 0.55)
	return true


func _get_pet_manager() -> PetManager:
	if target_player and target_player.pet_manager:
		return target_player.pet_manager
	return PetManager.get_default()
