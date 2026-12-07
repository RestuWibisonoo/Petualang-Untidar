class_name RecoverShrine
extends Node2D

## RecoverShrine.gd
## Interactive campus sanctuary (Tempat Doa / Masjid) that restores Player HP & Stamina
## to 100%, plays healing audio/VFX feedback, and optionally triggers a safe progress save.

signal recovered(player: Player)

@export var shrine_label: String = "Berdoa & Pulihkan HP/Stamina"
@export var auto_save_on_recover: bool = true

@onready var interactable: Interactable = get_node_or_null("Interactable") as Interactable


func _ready() -> void:
	add_to_group(&"minimap_shrine")
	if not interactable:
		interactable = Interactable.new()
		interactable.name = "Interactable"
		interactable.collision_layer = 128
		interactable.collision_mask = 0
		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 28.0
		col.shape = shape
		interactable.add_child(col)
		add_child(interactable)

	interactable.interaction_text = shrine_label
	if not interactable.interacted.is_connected(_on_interacted):
		interactable.interacted.connect(_on_interacted)


func _on_interacted(actor: Node) -> void:
	var player := actor as Player
	if not player:
		return

	# Full HP restore via authoritative heal()
	var max_hp: int = player.health_component.max_health if player.health_component else 100
	player.heal(max_hp)

	# Full Stamina restore
	if "current_stamina" in player and "max_stamina" in player:
		player.current_stamina = player.max_stamina
		var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
		if eb and eb.has_signal("player_stamina_changed"):
			eb.player_stamina_changed.emit(player.current_stamina, player.max_stamina)

	# Audio & floating text feedback
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"potion_heal", 0.03)

	# If resting at sunset or night in auto time-cycle mode, advance smoothly to crisp morning (07:30)!
	var rested_to_morning: bool = false
	if is_inside_tree():
		var dm_t := get_node_or_null("/root/DataManager")
		if dm_t and dm_t.has_method("get_time_phase") and dm_t.has_method("get_time_mode"):
			if dm_t.get_time_mode() == &"auto" and dm_t.get_time_phase() in [&"night", &"sunset"]:
				dm_t.set_world_time_hours(7.5)
				rested_to_morning = true

	var event_bus := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if event_bus and event_bus.has_signal("show_floating_text"):
		var msg_txt: String = "HP & Stamina Pulih! (Istirahat hingga Pagi)" if rested_to_morning else "HP & Stamina Pulih Penuh!"
		event_bus.show_floating_text.emit(msg_txt, player.global_position + Vector2(0, -24), Color(0.35, 1.0, 0.72))

	if auto_save_on_recover and is_inside_tree():
		var dm := get_node_or_null("/root/DataManager")
		var world := _find_parent_world()
		if dm and world and dm.has_method("save_game"):
			dm.save_game(world)

	recovered.emit(player)


func _find_parent_world() -> WorldBase:
	var n: Node = self
	while n:
		if n is WorldBase:
			return n as WorldBase
		n = n.get_parent()
	return null
