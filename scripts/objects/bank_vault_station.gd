class_name BankVaultStation
extends StaticBody2D

## BankVaultStation.gd
## Interactive armored Bank Vault safe placed inside Bank Kampus UNTIDAR.
## Pressing [E] opens BankStorageUI directly for depositing/withdrawing items across 20 persistent slots.

@export var station_label: String = "Buka Brankas Penyimpanan Bank"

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
		c.radius = 36.0
		col.shape = c
		col.position = Vector2(0.0, 4.0)
		interactable.add_child(col)
		add_child(interactable)
	interactable.interaction_text = station_label
	if not interactable.interacted.is_connected(_on_interacted):
		interactable.interacted.connect(_on_interacted)


func _on_interacted(player: Player) -> void:
	BankStorageUI.open_default(player)
