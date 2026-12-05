class_name CampusAtmosphere
extends Node2D

## CampusAtmosphere.gd
## Lightweight, GL-Compatibility (WebGL 2.0 / Android 60 FPS) visual polish controller
## for Kampus Tuguran UNTIDAR:
##  - Animates multi-frame campus landmarks (4-frame Fountain ripples & 4-frame waving Merah Putih flags)
##  - Applies subtle warm tropical morning sunlight grading (CanvasModulate)
##  - Renders soft breathing additive warm glows on street lamps & gazebo lanterns
##  - Emits gentle drifting golden/pink Tabebuya petals & sun-motes via lightweight CPUParticles2D

const GLOW_TEX_PATH := "res://assets/effects/warm_lamp_glow.png"

@export var animated_prop_paths: Array[NodePath] = []
@export var animated_fps: float = 5.5
@export var lamp_glow_positions: Array[Vector2] = []
@export var lantern_glow_positions: Array[Vector2] = []
@export var petal_emitter_zones: Array[Vector2] = []
@export var daylight_tint: Color = Color(1.0, 0.988, 0.955, 1.0)

var _anim_sprites: Array[Sprite2D] = []
var _glow_sprites: Array[Sprite2D] = []
var _time_accum: float = 0.0
var _frame_accum: float = 0.0
var _current_frame: int = 0


func _ready() -> void:
	_setup_daylight_tint()
	_bind_animated_sprites()
	_setup_additive_glows()
	_setup_drifting_petals()


func _process(delta: float) -> void:
	_time_accum += delta
	_frame_accum += delta
	var frame_interval: float = 1.0 / maxf(1.0, animated_fps)
	if _frame_accum >= frame_interval:
		_frame_accum -= frame_interval
		_current_frame = (_current_frame + 1) % 4
		for spr in _anim_sprites:
			if is_instance_valid(spr) and spr.hframes >= 4:
				spr.frame = _current_frame

	# Subtle warm breathing pulse on street lamp & gazebo lantern glows
	for i in range(_glow_sprites.size()):
		var g := _glow_sprites[i]
		if is_instance_valid(g):
			var base_a: float = float(g.get_meta("base_alpha", 0.36))
			g.modulate.a = base_a + sin(_time_accum * 2.1 + float(i) * 0.7) * 0.05


func _setup_daylight_tint() -> void:
	var cm := CanvasModulate.new()
	cm.name = "WarmMorningLight"
	cm.color = daylight_tint
	add_child(cm)


func _bind_animated_sprites() -> void:
	_anim_sprites.clear()
	for p in animated_prop_paths:
		var node := get_node_or_null(p)
		if node is Sprite2D:
			_anim_sprites.append(node as Sprite2D)
		elif node != null:
			var spr := node.get_node_or_null("Sprite2D") as Sprite2D
			if spr:
				_anim_sprites.append(spr)


func _setup_additive_glows() -> void:
	if not ResourceLoader.exists(GLOW_TEX_PATH):
		return
	var glow_tex := load(GLOW_TEX_PATH) as Texture2D
	if not glow_tex:
		return

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	var glow_root := Node2D.new()
	glow_root.name = "WarmLampGlows"
	glow_root.z_index = 6
	add_child(glow_root)

	for i in range(lamp_glow_positions.size()):
		var g := Sprite2D.new()
		g.name = "LampGlow_%d" % i
		g.texture = glow_tex
		g.material = add_mat
		g.position = lamp_glow_positions[i] + Vector2(0.0, -34.0)
		g.scale = Vector2(1.05, 1.05)
		g.modulate = Color(1.0, 0.86, 0.52, 0.34)
		g.set_meta("base_alpha", 0.34)
		glow_root.add_child(g)
		_glow_sprites.append(g)

	for i in range(lantern_glow_positions.size()):
		var g := Sprite2D.new()
		g.name = "LanternGlow_%d" % i
		g.texture = glow_tex
		g.material = add_mat
		g.position = lantern_glow_positions[i] + Vector2(0.0, -28.0)
		g.scale = Vector2(0.85, 0.85)
		g.modulate = Color(1.0, 0.78, 0.38, 0.44)
		g.set_meta("base_alpha", 0.44)
		glow_root.add_child(g)
		_glow_sprites.append(g)


func _setup_drifting_petals() -> void:
	var fx_root := Node2D.new()
	fx_root.name = "AmbientPetals"
	fx_root.z_index = 7
	add_child(fx_root)

	# Lightweight CPUParticles2D drifting petals & sunlit breeze motes (WebGL 2.0 + Android 60 FPS safe)
	var colors: Array[Color] = [
		Color(1.0, 0.86, 0.42, 0.85),   # Golden Flamboyan petal
		Color(1.0, 0.72, 0.84, 0.85),   # Pink Tabebuya petal
		Color(0.76, 0.94, 0.54, 0.78),  # Sunlit tropical leaf
	]
	for i in range(petal_emitter_zones.size()):
		var pt := CPUParticles2D.new()
		pt.name = "PetalBreeze_%d" % i
		pt.position = petal_emitter_zones[i]
		pt.amount = 7
		pt.lifetime = 5.5
		pt.preprocess = 3.0
		pt.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		pt.emission_rect_extents = Vector2(160.0, 95.0)
		pt.direction = Vector2(0.75, 0.45)
		pt.spread = 28.0
		pt.gravity = Vector2(4.0, 6.0)
		pt.initial_velocity_min = 6.0
		pt.initial_velocity_max = 15.0
		pt.angular_velocity_min = -45.0
		pt.angular_velocity_max = 45.0
		pt.scale_amount_min = 1.6
		pt.scale_amount_max = 2.6
		pt.color = colors[i % colors.size()]
		fx_root.add_child(pt)
