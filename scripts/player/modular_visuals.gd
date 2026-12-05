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

const RECOLOR_SHADER_PATH: String = "res://resources/shaders/modular_recolor.gdshader"

const SKIN_PRESETS: Array[Dictionary] = [
	{"name": "Cerah", "swatch": Color(0.96, 0.78, 0.62), "tint": Color(0.96, 0.78, 0.62)},
	{"name": "Langsat", "swatch": Color(0.93, 0.74, 0.51), "tint": Color(0.93, 0.74, 0.51)},
	{"name": "Sawo", "swatch": Color(0.75, 0.51, 0.34), "tint": Color(0.75, 0.51, 0.34)},
	{"name": "Eksotis", "swatch": Color(0.55, 0.35, 0.24), "tint": Color(0.55, 0.35, 0.24)},
]

const HAIR_PRESETS: Array[Dictionary] = [
	{"name": "Cokelat", "swatch": Color(0.45, 0.26, 0.18), "tint": Color(0.45, 0.26, 0.18)},
	{"name": "Hitam", "swatch": Color(0.18, 0.20, 0.28), "tint": Color(0.18, 0.20, 0.28)},
	{"name": "Biru", "swatch": Color(0.28, 0.62, 1.0), "tint": Color(0.28, 0.62, 1.0)},
	{"name": "Merah", "swatch": Color(0.92, 0.24, 0.28), "tint": Color(0.90, 0.24, 0.28)},
	{"name": "Emas", "swatch": Color(1.0, 0.84, 0.28), "tint": Color(0.98, 0.80, 0.26)},
	{"name": "Perak", "swatch": Color(0.88, 0.92, 1.0), "tint": Color(0.86, 0.90, 0.98)},
]

const OUTFIT_PRESETS: Array[Dictionary] = [
	{"name": "UNTIDAR", "swatch": Color(0.94, 0.70, 0.14), "tint": Color(0.94, 0.70, 0.14)},
	{"name": "Navy", "swatch": Color(0.22, 0.38, 0.72), "tint": Color(0.24, 0.40, 0.74)},
	{"name": "Maroon", "swatch": Color(0.72, 0.18, 0.24), "tint": Color(0.72, 0.19, 0.25)},
	{"name": "Zamrud", "swatch": Color(0.18, 0.62, 0.38), "tint": Color(0.18, 0.62, 0.38)},
]

@export var animation_player: AnimationPlayer

var _layers: Dictionary = {} # StringName -> Sprite2D
var _default_layer_textures: Dictionary = {} # StringName -> Texture2D
var _default_layer_visibility: Dictionary = {} # StringName -> bool
var _facing_direction: StringName = &"down"
var _current_action: StringName = &"idle"
var _appearance_profile: Dictionary = {
	"player_name": "Petualang",
	"skin_preset": 0,
	"hair_color_preset": 0,
	"outfit_color_preset": 0,
}
var _recolor_shader: Shader = null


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
		if layer_name == LAYER_ARMOR:
			_refresh_armor_recolor()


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
	if layer_name == LAYER_ARMOR:
		_refresh_armor_recolor()


func apply_appearance_profile(profile: Dictionary) -> void:
	var skin_idx: int = clampi(int(profile.get("skin_preset", 0)), 0, SKIN_PRESETS.size() - 1)
	var hair_idx: int = clampi(int(profile.get("hair_color_preset", 0)), 0, HAIR_PRESETS.size() - 1)
	var outfit_idx: int = clampi(int(profile.get("outfit_color_preset", 0)), 0, OUTFIT_PRESETS.size() - 1)
	var pname: String = str(profile.get("player_name", "Petualang")).strip_edges()
	if pname.is_empty():
		pname = "Petualang"

	_appearance_profile = {
		"player_name": pname,
		"skin_preset": skin_idx,
		"hair_color_preset": hair_idx,
		"outfit_color_preset": outfit_idx,
	}

	_apply_layer_recolor(LAYER_BODY, 1, SKIN_PRESETS[skin_idx]["tint"] as Color, skin_idx > 0)
	_apply_layer_recolor(LAYER_HAIR, 2, HAIR_PRESETS[hair_idx]["tint"] as Color, hair_idx > 0)
	_refresh_armor_recolor()


func get_appearance_profile() -> Dictionary:
	return _appearance_profile.duplicate()


func _refresh_armor_recolor() -> void:
	var outfit_idx: int = clampi(int(_appearance_profile.get("outfit_color_preset", 0)), 0, OUTFIT_PRESETS.size() - 1)
	var armor_sp: Sprite2D = get_layer_node(LAYER_ARMOR)
	if not armor_sp:
		return
	var default_tex: Texture2D = _default_layer_textures.get(LAYER_ARMOR, null) as Texture2D
	var using_default_jacket: bool = (default_tex != null and armor_sp.texture == default_tex)
	var should_tint: bool = outfit_idx > 0 and using_default_jacket
	_apply_layer_recolor(LAYER_ARMOR, 3, OUTFIT_PRESETS[outfit_idx]["tint"] as Color, should_tint)


func _apply_layer_recolor(layer_name: StringName, mode: int, target_col: Color, enabled: bool) -> void:
	var sprite: Sprite2D = get_layer_node(layer_name)
	if not sprite:
		return
	if not enabled:
		sprite.material = null
		return
	if not _recolor_shader and ResourceLoader.exists(RECOLOR_SHADER_PATH):
		_recolor_shader = load(RECOLOR_SHADER_PATH) as Shader
	if not _recolor_shader:
		return
	var mat := sprite.material as ShaderMaterial
	if not mat or mat.shader != _recolor_shader:
		mat = ShaderMaterial.new()
		mat.shader = _recolor_shader
		sprite.material = mat
	mat.set_shader_parameter("recolor_mode", mode)
	mat.set_shader_parameter("target_color", target_col)
	mat.set_shader_parameter("intensity", 1.0)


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

