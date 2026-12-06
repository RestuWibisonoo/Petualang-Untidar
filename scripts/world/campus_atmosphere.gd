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
var _firefly_emitters: Array[CPUParticles2D] = []
var _canvas_modulate: CanvasModulate = null
var _time_accum: float = 0.0
var _frame_accum: float = 0.0
var _current_frame: int = 0


func _ready() -> void:
	_setup_daylight_tint()
	_bind_animated_sprites()
	_setup_additive_glows()
	_setup_drifting_petals()
	_setup_night_fireflies()
	_apply_time_of_day(1.0)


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

	_apply_time_of_day(clampf(delta * 4.0, 0.0, 1.0))


func _apply_time_of_day(blend: float) -> void:
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	var target_tint: Color = daylight_tint
	var lamp_alpha: float = 0.14
	var lamp_scale: float = 0.85
	var fireflies_on: bool = false
	if dm and dm.has_method("get_outdoor_lighting_state"):
		var st: Dictionary = dm.get_outdoor_lighting_state()
		target_tint = st["tint"] as Color
		lamp_alpha = float(st["lamp_alpha"])
		lamp_scale = float(st["lamp_scale"])
		fireflies_on = bool(st["fireflies"])

	if _canvas_modulate and is_instance_valid(_canvas_modulate):
		_canvas_modulate.color = _canvas_modulate.color.lerp(target_tint, blend)

	# Dynamic street lamp & gazebo lantern glow driven by time of day + subtle breathing pulse
	for i in range(_glow_sprites.size()):
		var g := _glow_sprites[i]
		if is_instance_valid(g):
			var mult: float = float(g.get_meta("alpha_mult", 1.0))
			var base_sc: float = float(g.get_meta("base_scale", 1.0))
			var pulse: float = sin(_time_accum * 2.1 + float(i) * 0.7) * 0.05
			g.modulate.a = clampf(lamp_alpha * mult + pulse, 0.04, 1.0)
			var sc: float = base_sc * lamp_scale + pulse * 0.18
			g.scale = Vector2(sc, sc)

	for ff in _firefly_emitters:
		if is_instance_valid(ff) and ff.emitting != fireflies_on:
			ff.emitting = fireflies_on


func _setup_daylight_tint() -> void:
	_canvas_modulate = CanvasModulate.new()
	_canvas_modulate.name = "WarmMorningLight"
	_canvas_modulate.color = daylight_tint
	add_child(_canvas_modulate)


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
		g.modulate = Color(1.0, 0.86, 0.52, 0.14)
		g.set_meta("alpha_mult", 1.0)
		g.set_meta("base_scale", 1.05)
		glow_root.add_child(g)
		_glow_sprites.append(g)

	for i in range(lantern_glow_positions.size()):
		var g := Sprite2D.new()
		g.name = "LanternGlow_%d" % i
		g.texture = glow_tex
		g.material = add_mat
		g.position = lantern_glow_positions[i] + Vector2(0.0, -28.0)
		g.scale = Vector2(0.92, 0.92)
		g.modulate = Color(1.0, 0.78, 0.38, 0.18)
		g.set_meta("alpha_mult", 1.12)
		g.set_meta("base_scale", 0.92)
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


func _setup_night_fireflies() -> void:
	var ff_root := Node2D.new()
	ff_root.name = "NightFireflies"
	ff_root.z_index = 8
	add_child(ff_root)

	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	for i in range(petal_emitter_zones.size()):
		var ff := CPUParticles2D.new()
		ff.name = "FireflyCluster_%d" % i
		ff.position = petal_emitter_zones[i]
		ff.material = add_mat
		ff.amount = 8
		ff.lifetime = 3.6
		ff.emitting = false
		ff.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		ff.emission_rect_extents = Vector2(150.0, 90.0)
		ff.direction = Vector2(0.0, -1.0)
		ff.spread = 180.0
		ff.gravity = Vector2(0.0, -2.5)
		ff.initial_velocity_min = 4.0
		ff.initial_velocity_max = 12.0
		ff.scale_amount_min = 1.8
		ff.scale_amount_max = 2.8
		ff.color = Color(1.0, 0.92, 0.44, 0.92)
		ff_root.add_child(ff)
		_firefly_emitters.append(ff)
