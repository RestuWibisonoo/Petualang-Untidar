class_name FishingSpot
extends Interactable

## FishingSpot.gd
## Interactive water fishing spot (Layer 128 Interactable).
## Displays animated shimmering water ripples and launches FishingMiniGameUI when interacted [E].

@export var spot_name: String = "Titik Memancing"
@export var zone_tier: StringName = &"river" # &"river", &"plains", &"forest", &"oasis"

var _ripple_sprite: Sprite2D = null
var _pulse_time: float = 0.0


func _ready() -> void:
	interaction_text = "Memancing [E]"
	super._ready()
	add_to_group(&"fishing_spot")
	_ensure_collision_shape()
	_setup_visuals()


func _ensure_collision_shape() -> void:
	for ch in get_children():
		if ch is CollisionShape2D:
			return
	var col := CollisionShape2D.new()
	var circ := CircleShape2D.new()
	circ.radius = 22.0
	col.shape = circ
	add_child(col)


func _setup_visuals() -> void:
	if get_node_or_null("RippleSprite"):
		_ripple_sprite = get_node("RippleSprite") as Sprite2D
		return
	_ripple_sprite = Sprite2D.new()
	_ripple_sprite.name = "RippleSprite"
	_ripple_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ripple_sprite.z_index = 1
	if ResourceLoader.exists("res://assets/props/ro/fishing_ripples.png"):
		_ripple_sprite.texture = load("res://assets/props/ro/fishing_ripples.png") as Texture2D
		_ripple_sprite.hframes = 2
		_ripple_sprite.frame = 0
	add_child(_ripple_sprite)


func _process(delta: float) -> void:
	_pulse_time += delta
	if _ripple_sprite:
		if _ripple_sprite.hframes > 1:
			_ripple_sprite.frame = int(_pulse_time * 2.4) % _ripple_sprite.hframes
		var s: float = 0.94 + sin(_pulse_time * 3.0) * 0.08
		_ripple_sprite.scale = Vector2(s, s)


func _execute_interaction(interactor: Node2D) -> void:
	var pl := interactor as Player
	if FishingMiniGameUI.instance and is_instance_valid(FishingMiniGameUI.instance):
		FishingMiniGameUI.instance.start_fishing(pl, zone_tier, spot_name)
	else:
		var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("Pancing siap digunakan!", global_position + Vector2(0.0, -18.0), Color(0.56, 0.94, 1.0))
