class_name WorldItem
extends Node2D

## WorldItem.gd
## Physical ground item dropped in the game world.
## Supports floating bob animation, single pickup integrity, and auto/interact pickup.

signal picked_up(item_data: ItemData, quantity: int)

@export var item_data: ItemData:
	set(val):
		item_data = val
		_update_visuals()

@export var quantity: int = 1
@export var auto_pickup: bool = true
@export var pickup_cooldown: float = 0.2
@export var magnet_enabled: bool = true
@export var magnet_radius: float = 44.0
@export var magnet_delay: float = 0.28
@export var magnet_speed: float = 210.0

@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var shadow: Sprite2D = get_node_or_null("Shadow") as Sprite2D
@onready var pickup_area: Area2D = get_node_or_null("PickupArea") as Area2D
@onready var interactable: Interactable = get_node_or_null("Interactable") as Interactable

var _elapsed: float = 0.0
var _is_picked_up: bool = false
var _is_processing_pickup: bool = false
var _base_sprite_y: float = -6.0
var _bounce_active: bool = false
var _bounce_elapsed: float = 0.0
var _bounce_duration: float = 0.28
var _bounce_height: float = 14.0
var _bounce_origin_offset: Vector2 = Vector2.ZERO
var _is_magnet_pulling: bool = false


func _ready() -> void:
	add_to_group(&"world_item")
	y_sort_enabled = true
	_setup_nodes_if_missing()
	_update_visuals()

	if pickup_area and not pickup_area.body_entered.is_connected(_on_body_entered):
		pickup_area.body_entered.connect(_on_body_entered)

	if interactable and not interactable.interacted.is_connected(_on_interacted):
		interactable.interacted.connect(_on_interacted)


func _setup_nodes_if_missing() -> void:
	if not sprite:
		sprite = Sprite2D.new()
		sprite.name = "Sprite2D"
		sprite.position = Vector2(0, _base_sprite_y)
		add_child(sprite)

	if not pickup_area:
		pickup_area = Area2D.new()
		pickup_area.name = "PickupArea"
		# Layer 0, Mask 2 (Player Body)
		pickup_area.collision_layer = 0
		pickup_area.collision_mask = 2
		var col := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 12.0
		col.shape = circle
		pickup_area.add_child(col)
		add_child(pickup_area)


func play_drop_bounce(scatter_offset: Vector2 = Vector2.ZERO, hop_height: float = 14.0, duration: float = 0.28) -> void:
	_bounce_active = true
	_bounce_elapsed = 0.0
	_bounce_duration = maxf(0.10, duration)
	_bounce_height = maxf(4.0, hop_height)
	_bounce_origin_offset = -scatter_offset * 0.72
	if sprite:
		sprite.position = Vector2(_bounce_origin_offset.x, _base_sprite_y + _bounce_origin_offset.y)


func is_magnet_pulling() -> bool:
	return _is_magnet_pulling


func _process(delta: float) -> void:
	if _is_picked_up:
		return

	_elapsed += delta
	if _bounce_active:
		_bounce_elapsed += delta
		var t: float = clampf(_bounce_elapsed / _bounce_duration, 0.0, 1.0)
		var arc_y: float = 0.0
		if t < 0.72:
			arc_y = sin((t / 0.72) * PI) * _bounce_height
		else:
			arc_y = sin(((t - 0.72) / 0.28) * PI) * (_bounce_height * 0.28)
		var ox: float = lerpf(_bounce_origin_offset.x, 0.0, t)
		var oy: float = lerpf(_bounce_origin_offset.y, 0.0, t)
		if sprite:
			sprite.position = Vector2(ox, _base_sprite_y + oy - arc_y)
		if shadow:
			var sc: float = clampf(1.0 - arc_y / 34.0, 0.55, 1.0)
			shadow.scale = Vector2(sc, sc)
		if t >= 1.0:
			_bounce_active = false
			if sprite:
				sprite.position = Vector2(0.0, _base_sprite_y)
			if shadow:
				shadow.scale = Vector2.ONE
		return

	if sprite:
		sprite.position = Vector2(0.0, _base_sprite_y + sin(_elapsed * 4.5) * 2.0)

	_tick_pickup_magnet(delta)


func _tick_pickup_magnet(delta: float) -> void:
	_is_magnet_pulling = false
	if not auto_pickup or not magnet_enabled or _is_processing_pickup or item_data == null or quantity <= 0:
		return
	if _elapsed < maxf(pickup_cooldown, magnet_delay) or not is_inside_tree():
		return

	var players := get_tree().get_nodes_in_group(&"player")
	if players.is_empty():
		return
	var pl := players[0] as Node2D
	if not pl or not is_instance_valid(pl):
		return
	if pl is Player and (pl as Player).is_dead:
		return

	var dist: float = global_position.distance_to(pl.global_position)
	if dist > magnet_radius:
		return

	var inv: InventoryManager = null
	if "inventory_manager" in pl and pl.inventory_manager:
		inv = pl.inventory_manager
	else:
		inv = InventoryManager.get_default()
	if not inv or inv.get_available_space_for(item_data) <= 0:
		return

	_is_magnet_pulling = true
	var closeness: float = clampf(1.0 - dist / maxf(1.0, magnet_radius), 0.0, 1.0)
	var pull_spd: float = lerpf(magnet_speed * 0.65, magnet_speed * 1.4, closeness)
	global_position = global_position.move_toward(pl.global_position, pull_spd * delta)
	if global_position.distance_to(pl.global_position) <= 11.0:
		pickup(pl)


func _update_visuals() -> void:
	if not is_inside_tree() or not sprite:
		return

	if item_data and item_data.icon:
		sprite.texture = item_data.icon
		sprite.visible = true
	else:
		sprite.texture = null


func _on_body_entered(body: Node2D) -> void:
	if not auto_pickup:
		return
	if body is Player or body.is_in_group(&"player"):
		pickup(body)


func _on_interacted(player: Player) -> void:
	pickup(player)


## Attempts to collect this item into inventory.
## Supports partial pickup: inserts as many items as inventory capacity allows.
## Remains in the world if inventory is completely full or if partial quantity remains.
func pickup(collector: Node2D = null) -> bool:
	if _is_picked_up or _is_processing_pickup or _elapsed < pickup_cooldown:
		return false

	if item_data == null or quantity <= 0:
		return false

	var inv: InventoryManager = null
	if collector and "inventory_manager" in collector and collector.inventory_manager:
		inv = collector.inventory_manager
	else:
		inv = InventoryManager.get_default()

	if not inv:
		return false

	_is_processing_pickup = true

	var available := inv.get_available_space_for(item_data)
	if available <= 0:
		_is_processing_pickup = false
		var event_bus := get_node_or_null("/root/EventBus")
		if event_bus and event_bus.has_signal("show_floating_text"):
			event_bus.show_floating_text.emit("Tas Penuh!", global_position + Vector2(0, -12), Color(1.0, 0.35, 0.35))
		return false

	# Add as many items as can fit (partial insertion)
	var to_insert := mini(quantity, available)
	var added := inv.add_item(item_data, to_insert)
	if added <= 0:
		_is_processing_pickup = false
		return false

	quantity -= added
	picked_up.emit(item_data, added)

	var event_bus := get_node_or_null("/root/EventBus")
	if event_bus and event_bus.has_signal("show_floating_text"):
		var rarity_col := item_data.get_rarity_color()
		event_bus.show_floating_text.emit("+%d %s" % [added, item_data.item_name], global_position + Vector2(0, -14), rarity_col)

	if quantity <= 0:
		# Entire stack collected -> clean up entity
		_is_picked_up = true
		if is_inside_tree():
			var tween := create_tween()
			if tween:
				tween.set_parallel(true)
				tween.tween_property(self, "position:y", position.y - 12.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tween.tween_property(self, "scale", Vector2(0.1, 0.1), 0.2)
				tween.tween_property(self, "modulate:a", 0.0, 0.2)
				tween.chain().tween_callback(queue_free)
			else:
				queue_free()
		else:
			queue_free()
	else:
		# Partial pickup: remainder stays in world
		_is_processing_pickup = false
		_elapsed = 0.0 # reset cooldown before next pickup attempt

	return true

