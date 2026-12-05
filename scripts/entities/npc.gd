class_name NPC
extends CharacterBody2D

## NPC.gd
## Non-Player Character entity in Petualang Untidar.
## Implements Interactable conversation triggers, quest distribution, and stateful dialogues.

signal talked(player: Player)

@export var npc_id: StringName = &"npc_guide"
@export var npc_name: String = "Prof. Untidar"
@export var sprite_texture: Texture2D
@export var default_dialogue: DialogueData
@export var active_quest_dialogue: DialogueData
@export var completed_quest_dialogue: DialogueData
@export var quest_to_offer: QuestData

@onready var interactable: Interactable = get_node_or_null("Interactable") as Interactable
@onready var sprite: Sprite2D = get_node_or_null("Sprite2D") as Sprite2D
@onready var collision_shape: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D

var _quest_marker: Sprite2D = null
var _marker_bob_time: float = 0.0
var _tex_quest_available: Texture2D = null
var _tex_quest_turnin: Texture2D = null


func _ready() -> void:
	add_to_group(&"npc")
	y_sort_enabled = true

	# Layer 5 (NPC/Enemy Body: 16), Mask 1 (World) | 2 (Player)
	collision_layer = 16
	collision_mask = 3

	if sprite and sprite_texture:
		sprite.texture = sprite_texture

	_setup_interactable()
	_setup_quest_marker()


func _process(delta: float) -> void:
	if _quest_marker:
		_refresh_quest_marker()
		if _quest_marker.visible:
			_marker_bob_time += delta * 4.0
			_quest_marker.position.y = -24.0 + sin(_marker_bob_time) * 2.0


func _setup_quest_marker() -> void:
	if ResourceLoader.exists("res://assets/effects/quest_marker_available.png"):
		_tex_quest_available = load("res://assets/effects/quest_marker_available.png") as Texture2D
	if ResourceLoader.exists("res://assets/effects/quest_marker_turnin.png"):
		_tex_quest_turnin = load("res://assets/effects/quest_marker_turnin.png") as Texture2D
	if not _tex_quest_available and not _tex_quest_turnin:
		return
	_quest_marker = Sprite2D.new()
	_quest_marker.name = "QuestMarker"
	_quest_marker.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_quest_marker.position = Vector2(0.0, -24.0)
	_quest_marker.z_index = 8
	_quest_marker.visible = false
	add_child(_quest_marker)
	_refresh_quest_marker()


func _refresh_quest_marker() -> void:
	if not _quest_marker or not quest_to_offer:
		if _quest_marker:
			_quest_marker.visible = false
		return
	var qm := QuestManager.get_default()
	if not qm:
		_quest_marker.texture = _tex_quest_available
		_quest_marker.visible = _tex_quest_available != null
		return
	if qm.is_quest_completed(quest_to_offer.quest_id):
		_quest_marker.visible = false
	elif qm.is_quest_active(quest_to_offer.quest_id):
		var st := qm.get_quest_state(quest_to_offer.quest_id)
		var ready_turnin: bool = (st != null and st.are_all_objectives_completed(quest_to_offer))
		_quest_marker.texture = _tex_quest_turnin
		_quest_marker.visible = ready_turnin and _tex_quest_turnin != null
	elif qm.can_accept_quest(quest_to_offer.quest_id):
		_quest_marker.texture = _tex_quest_available
		_quest_marker.visible = _tex_quest_available != null
	else:
		_quest_marker.visible = false


func _setup_interactable() -> void:
	if not interactable:
		interactable = Interactable.new()
		interactable.name = "Interactable"
		var shape := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 24.0
		shape.shape = circle
		interactable.add_child(shape)
		add_child(interactable)

	interactable.collision_layer = 128
	interactable.collision_mask = 0
	interactable.interaction_text = "Bicara dengan %s" % npc_name
	if not interactable.interacted.is_connected(_on_interacted):
		interactable.interacted.connect(_on_interacted)


func _on_interacted(actor: Node) -> void:
	# Prevent duplicate NPC interaction / quest talk triggers while dialogue is already active
	var diag_ui := DialogueUI.get_default()
	if not diag_ui and is_inside_tree():
		diag_ui = get_tree().root.find_child("DialogueUI", true, false) as DialogueUI
	if diag_ui and diag_ui.is_dialogue_open():
		return

	var player := actor as Player
	var qm := QuestManager.get_default()

	var selected_dialogue: DialogueData = default_dialogue
	var runtime_quest_to_give: QuestData = null

	if quest_to_offer and qm:
		if qm.is_quest_completed(quest_to_offer.quest_id):
			if completed_quest_dialogue:
				selected_dialogue = completed_quest_dialogue
		elif qm.is_quest_active(quest_to_offer.quest_id):
			if active_quest_dialogue:
				selected_dialogue = active_quest_dialogue
		else:
			if default_dialogue:
				selected_dialogue = default_dialogue
			if qm.can_accept_quest(quest_to_offer.quest_id):
				runtime_quest_to_give = quest_to_offer
	elif quest_to_offer and not qm:
		runtime_quest_to_give = quest_to_offer

	# Never mutate shared DialogueData resources; construct ephemeral fallback only when none assigned.
	if not selected_dialogue:
		selected_dialogue = DialogueData.new()
		selected_dialogue.dialogue_id = StringName("%s_default" % npc_id)
		selected_dialogue.speaker_name = npc_name
		selected_dialogue.lines = [
			"Halo, Petualang! Selamat datang di Universitas Tidar.",
			"Ada tugas penting untukmu. Bisakah kamu membantu membersihkan monster di sekitar sini?"
		]

	# Preserve any static quest_to_give authored on the DialogueData itself without mutating the resource.
	if runtime_quest_to_give == null and selected_dialogue.quest_to_give != null:
		if not qm or qm.can_accept_quest(selected_dialogue.quest_to_give.quest_id):
			runtime_quest_to_give = selected_dialogue.quest_to_give

	# Open DialogueUI with decoupled runtime quest context
	if diag_ui and selected_dialogue:
		diag_ui.open_dialogue(selected_dialogue, player, runtime_quest_to_give, selected_dialogue.quest_to_complete)

	# Emit events
	talked.emit(player)

	var event_bus := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if event_bus and event_bus.has_signal("npc_interacted"):
		event_bus.npc_interacted.emit(npc_id)
