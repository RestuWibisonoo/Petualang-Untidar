class_name MiningNode
extends StaticBody2D

## MiningNode.gd
## Interactive & hittable Ore Vein (Layer 1 solid base + Layer 128 Interactable [E] + Layer 32 Hurtbox).
## Players can mine by pressing [E] OR striking 3x with any weapon!
## Drops zone-appropriate ore (iron_ore, crystal_core, oridecon_shard, elunium_shard) and respawns after 45s.

signal ore_mined(node_ref: MiningNode, dropped_item_id: StringName)

@export var ore_tier: StringName = &"iron" # &"iron", &"crystal", &"elunium", &"oridecon"
@export var max_hits: int = 3
@export var respawn_seconds: float = 45.0

var current_hits: int = 0
var is_depleted: bool = false
var _respawn_timer: float = 0.0

var _sprite: Sprite2D = null
var _solid_col: CollisionShape2D = null
var _interact_area: Interactable = null
var _hurt_area: Area2D = null
var _base_sprite_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	add_to_group(&"mining_node")
	collision_layer = 1
	collision_mask = 0
	_setup_nodes()


func _setup_nodes() -> void:
	if not get_node_or_null("OreSprite"):
		_sprite = Sprite2D.new()
		_sprite.name = "OreSprite"
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.position = Vector2(0.0, -4.0)
		var tex_path: String = "res://assets/props/ro/mining_ore_crystal.png" if (ore_tier in [&"crystal", &"elunium", &"oridecon"]) else "res://assets/props/ro/mining_ore_rock.png"
		if ResourceLoader.exists(tex_path):
			_sprite.texture = load(tex_path) as Texture2D
		if ore_tier == &"oridecon":
			_sprite.modulate = Color(1.0, 0.86, 0.56, 1.0)
		elif ore_tier == &"elunium":
			_sprite.modulate = Color(0.68, 0.90, 1.0, 1.0)
		add_child(_sprite)
	else:
		_sprite = get_node("OreSprite") as Sprite2D
	_base_sprite_pos = _sprite.position

	if not get_node_or_null("SolidCollision"):
		_solid_col = CollisionShape2D.new()
		_solid_col.name = "SolidCollision"
		var rect := RectangleShape2D.new()
		rect.size = Vector2(18.0, 10.0)
		_solid_col.shape = rect
		_solid_col.position = Vector2(0.0, 3.0)
		add_child(_solid_col)
	else:
		_solid_col = get_node("SolidCollision") as CollisionShape2D

	# Layer 128 Interactable [E]
	if not get_node_or_null("MineInteractable"):
		_interact_area = Interactable.new()
		_interact_area.name = "MineInteractable"
		_interact_area.interaction_text = "Tambang Ore [E]"
		var ic := CollisionShape2D.new()
		var ic_s := CircleShape2D.new()
		ic_s.radius = 22.0
		ic.shape = ic_s
		_interact_area.add_child(ic)
		_interact_area.interacted.connect(_on_interacted)
		add_child(_interact_area)
	else:
		_interact_area = get_node("MineInteractable") as Interactable

	# Layer 32 Enemy-Hurtbox compatible receiver so player sword/arrow/skill hits mine it too!
	if not get_node_or_null("MineHurtArea"):
		_hurt_area = Area2D.new()
		_hurt_area.name = "MineHurtArea"
		_hurt_area.collision_layer = 32
		_hurt_area.collision_mask = 8
		var hc := CollisionShape2D.new()
		var hc_s := CircleShape2D.new()
		hc_s.radius = 13.0
		hc.shape = hc_s
		_hurt_area.add_child(hc)
		_hurt_area.area_entered.connect(_on_hitbox_area_entered)
		add_child(_hurt_area)
	else:
		_hurt_area = get_node("MineHurtArea") as Area2D


func _process(delta: float) -> void:
	if is_depleted:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			respawn_ore()


func _on_interacted(_interactor: Node2D) -> void:
	mine_strike()


func _on_hitbox_area_entered(area: Area2D) -> void:
	if is_depleted:
		return
	if area is HitboxComponent:
		var hb := area as HitboxComponent
		if hb.faction == HitboxComponent.Faction.PLAYER:
			call_deferred("mine_strike")


func mine_strike() -> Dictionary:
	if is_depleted:
		return {"mined": false, "depleted": true, "dropped": &""}

	current_hits += 1
	var am := get_node_or_null("/root/AudioManager") if is_inside_tree() else null
	if am and am.has_method("play_sfx_by_id"):
		am.play_sfx_by_id(&"parry_clang", 0.14, 0.72)

	_spawn_spark_vfx()
	if _sprite and is_inside_tree():
		_sprite.position = _base_sprite_pos + Vector2(randf_range(-2.5, 2.5), -1.5)
		var tw := create_tween()
		tw.tween_property(_sprite, "position", _base_sprite_pos, 0.10)

	if current_hits < max_hits:
		var eb := get_node_or_null("/root/EventBus") if is_inside_tree() else null
		if eb and eb.has_signal("show_floating_text"):
			eb.show_floating_text.emit("Tink! (%d/%d)" % [current_hits, max_hits], global_position + Vector2(0.0, -18.0), Color(0.92, 0.94, 1.0))
		return {"mined": true, "depleted": false, "hits": current_hits, "dropped": &""}

	# Deplete & Drop Ore!
	is_depleted = true
	_respawn_timer = respawn_seconds
	if _sprite:
		_sprite.visible = false
	if _solid_col:
		_solid_col.set_deferred("disabled", true)
	if _interact_area:
		_interact_area.is_interactable = false
		_interact_area.set_deferred("monitoring", false)
		_interact_area.set_deferred("monitorable", false)
	if _hurt_area:
		_hurt_area.set_deferred("monitoring", false)
		_hurt_area.set_deferred("monitorable", false)

	var drop_id: StringName = _pick_ore_drop_id()
	_spawn_ore_drop(drop_id)
	var dm := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if dm and dm.has_method("record_ore_mined"):
		dm.record_ore_mined()
	ore_mined.emit(self, drop_id)
	return {"mined": true, "depleted": true, "hits": current_hits, "dropped": drop_id}


func respawn_ore() -> void:
	is_depleted = false
	current_hits = 0
	_respawn_timer = 0.0
	if _sprite:
		_sprite.visible = true
		_sprite.position = _base_sprite_pos
	if _solid_col:
		_solid_col.set_deferred("disabled", false)
	if _interact_area:
		_interact_area.is_interactable = true
		_interact_area.set_deferred("monitoring", true)
		_interact_area.set_deferred("monitorable", true)
	if _hurt_area:
		_hurt_area.set_deferred("monitoring", true)
		_hurt_area.set_deferred("monitorable", true)


func _pick_ore_drop_id() -> StringName:
	var r: float = randf()
	match ore_tier:
		&"oridecon":
			return &"oridecon_shard" if r < 0.72 else &"crystal_core"
		&"elunium":
			return &"elunium_shard" if r < 0.72 else &"crystal_core"
		&"crystal":
			return &"crystal_core" if r < 0.65 else &"iron_ore"
		_:
			return &"iron_ore" if r < 0.78 else &"crystal_core"


func _spawn_ore_drop(item_id: StringName) -> void:
	if not is_inside_tree():
		return
	var dm := get_node_or_null("/root/DataManager")
	var item_res: ItemData = dm.resolve_item_resource(item_id) as ItemData if (dm and dm.has_method("resolve_item_resource")) else null
	if not item_res:
		return
	var wi_scene := load("res://scenes/objects/world_item.tscn") as PackedScene
	if wi_scene and get_parent():
		var wi := wi_scene.instantiate() as WorldItem
		wi.item_data = item_res
		wi.quantity = 1
		wi.global_position = global_position + Vector2(randf_range(-8.0, 8.0), 4.0)
		get_parent().add_child(wi)
	var eb := get_node_or_null("/root/EventBus")
	if eb and eb.has_signal("show_floating_text"):
		eb.show_floating_text.emit("★ Ore: %s!" % item_res.item_name, global_position + Vector2(0.0, -22.0), Color(1.0, 0.88, 0.38))


func _spawn_spark_vfx() -> void:
	if not is_inside_tree() or not get_parent():
		return
	var host := get_parent()
	for i in range(5):
		var dot := ColorRect.new()
		dot.size = Vector2(2.0, 2.0)
		dot.color = Color(1.0, 0.90, 0.42, 1.0)
		dot.top_level = true
		dot.z_index = 12
		dot.position = global_position + Vector2(0.0, -6.0)
		host.add_child(dot)
		var ang: float = TAU * float(i) / 5.0 + randf_range(-0.3, 0.3)
		var tw := dot.create_tween()
		tw.set_parallel(true)
		tw.tween_property(dot, "position", dot.position + Vector2(cos(ang), sin(ang)) * randf_range(9.0, 16.0), 0.20)
		tw.tween_property(dot, "modulate:a", 0.0, 0.22)
		tw.chain().tween_callback(dot.queue_free)
