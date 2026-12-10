class_name ArcaneBoltProjectile
extends Area2D

## ArcaneBoltProjectile.gd
## Player ranged active skill projectile (Arcane Bolt / Energy Slash).
## Scales damage from Player ATK, leaves a crisp cyan-violet pixel energy trail,
## damages enemies, smashes BreakableProps, and activates DungeonSwitches from afar!

signal impacted(hit_target: Node)

@export var speed: float = 240.0
@export var damage: int = 18
@export var knockback_force: float = 130.0
@export var lifetime: float = 1.15
@export var piercing: bool = false
@export var aoe_explosion_radius: float = 0.0
@export var hitbox_radius: float = 7.0
@export var is_critical: bool = false
@export var is_skill_hit: bool = true

var direction: Vector2 = Vector2.RIGHT
var caster: Player = null
var hit_label: String = "ARCANE BOLT"
var projectile_color: Color = Color.WHITE
var trail_color_a: Color = Color(0.46, 0.88, 1.0, 0.85)
var trail_color_b: Color = Color(0.68, 0.44, 1.0, 0.80)
var visual_scale: Vector2 = Vector2.ONE
var status_effect_id: StringName = &""
var status_duration: float = 0.0
var status_value: float = 0.0
var attack_element: StringName = &"neutral"

var _elapsed: float = 0.0
var _trail_timer: float = 0.0
var _impacted: bool = false
var _sprite: Sprite2D = null
var _hitbox: HitboxComponent = null

static var _bolt_tex_loaded: bool = false
static var _bolt_tex_cache: Texture2D = null


static func _get_bolt_texture() -> Texture2D:
	if not _bolt_tex_loaded:
		_bolt_tex_loaded = true
		if ResourceLoader.exists("res://assets/effects/arcane_bolt.png"):
			_bolt_tex_cache = load("res://assets/effects/arcane_bolt.png") as Texture2D
	return _bolt_tex_cache


func _ready() -> void:
	z_index = 8
	collision_layer = 0
	collision_mask = 1 # World solid walls/obstacles (Layer 1)
	monitoring = true
	monitorable = false

	var col := CollisionShape2D.new()
	var cshape := CircleShape2D.new()
	cshape.radius = 5.0
	col.shape = cshape
	add_child(col)

	_sprite = Sprite2D.new()
	_sprite.name = "Sprite2D"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.texture = _get_bolt_texture()
	_sprite.rotation = direction.normalized().angle()
	_sprite.modulate = projectile_color
	_sprite.scale = visual_scale
	add_child(_sprite)

	# Native PLAYER HitboxComponent -> hits Enemies, BreakableProps, TrainingDummy, and DungeonSwitches!
	_hitbox = HitboxComponent.new()
	_hitbox.name = "HitboxComponent"
	_hitbox.collision_layer = 8  # Player Hitbox
	_hitbox.collision_mask = 32  # Enemy / Neutral Hurtbox
	_hitbox.faction = HitboxComponent.Faction.PLAYER
	_hitbox.damage = damage
	_hitbox.knockback_force = knockback_force
	_hitbox.is_critical = is_critical
	_hitbox.attack_element = attack_element
	_hitbox.is_active = true
	var h_col := CollisionShape2D.new()
	var h_shape := CircleShape2D.new()
	h_shape.radius = hitbox_radius
	h_col.shape = h_shape
	_hitbox.add_child(h_col)
	add_child(_hitbox)

	_hitbox.hit_landed.connect(_on_hit_landed)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _impacted:
		return
	_elapsed += delta
	if _elapsed >= lifetime:
		_detonate(null, false)
		return

	var step_dir: Vector2 = direction.normalized() if direction.length_squared() > 0.001 else Vector2.RIGHT
	global_position += step_dir * speed * delta
	if _sprite:
		_sprite.rotation = step_dir.angle()

	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_trail_timer = 0.045
		_spawn_trail_mote()


func _on_hit_landed(target_hurtbox: Area2D) -> void:
	if _impacted:
		return
	var target_parent := target_hurtbox.get_parent() if target_hurtbox else null
	if target_parent and status_effect_id != &"" and status_duration > 0.0 and target_parent.has_method("apply_status_effect"):
		target_parent.apply_status_effect(status_effect_id, status_duration, status_value)
	if caster and is_instance_valid(caster):
		if target_parent is BaseEnemy or target_parent is TrainingDummy:
			caster.register_combat_hit(damage, hit_label)
			if caster.has_method("on_combat_hit_delivered"):
				caster.on_combat_hit_delivered(damage, is_critical, is_skill_hit)
	if piercing:
		if is_inside_tree() and get_parent():
			_spawn_impact_sparks(get_parent(), global_position)
		impacted.emit(target_hurtbox)
		return
	_detonate(target_hurtbox, true)


func _on_body_entered(body: Node2D) -> void:
	if _impacted:
		return
	if body == caster:
		return
	# Fly cleanly over low chasm/pit barriers for ranged Arcane Bolt puzzles!
	if body.is_in_group(&"ranged_passthrough"):
		return
	# Don't prematurely explode on BreakableProp solid body before its Hurtbox receives the hit!
	if body is BreakableProp:
		var hb := body.get_node_or_null("HurtboxComponent") as HurtboxComponent
		if hb and _hitbox and not _hitbox.has_hit_target(hb):
			hb.receive_hit(_hitbox)
		_detonate(body, true)
		return
	if body is StaticBody2D or body is TileMapLayer:
		_detonate(body, true)


func _detonate(hit_target: Node, spawn_sparks: bool) -> void:
	if _impacted:
		return
	_impacted = true
	if _hitbox:
		_hitbox.is_active = false
		_hitbox.set_deferred("monitoring", false)
		_hitbox.set_deferred("monitorable", false)
	if spawn_sparks and is_inside_tree() and get_parent():
		if aoe_explosion_radius > 4.0:
			_trigger_aoe_explosion(hit_target)
		_spawn_impact_sparks(get_parent(), global_position)
		var audio_mgr := get_node_or_null("/root/AudioManager")
		if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
			audio_mgr.play_sfx_by_id(&"hit_enemy", 0.16)
	impacted.emit(hit_target)
	queue_free()


func _trigger_aoe_explosion(primary_target: Node) -> void:
	if not is_inside_tree() or not _hitbox:
		return
	var prev_dmg: int = _hitbox.damage
	var prev_kb: float = _hitbox.knockback_force
	var prev_active: bool = _hitbox.is_active
	_hitbox.damage = maxi(8, int(round(float(damage) * 0.85)))
	_hitbox.knockback_force = knockback_force * 1.15
	_hitbox.is_critical = is_critical
	_hitbox.is_active = true

	var tree := get_tree()
	var visited: Dictionary = {}
	if primary_target and is_instance_valid(primary_target):
		var prim_parent := primary_target.get_parent() if primary_target is Area2D else primary_target
		if prim_parent:
			visited[prim_parent.get_instance_id()] = true

	for grp in [&"enemy", &"training_dummy", &"breakable_prop", &"dungeon_switch"]:
		for node in tree.get_nodes_in_group(grp):
			if not (node is Node2D) or not is_instance_valid(node):
				continue
			var nid: int = node.get_instance_id()
			if visited.has(nid):
				continue
			visited[nid] = true
			if global_position.distance_to((node as Node2D).global_position) > aoe_explosion_radius + 8.0:
				continue
			if node is DungeonSwitch:
				if not (node as DungeonSwitch).is_activated:
					(node as DungeonSwitch).activate()
				continue
			if node is BaseEnemy and (node as BaseEnemy).is_dead:
				continue
			var hb: HurtboxComponent = node.get_node_or_null("HurtboxComponent") as HurtboxComponent
			if not hb and "hurtbox_component" in node:
				hb = node.hurtbox_component as HurtboxComponent
			if hb and is_instance_valid(hb):
				hb.receive_hit(_hitbox)
				if status_effect_id != &"" and status_duration > 0.0 and node.has_method("apply_status_effect"):
					node.apply_status_effect(status_effect_id, status_duration, status_value)
				if caster and is_instance_valid(caster) and (node is BaseEnemy or node is TrainingDummy):
					if caster.has_method("on_combat_hit_delivered"):
						caster.on_combat_hit_delivered(_hitbox.damage, is_critical, is_skill_hit)

	_hitbox.damage = prev_dmg
	_hitbox.knockback_force = prev_kb
	_hitbox.is_active = prev_active

	# Crisp fiery/arcane AoE ring VFX
	var fx := Node2D.new()
	fx.global_position = global_position
	fx.z_index = 14
	get_parent().add_child(fx)
	var pts := PackedVector2Array()
	for i in range(20):
		var a: float = TAU * float(i) / 20.0
		pts.append(Vector2(cos(a), sin(a) * 0.86) * aoe_explosion_radius)
	var fill := Polygon2D.new()
	fill.polygon = pts
	fill.color = Color(trail_color_a.r, trail_color_a.g, trail_color_a.b, 0.34)
	fx.add_child(fill)
	var ring := Line2D.new()
	ring.points = pts
	ring.closed = true
	ring.width = 2.4
	ring.default_color = Color(trail_color_b.r, trail_color_b.g, trail_color_b.b, 0.96)
	fx.add_child(ring)
	fx.scale = Vector2(0.25, 0.25)
	var tw := fx.create_tween()
	tw.set_parallel(true)
	tw.tween_property(fx, "scale", Vector2(1.12, 1.12), 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(fx, "modulate:a", 0.0, 0.26).set_delay(0.05)
	tw.chain().tween_callback(fx.queue_free)
	if caster and is_instance_valid(caster):
		caster.apply_camera_shake(4.2, 0.16)


func _spawn_trail_mote() -> void:
	if not is_inside_tree() or not get_parent():
		return
	var mote := ColorRect.new()
	mote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mote.size = Vector2(3.0, 3.0)
	mote.color = trail_color_a if randf() > 0.4 else trail_color_b
	mote.top_level = true
	mote.z_index = 7
	mote.position = global_position + Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)) - Vector2(1.5, 1.5)
	get_parent().add_child(mote)
	var tw := mote.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mote, "scale", Vector2(0.2, 0.2), 0.16)
	tw.tween_property(mote, "modulate:a", 0.0, 0.16)
	tw.chain().tween_callback(mote.queue_free)


func _spawn_impact_sparks(host: Node, origin: Vector2) -> void:
	for i in range(8):
		var dot := ColorRect.new()
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		dot.size = Vector2(2.0, 2.0)
		dot.color = Color(trail_color_a.r, trail_color_a.g, trail_color_a.b, 1.0) if i % 2 == 0 else Color(trail_color_b.r, trail_color_b.g, trail_color_b.b, 1.0)
		dot.top_level = true
		dot.z_index = 14
		dot.position = origin - Vector2(1.0, 1.0)
		host.add_child(dot)
		var ang: float = TAU * float(i) / 8.0 + randf_range(-0.2, 0.2)
		var end_p: Vector2 = dot.position + Vector2(cos(ang), sin(ang)) * randf_range(10.0, 20.0)
		var tw := dot.create_tween()
		tw.set_parallel(true)
		tw.tween_property(dot, "position", end_p, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(dot, "modulate:a", 0.0, 0.20)
		tw.chain().tween_callback(dot.queue_free)
