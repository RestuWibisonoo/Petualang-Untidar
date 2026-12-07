class_name DungeonSentinel
extends BaseEnemy

## DungeonSentinel.gd
## Mini-Boss Heavy Charger Knight for Dungeon Floor 2 (Ksatria Penjaga Labirin).
## Telegraphs a crisp crimson-gold charge lane before launching a high-speed lance dash!
## Rewards Perfect Parry ([F]) with an instant 1.4s STUNNED opening and grants the
## forged Rank-B Steel Blade (+18 ATK, +5 SPD) + generous Gold upon defeat.

signal charge_telegraph_started(charge_dir: Vector2)
signal charge_started(charge_dir: Vector2)

@export var charge_trigger_range: float = 132.0
@export var telegraph_duration: float = 0.62
@export var charge_duration: float = 0.42
@export var charge_speed: float = 228.0
@export var recovery_duration: float = 0.68
@export var charge_cooldown: float = 1.85
@export var reward_item_id: StringName = &"steel_blade"

var ai_phase: StringName = &"idle" # idle, chase, telegraph, charge, recovery
var _phase_timer: float = 0.0
var _charge_dir: Vector2 = Vector2.DOWN
var _afterimage_timer: float = 0.0
var _hurt_flash_timer: float = 0.0

var _lane_poly: Polygon2D = null
var _lane_line: Line2D = null
var _warn_label: Label = null
var _hp_bar_bg: ColorRect = null
var _hp_bar_fill: ColorRect = null
var _name_label: Label = null


func _init() -> void:
	enemy_id = &"dungeon_sentinel"
	enemy_type_id = &"dungeon_sentinel"
	enemy_name = "Ksatria Penjaga Labirin"
	max_health = 160
	defense = 4
	move_speed = 54.0
	aggro_radius = 195.0
	deaggro_radius = 290.0
	attack_range = 132.0
	attack_cooldown = 1.85
	base_damage = 26
	knockback_force = 175.0
	exp_reward = 220
	gold_reward = 85
	show_world_hp_bar = false
	patrol_enabled = false


func _ready() -> void:
	super._ready()
	add_to_group(&"mini_boss")
	attack_cooldown_timer = 0.95

	# Disable default BaseEnemy StateMachine — DungeonSentinel drives its own Charger FSM cleanly.
	if state_machine:
		state_machine.set_physics_process(false)

	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		add_child(sprite)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/enemies/dungeon_sentinel.png"):
		sprite.texture = load("res://assets/enemies/dungeon_sentinel.png") as Texture2D
	sprite.offset = Vector2(0.0, -4.0)

	if not collision_shape:
		collision_shape = CollisionShape2D.new()
		collision_shape.name = "CollisionShape2D"
		var cshape := CircleShape2D.new()
		cshape.radius = 9.0
		collision_shape.shape = cshape
		collision_shape.position = Vector2(0.0, 5.0)
		add_child(collision_shape)

	# Tune larger Hurtbox & Lance Charge Hitbox for 32x32 Knight silhouette
	if hurtbox_component:
		for ch in hurtbox_component.get_children():
			if ch is CollisionShape2D and ch.shape is CircleShape2D:
				(ch.shape as CircleShape2D).radius = 12.0
	if hitbox_component:
		hitbox_component.damage = base_damage
		hitbox_component.knockback_force = knockback_force
		hitbox_component.position = Vector2(0.0, 4.0)
		hitbox_component.is_active = false
		for ch in hitbox_component.get_children():
			if ch is CollisionShape2D and ch.shape is CircleShape2D:
				(ch.shape as CircleShape2D).radius = 15.0

	if health_component and not health_component.health_changed.is_connected(_on_hp_changed):
		health_component.health_changed.connect(_on_hp_changed)

	# Respect persistent mini-boss defeat across save/re-entry!
	var dm := get_node_or_null("/root/DataManager")
	if dm and dm.has_method("is_boss_defeated") and dm.is_boss_defeated(enemy_id):
		is_dead = true
		queue_free()
		return

	_setup_visual_overlays()
	_refresh_hp_bar()


func _setup_visual_overlays() -> void:
	# Ground crimson charge lane telegraph (rendered under sprites!)
	_lane_poly = Polygon2D.new()
	_lane_poly.name = "ChargeLanePoly"
	_lane_poly.z_index = 0
	_lane_poly.color = Color(0.96, 0.20, 0.24, 0.28)
	_lane_poly.visible = false
	add_child(_lane_poly)
	move_child(_lane_poly, 0)

	_lane_line = Line2D.new()
	_lane_line.name = "ChargeLaneLine"
	_lane_line.z_index = 0
	_lane_line.width = 2.0
	_lane_line.default_color = Color(1.0, 0.42, 0.30, 0.88)
	_lane_line.visible = false
	add_child(_lane_line)
	move_child(_lane_line, 1)

	var font_bold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
	var font_cmp := load("res://assets/fonts/untidar_pixel_compact.ttf") as Font

	# Overhead crisp Mini-Boss name + HP Bar
	_name_label = Label.new()
	_name_label.name = "MiniBossName"
	_name_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.position = Vector2(-56.0, -34.0)
	_name_label.custom_minimum_size = Vector2(112.0, 0.0)
	_name_label.z_index = 10
	if font_cmp:
		_name_label.add_theme_font_override("font", font_cmp)
	_name_label.add_theme_font_size_override("font_size", 8)
	_name_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.56))
	_name_label.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.14))
	_name_label.add_theme_constant_override("outline_size", 2)
	_name_label.text = enemy_name
	add_child(_name_label)

	_hp_bar_bg = ColorRect.new()
	_hp_bar_bg.name = "HpBarBg"
	_hp_bar_bg.color = Color(0.10, 0.06, 0.14, 0.92)
	_hp_bar_bg.position = Vector2(-21.0, -23.0)
	_hp_bar_bg.size = Vector2(42.0, 5.0)
	_hp_bar_bg.z_index = 10
	add_child(_hp_bar_bg)

	_hp_bar_fill = ColorRect.new()
	_hp_bar_fill.name = "HpBarFill"
	_hp_bar_fill.color = Color(0.92, 0.22, 0.34, 1.0)
	_hp_bar_fill.position = Vector2(1.0, 1.0)
	_hp_bar_fill.size = Vector2(40.0, 3.0)
	_hp_bar_bg.add_child(_hp_bar_fill)

	# Crimson "! SERBU !" alert badge
	_warn_label = Label.new()
	_warn_label.name = "ChargeWarnLabel"
	_warn_label.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_warn_label.position = Vector2(-42.0, -45.0)
	_warn_label.custom_minimum_size = Vector2(84.0, 0.0)
	_warn_label.z_index = 13
	if font_bold:
		_warn_label.add_theme_font_override("font", font_bold)
	_warn_label.add_theme_font_size_override("font_size", 8)
	_warn_label.add_theme_color_override("font_color", Color(1.0, 0.36, 0.28))
	_warn_label.add_theme_color_override("font_outline_color", Color(0.12, 0.02, 0.06))
	_warn_label.add_theme_constant_override("outline_size", 2)
	_warn_label.text = "! SERBU !"
	_warn_label.visible = false
	add_child(_warn_label)


func _should_apply_soft_separation() -> bool:
	return ai_phase != &"charge"


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead:
		_hide_telegraph()
		if hitbox_component:
			hitbox_component.is_active = false
		return

	if _hurt_flash_timer > 0.0:
		_hurt_flash_timer = maxf(0.0, _hurt_flash_timer - delta)

	# Parry stun takes full priority — stops charge cold and opens a juicy counter window!
	if parry_stun_timer > 0.0:
		_hide_telegraph()
		if hitbox_component:
			hitbox_component.is_active = false
		ai_phase = &"recovery"
		_phase_timer = 0.0
		return

	var pl := find_target_player()
	if not pl or not is_instance_valid(pl):
		ai_phase = &"idle"
		_hide_telegraph()
		if hitbox_component:
			hitbox_component.is_active = false
		if velocity_component:
			velocity_component.decelerate(delta)
			velocity_component.apply_to_body(self, delta)
		return

	var to_player: Vector2 = pl.global_position - global_position
	var dist: float = to_player.length()
	var dir_to_player: Vector2 = to_player / maxf(0.001, dist)

	match ai_phase:
		&"idle":
			_hide_telegraph()
			if hitbox_component:
				hitbox_component.is_active = false
			if velocity_component:
				velocity_component.decelerate(delta)
				velocity_component.apply_to_body(self, delta)
			if dist <= aggro_radius:
				ai_phase = &"chase"

		&"chase":
			_hide_telegraph()
			if hitbox_component:
				hitbox_component.is_active = false
			if dist > deaggro_radius:
				ai_phase = &"idle"
				return
			if sprite and absf(dir_to_player.x) > 0.05:
				sprite.flip_h = dir_to_player.x < 0.0
			if velocity_component:
				if dist < 18.0:
					velocity_component.decelerate(delta)
				else:
					velocity_component.accelerate_in_direction(dir_to_player, delta)
				velocity_component.apply_to_body(self, delta)
			if attack_cooldown_timer <= 0.0 and dist <= charge_trigger_range:
				_begin_telegraph(dir_to_player)

		&"telegraph":
			_phase_timer += delta
			if velocity_component:
				velocity_component.decelerate(delta)
				velocity_component.apply_to_body(self, delta)
			var prog: float = clampf(_phase_timer / maxf(0.01, telegraph_duration), 0.0, 1.0)
			# Track slightly during first 45%, then lock direction firmly so player can sidestep or parry!
			if prog < 0.45:
				_charge_dir = dir_to_player
				if sprite and absf(_charge_dir.x) > 0.05:
					sprite.flip_h = _charge_dir.x < 0.0
			_update_telegraph(prog)
			if sprite:
				var crouch: float = 1.0 - prog * 0.14
				sprite.scale = Vector2(1.0 + prog * 0.14, crouch)
			if _phase_timer >= telegraph_duration:
				_begin_charge()

		&"charge":
			_phase_timer += delta
			if hitbox_component:
				hitbox_component.position = Vector2(0.0, 4.0) + _charge_dir * 7.0
			velocity = _charge_dir * charge_speed
			move_and_slide()
			_afterimage_timer -= delta
			if _afterimage_timer <= 0.0:
				_afterimage_timer = 0.045
				_spawn_charge_afterimage()
			var hit_wall_or_player: bool = false
			for ci in range(get_slide_collision_count()):
				var col := get_slide_collision(ci)
				var collider: Object = col.get_collider()
				if collider is Player:
					var target_pl := collider as Player
					if hitbox_component and hitbox_component.is_active and target_pl.hurtbox_component:
						target_pl.hurtbox_component.receive_hit(hitbox_component)
					hit_wall_or_player = true
				elif collider is StaticBody2D or collider is TileMapLayer:
					hit_wall_or_player = true
			if hitbox_component and hitbox_component.is_active:
				hitbox_component.sweep_overlapping_targets()
			if parry_stun_timer > 0.0:
				return
			if hit_wall_or_player or _phase_timer >= charge_duration:
				_end_charge()

		&"recovery":
			_phase_timer += delta
			_hide_telegraph()
			if hitbox_component:
				hitbox_component.is_active = false
			if velocity_component:
				velocity_component.decelerate(delta)
				velocity_component.apply_to_body(self, delta)
			if _phase_timer >= recovery_duration:
				attack_cooldown_timer = charge_cooldown
				ai_phase = &"chase"


func _begin_telegraph(dir: Vector2) -> void:
	ai_phase = &"telegraph"
	_phase_timer = 0.0
	_charge_dir = dir.normalized() if dir.length_squared() > 0.001 else Vector2.DOWN
	if hitbox_component:
		hitbox_component.is_active = false
	_update_telegraph(0.0)
	charge_telegraph_started.emit(_charge_dir)


func _begin_charge() -> void:
	ai_phase = &"charge"
	_phase_timer = 0.0
	_afterimage_timer = 0.0
	_hide_telegraph()
	if sprite:
		sprite.scale = Vector2(1.12, 0.92)
	if hitbox_component:
		hitbox_component.position = Vector2(0.0, 4.0) + _charge_dir * 7.0
		hitbox_component.reset_hit_targets()
		hitbox_component.damage = base_damage
		hitbox_component.knockback_force = knockback_force
		hitbox_component.is_active = true
	var audio_mgr := get_node_or_null("/root/AudioManager")
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"dash", 0.06)
	charge_started.emit(_charge_dir)


func _end_charge() -> void:
	if hitbox_component:
		hitbox_component.is_active = false
	if sprite:
		sprite.scale = Vector2.ONE
	velocity = Vector2.ZERO
	ai_phase = &"recovery"
	_phase_timer = 0.0


func _update_telegraph(progress: float) -> void:
	var lane_len: float = charge_speed * charge_duration * 0.95
	var perp := Vector2(-_charge_dir.y, _charge_dir.x) * 10.0
	var tip: Vector2 = _charge_dir * lane_len

	if _lane_poly:
		_lane_poly.polygon = PackedVector2Array([-perp, perp, tip + perp, tip - perp])
		_lane_poly.color = Color(1.0, 0.20, 0.24, 0.16 + progress * 0.34)
		_lane_poly.visible = true
	if _lane_line:
		_lane_line.points = PackedVector2Array([Vector2.ZERO, tip])
		_lane_line.default_color = Color(1.0, 0.72, 0.24, 0.85) if progress > 0.72 else Color(1.0, 0.34, 0.32, 0.85)
		_lane_line.width = 1.6 + progress * 1.4
		_lane_line.visible = true
	if _warn_label:
		_warn_label.visible = true


func _hide_telegraph() -> void:
	if _lane_poly:
		_lane_poly.visible = false
	if _lane_line:
		_lane_line.visible = false
	if _warn_label:
		_warn_label.visible = false


func _spawn_charge_afterimage() -> void:
	if not sprite or not sprite.texture or not is_inside_tree() or not get_parent():
		return
	var ghost := Sprite2D.new()
	ghost.texture = sprite.texture
	ghost.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ghost.flip_h = sprite.flip_h
	ghost.offset = sprite.offset
	ghost.global_position = global_position
	ghost.z_index = 2
	ghost.modulate = Color(1.0, 0.34, 0.44, 0.50)
	get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, 0.18)
	tw.tween_callback(ghost.queue_free)


func apply_parry_stun(duration: float = 1.35) -> void:
	_hide_telegraph()
	if sprite:
		sprite.scale = Vector2.ONE
	# Extra generous stun duration on the Heavy Charger Mini-Boss so parrying feels AMAZING!
	super.apply_parry_stun(maxf(duration, 1.35))
	ai_phase = &"recovery"
	_phase_timer = 0.0


func _on_parry_stun_ended() -> void:
	if is_dead:
		return
	if sprite:
		sprite.modulate = _pre_stun_modulate
	# Keep BaseEnemy state_machine disabled — resume Sentinel FSM cleanly.
	ai_phase = &"chase"
	attack_cooldown_timer = 0.75


func _on_hit_received(_hitbox: HitboxComponent) -> void:
	if is_dead:
		return
	_hurt_flash_timer = 0.14
	# Sentinel has heavy poise during telegraph/charge (doesn't get interrupted by normal slashes — Parry or Dodge it!)
	_refresh_hp_bar()


func _on_hp_changed(_cur: int, _max: int) -> void:
	_refresh_hp_bar()


func _refresh_hp_bar() -> void:
	if not _hp_bar_fill or not health_component:
		return
	var ratio: float = clampf(float(health_component.current_health) / float(maxi(1, health_component.max_health)), 0.0, 1.0)
	_hp_bar_fill.size.x = maxf(0.0, 40.0 * ratio)


func _on_died() -> void:
	_hide_telegraph()
	var dm := get_node_or_null("/root/DataManager")
	if dm and dm.has_method("mark_boss_defeated"):
		dm.mark_boss_defeated(enemy_id)

	# Grant Rank-B Forged Steel Blade directly to Player Inventory so defeat immediately pays off!
	if reward_item_id != &"" and dm and dm.has_method("resolve_item_resource"):
		var item_res: ItemData = dm.resolve_item_resource(reward_item_id)
		var pl := find_target_player() as Player
		var inv: InventoryManager = pl.inventory_manager if (pl and pl.inventory_manager) else InventoryManager.get_default()
		if item_res and inv and inv.add_item(item_res, 1):
			var eb := get_node_or_null("/root/EventBus")
			if eb and eb.has_signal("show_floating_text"):
				eb.show_floating_text.emit("Dapat %s!" % item_res.item_name, global_position + Vector2(0.0, -30.0), Color(0.46, 0.94, 1.0))
		var core_res: ItemData = dm.resolve_item_resource(&"crystal_core")
		if core_res and inv:
			inv.add_item(core_res, 2)
		var csm: ClassSkillManager = pl.class_skill_manager if (pl and pl.class_skill_manager) else ClassSkillManager.get_default()
		var has_ov: bool = (inv != null and inv.has_item(&"book_overcharge")) or (csm != null and csm.is_skill_learned(&"overcharge_mastery"))
		if inv and not has_ov:
			var ov_res: ItemData = dm.resolve_item_resource(&"book_overcharge")
			if ov_res and inv.add_item(ov_res, 1) > 0:
				var eb2 := get_node_or_null("/root/EventBus")
				if eb2 and eb2.has_signal("show_floating_text"):
					eb2.show_floating_text.emit("Dapat %s!" % ov_res.item_name, global_position + Vector2(0.0, -44.0), Color(1.0, 0.88, 0.34))

	# Grant Guild Points bonus for conquering the Floor 2 Mini-Boss!
	var pl_stats := find_target_player() as Player
	var stats: CharacterStats = pl_stats.character_stats if (pl_stats and pl_stats.character_stats) else CharacterStats.get_default()
	if stats:
		stats.add_guild_points(80, true)

	super._on_died()
