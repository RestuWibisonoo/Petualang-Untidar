class_name Door
extends Node2D

## Door.gd
## Interactive doorway connecting rooms/levels via SceneManager.
## Supports configurable target scene and spawn point ID.

signal door_entered(actor: Node, target_scene: String)

@export_file("*.tscn") var target_scene_path: String = ""
@export var target_spawn_id: StringName = &"default"
@export var door_label: String = "Masuk Gedung"
@export var hide_visual_sprite: bool = false

@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	if hide_visual_sprite:
		var spr := get_node_or_null("Sprite2D") as Sprite2D
		if spr:
			spr.visible = false
	if interactable:
		interactable.interaction_text = door_label
		interactable.interacted.connect(_on_interacted)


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
