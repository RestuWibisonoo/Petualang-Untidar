class_name DungeonDoor
extends Node2D

## DungeonDoor.gd
## Locked dungeon gateway requiring key item validation from InventoryManager.
## Enforces transactional scene transition: key is only consumed and door only unlocks
## once SceneManager confirms the target PackedScene switch succeeded.

signal unlocked(actor: Node)
signal unlock_failed(actor: Node, reason: String)
signal door_entered(actor: Node, target_scene: String)

@export_file("*.tscn") var target_scene_path: String = "res://scenes/dungeon/dungeon_room.tscn"
@export var target_spawn_id: StringName = &"dungeon_entrance"
@export var required_key_id: StringName = &"dungeon_key"
@export var required_key_name: String = "Kunci Labirin"
@export var consumes_key: bool = true
@export var is_locked: bool = true
@export var door_id: StringName = &""
@export var door_label: String = "Pintu Labirin"
@export var transition_with_fade: bool = true
@export var transition_duration: float = 0.3
@export var custom_texture: Texture2D = null
@export var custom_hframes: int = 2
@export var custom_sprite_offset: Vector2 = Vector2.ZERO

@onready var interactable: Interactable = get_node_or_null("Interactable") as Interactable
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D

var _is_transition_pending: bool = false


func _ready() -> void:
	add_to_group(&"minimap_door")
	var data_mgr := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if data_mgr and data_mgr.has_method("is_door_unlocked") and data_mgr.is_door_unlocked(get_persistence_id()):
		is_locked = false
	if sprite and custom_texture:
		sprite.texture = custom_texture
		sprite.hframes = maxi(1, custom_hframes)
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.offset = custom_sprite_offset
	_setup_interactable()


func get_persistence_id() -> StringName:
	if door_id != &"":
		return door_id
	var scene_key := "world"
	if is_inside_tree() and get_tree().current_scene:
		scene_key = String(get_tree().current_scene.name)
	return StringName("%s_%s" % [scene_key, name])


func _setup_interactable() -> void:
	if not interactable and has_node("Interactable"):
		interactable = $Interactable as Interactable
	if not interactable:
		interactable = Interactable.new()
		interactable.name = "Interactable"
		interactable.collision_layer = 128
		interactable.collision_mask = 0
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 24.0
		shape.shape = circle
		interactable.add_child(shape)
		add_child(interactable)

	if interactable:
		_update_prompt_text()
		if not interactable.interacted.is_connected(_on_interacted):
			interactable.interacted.connect(_on_interacted)


func _update_prompt_text() -> void:
	if sprite and sprite.hframes >= 2:
		sprite.frame = 0 if is_locked else 1
	if interactable:
		if is_locked:
			interactable.interaction_text = "Buka %s (Terkunci)" % door_label
		else:
			interactable.interaction_text = "Masuk %s" % door_label


func is_target_scene_valid() -> bool:
	if target_scene_path.is_empty() or not ResourceLoader.exists(target_scene_path):
		return false
	var res: Resource = ResourceLoader.load(target_scene_path)
	return (res is PackedScene) and (res as PackedScene).can_instantiate()


func can_unlock(inv: InventoryManager) -> bool:
	if not is_locked:
		return true
	return inv != null and inv.has_item(required_key_id)


func unlock(inv: InventoryManager) -> bool:
	if not is_locked:
		return true
	if not can_unlock(inv):
		return false
	if consumes_key and inv:
		var removed: bool = inv.remove_item(required_key_id, 1)
		if not removed:
			return false
	is_locked = false
	_update_prompt_text()
	unlocked.emit(null)
	return true


func _resolve_inventory(actor: Node) -> InventoryManager:
	var inv: InventoryManager = null
	if actor and "inventory_manager" in actor and actor.inventory_manager:
		inv = actor.inventory_manager as InventoryManager
	if not inv:
		inv = InventoryManager.get_default()
	return inv


func _on_interacted(actor: Node) -> void:
	var scene_mgr: Node = get_node_or_null("/root/SceneManager") if is_inside_tree() else null
	var event_bus: Node = get_node_or_null("/root/EventBus") if is_inside_tree() else null

	# Prevent repeated activations while a transition is pending or active
	if _is_transition_pending:
		return
	if scene_mgr and scene_mgr.has_method("is_transitioning") and scene_mgr.is_transitioning():
		return

	var inv := _resolve_inventory(actor)

	# 1. Validate key availability (do NOT consume yet)
	if is_locked:
		if not inv or not inv.has_item(required_key_id, 1):
			var msg := "Pintu terkunci! Membutuhkan %s." % required_key_name
			var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
			if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
				audio_mgr.play_sfx_by_id(&"door_locked")
			if event_bus and event_bus.has_signal("show_floating_text"):
				event_bus.show_floating_text.emit(msg, global_position + Vector2(0, -20), Color(0.95, 0.35, 0.35))
			unlock_failed.emit(actor, "missing_key")
			return

	# 2. Validate SceneManager availability and real PackedScene before committing
	if not scene_mgr or not scene_mgr.has_method("change_scene_with_spawn"):
		push_warning("[DungeonDoor] Cannot transition: SceneManager unavailable.")
		unlock_failed.emit(actor, "missing_scene_manager")
		return

	if not is_target_scene_valid():
		push_warning("[DungeonDoor] Cannot unlock/transition: invalid PackedScene '%s'." % target_scene_path)
		if event_bus and event_bus.has_signal("show_floating_text"):
			event_bus.show_floating_text.emit("Tujuan pintu tidak valid!", global_position + Vector2(0, -20), Color(0.95, 0.35, 0.35))
		unlock_failed.emit(actor, "invalid_scene")
		return

	# 3. Initiate transactional transition: only consume key & unlock once SceneManager commits
	_is_transition_pending = true
	var door_ref: DungeonDoor = self
	var source_world: WorldBase = _find_parent_world()
	var dm: Node = get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var audio_mgr: Node = get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	var persist_id: StringName = get_persistence_id()

	var on_committed := func() -> void:
		if not is_instance_valid(door_ref):
			return
		door_ref._is_transition_pending = false
		if door_ref.is_locked:
			if door_ref.consumes_key and inv and is_instance_valid(inv):
				inv.remove_item(door_ref.required_key_id, 1)
			door_ref.is_locked = false
			door_ref._update_prompt_text()
			if dm and is_instance_valid(dm) and dm.has_method("mark_door_unlocked"):
				dm.mark_door_unlocked(persist_id)
			door_ref.unlocked.emit(actor)
			if event_bus and is_instance_valid(event_bus) and event_bus.has_signal("show_floating_text"):
				var unlock_msg := "Pintu berhasil dibuka dengan %s!" % door_ref.required_key_name
				event_bus.show_floating_text.emit(unlock_msg, door_ref.global_position + Vector2(0, -20), Color(0.3, 0.9, 0.4))
		if dm and is_instance_valid(dm) and dm.has_method("capture_session_state") and source_world and is_instance_valid(source_world):
			dm.capture_session_state(source_world)
		if audio_mgr and is_instance_valid(audio_mgr) and audio_mgr.has_method("play_sfx_by_id"):
			audio_mgr.play_sfx_by_id(&"door_open")
		door_ref.door_entered.emit(actor, door_ref.target_scene_path)
		print("[DungeonDoor] %s transitioned to: %s (spawn: %s)" % [door_ref.name, door_ref.target_scene_path, door_ref.target_spawn_id])

	var on_failed := func(reason: String) -> void:
		if not is_instance_valid(door_ref):
			return
		door_ref._is_transition_pending = false
		if event_bus and is_instance_valid(event_bus) and event_bus.has_signal("show_floating_text"):
			event_bus.show_floating_text.emit("Gagal memasuki %s." % door_ref.door_label, door_ref.global_position + Vector2(0, -20), Color(0.95, 0.35, 0.35))
		door_ref.unlock_failed.emit(actor, reason)

	var accepted: bool = scene_mgr.change_scene_with_spawn(
		target_scene_path,
		target_spawn_id,
		transition_with_fade,
		transition_duration,
		on_committed,
		on_failed
	)
	if not accepted:
		_is_transition_pending = false


func _find_parent_world() -> WorldBase:
	var n: Node = self
	while n:
		if n is WorldBase:
			return n as WorldBase
		n = n.get_parent()
	if is_inside_tree() and get_tree().current_scene is WorldBase:
		return get_tree().current_scene as WorldBase
	return null
