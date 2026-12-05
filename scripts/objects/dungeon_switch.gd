class_name DungeonSwitch
extends Node2D

## DungeonSwitch.gd
## Interactive dungeon crystal switch that can be activated either by striking it
## with a Player weapon (Hitbox -> Hurtbox) OR pressing [E] nearby (Interactable).
## Emits activated(switch_node) to unlock linked DungeonGate iron portcullises.

signal activated(switch_node: DungeonSwitch)

@export var switch_id: StringName = &"switch_1"
@export var switch_label: String = "Aktifkan Kristal Saklar"
@export var is_activated: bool = false

var _sprite: Sprite2D = null
var _glow: Sprite2D = null
var _interactable: Interactable = null
var _hurtbox: HurtboxComponent = null
var _pulse_time: float = 0.0


func _ready() -> void:
	y_sort_enabled = true
	add_to_group(&"dungeon_switch")
	_setup_nodes()
	_refresh_visuals()


func _process(delta: float) -> void:
	if is_activated and _glow and _glow.visible:
		_pulse_time += delta * 4.2
		var wave: float = sin(_pulse_time) * 0.12
		_glow.scale = Vector2(1.35 + wave, 1.35 + wave)
		_glow.modulate.a = 0.54 + wave * 0.8


func _setup_nodes() -> void:
	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if not _sprite:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite2D"
		_sprite.texture = load("res://assets/objects/dungeon_switch.png") as Texture2D
		_sprite.hframes = 2
		_sprite.frame = 0
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.offset = Vector2(0.0, -8.0)
		add_child(_sprite)

	_glow = get_node_or_null("Glow") as Sprite2D
	if not _glow:
		var glow_tex := load("res://assets/effects/warm_lamp_glow.png") as Texture2D
		if glow_tex:
			_glow = Sprite2D.new()
			_glow.name = "Glow"
			_glow.texture = glow_tex
			_glow.position = Vector2(0.0, -10.0)
			_glow.modulate = Color(0.42, 0.90, 1.0, 0.55)
			var mat := CanvasItemMaterial.new()
			mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			_glow.material = mat
			_glow.visible = false
			add_child(_glow)

	_interactable = get_node_or_null("Interactable") as Interactable
	if not _interactable:
		_interactable = Interactable.new()
		_interactable.name = "Interactable"
		_interactable.collision_layer = 128
		_interactable.collision_mask = 0
		var col := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 22.0
		col.shape = circle
		_interactable.add_child(col)
		add_child(_interactable)
	if not _interactable.interacted.is_connected(_on_interacted):
		_interactable.interacted.connect(_on_interacted)

	# Allow sword strikes to activate the crystal switch instantaneously!
	_hurtbox = get_node_or_null("HurtboxComponent") as HurtboxComponent
	if not _hurtbox:
		_hurtbox = HurtboxComponent.new()
		_hurtbox.name = "HurtboxComponent"
		_hurtbox.collision_layer = 32
		_hurtbox.collision_mask = 8
		_hurtbox.faction = HurtboxComponent.Faction.NEUTRAL
		_hurtbox.invulnerability_duration = 0.25
		_hurtbox.show_damage_numbers = false
		var h_col := CollisionShape2D.new()
		var h_circle := CircleShape2D.new()
		h_circle.radius = 12.0
		h_col.shape = h_circle
		h_col.position = Vector2(0.0, -6.0)
		_hurtbox.add_child(h_col)
		add_child(_hurtbox)
	if not _hurtbox.hit_received.is_connected(_on_hit_received):
		_hurtbox.hit_received.connect(_on_hit_received)


func _on_interacted(_actor: Node) -> void:
	activate()


func _on_hit_received(_hitbox: HitboxComponent) -> void:
	activate()


func activate() -> void:
	if is_activated:
		return
	is_activated = true
	_refresh_visuals()

	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"quest_complete", 0.04)

	var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	if eb and eb.has_signal("show_floating_text"):
		eb.show_floating_text.emit("Kristal Aktif!", global_position + Vector2(0.0, -22.0), Color(0.45, 0.95, 1.0))

	activated.emit(self)


func _refresh_visuals() -> void:
	if _sprite and _sprite.hframes >= 2:
		_sprite.frame = 1 if is_activated else 0
	if _glow:
		_glow.visible = is_activated
	if _interactable:
		_interactable.interaction_text = "Kristal Sudah Aktif" if is_activated else switch_label
		_interactable.is_interactable = not is_activated
	if _hurtbox and is_activated:
		_hurtbox.set_deferred("monitoring", false)
		_hurtbox.set_deferred("monitorable", false)
