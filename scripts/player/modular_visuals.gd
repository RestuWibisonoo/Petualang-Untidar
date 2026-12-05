class_name ModularVisuals
extends Node2D

## ModularVisuals.gd
## Manages a 10-layer modular character sprite stack with unified animation control.
## Layers are rendered in ordered Z-depth from back to front.

const LAYER_ACCESSORY_BACK: StringName = &"AccessoryBack"
const LAYER_BODY: StringName = &"Body"
const LAYER_LEGWEAR: StringName = &"Legwear"
const LAYER_CLOTHING: StringName = &"Clothing"
const LAYER_ARMOR: StringName = &"Armor"
const LAYER_HEADGEAR: StringName = &"Headgear"
const LAYER_HAIR: StringName = &"Hair"
const LAYER_ACCESSORY_FRONT: StringName = &"AccessoryFront"
const LAYER_WEAPON: StringName = &"Weapon"
const LAYER_EFFECTS: StringName = &"Effects"

const ALL_LAYERS: Array[StringName] = [
	LAYER_ACCESSORY_BACK,
	LAYER_BODY,
	LAYER_LEGWEAR,
	LAYER_CLOTHING,
	LAYER_ARMOR,
	LAYER_HEADGEAR,
	LAYER_HAIR,
	LAYER_ACCESSORY_FRONT,
	LAYER_WEAPON,
	LAYER_EFFECTS
]

const LAYER_Z_ORDER: Dictionary = {
	LAYER_ACCESSORY_BACK: -1,
	LAYER_BODY: 0,
	LAYER_LEGWEAR: 1,
	LAYER_CLOTHING: 2,
	LAYER_ARMOR: 3,
	LAYER_HEADGEAR: 4,
	LAYER_HAIR: 5,
	LAYER_ACCESSORY_FRONT: 6,
	LAYER_WEAPON: 7,
	LAYER_EFFECTS: 8
}

@export var animation_player: AnimationPlayer

var _layers: Dictionary = {} # StringName -> Sprite2D
var _default_layer_textures: Dictionary = {} # StringName -> Texture2D
var _default_layer_visibility: Dictionary = {} # StringName -> bool
var _facing_direction: StringName = &"down"
var _current_action: StringName = &"idle"


func _ready() -> void:
	_init_layers()
	if not animation_player:
		animation_player = get_node_or_null("AnimationPlayer") as AnimationPlayer
		if not animation_player and get_parent():
			animation_player = get_parent().get_node_or_null("AnimationPlayer") as AnimationPlayer
	_ensure_combat_animations()
	_update_directional_layer_order(_facing_direction)


func _init_layers() -> void:
	_layers.clear()
	_default_layer_textures.clear()
	_default_layer_visibility.clear()
	for child in get_children():
		if child is Sprite2D:
			var key: StringName = StringName(child.name)
			var sp := child as Sprite2D
			_layers[key] = sp
			_default_layer_textures[key] = sp.texture
			_default_layer_visibility[key] = sp.visible
			# Keep all modular character sprites pixel-crisp and at z_index = 0 so Y-Sort against
			# buildings/trees/props applies uniformly; internal layer stacking uses tree order.
			sp.z_index = 0
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_update_directional_layer_order(_facing_direction)


func _update_directional_layer_order(dir: StringName) -> void:
	# Enforce deterministic back-to-front tree order for all 10 modular layers at z_index = 0.
	# When facing UP, backpack (AccessoryBack) moves above Armor and beneath Hair.
	var ordered: Array[StringName] = []
	if dir == &"up":
		ordered = [
			LAYER_BODY,
			LAYER_LEGWEAR,
			LAYER_CLOTHING,
			LAYER_ARMOR,
			LAYER_ACCESSORY_BACK,
			LAYER_HEADGEAR,
			LAYER_HAIR,
			LAYER_ACCESSORY_FRONT,
			LAYER_WEAPON,
			LAYER_EFFECTS
		]
	else:
		ordered = ALL_LAYERS
	var idx: int = 0
	for layer_name in ordered:
		var node := get_layer_node(layer_name)
		if node and node.get_parent() == self:
			move_child(node, idx)
			idx += 1


func _ensure_combat_animations() -> void:
	if not animation_player:
		return
	var lib: AnimationLibrary = null
	if animation_player.has_animation_library(&""):
		lib = animation_player.get_animation_library(&"")
	else:
		lib = AnimationLibrary.new()
		animation_player.add_animation_library(&"", lib)

	var dir_rows: Dictionary = {
		&"down": 0,
		&"up": 4,
		&"right": 8,
		&"left": 12
	}
	var dir_offsets: Dictionary = {
		&"down": Vector2(0, 2),
		&"up": Vector2(0, -2),
		&"right": Vector2(2, 0),
		&"left": Vector2(-2, 0)
	}

	for dir_key in dir_rows.keys():
		var base_f: int = int(dir_rows[dir_key])
		var lunge_vec: Vector2 = dir_offsets[dir_key]

		# Attack animation (0.30s: windup -> active lunge -> recovery)
		var atk_name := StringName("attack_%s" % dir_key)
		if not lib.has_animation(atk_name):
			var atk_anim := Animation.new()
			atk_anim.length = 0.30
			atk_anim.loop_mode = Animation.LOOP_NONE
			for layer_name in ALL_LAYERS:
				var t_idx := atk_anim.add_track(Animation.TYPE_VALUE)
				atk_anim.track_set_path(t_idx, NodePath("ModularVisuals/%s:frame" % layer_name))
				atk_anim.value_track_set_update_mode(t_idx, Animation.UPDATE_DISCRETE)
				atk_anim.track_insert_key(t_idx, 0.0, base_f + 1)
				atk_anim.track_insert_key(t_idx, 0.08, base_f + 3)
				atk_anim.track_insert_key(t_idx, 0.22, base_f)
			var pos_idx := atk_anim.add_track(Animation.TYPE_VALUE)
			atk_anim.track_set_path(pos_idx, NodePath("ModularVisuals:position"))
			atk_anim.track_insert_key(pos_idx, 0.0, Vector2.ZERO)
			atk_anim.track_insert_key(pos_idx, 0.08, lunge_vec)
			atk_anim.track_insert_key(pos_idx, 0.26, Vector2.ZERO)
			lib.add_animation(atk_name, atk_anim)

		# Hurt animation (0.15s: recoil frame + red flash tint)
		var hurt_name := StringName("hurt_%s" % dir_key)
		if not lib.has_animation(hurt_name):
			var hurt_anim := Animation.new()
			hurt_anim.length = 0.15
			hurt_anim.loop_mode = Animation.LOOP_NONE
			for layer_name in ALL_LAYERS:
				var t_idx := hurt_anim.add_track(Animation.TYPE_VALUE)
				hurt_anim.track_set_path(t_idx, NodePath("ModularVisuals/%s:frame" % layer_name))
				hurt_anim.value_track_set_update_mode(t_idx, Animation.UPDATE_DISCRETE)
				hurt_anim.track_insert_key(t_idx, 0.0, base_f + 2)
				hurt_anim.track_insert_key(t_idx, 0.12, base_f)
			var mod_idx := hurt_anim.add_track(Animation.TYPE_VALUE)
			hurt_anim.track_set_path(mod_idx, NodePath("ModularVisuals:modulate"))
			hurt_anim.track_insert_key(mod_idx, 0.0, Color(1.0, 0.45, 0.45, 1.0))
			hurt_anim.track_insert_key(mod_idx, 0.14, Color.WHITE)
			lib.add_animation(hurt_name, hurt_anim)


func has_layer(layer_name: StringName) -> bool:
	return _layers.has(layer_name)


func get_layer_node(layer_name: StringName) -> Sprite2D:
	return _layers.get(layer_name, null)


func set_layer_visible(layer_name: StringName, is_layer_vis: bool) -> void:
	var sprite: Sprite2D = get_layer_node(layer_name)
	if sprite:
		sprite.visible = is_layer_vis


func is_layer_visible(layer_name: StringName) -> bool:
	var sprite: Sprite2D = get_layer_node(layer_name)
	return sprite.visible if sprite else false


func set_layer_texture(layer_name: StringName, texture: Texture2D) -> void:
	var sprite: Sprite2D = get_layer_node(layer_name)
	if sprite:
		sprite.texture = texture


func get_layer_texture(layer_name: StringName) -> Texture2D:
	var sprite: Sprite2D = get_layer_node(layer_name)
	return sprite.texture if sprite else null


## Restores a layer to its scene-authored default texture & visibility (e.g., UNTIDAR alma mater
## jacket, backpack, scarf, starter weapon). If the scene had no default texture (null), clears
## the layer cleanly so programmatic unit tests remain unaffected.
func restore_default_layer(layer_name: StringName) -> void:
	var sprite: Sprite2D = get_layer_node(layer_name)
	if not sprite:
		return
	var default_tex: Texture2D = _default_layer_textures.get(layer_name, null) as Texture2D
	if default_tex != null:
		sprite.texture = default_tex
		sprite.visible = bool(_default_layer_visibility.get(layer_name, true))
	else:
		sprite.texture = null
		sprite.visible = false


func set_facing_direction(dir: StringName) -> void:
	if dir != &"" and dir != _facing_direction:
		_facing_direction = dir
		_update_directional_layer_order(_facing_direction)


func get_facing_direction() -> StringName:
	return _facing_direction


func play_animation(action: StringName, direction: StringName = &"") -> void:
	_current_action = action
	if direction != &"":
		_facing_direction = direction
		_update_directional_layer_order(_facing_direction)

	var anim_name: String = "%s_%s" % [_current_action, _facing_direction]

	if animation_player:
		if animation_player.has_animation(anim_name):
			if animation_player.current_animation != anim_name:
				animation_player.play(anim_name)
		else:
			# Fallback if specific direction missing: try action_down
			var fallback: String = "%s_down" % _current_action
			if animation_player.has_animation(fallback):
				if animation_player.current_animation != fallback:
					animation_player.play(fallback)
			else:
				push_warning("[ModularVisuals] Animation '%s' (fallback '%s') not found." % [anim_name, fallback])


func sync_frame_to_all_layers(frame_index: int) -> void:
	for layer_name in ALL_LAYERS:
		var sprite: Sprite2D = get_layer_node(layer_name)
		if sprite and sprite.texture:
			sprite.frame = frame_index

