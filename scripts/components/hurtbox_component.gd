class_name HurtboxComponent
extends Area2D

## HurtboxComponent.gd
## Area2D that receives damage from HitboxComponents and forwards it to HealthComponent.
## Manages faction filtering, defense calculation, knockback application, and i-frames.

signal hit_received(hitbox: HitboxComponent)
signal invulnerability_started
signal invulnerability_ended

enum Faction {
	PLAYER = 0,
	ENEMY = 1,
	NEUTRAL = 2
}

@export var faction: Faction = Faction.NEUTRAL
@export var health_component: HealthComponent
@export var velocity_component: VelocityComponent
@export var defense: int = 0
@export var min_damage_floor: int = 0
@export var invulnerability_duration: float = 0.5
@export var flash_duration: float = 0.11
@export var show_damage_numbers: bool = true

var is_invulnerable: bool = false
var _invulnerability_timer: Timer
var _flash_tween: Tween = null
var _blink_tween: Tween = null


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	_setup_timer()

	if not health_component and owner:
		health_component = owner.get_node_or_null("HealthComponent") as HealthComponent
	if not velocity_component and owner:
		velocity_component = owner.get_node_or_null("VelocityComponent") as VelocityComponent


func _setup_timer() -> void:
	_invulnerability_timer = Timer.new()
	_invulnerability_timer.name = "InvulnerabilityTimer"
	_invulnerability_timer.one_shot = true
	_invulnerability_timer.timeout.connect(_on_invulnerability_timeout)
	add_child(_invulnerability_timer)


func _on_area_entered(area: Area2D) -> void:
	if area is HitboxComponent:
		receive_hit(area as HitboxComponent)


func receive_hit(hitbox: HitboxComponent) -> void:
	if is_invulnerable or not hitbox.is_active:
		return

	if hitbox.has_hit_target(self):
		return

	# Faction validation: cannot hit allies of the same faction (unless NEUTRAL)
	if faction != Faction.NEUTRAL and hitbox.faction != Faction.NEUTRAL and int(hitbox.faction) == int(faction):
		return

	if health_component and not health_component.is_alive():
		return

	# Allow entity-level defensive mechanics (e.g. Player Guard / Perfect Parry) to intercept hits cleanly!
	var defender: Node = owner if (owner and owner.has_method("try_defend_hit")) else (get_parent() if (get_parent() and get_parent().has_method("try_defend_hit")) else null)
	var dmg_mult: float = 1.0
	var kb_mult: float = 1.0
	var suppress_hurt_signal: bool = false
	if defender:
		var def_res: Dictionary = defender.try_defend_hit(hitbox)
		if bool(def_res.get("handled", false)):
			hitbox.notify_hit(self)
			return
		dmg_mult = float(def_res.get("damage_multiplier", 1.0))
		kb_mult = float(def_res.get("knockback_multiplier", 1.0))
		suppress_hurt_signal = bool(def_res.get("suppress_hurt", false))

	var raw_damage: int = hitbox.get_damage()
	var elem_mult: float = 1.0
	var target_entity: Node = owner if (owner and owner.has_method("get_elemental_multiplier")) else (get_parent() if (get_parent() and get_parent().has_method("get_elemental_multiplier")) else null)
	if target_entity and hitbox.attack_element != &"" and hitbox.attack_element != &"neutral":
		elem_mult = float(target_entity.get_elemental_multiplier(hitbox.attack_element))
		if elem_mult > 1.01:
			raw_damage = maxi(1, int(round(float(raw_damage) * elem_mult)))
	var effective_defense: int = defense
	if owner and "defense" in owner:
		effective_defense = int(owner.defense)
	elif get_parent() and "defense" in get_parent():
		effective_defense = int(get_parent().defense)

	var final_damage: int = raw_damage - effective_defense
	if min_damage_floor > 0 and raw_damage > 0:
		final_damage = maxi(min_damage_floor, final_damage)
	if dmg_mult < 0.999 and final_damage > 0:
		final_damage = maxi(1, int(round(float(final_damage) * dmg_mult)))
	if final_damage <= 0:
		# Zero or negative damage is ignored
		return

	if health_component:
		health_component.take_damage(final_damage)

	# Apply directional physics knockback from attacker
	var attacker_pos: Vector2 = hitbox.global_position
	if hitbox.owner and hitbox.owner is Node2D:
		attacker_pos = (hitbox.owner as Node2D).global_position
	elif hitbox.get_parent() and hitbox.get_parent() is Node2D:
		attacker_pos = (hitbox.get_parent() as Node2D).global_position

	var knockback_dir: Vector2 = (global_position - attacker_pos).normalized()
	if knockback_dir == Vector2.ZERO or not knockback_dir.is_finite():
		knockback_dir = (global_position - hitbox.global_position).normalized()
	if knockback_dir == Vector2.ZERO or not knockback_dir.is_finite():
		knockback_dir = Vector2.DOWN

	if velocity_component and hitbox.knockback_force > 0.0:
		velocity_component.apply_knockback(knockback_dir * hitbox.knockback_force * kb_mult)

	# Visual hit flash
	if not suppress_hurt_signal:
		_play_hit_flash()

	# Emit global combat events
	var event_bus: Node = null
	if is_inside_tree():
		event_bus = get_node_or_null("/root/EventBus")
	if event_bus and show_damage_numbers:
		var target_node: Node2D = owner as Node2D if owner is Node2D else self
		var is_crit: bool = hitbox.is_critical
		if event_bus.has_signal("damage_dealt"):
			event_bus.damage_dealt.emit(target_node, final_damage, is_crit)
		if event_bus.has_signal("show_floating_text"):
			var dmg_text: String = "%d!" % final_damage if is_crit else str(final_damage)
			var dmg_color: Color = Color(0.56, 0.88, 1.0) if suppress_hurt_signal else (Color(1.0, 0.86, 0.24) if is_crit else (Color(1.0, 0.35, 0.35) if faction == Faction.PLAYER else Color(1.0, 0.96, 0.86)))
			event_bus.show_floating_text.emit(dmg_text, global_position + Vector2(0, -16), dmg_color)
			if elem_mult > 1.1:
				var mult_str: String = "1.5x" if elem_mult >= 1.45 else "1.35x"
				event_bus.show_floating_text.emit("WEAK! %s" % mult_str, global_position + Vector2(0, -28), Color(1.0, 0.72, 0.18))

	hitbox.notify_hit(self)
	if not suppress_hurt_signal:
		hit_received.emit(hitbox)

	if invulnerability_duration > 0.0:
		start_invulnerability(invulnerability_duration * (0.45 if suppress_hurt_signal else 1.0), faction == Faction.PLAYER and not suppress_hurt_signal)


func start_invulnerability(duration: float, show_blink: bool = false) -> void:
	if duration <= 0.0:
		return
	is_invulnerable = true
	if health_component:
		health_component.is_invulnerable = true
	invulnerability_started.emit()
	if _invulnerability_timer:
		# Never shorten an already-longer active i-frame window
		var remaining: float = _invulnerability_timer.time_left if not _invulnerability_timer.is_stopped() else 0.0
		_invulnerability_timer.start(maxf(duration, remaining))
	if show_blink:
		_start_invuln_blink(duration)


func _on_invulnerability_timeout() -> void:
	is_invulnerable = false
	if health_component:
		health_component.is_invulnerable = false
	_stop_invuln_blink()
	invulnerability_ended.emit()


func _resolve_visual_item() -> CanvasItem:
	var parent_node := get_parent()
	if parent_node and parent_node.has_node("ModularVisuals"):
		return parent_node.get_node("ModularVisuals") as CanvasItem
	if owner and owner.has_node("ModularVisuals"):
		return owner.get_node("ModularVisuals") as CanvasItem
	if owner is CanvasItem:
		return owner as CanvasItem
	if parent_node is CanvasItem:
		return parent_node as CanvasItem
	return self


func _play_hit_flash() -> void:
	var target_item: CanvasItem = _resolve_visual_item()
	if not target_item or not is_inside_tree():
		return
	if _flash_tween and is_instance_valid(_flash_tween):
		_flash_tween.kill()
	# Bright crisp pixel-art white flash (restores cleanly to Color.WHITE even under rapid combos!)
	target_item.modulate = Color(2.6, 2.6, 2.6, 1.0)
	_flash_tween = create_tween()
	if _flash_tween:
		_flash_tween.tween_property(target_item, "modulate", Color.WHITE, maxf(0.05, flash_duration))


func _start_invuln_blink(duration: float) -> void:
	var target_item: CanvasItem = _resolve_visual_item()
	if not target_item or not is_inside_tree():
		return
	_stop_invuln_blink()
	var steps: int = maxi(2, int(round(duration / 0.08)))
	_blink_tween = create_tween()
	if not _blink_tween:
		return
	for i in range(steps):
		var alpha: float = 0.45 if (i % 2 == 0) else 1.0
		_blink_tween.tween_property(target_item, "modulate:a", alpha, 0.04)
	_blink_tween.tween_property(target_item, "modulate:a", 1.0, 0.04)


func _stop_invuln_blink() -> void:
	if _blink_tween and is_instance_valid(_blink_tween):
		_blink_tween.kill()
	_blink_tween = null
	var target_item: CanvasItem = _resolve_visual_item()
	if target_item and is_instance_valid(target_item):
		target_item.modulate.a = 1.0
