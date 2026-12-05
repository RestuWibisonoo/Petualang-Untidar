class_name WardrobeMirror
extends StaticBody2D

## WardrobeMirror.gd
## Interactive standing mirror / wardrobe station inside Rektorat — Ruang Guild.
## Pressing [E] opens CharacterCustomizerUI in-game so players can change their
## name, skin tone, anime hair color, and UNTIDAR alma mater jacket palette anytime.

@export var interaction_label: String = "Cermin Penampilan (Ganti Gaya Karakter)"

@onready var interactable: Interactable = get_node_or_null("Interactable") as Interactable


func _ready() -> void:
	y_sort_enabled = true
	collision_layer = 1
	collision_mask = 0
	if not interactable:
		interactable = Interactable.new()
		interactable.name = "Interactable"
		interactable.collision_layer = 128
		interactable.collision_mask = 0
		var col := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 34.0
		col.shape = c
		col.position = Vector2(0.0, 6.0)
		interactable.add_child(col)
		add_child(interactable)
	interactable.interaction_text = interaction_label
	if not interactable.interacted.is_connected(_on_interacted):
		interactable.interacted.connect(_on_interacted)


func _on_interacted(player: Player) -> void:
	var ui := CharacterCustomizerUI.get_default()
	if ui:
		ui.open_for_in_game(player)
