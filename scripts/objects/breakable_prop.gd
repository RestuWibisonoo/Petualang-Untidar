class_name BreakableProp
extends StaticBody2D

## BreakableProp.gd
## Smashable dungeon/frontier prop (wooden crate, oak barrel, mana crystal).
## Receives Player attacks via HurtboxComponent, spawns pixel debris burst,
## and optionally grants a small HP restore orb or inventory item reward.

signal broken(prop: BreakableProp)

@export var prop_kind: StringName = &"crate" # &"crate", &"barrel", &"crystal"
@export var max_hp: int = 15
@export var heal_drop_amount: int = 10
@export var gold_drop_amount: int = 5
@export var drop_item_id: StringName = &""
@export var drop_quantity: int = 1

var is_broken: bool = false

var _sprite: Sprite2D = null
var _col: CollisionShape2D = null
var _health: HealthComponent = null
var _hurtbox: HurtboxComponent = null


func _ready() -> void:
	y_sort_enabled = true
	collision_layer = 1
	collision_mask = 0
	add_to_group(&"breakable_prop")

	_setup_visuals_and_components()


func _setup_visuals_and_components() -> void:
	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if not _sprite:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite2D"
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.texture = _resolve_texture()
		_sprite.offset = Vector2(0.0, -7.0)
		add_child(_sprite)
	elif not _sprite.texture:
		_sprite.texture = _resolve_texture()

	_col = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not _col:
		_col = CollisionShape2D.new()
		_col.name = "CollisionShape2D"
		var rect := RectangleShape2D.new()
		rect.size = Vector2(16.0, 12.0)
		_col.shape = rect
		_col.position = Vector2(0.0, -1.0)
		add_child(_col)

	_health = get_node_or_null("HealthComponent") as HealthComponent
	if not _health:
		_health = HealthComponent.new()
		_health.name = "HealthComponent"
		add_child(_health)
	_health.max_health = maxi(1, max_hp)
	_health.current_health = _health.max_health
	if not _health.died.is_connected(_on_died):
		_health.died.connect(_on_died)

	_hurtbox = get_node_or_null("HurtboxComponent") as HurtboxComponent
	if not _hurtbox:
		_hurtbox = HurtboxComponent.new()
		_hurtbox.name = "HurtboxComponent"
		_hurtbox.collision_layer = 32
		_hurtbox.collision_mask = 8
		_hurtbox.faction = HurtboxComponent.Faction.NEUTRAL
		_hurtbox.health_component = _health
		_hurtbox.invulnerability_duration = 0.08
		var h_col := CollisionShape2D.new()
		var h_circle := CircleShape2D.new()
		h_circle.radius = 12.0
		h_col.shape = h_circle
		h_col.position = Vector2(0.0, -4.0)
		_hurtbox.add_child(h_col)
		add_child(_hurtbox)
	else:
		_hurtbox.health_component = _health


func _resolve_texture() -> Texture2D:
	match prop_kind:
		&"barrel":
			return load("res://assets/objects/breakable_barrel.png") as Texture2D
		&"crystal":
			return load("res://assets/objects/breakable_crystal.png") as Texture2D
		_:
			return load("res://assets/objects/breakable_crate.png") as Texture2D


func _on_died() -> void:
	if is_broken:
		return
	is_broken = true

	if _col:
		_col.set_deferred("disabled", true)
	if _hurtbox:
		_hurtbox.set_deferred("monitoring", false)
		_hurtbox.set_deferred("monitorable", false)

	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"crate_break", 0.12)

	_spawn_break_debris()
	_grant_drop_reward()
	if is_inside_tree():
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("breakable_broken"):
			eb.breakable_broken.emit(prop_kind, global_position)
	broken.emit(self)

	if _sprite and is_inside_tree():
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(_sprite, "scale", Vector2(1.25, 0.45), 0.12)
		tw.tween_property(_sprite, "modulate:a", 0.0, 0.14)
		tw.chain().tween_callback(queue_free)
	else:
		queue_free()


func _spawn_break_debris() -> void:
	if not is_inside_tree() or not get_parent():
		return
	var debris_color: Color = Color(0.68, 0.46, 0.24, 1.0)
	if prop_kind == &"crystal":
		debris_color = Color(0.64, 0.44, 1.0, 1.0)
	elif prop_kind == &"barrel":
		debris_color = Color(0.58, 0.36, 0.20, 1.0)

	var parent_node := get_parent()
	for i in range(6):
		var chip := Polygon2D.new()
		chip.polygon = PackedVector2Array([
			Vector2(-2.0, -2.0), Vector2(2.0, -1.5), Vector2(1.5, 2.0), Vector2(-1.5, 1.5)
		])
		chip.color = debris_color.lightened(0.15 if i % 2 == 0 else -0.1)
		chip.global_position = global_position + Vector2(0.0, -4.0)
		chip.z_index = 6
		parent_node.add_child(chip)

		var ang: float = (TAU / 6.0) * float(i) + randf_range(-0.35, 0.35)
		var dist: float = randf_range(12.0, 24.0)
		var end_pos: Vector2 = chip.global_position + Vector2(cos(ang), sin(ang) * 0.7) * dist
		var tw := chip.create_tween()
		tw.set_parallel(true)
		tw.tween_property(chip, "global_position", end_pos, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(chip, "rotation", randf_range(-3.0, 3.0), 0.26)
		tw.tween_property(chip, "modulate:a", 0.0, 0.28)
		tw.chain().tween_callback(chip.queue_free)


func _grant_drop_reward() -> void:
	if not is_inside_tree():
		return
	var eb := get_node_or_null("/root/EventBus")
	var players := get_tree().get_nodes_in_group(&"player")
	var player := players[0] as Player if not players.is_empty() else null

	if gold_drop_amount > 0:
		var stats: CharacterStats = player.character_stats if (player and player.character_stats) else CharacterStats.get_default()
		if stats:
			stats.add_gold(gold_drop_amount)
			if eb and eb.has_signal("show_floating_text"):
				eb.show_floating_text.emit("+%d Koin" % gold_drop_amount, global_position + Vector2(12.0, -24.0), Color(1.0, 0.86, 0.24))

	var effective_drop_id: StringName = drop_item_id
	var effective_drop_qty: int = drop_quantity
	if effective_drop_id == &"" and prop_kind == &"crystal":
		effective_drop_id = &"crystal_core"
		effective_drop_qty = 1

	if effective_drop_id != &"" and effective_drop_qty > 0:
		var data_mgr := get_node_or_null("/root/DataManager")
		var item_data: ItemData = data_mgr.resolve_item_resource(effective_drop_id) as ItemData if (data_mgr and data_mgr.has_method("resolve_item_resource")) else null
		var inv: InventoryManager = player.inventory_manager if (player and player.inventory_manager) else InventoryManager.get_default()
		if item_data and inv and inv.add_item(item_data, effective_drop_qty):
			if eb and eb.has_signal("show_floating_text"):
				eb.show_floating_text.emit("+%d %s" % [effective_drop_qty, item_data.item_name], global_position + Vector2(-8.0, -34.0), Color(0.56, 0.92, 1.0))
			var audio_mgr := get_node_or_null("/root/AudioManager")
			if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
				audio_mgr.play_sfx_by_id(&"item_pickup", 0.06)
			if eb and eb.has_signal("show_floating_text"):
				eb.show_floating_text.emit("+%d %s" % [drop_quantity, item_data.item_name], global_position + Vector2(0.0, -18.0), Color(0.98, 0.86, 0.36))
			return

	if heal_drop_amount > 0 and player and is_instance_valid(player):
		var hc := player.health_component
		if hc and hc.current_health < hc.max_health:
			player.heal(heal_drop_amount)
			var audio_mgr := get_node_or_null("/root/AudioManager")
			if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
				audio_mgr.play_sfx_by_id(&"potion_heal", 0.08)
			if eb and eb.has_signal("show_floating_text"):
				eb.show_floating_text.emit("+%d HP" % heal_drop_amount, global_position + Vector2(0.0, -18.0), Color(0.36, 1.0, 0.64))
		elif "current_stamina" in player and "max_stamina" in player:
			player.current_stamina = minf(player.max_stamina, player.current_stamina + 20.0)
			if eb and eb.has_signal("player_stamina_changed"):
				eb.player_stamina_changed.emit(player.current_stamina, player.max_stamina)
			if eb and eb.has_signal("show_floating_text"):
				eb.show_floating_text.emit("+20 STA", global_position + Vector2(0.0, -18.0), Color(0.45, 0.92, 1.0))
