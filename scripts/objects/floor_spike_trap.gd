class_name FloorSpikeTrap
extends Node2D

## FloorSpikeTrap.gd
## Periodic 3-phase dungeon floor spike hazard (Safe -> Warning -> Extended).
## Uses a real ENEMY HitboxComponent active only during the Extended phase so Player
## Dash i-frames ([Space]) and Guard/Parry ([F]) interact cleanly without special cases.

signal phase_changed(new_phase: int)

enum Phase {
	SAFE = 0,
	WARNING = 1,
	EXTENDED = 2,
}

@export var safe_duration: float = 1.65
@export var warning_duration: float = 0.55
@export var active_duration: float = 1.05
@export var phase_offset: float = 0.0
@export var damage: int = 14
@export var knockback_force: float = 95.0

var current_phase: Phase = Phase.SAFE

var _cycle_timer: float = 0.0
var _rehit_timer: float = 0.0
var _sprite: Sprite2D = null
var _hitbox: HitboxComponent = null


func _ready() -> void:
	z_index = 1
	add_to_group(&"dungeon_hazard")

	_sprite = get_node_or_null("Sprite2D") as Sprite2D
	if not _sprite:
		_sprite = Sprite2D.new()
		_sprite.name = "Sprite2D"
		if ResourceLoader.exists("res://assets/objects/floor_spike_trap.png"):
			_sprite.texture = load("res://assets/objects/floor_spike_trap.png") as Texture2D
		_sprite.hframes = 3
		_sprite.frame = 0
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_sprite)

	_hitbox = get_node_or_null("HitboxComponent") as HitboxComponent
	if not _hitbox:
		_hitbox = HitboxComponent.new()
		_hitbox.name = "HitboxComponent"
		_hitbox.collision_layer = 64 # Enemy Hitbox
		_hitbox.collision_mask = 4   # Player Hurtbox
		_hitbox.faction = HitboxComponent.Faction.ENEMY
		_hitbox.damage = damage
		_hitbox.knockback_force = knockback_force
		_hitbox.is_active = false
		var col := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(12.0, 12.0)
		col.shape = rect
		_hitbox.add_child(col)
		add_child(_hitbox)

	var total := _get_total_cycle()
	_cycle_timer = fposmod(phase_offset, total)
	_apply_phase(_compute_phase_for_time(_cycle_timer), false)


func _physics_process(delta: float) -> void:
	var total := _get_total_cycle()
	_cycle_timer = fposmod(_cycle_timer + delta, total)
	var desired: Phase = _compute_phase_for_time(_cycle_timer)
	if desired != current_phase:
		_apply_phase(desired, true)

	if current_phase == Phase.WARNING and _sprite:
		# Subtle metallic shudder telegraph right before spikes pop up!
		var jitter: float = sin(_cycle_timer * 75.0) * 0.9
		_sprite.position = Vector2(jitter, 0.0)
	elif _sprite and _sprite.position != Vector2.ZERO:
		_sprite.position = Vector2.ZERO

	if current_phase == Phase.EXTENDED and _hitbox and _hitbox.is_active:
		_rehit_timer -= delta
		if _rehit_timer <= 0.0:
			_rehit_timer = 0.25
			for area in _hitbox.get_overlapping_areas():
				if area is HurtboxComponent and not _hitbox.has_hit_target(area):
					var hb: HurtboxComponent = area as HurtboxComponent
					if int(hb.faction) != int(_hitbox.faction):
						hb.receive_hit(_hitbox)


func force_phase(phase: Phase) -> void:
	match phase:
		Phase.SAFE:
			_cycle_timer = 0.0
		Phase.WARNING:
			_cycle_timer = safe_duration + 0.01
		Phase.EXTENDED:
			_cycle_timer = safe_duration + warning_duration + 0.01
	_apply_phase(phase, false)


func is_dangerous() -> bool:
	return current_phase == Phase.EXTENDED


func _get_total_cycle() -> float:
	return maxf(0.2, safe_duration + warning_duration + active_duration)


func _compute_phase_for_time(t: float) -> Phase:
	if t < safe_duration:
		return Phase.SAFE
	elif t < safe_duration + warning_duration:
		return Phase.WARNING
	return Phase.EXTENDED


func _apply_phase(new_phase: Phase, with_sfx: bool) -> void:
	current_phase = new_phase
	if _sprite:
		_sprite.frame = int(new_phase)
		_sprite.position = Vector2.ZERO
		match new_phase:
			Phase.SAFE:
				_sprite.modulate = Color(1.0, 1.0, 1.0, 1.0)
			Phase.WARNING:
				_sprite.modulate = Color(1.22, 1.02, 0.85, 1.0)
			Phase.EXTENDED:
				_sprite.modulate = Color(1.12, 0.96, 1.0, 1.0)

	if _hitbox:
		_hitbox.damage = damage
		_hitbox.knockback_force = knockback_force
		if new_phase == Phase.EXTENDED:
			_hitbox.reset_hit_targets()
			_hitbox.is_active = true
			_rehit_timer = 0.06
		else:
			_hitbox.is_active = false

	if with_sfx and new_phase == Phase.EXTENDED and is_inside_tree():
		var audio_mgr := get_node_or_null("/root/AudioManager")
		if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
			var pl_list := get_tree().get_nodes_in_group(&"player")
			if not pl_list.is_empty():
				var pl := pl_list[0] as Node2D
				if pl and pl.global_position.distance_to(global_position) <= 180.0:
					audio_mgr.play_sfx_by_id(&"sword_swing", 0.25)

	phase_changed.emit(int(new_phase))
