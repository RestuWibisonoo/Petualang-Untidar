class_name SlimeProjectile
extends Area2D

## SlimeProjectile.gd
## Pixel-crisp ranged acid orb fired by SpitterSlime in CombatArena.
## Integrates natively with HitboxComponent & HurtboxComponent so Player Dash I-Frames
## cleanly dodge projectiles with "DODGED!" feedback.

@export var speed: float = 148.0
@export var damage: int = 12
@export var knockback_force: float = 85.0
@export var lifetime: float = 2.2

var direction: Vector2 = Vector2.DOWN
var _elapsed: float = 0.0
var _impacted: bool = false
var _dodged_announced: bool = false
var _hitbox: HitboxComponent = null
var _sprite: Sprite2D = null


func _ready() -> void:
	z_index = 6
	# Area detects World walls (Layer 1) + Player Hurtbox (Layer 3: 4) for dodge detection
	collision_layer = 0
	collision_mask = 5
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
	if ResourceLoader.exists("res://assets/effects/slime_orb.png"):
		_sprite.texture = load("res://assets/effects/slime_orb.png") as Texture2D
	add_child(_sprite)

	# Native HitboxComponent so Player defense, knockback, and Dash I-Frames work identically to melee!
	_hitbox = HitboxComponent.new()
	_hitbox.name = "HitboxComponent"
	_hitbox.collision_layer = 64  # Enemy Hitbox
	_hitbox.collision_mask = 4    # Player Hurtbox
	_hitbox.faction = HitboxComponent.Faction.ENEMY
	_hitbox.damage = damage
	_hitbox.knockback_force = knockback_force
	_hitbox.is_active = true
	var h_col := CollisionShape2D.new()
	var h_shape := CircleShape2D.new()
	h_shape.radius = 5.0
	h_col.shape = h_shape
	_hitbox.add_child(h_col)
	add_child(_hitbox)

	_hitbox.hit_landed.connect(_on_hit_landed)
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	if _impacted:
		return
	_elapsed += delta
	if _elapsed >= lifetime:
		_impact(false)
		return
	global_position += direction.normalized() * speed * delta
	if _sprite:
		_sprite.rotation += delta * 7.0


func _on_hit_landed(_target_hurtbox: Area2D) -> void:
	_impact(true)


func _on_area_entered(area: Area2D) -> void:
	if _impacted or _dodged_announced:
		return
	if area is HurtboxComponent:
		var hb := area as HurtboxComponent
		if hb.faction == HurtboxComponent.Faction.PLAYER and hb.is_invulnerable:
			_dodged_announced = true
			var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
			if eb and eb.has_signal("show_floating_text"):
				eb.show_floating_text.emit("DODGED!", hb.global_position + Vector2(0, -24), Color(0.45, 0.96, 1.0))


func _on_body_entered(body: Node2D) -> void:
	if _impacted:
		return
	if body is StaticBody2D or body is TileMapLayer:
		_impact(true)


func _impact(spawn_splash: bool) -> void:
	if _impacted:
		return
	_impacted = true
	if _hitbox:
		_hitbox.is_active = false
		_hitbox.set_deferred("monitoring", false)
		_hitbox.set_deferred("monitorable", false)
	if spawn_splash and is_inside_tree() and get_parent():
		_spawn_splash_vfx(get_parent(), global_position)
	queue_free()


func _spawn_splash_vfx(host: Node, origin: Vector2) -> void:
	for i in range(6):
		var dot := ColorRect.new()
		dot.size = Vector2(2.0, 2.0)
		dot.color = Color(0.58, 0.96, 0.28, 1.0) if i % 2 == 0 else Color(0.72, 0.36, 0.94, 1.0)
		dot.top_level = true
		dot.z_index = 12
		dot.position = origin - Vector2(1.0, 1.0)
		host.add_child(dot)
		var ang: float = TAU * float(i) / 6.0 + randf_range(-0.25, 0.25)
		var target_pos: Vector2 = dot.position + Vector2(cos(ang), sin(ang)) * randf_range(8.0, 16.0)
		var tw := dot.create_tween()
		tw.set_parallel(true)
		tw.tween_property(dot, "position", target_pos, 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(dot, "modulate:a", 0.0, 0.22)
		tw.chain().tween_callback(dot.queue_free)
