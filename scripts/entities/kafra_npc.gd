class_name KafraNPC
extends StaticBody2D

## KafraNPC.gd
## Classic Ragnarok Online Kafra Attendant NPC stationed at Field Outposts & Campus Gate.
## Interacting [E] opens KafraServiceUI (Full Heal + Save, 20-Slot Bank Storage, Fast Travel Warp,
## Field Supplies Shop, and local Field Expedition Quest!).

@export var npc_id: StringName = &"npc_kafra_plains"
@export var outpost_name: String = "Pos Kafra Greenwind"
@export var outpost_quest_id: StringName = &""

var _interactable: Interactable = null


func _ready() -> void:
	add_to_group(&"kafra_npc")
	collision_layer = 1
	collision_mask = 0
	y_sort_enabled = true

	_setup_visual_and_collider()
	_setup_interactable()


func _setup_visual_and_collider() -> void:
	if not get_node_or_null("Sprite2D"):
		var spr := Sprite2D.new()
		spr.name = "Sprite2D"
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if ResourceLoader.exists("res://assets/props/ro/kafra_npc_sheet.png"):
			spr.texture = load("res://assets/props/ro/kafra_npc_sheet.png") as Texture2D
		spr.offset = Vector2(0.0, -12.0)
		add_child(spr)

	if not get_node_or_null("CollisionShape2D"):
		var col := CollisionShape2D.new()
		col.name = "CollisionShape2D"
		var sh := RectangleShape2D.new()
		sh.size = Vector2(14.0, 10.0)
		col.shape = sh
		col.position = Vector2(0.0, -2.0)
		add_child(col)

	if not get_node_or_null("NameTag"):
		var lbl := Label.new()
		lbl.name = "NameTag"
		lbl.text = "Kafra Service"
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.position = Vector2(-42.0, -34.0)
		lbl.custom_minimum_size = Vector2(84.0, 10.0)
		lbl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fbold := load("res://assets/fonts/untidar_pixel_bold.ttf") as Font
		if fbold:
			lbl.add_theme_font_override("font", fbold)
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", Color(0.54, 0.88, 1.0))
		lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.06, 0.14, 1.0))
		lbl.add_theme_constant_override("outline_size", 2)
		add_child(lbl)


func _setup_interactable() -> void:
	_interactable = get_node_or_null("Interactable") as Interactable
	if not _interactable:
		_interactable = Interactable.new()
		_interactable.name = "Interactable"
		_interactable.collision_layer = 128
		_interactable.collision_mask = 0
		_interactable.interaction_text = "Layanan Kafra (%s)" % outpost_name
		var col := CollisionShape2D.new()
		var c := CircleShape2D.new()
		c.radius = 28.0
		col.shape = c
		_interactable.add_child(col)
		add_child(_interactable)
	if not _interactable.interacted.is_connected(_on_interacted):
		_interactable.interacted.connect(_on_interacted)


func _on_interacted(actor: Node) -> void:
	var pl := actor as Player
	var kui := KafraServiceUI.get_default()
	if kui and pl:
		kui.open_service(pl, outpost_name, outpost_quest_id)
