class_name FastTravelStop
extends Node2D

## FastTravelStop.gd
## Interactive Bus Kampus / Fast Travel stop node.
## Attach directly to Bus Shelters (BusShelterUtama, BusShelterUtara) or expedition camp signposts.
## Pressing [E] opens FastTravelUI so players can travel between discovered zones & campus hubs.

@export var waypoint_id: StringName = &"campus_gate"
@export var stop_label: String = "Naik Bus Kampus / Fast Travel"
@export var interact_radius: float = 44.0

var interactable: Interactable = null


func _ready() -> void:
	add_to_group(&"fast_travel_stop")
	interactable = get_node_or_null("Interactable") as Interactable
	if not interactable:
		interactable = Interactable.new()
		interactable.name = "Interactable"
		interactable.collision_layer = 128
		interactable.collision_mask = 0
		var col := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = interact_radius
		col.shape = c
		col.position = Vector2(0.0, 6.0)
		interactable.add_child(col)
		add_child(interactable)
	interactable.interaction_text = stop_label
	if not interactable.interacted.is_connected(_on_interacted):
		interactable.interacted.connect(_on_interacted)


func _on_interacted(player: Player) -> void:
	FastTravelUI.open_default(player, waypoint_id)
