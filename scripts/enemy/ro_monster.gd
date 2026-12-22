class_name RoMonster
extends BaseEnemy

## RoMonster.gd
## Configurable Ragnarok Online Classic animated field monster & Field MVP subclass.
## Supports 4-frame horizontal spritesheets, Passive / Aggressive / Pack-Assist / MVP AI,
## elemental weaknesses, and distinct special attack patterns (spore_spit, fox_fire, sand_nova,
## king_bounce, dash_charge) while remaining 100% compatible with BaseEnemy & StateMachine.

@export var sprite_sheet_path: String = ""
@export var anim_fps: float = 5.5
@export var special_attack_style: StringName = &"melee" # &"melee", &"spore_spit", &"fox_fire", &"sand_nova", &"king_bounce", &"dash_charge"
@export var special_cooldown: float = 3.2
@export var body_collider_radius: float = 7.5
@export var hurtbox_radius: float = 10.5
@export var hitbox_radius: float = 12.0

var _anim_timer: float = 0.0
var _special_timer: float = 1.6
var _dash_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _valkyrie_phase_idx: int = 0


func _ready() -> void:
	super._ready()
	_setup_ro_sprite_and_colliders()
	if is_mvp_boss:
		_world_hp_bar_width = 34.0
		if _world_hp_bar_root and is_instance_valid(_world_hp_bar_root):
			_world_hp_bar_root.visible = true


func _setup_ro_sprite_and_colliders() -> void:
	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(sprite)
	if not sprite_sheet_path.is_empty() and ResourceLoader.exists(sprite_sheet_path):
		var tex := load(sprite_sheet_path) as Texture2D
		if tex:
			sprite.texture = tex
			sprite.hframes = 4
			sprite.vframes = 1
			sprite.frame = 0
			var fh: float = float(tex.get_height())
			sprite.offset = Vector2(0.0, -fh * 0.36)

	if not collision_shape:
		collision_shape = CollisionShape2D.new()
		collision_shape.name = "CollisionShape2D"
		var c := CircleShape2D.new()
		c.radius = body_collider_radius
		collision_shape.shape = c
		collision_shape.position = Vector2(0.0, 2.0)
		add_child(collision_shape)

	if hurtbox_component:
		hurtbox_component.defense = defense
		hurtbox_component.invulnerability_duration = 0.18
		for ch in hurtbox_component.get_children():
			if ch is CollisionShape2D and (ch as CollisionShape2D).shape is CircleShape2D:
				((ch as CollisionShape2D).shape as CircleShape2D).radius = hurtbox_radius

	if hitbox_component:
		hitbox_component.damage = base_damage
		hitbox_component.knockback_force = knockback_force
		hitbox_component.is_active = false
		for ch in hitbox_component.get_children():
			if ch is CollisionShape2D and (ch as CollisionShape2D).shape is CircleShape2D:
				((ch as CollisionShape2D).shape as CircleShape2D).radius = hitbox_radius


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead:
		return

	# Smooth 4-frame pixel-crisp animation
	if sprite and sprite.hframes > 1:
		var spd_mult: float = 1.45 if velocity.length() > 14.0 else 0.85
		_anim_timer += delta * anim_fps * spd_mult
		if _anim_timer >= 1.0:
			_anim_timer -= 1.0
			sprite.frame = (sprite.frame + 1) % sprite.hframes

	if parry_stun_timer > 0.0:
		_dash_timer = 0.0
		return

	# Active dash lunge for dash_charge monsters (Timber Wolf / Sand Strider)
	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
		velocity = _dash_dir * (move_speed * 2.1)
		move_and_slide()
		if _dash_timer <= 0.0 and hitbox_component:
			hitbox_component.is_active = false
		return

	# Special RO monster / MVP skills when actively chasing/provoked!
	if special_attack_style == &"melee" or not should_aggro_player():
		return
	var pl := find_target_player()
	if not pl or not is_instance_valid(pl) or (pl is Player and (pl as Player).is_dead):
		return
	var dist: float = global_position.distance_to(pl.global_position)
	if dist > deaggro_radius:
		return

	_special_timer -= delta
	if _special_timer <= 0.0:
		_special_timer = special_cooldown
		_execute_ro_special(pl, dist)


func _execute_ro_special(pl: CharacterBody2D, dist: float) -> void:
	var dir: Vector2 = (pl.global_position - global_position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.DOWN

	match special_attack_style:
		&"spore_spit":
			if dist <= 150.0:
				_fire_enemy_orb(dir, maxi(8, int(round(float(base_damage) * 0.9))), 145.0, Color(0.56, 0.96, 0.44))
		&"fox_fire":
			if dist <= 185.0:
				for ang in [-0.26, 0.0, 0.26]:
					_fire_enemy_orb(dir.rotated(ang), maxi(12, int(round(float(base_damage) * 0.85))), 165.0, Color(1.0, 0.52, 0.26))
		&"king_bounce":
			if dist <= 92.0:
				_spawn_mvp_radial_slam(54.0, Color(1.0, 0.56, 0.78))
		&"sand_nova":
			if dist <= 190.0:
				for i in range(6):
					var a: float = TAU * float(i) / 6.0 + randf_range(-0.1, 0.1)
					_fire_enemy_orb(Vector2(cos(a), sin(a)), maxi(14, int(round(float(base_damage) * 0.8))), 150.0, Color(1.0, 0.84, 0.34))
				if dist <= 72.0:
					_spawn_mvp_radial_slam(62.0, Color(1.0, 0.82, 0.30))
		&"bone_arrow":
			if dist <= 175.0:
				_fire_enemy_orb(dir, maxi(12, int(round(float(base_damage) * 0.95))), 195.0, Color(0.92, 0.90, 0.82))
		&"dark_bolt":
			if dist <= 185.0:
				for ang in [-0.14, 0.14]:
					_fire_enemy_orb(dir.rotated(ang), maxi(14, int(round(float(base_damage) * 0.88))), 172.0, Color(0.76, 0.42, 1.0))
		&"empress_flames":
			if dist <= 190.0:
				for ang in [-0.30, 0.0, 0.30]:
					_fire_enemy_orb(dir.rotated(ang), maxi(16, int(round(float(base_damage) * 0.85))), 170.0, Color(0.46, 0.86, 1.0))
				if dist <= 88.0:
					_spawn_mvp_radial_slam(58.0, Color(0.48, 0.86, 1.0))
		&"osiris_curse":
			if dist <= 200.0:
				for i in range(8):
					var a2: float = TAU * float(i) / 8.0 + randf_range(-0.08, 0.08)
					_fire_enemy_orb(Vector2(cos(a2), sin(a2)), maxi(18, int(round(float(base_damage) * 0.82))), 158.0, Color(0.84, 0.44, 1.0))
				if dist <= 84.0:
					_spawn_mvp_radial_slam(68.0, Color(0.96, 0.78, 0.30))
		&"valkyrie_sovereign":
			# 3 signature endgame MVP patterns: valkyrie_spears (5-fan) -> valkyrie_nova (360° ring + slam) -> lightning dash_charge!
			var p: int = _valkyrie_phase_idx % 3
			_valkyrie_phase_idx += 1
			if p == 0 and dist <= 240.0:
				for deg in [-30.0, -15.0, 0.0, 15.0, 30.0]:
					_fire_enemy_orb(dir.rotated(deg_to_rad(deg)), maxi(18, int(round(float(base_damage) * 0.90))), 195.0, Color(1.0, 0.90, 0.42))
			elif p == 1 and dist <= 240.0:
				for i in range(10):
					var av: float = TAU * float(i) / 10.0
					_fire_enemy_orb(Vector2(cos(av), sin(av)), maxi(18, int(round(float(base_damage) * 0.85))), 165.0, Color(0.98, 0.96, 0.72))
				if dist <= 95.0:
					_spawn_mvp_radial_slam(72.0, Color(1.0, 0.88, 0.36))
			elif dist > 20.0:
				_dash_dir = dir
				_dash_timer = 0.30
				if hitbox_component:
					hitbox_component.damage = maxi(base_damage, int(round(float(base_damage) * 1.25)))
					hitbox_component.reset_hit_targets()
					hitbox_component.is_active = true
		&"dash_charge":
			if dist > 26.0 and dist <= 125.0:
				_dash_dir = dir
				_dash_timer = 0.28
				if hitbox_component:
					hitbox_component.damage = maxi(base_damage, int(round(float(base_damage) * 1.15)))
					hitbox_component.reset_hit_targets()
					hitbox_component.is_active = true


func _fire_enemy_orb(dir: Vector2, dmg: int, spd: float, col: Color) -> void:
	if not is_inside_tree() or not get_parent():
		return
	var orb := HitboxComponent.new()
	orb.name = "RoMobOrb"
	orb.collision_layer = 64
	orb.collision_mask = 4
	orb.faction = HitboxComponent.Faction.ENEMY
	orb.damage = dmg
	orb.knockback_force = 85.0
	orb.is_active = true
	orb.global_position = global_position + dir * 10.0
	orb.z_index = 9

	var c := CollisionShape2D.new()
	var sh := CircleShape2D.new()
	sh.radius = 5.0
	c.shape = sh
	orb.add_child(c)

	var vis := ColorRect.new()
	vis.position = Vector2(-4.0, -4.0)
	vis.size = Vector2(8.0, 8.0)
	vis.color = col
	vis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orb.add_child(vis)

	get_parent().add_child(orb)
	var travel_t: float = 1.15
	var end_pos: Vector2 = orb.global_position + dir * (spd * travel_t)
	var tw := orb.create_tween()
	tw.tween_property(orb, "global_position", end_pos, travel_t)
	tw.tween_callback(orb.queue_free)
	var orb_wref: WeakRef = weakref(orb)
	orb.hit_landed.connect(func(_hb: Area2D) -> void:
		var o: Node = orb_wref.get_ref() as Node
		if o and is_instance_valid(o):
			o.queue_free()
	, CONNECT_ONE_SHOT)


func _spawn_mvp_radial_slam(radius: float, col: Color) -> void:
	if not is_inside_tree() or not get_parent():
		return
	var stage_3d := World25DStage.get_active()
	if stage_3d:
		stage_3d.spawn_danger_telegraph(global_position, radius, 0.42)
	var fx := Node2D.new()
	fx.global_position = global_position
	fx.z_index = 8
	var pts := PackedVector2Array()
	for i in range(20):
		var a: float = TAU * float(i) / 20.0
		pts.append(Vector2(cos(a) * radius, sin(a) * radius * 0.78))
	var fill := Polygon2D.new()
	fill.polygon = pts
	fill.color = Color(col.r, col.g, col.b, 0.28)
	fx.add_child(fill)
	var ring := Line2D.new()
	ring.points = pts
	ring.closed = true
	ring.width = 2.0
	ring.default_color = Color(col.r, col.g, col.b, 0.94)
	fx.add_child(ring)
	get_parent().add_child(fx)

	var pl := find_target_player()
	if pl and is_instance_valid(pl) and pl is Player and not (pl as Player).is_dead:
		if global_position.distance_to(pl.global_position) <= radius + 6.0 and (pl as Player).hurtbox_component:
			var slam_hb := HitboxComponent.new()
			slam_hb.faction = HitboxComponent.Faction.ENEMY
			slam_hb.damage = maxi(base_damage, int(round(float(base_damage) * 1.25)))
			slam_hb.knockback_force = knockback_force * 1.35
			slam_hb.is_active = true
			add_child(slam_hb)
			slam_hb.global_position = global_position
			(pl as Player).hurtbox_component.receive_hit(slam_hb)
			slam_hb.queue_free()

	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "scale", Vector2(1.12, 1.12), 0.24)
	tw.tween_property(fx, "modulate:a", 0.0, 0.34).set_delay(0.08)
	tw.chain().tween_callback(fx.queue_free)
