class_name HitboxComponent
extends Area2D

## HitboxComponent.gd
## Area2D that transmits damage and knockback to HurtboxComponents.
## Supports faction filtering, knockback force, and single-hit per attack window tracking.

signal hit_landed(target_hurtbox: Area2D)

enum Faction {
	PLAYER = 0,
	ENEMY = 1,
	NEUTRAL = 2
}

@export var faction: Faction = Faction.PLAYER
@export var damage: int = 10
@export var knockback_force: float = 150.0
@export var is_critical: bool = false
@export var attack_element: StringName = &"neutral"
@export var hitstop_duration: float = 0.0
@export var screen_shake_strength: float = 0.0
@export var is_active: bool = true:
	set(val):
		var was_active: bool = is_active
		is_active = val
		set_deferred("monitoring", val)
		set_deferred("monitorable", val)
		if not val:
			_hit_targets.clear()
		elif not was_active and is_inside_tree():
			call_deferred("sweep_overlapping_targets")

var _hit_targets: Array[Area2D] = []


func _ready() -> void:
	monitoring = is_active
	monitorable = is_active
	area_entered.connect(_on_area_entered)


func _physics_process(_delta: float) -> void:
	if is_active and monitoring:
		sweep_overlapping_targets()


func sweep_overlapping_targets() -> void:
	if not is_active or not monitoring:
		return
	for area in get_overlapping_areas():
		if area is HurtboxComponent and not _hit_targets.has(area):
			var hurtbox: HurtboxComponent = area as HurtboxComponent
			if int(hurtbox.faction) != int(faction):
				hurtbox.receive_hit(self)


func get_damage() -> int:
	return damage


func has_hit_target(target: Area2D) -> bool:
	return _hit_targets.has(target)


func notify_hit(target: Area2D) -> void:
	if not _hit_targets.has(target):
		_hit_targets.append(target)
	hit_landed.emit(target)


func reset_hit_targets() -> void:
	_hit_targets.clear()


func _on_area_entered(area: Area2D) -> void:
	if not is_active or _hit_targets.has(area):
		return

	if area is HurtboxComponent:
		var hurtbox: HurtboxComponent = area as HurtboxComponent
		if int(hurtbox.faction) != int(faction):
			hurtbox.receive_hit(self)
