class_name Door
extends Node2D

## Door.gd
## Interactive doorway connecting rooms/levels via SceneManager.
## Supports configurable target scene and spawn point ID.

signal door_entered(actor: Node, target_scene: String)

const INTERIOR_EXIT_TEXTURE_PATH: String = "res://assets/objects/interior_exit.png"

@export_file("*.tscn") var target_scene_path: String = ""
@export var target_spawn_id: StringName = &"default"
@export var door_label: String = "Masuk Gedung"
@export var hide_visual_sprite: bool = false
@export var is_interior_exit: bool = false

@onready var interactable: Interactable = $Interactable
var _exit_indicator_root: Node2D = null
var _exit_indicator_tween: Tween = null


func _ready() -> void:
	add_to_group(&"minimap_door")
	_apply_visual_mode()
	if interactable:
		interactable.interaction_text = door_label
		interactable.interacted.connect(_on_interacted)


func _apply_visual_mode() -> void:
	var spr := get_node_or_null("Sprite2D") as Sprite2D
	if spr:
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if hide_visual_sprite:
		if spr:
			spr.visible = false
		if _exit_indicator_root and is_instance_valid(_exit_indicator_root):
			_exit_indicator_root.visible = false
		return

	if is_interior_exit:
		if spr:
			spr.visible = true
			if ResourceLoader.exists(INTERIOR_EXIT_TEXTURE_PATH):
				spr.texture = load(INTERIOR_EXIT_TEXTURE_PATH) as Texture2D
			# Place Sprite2D origin north (-48px) with matching +48px draw offset so
			# Y-sort always renders the floor threshold & wall breach beneath the player's feet
			# while keeping z_index = 0 (always cleanly above GroundLayer).
			spr.position = Vector2(0.0, -48.0)
			spr.offset = Vector2(0.0, 48.0)
		_setup_interior_exit_indicator()
	else:
		if spr:
			spr.visible = true
			spr.position = Vector2(0.0, -20.0)
			spr.offset = Vector2.ZERO
		if _exit_indicator_root and is_instance_valid(_exit_indicator_root):
			_exit_indicator_root.visible = false


func _setup_interior_exit_indicator() -> void:
	if _exit_indicator_root and is_instance_valid(_exit_indicator_root):
		_exit_indicator_root.visible = true
		return

	_exit_indicator_root = Node2D.new()
	_exit_indicator_root.name = "InteriorExitArrow"
	_exit_indicator_root.position = Vector2(0.0, -44.0)
	add_child(_exit_indicator_root)

	var bob_node := Node2D.new()
	bob_node.name = "BobPivot"
	_exit_indicator_root.add_child(bob_node)

	# Dark 1px pixel-crisp outline behind the subtle downward chevron
	var outline := Polygon2D.new()
	outline.color = Color(0.08, 0.09, 0.14, 0.88)
	outline.polygon = PackedVector2Array([
		Vector2(-5.0, 50.0),
		Vector2(5.0, 50.0),
		Vector2(0.0, 56.0),
	])
	bob_node.add_child(outline)

	# Warm ivory-gold downward chevron hinting exit direction
	var fill := Polygon2D.new()
	fill.color = Color(1.0, 0.92, 0.54, 0.94)
	fill.polygon = PackedVector2Array([
		Vector2(-3.0, 51.0),
		Vector2(3.0, 51.0),
		Vector2(0.0, 54.5),
	])
	bob_node.add_child(fill)

	if is_inside_tree():
		if _exit_indicator_tween and _exit_indicator_tween.is_valid():
			_exit_indicator_tween.kill()
		_exit_indicator_tween = create_tween().set_loops()
		_exit_indicator_tween.tween_property(bob_node, "position:y", 2.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_exit_indicator_tween.parallel().tween_property(bob_node, "modulate:a", 1.0, 0.55)
		_exit_indicator_tween.tween_property(bob_node, "position:y", 0.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_exit_indicator_tween.parallel().tween_property(bob_node, "modulate:a", 0.68, 0.55)


func _on_interacted(actor: Node) -> void:
	var scene_mgr := get_node_or_null("/root/SceneManager")
	var event_bus := get_node_or_null("/root/EventBus")

	if scene_mgr and scene_mgr.has_method("is_transitioning") and scene_mgr.is_transitioning():
		return

	if target_scene_path != "" and ResourceLoader.exists(target_scene_path):
		var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
			audio_mgr.play_sfx_by_id(&"door_open")
		door_entered.emit(actor, target_scene_path)
		print("[Door] %s triggered transition to: %s (spawn: %s)" % [name, target_scene_path, target_spawn_id])
		if scene_mgr and scene_mgr.has_method("change_scene_with_spawn"):
			var source_world: WorldBase = _find_parent_world()
			var dm: Node = get_node_or_null("/root/DataManager")
			var on_committed := func() -> void:
				if dm and is_instance_valid(dm) and dm.has_method("capture_session_state") and source_world and is_instance_valid(source_world):
					dm.capture_session_state(source_world)
			scene_mgr.change_scene_with_spawn(target_scene_path, target_spawn_id, true, 0.3, on_committed)
	else:
		var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
		if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
			audio_mgr.play_sfx_by_id(&"door_locked")
		if event_bus and event_bus.has_signal("show_floating_text"):
			event_bus.show_floating_text.emit("Pintu terkunci.", global_position + Vector2(0, -20), Color(0.9, 0.3, 0.3))
		push_warning("[Door] Cannot transition: target scene path invalid or empty ('%s')" % target_scene_path)


func _find_parent_world() -> WorldBase:
	var n: Node = self
	while n:
		if n is WorldBase:
			return n as WorldBase
		n = n.get_parent()
	if is_inside_tree() and get_tree().current_scene is WorldBase:
		return get_tree().current_scene as WorldBase
	return null
