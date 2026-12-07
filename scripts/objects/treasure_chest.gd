class_name TreasureChest
extends StaticBody2D

## TreasureChest.gd
## Interactive chest object that can be opened once by the Player.
## Supports real ItemData / item_id rewards granted atomically into InventoryManager
## with bag capacity validation (never destroys loot if inventory is full).

signal opened(actor: Node)

@export var chest_id: StringName = &"chest_01"
@export var reward_text: String = "Mendapatkan Buku Catatan Kuliah!"
@export var reward_item: ItemData = null
@export var reward_item_id: StringName = &""
@export var reward_quantity: int = 1
@export var reward_gold: int = 0
@export var is_opened: bool = false

@onready var sprite: Sprite2D = $Sprite2D
@onready var interactable: Interactable = $Interactable


func _ready() -> void:
	add_to_group(&"minimap_chest")
	var data_mgr := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if data_mgr and data_mgr.has_method("is_chest_opened") and data_mgr.is_chest_opened(chest_id):
		is_opened = true

	if interactable:
		interactable.interaction_text = "Buka Peti"
		interactable.interacted.connect(_on_interacted)
		interactable.is_interactable = not is_opened

	_update_visuals()


func _on_interacted(actor: Node) -> void:
	if is_opened:
		return

	open_chest(actor)


func _resolve_reward_item() -> ItemData:
	if reward_item != null:
		return reward_item
	if reward_item_id != &"" and is_inside_tree():
		var data_mgr := get_node_or_null("/root/DataManager")
		if data_mgr and data_mgr.has_method("resolve_item_resource"):
			return data_mgr.resolve_item_resource(reward_item_id) as ItemData
	return null


func _resolve_inventory(actor: Node) -> InventoryManager:
	if actor and "inventory_manager" in actor and actor.inventory_manager:
		return actor.inventory_manager as InventoryManager
	return InventoryManager.get_default()


func open_chest(actor: Node) -> void:
	if is_opened:
		return

	var event_bus := get_node_or_null("/root/EventBus") if is_inside_tree() else null
	var audio_mgr := get_node_or_null("/root/AudioManager") if is_inside_tree() else null

	# 1. Grant real item reward atomically if configured (reject safely if bag is full!)
	var item_to_grant: ItemData = _resolve_reward_item()
	var display_reward_text: String = reward_text
	if item_to_grant != null and reward_quantity > 0:
		var inv: InventoryManager = _resolve_inventory(actor)
		if inv != null:
			var batch: Array[Dictionary] = [{
				"item": item_to_grant,
				"quantity": reward_quantity
			}]
			if not inv.can_add_items_batch(batch) or not inv.add_items_atomic(batch):
				if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
					audio_mgr.play_sfx_by_id(&"door_locked")
				if event_bus and event_bus.has_signal("show_floating_text"):
					event_bus.show_floating_text.emit(
						"Tas penuh! Kosongkan slot untuk mengambil %s." % item_to_grant.item_name,
						global_position + Vector2(0, -22),
						Color(1.0, 0.35, 0.35)
					)
				return
			if display_reward_text == "Mendapatkan Buku Catatan Kuliah!" or display_reward_text.is_empty():
				display_reward_text = "Mendapatkan %s x%d!" % [item_to_grant.item_name, reward_quantity]

	# 2. Grant gold reward if configured (respecting Fortune Seeker multiplier!)
	if reward_gold > 0:
		var stats: CharacterStats = null
		if actor and "character_stats" in actor and actor.character_stats:
			stats = actor.character_stats as CharacterStats
		if not stats:
			stats = CharacterStats.get_default()
		var g_mult: float = stats.get_gold_multiplier() if (stats and stats.has_method("get_gold_multiplier")) else 1.0
		var final_gold: int = maxi(1, int(round(float(reward_gold) * g_mult)))
		if stats:
			stats.add_gold(final_gold)
		if not display_reward_text.contains("Koin"):
			display_reward_text = "%s (+%d Koin)" % [display_reward_text, final_gold]

	# 3. Mark chest opened & persist
	is_opened = true
	if interactable:
		interactable.is_interactable = false

	_update_visuals()
	var data_mgr := get_node_or_null("/root/DataManager") if is_inside_tree() else null
	if data_mgr and data_mgr.has_method("mark_chest_opened"):
		data_mgr.mark_chest_opened(chest_id)
	if event_bus and event_bus.has_signal("show_floating_text"):
		event_bus.show_floating_text.emit(display_reward_text, global_position + Vector2(0, -20), Color(1.0, 0.85, 0.2))
	if audio_mgr and audio_mgr.has_method("play_sfx_by_id"):
		audio_mgr.play_sfx_by_id(&"chest_open")
	opened.emit(actor)
	print("[TreasureChest] Chest '%s' opened by %s. Reward: %s" % [chest_id, actor.name if actor else "Unknown", display_reward_text])


func _update_visuals() -> void:
	if sprite:
		sprite.frame = 1 if is_opened else 0
