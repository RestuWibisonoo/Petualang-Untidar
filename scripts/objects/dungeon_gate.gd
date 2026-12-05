class_name DungeonGate
extends StaticBody2D

## DungeonGate.gd
## Iron portcullis gate that blocks a dungeon passage until linked DungeonSwitch(es)
## are activated or all required room enemies are defeated.

signal gate_opened(gate: DungeonGate)

@export var gate_id: StringName = &"gate_1"
@export var gate_label: String = "Gerbang Besi Labirin"
@export var is_open: bool = false
@export var linked_switch_paths: Array[NodePath] = []
@export var required_enemy_paths: Array[NodePath] = []
@export var require_all_switches: bool = true

var _sprite: Sprite2D = null
var _col: CollisionShape2D = null
var _linked_switches: Array[DungeonSwitch] = []
var _required_enemies: Array[BaseEnemy] = []


func _ready() -> void:
	y_sort_enabled = true
	collision_layer = 1
	collision_mask = 0
	add_to_group(&"dungeon_gate")

	_setup_nodes()
	_bind_triggers()
	_apply_gate_state(false)


func _setup_nodes() -> void:
	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if not _sprite:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite2D"
		_sprite.texture = load("res://assets/objects/dungeon_iron_gate.png") as Texture2D
		_sprite.hframes = 2
		_sprite.frame = 0
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.offset = Vector2(0.0, -14.0)
		add_child(_sprite)

	_col = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not _col:
		_col = CollisionShape2D.new()
		_col.name = "CollisionShape2D"
		var shape := RectangleShape2D.new()
		shape.size = Vector2(46.0, 14.0)
		_col.shape = shape
		_col.position = Vector2(0.0, -4.0)
		add_child(_col)


func _bind_triggers() -> void:
	_linked_switches.clear()
	for sp in linked_switch_paths:
		var node := get_node_or_null(sp) as DungeonSwitch
		if node:
			_linked_switches.append(node)
			if not node.activated.is_connected(_on_switch_activated):
				node.activated.connect(_on_switch_activated)

	_required_enemies.clear()
	for ep in required_enemy_paths:
		var enemy := get_node_or_null(ep) as BaseEnemy
		if enemy:
			_required_enemies.append(enemy)
			if not enemy.defeated.is_connected(_on_enemy_defeated):
				enemy.defeated.connect(_on_enemy_defeated)


func _on_switch_activated(_sw: DungeonSwitch) -> void:
	if is_open:
		return
	if require_all_switches:
		for sw in _linked_switches:
			if sw and is_instance_valid(sw) and not sw.is_activated:
				return
	open_gate()


func _on_enemy_defeated(_enemy_id: StringName, _pos: Vector2) -> void:
	if is_open or _required_enemies.is_empty():
		return
	for enemy in _required_enemies:
		if enemy and is_instance_valid(enemy) and not enemy.is_dead:
			return
	open_gate()


func open_gate() -> void:
	if is_open:
		return
	is_open = true
	_apply_gate_state(true)
	gate_opened.emit(self)


func _apply_gate_state(with_feedback: bool) -> void:
	if _sprite and _sprite.hframes >= 2:
		_sprite.frame = 1 if is_open else 0
	if _col:
		_col.set_deferred("disabled", is_open)

	if with_feedback and is_inside_tree():
		var audio_mgr := get_node_or_null("/root/AudioManager")
		if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
			audio_mgr.play_sfx_by_id(&"door_open", 0.04)
		var eb := get_node_or_null("/root/EventBus")
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("Gerbang Terbuka!", global_position + Vector2(0.0, -24.0), Color(0.42, 0.96, 1.0))
