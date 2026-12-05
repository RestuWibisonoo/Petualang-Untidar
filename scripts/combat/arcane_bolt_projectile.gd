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

var direction: Vector2 = Vector2.RIGHT
var caster: Player = null

var _elapsed: float = 0.0
var _trail_timer: float = 0.0
var _impacted: bool = false
var _sprite: Sprite2D = null
var _hitbox: HitboxComponent = null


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
	if ResourceLoader.exists("res://assets/effects/arcane_bolt.png"):
		_sprite.texture = load("res://assets/effects/arcane_bolt.png") as Texture2D
	_sprite.rotation = direction.normalized().angle()
	add_child(_sprite)

	# Native PLAYER HitboxComponent -> hits Enemies, BreakableProps, TrainingDummy, and DungeonSwitches!
	_hitbox = HitboxComponent.new()
	_hitbox.name = "HitboxComponent"
	_hitbox.collision_layer = 8  # Player Hitbox
	_hitbox.collision_mask = 32  # Enemy / Neutral Hurtbox
	_hitbox.faction = HitboxComponent.Faction.PLAYER
	_hitbox.damage = damage
	_hitbox.knockback_force = knockback_force
	_hitbox.is_critical = false
	_hitbox.is_active = true
	var h_col := CollisionShape2D.new()
	var h_shape := CircleShape2D.new()
	h_shape.radius = 7.0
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
		_trail_timer = 0.032
		_spawn_trail_mote()


func _on_hit_landed(target_hurtbox: Area2D) -> void:
	if _impacted:
		return
	if caster and is_instance_valid(caster):
		var target_parent := target_hurtbox.get_parent() if target_hurtbox else null
		if target_parent is BaseEnemy or target_parent is TrainingDummy:
			caster.register_combat_hit(damage, "ARCANE BOLT")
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
		_spawn_impact_sparks(get_parent(), global_position)
		var audio_mgr := get_node_or_null("/root/AudioManager")
		if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
			audio_mgr.play_sfx_by_id(&"hit_enemy", 0.16)
	impacted.emit(hit_target)
	queue_free()


func _spawn_trail_mote() -> void:
	if not is_inside_tree() or not get_parent():
		return
	var mote := ColorRect.new()
	mote.size = Vector2(3.0, 3.0)
	mote.color = Color(0.46, 0.88, 1.0, 0.85) if randf() > 0.4 else Color(0.68, 0.44, 1.0, 0.80)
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
		dot.size = Vector2(2.0, 2.0)
		dot.color = Color(0.54, 0.94, 1.0, 1.0) if i % 2 == 0 else Color(0.76, 0.48, 1.0, 1.0)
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
