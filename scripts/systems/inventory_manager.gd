class_name InventoryManager
extends Node

## InventoryManager.gd
## Central controller for player inventory management.
## Manages bounded slot capacity, item stacking, atomic slot operations, and signal events.

signal item_added(item_data: ItemData, quantity: int, slot_index: int)
signal item_removed(item_data: ItemData, quantity: int, slot_index: int)
signal inventory_changed
signal slot_updated(slot_index: int)

const DEFAULT_SLOT_CAPACITY: int = 40
const MAX_SLOT_CAPACITY: int = 60

@export var slot_capacity: int = DEFAULT_SLOT_CAPACITY

var _slots: Array[InventorySlot] = []
var _favorite_slots: Dictionary = {} # int slot_index -> bool
var _suppress_batch_events: bool = false

static var instance: InventoryManager = null


func _enter_tree() -> void:
	if instance == null:
		instance = self


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _ready() -> void:
	initialize_slots()


static func get_default() -> InventoryManager:
	return instance


func initialize_slots() -> void:
	_slots.clear()
	_favorite_slots.clear()
	for i in range(slot_capacity):
		_slots.append(InventorySlot.new())


func expand_capacity(extra_slots: int = 10) -> bool:
	if extra_slots <= 0 or slot_capacity >= MAX_SLOT_CAPACITY:
		return false
	var target_cap: int = mini(MAX_SLOT_CAPACITY, slot_capacity + extra_slots)
	if target_cap <= slot_capacity:
		return false
	slot_capacity = target_cap
	while _slots.size() < slot_capacity:
		_slots.append(InventorySlot.new())
	inventory_changed.emit()
	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("inventory_updated"):
		event_bus.inventory_updated.emit()
	return true


func is_slot_favorite(slot_index: int) -> bool:
	if not is_valid_slot(slot_index):
		return false
	if _slots[slot_index].is_empty():
		_favorite_slots.erase(slot_index)
		return false
	return bool(_favorite_slots.get(slot_index, false))


func set_slot_favorite(slot_index: int, fav: bool) -> void:
	if not is_valid_slot(slot_index):
		return
	if fav and not _slots[slot_index].is_empty():
		_favorite_slots[slot_index] = true
	else:
		_favorite_slots.erase(slot_index)
	slot_updated.emit(slot_index)
	inventory_changed.emit()


func toggle_slot_favorite(slot_index: int) -> bool:
	if not is_valid_slot(slot_index) or _slots[slot_index].is_empty():
		return false
	var next_state: bool = not is_slot_favorite(slot_index)
	set_slot_favorite(slot_index, next_state)
	return next_state


func get_used_slot_count() -> int:
	var used: int = 0
	for slot in _slots:
		if not slot.is_empty():
			used += 1
	return used


func sort_inventory() -> void:
	var stack_groups: Dictionary = {} # StringName -> {"item": ItemData, "qty": int, "fav": bool}
	var entries: Array[Dictionary] = []

	for i in range(_slots.size()):
		var slot := _slots[i]
		if slot.is_empty() or slot.item_data == null or slot.quantity <= 0:
			continue
		var fav: bool = bool(_favorite_slots.get(i, false))
		var item: ItemData = slot.item_data
		if item.is_stackable and item.max_stack > 1:
			if not stack_groups.has(item.item_id):
				stack_groups[item.item_id] = {"item": item, "qty": slot.quantity, "fav": fav}
			else:
				var g: Dictionary = stack_groups[item.item_id]
				g["qty"] = int(g["qty"]) + slot.quantity
				g["fav"] = bool(g["fav"]) or fav
		else:
			entries.append({"item": item, "qty": 1, "fav": fav})

	for iid in stack_groups.keys():
		var g: Dictionary = stack_groups[iid]
		var item: ItemData = g["item"] as ItemData
		var rem: int = int(g["qty"])
		var fav: bool = bool(g["fav"])
		var cap: int = maxi(1, item.max_stack)
		while rem > 0:
			var chunk: int = mini(rem, cap)
			entries.append({"item": item, "qty": chunk, "fav": fav})
			rem -= chunk

	entries.sort_custom(_compare_sort_entries)

	_favorite_slots.clear()
	for i in range(_slots.size()):
		if i < entries.size():
			var e: Dictionary = entries[i]
			_slots[i].item_data = e["item"] as ItemData
			_slots[i].quantity = int(e["qty"])
			if bool(e["fav"]):
				_favorite_slots[i] = true
		else:
			_slots[i].clear()
		slot_updated.emit(i)

	inventory_changed.emit()
	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("inventory_updated"):
		event_bus.inventory_updated.emit()


func _get_sort_category_rank(item: ItemData) -> int:
	if item is EquipmentData:
		var eq := item as EquipmentData
		match eq.equipment_slot:
			EquipmentData.EquipmentSlot.WEAPON:
				return 0
			EquipmentData.EquipmentSlot.HEAD, EquipmentData.EquipmentSlot.BODY:
				return 1
			EquipmentData.EquipmentSlot.ACCESSORY:
				return 2
	match item.item_type:
		ItemData.ItemType.MONSTER_CARD:
			return 3
		ItemData.ItemType.CLASS_EMBLEM, ItemData.ItemType.SKILL_BOOK:
			return 4
		ItemData.ItemType.CONSUMABLE:
			return 5
		ItemData.ItemType.MATERIAL:
			return 6
		ItemData.ItemType.QUEST_ITEM:
			return 7
		_:
			return 8


func _compare_sort_entries(a: Dictionary, b: Dictionary) -> bool:
	var item_a: ItemData = a["item"] as ItemData
	var item_b: ItemData = b["item"] as ItemData
	var rank_a: int = _get_sort_category_rank(item_a)
	var rank_b: int = _get_sort_category_rank(item_b)
	if rank_a != rank_b:
		return rank_a < rank_b
	var rar_a: int = int(item_a.rarity)
	var rar_b: int = int(item_b.rarity)
	if rar_a != rar_b:
		return rar_a > rar_b
	var name_a: String = item_a.item_name.to_lower()
	var name_b: String = item_b.item_name.to_lower()
	if name_a != name_b:
		return name_a < name_b
	return int(a["qty"]) > int(b["qty"])


func get_slot_count() -> int:
	return _slots.size()


## Safe slot reading API: returns an isolated copy of InventorySlot with a duplicated ItemData resource.
## Modifying the returned object or its item_data does NOT mutate internal inventory state.
func get_slot(index: int) -> InventorySlot:
	if not is_valid_slot(index):
		return null
	var internal := _slots[index]
	var copy := InventorySlot.new()
	copy.item_data = internal.item_data.duplicate(true) if internal.item_data else null
	copy.quantity = internal.quantity
	return copy


## Returns a read-only Dictionary containing slot state and a duplicated ItemData resource.
func get_slot_data(index: int) -> Dictionary:
	if not is_valid_slot(index):
		return {}
	var slot := _slots[index]
	return {
		"slot_index": index,
		"is_empty": slot.is_empty(),
		"quantity": slot.quantity,
		"item_data": slot.item_data.duplicate(true) if slot.item_data else null,
		"is_favorite": is_slot_favorite(index)
	}


func is_valid_slot(index: int) -> bool:
	return index >= 0 and index < _slots.size()


## Centralized validator for inventory items and slot states.
## Enforces invariants: valid ItemData, non-empty item_id, positive max_stack,
## positive quantity <= max_stack, quantity == 1 for non-stackable, and (null, 0) for empty slots.
func validate_item_state(item_data: ItemData, quantity: int) -> bool:
	if item_data == null:
		return quantity == 0
	if quantity <= 0:
		return false
	if item_data.item_id == &"" or item_data.item_id == "":
		return false
	if item_data.max_stack <= 0:
		return false
	if quantity > item_data.max_stack:
		return false
	if (not item_data.is_stackable or item_data.max_stack == 1) and quantity != 1:
		return false
	return true


## Validates an item entry for batch/reward operations (allows quantity > max_stack for stackable items).
func validate_batch_item_entry(item_data: ItemData, quantity: int) -> bool:
	if item_data == null or quantity <= 0:
		return false
	if item_data.item_id == &"" or String(item_data.item_id) == "":
		return false
	if item_data.max_stack <= 0:
		return false
	if not item_data.is_stackable and item_data.max_stack != 1:
		return false
	return true


## Checks whether an entire batch of item entries ([ { "item": ItemData, "quantity": int } ])
## is valid and fits concurrently in the inventory without partial overflow.
func can_add_items_batch(entries: Array[Dictionary]) -> bool:
	if entries.is_empty():
		return true

	var existing_stack_space: Dictionary = {}
	for slot in _slots:
		if not slot.is_empty() and slot.item_data.is_stackable:
			var i_id: StringName = slot.item_data.item_id
			var space: int = maxi(0, slot.item_data.max_stack - slot.quantity)
			existing_stack_space[i_id] = int(existing_stack_space.get(i_id, 0)) + space

	var needed_empty_slots: int = 0
	for entry in entries:
		if not (entry is Dictionary):
			return false
		var item: ItemData = entry.get("item", null) as ItemData
		var qty_val: Variant = entry.get("quantity", 0)
		if not (qty_val is int):
			return false
		var qty: int = int(qty_val)
		if not validate_batch_item_entry(item, qty):
			return false

		var remaining_qty: int = qty
		if item.is_stackable:
			var available_in_stacks: int = int(existing_stack_space.get(item.item_id, 0))
			var used_stack: int = mini(remaining_qty, available_in_stacks)
			remaining_qty -= used_stack
			existing_stack_space[item.item_id] = available_in_stacks - used_stack

		while remaining_qty > 0:
			needed_empty_slots += 1
			var slot_cap: int = item.max_stack if item.is_stackable else 1
			var placed: int = mini(remaining_qty, slot_cap)
			remaining_qty -= placed
			if item.is_stackable and placed < slot_cap:
				existing_stack_space[item.item_id] = int(existing_stack_space.get(item.item_id, 0)) + (slot_cap - placed)

	return get_free_slot_count() >= needed_empty_slots


## Atomically adds a batch of item entries. Validates all items and concurrent slot capacity first,
## checks the return value of each add_item() call, and rolls back all slot changes if any entry fails.
func add_items_atomic(entries: Array[Dictionary]) -> bool:
	if entries.is_empty():
		return true
	if not can_add_items_batch(entries):
		return false

	# Capture full slot state snapshot for guaranteed rollback
	var backup_slots: Array[Dictionary] = []
	backup_slots.resize(_slots.size())
	for i in range(_slots.size()):
		backup_slots[i] = {
			"item_data": _slots[i].item_data,
			"quantity": _slots[i].quantity
		}

	_suppress_batch_events = true
	var added_records: Array[Dictionary] = []

	for entry in entries:
		var item: ItemData = entry.get("item", null) as ItemData
		var qty: int = int(entry.get("quantity", 0))
		var added: int = add_item(item, qty)
		if added != qty:
			# Rollback all modified slots to pre-transaction snapshot
			_suppress_batch_events = false
			for i in range(_slots.size()):
				var snap: Dictionary = backup_slots[i]
				var snap_item: ItemData = snap["item_data"] as ItemData
				var snap_qty: int = int(snap["quantity"])
				var slot := _slots[i]
				if slot.item_data != snap_item or slot.quantity != snap_qty:
					if snap_item == null or snap_qty <= 0:
						slot.clear()
					else:
						slot.item_data = snap_item
						slot.quantity = snap_qty
					slot_updated.emit(i)
			inventory_changed.emit()
			var event_bus := _get_event_bus()
			if event_bus and event_bus.has_signal("inventory_updated"):
				event_bus.inventory_updated.emit()
			return false
		added_records.append({"item_id": item.item_id, "quantity": added})

	_suppress_batch_events = false
	inventory_changed.emit()
	var event_bus := _get_event_bus()
	if event_bus:
		if event_bus.has_signal("inventory_updated"):
			event_bus.inventory_updated.emit()
		if event_bus.has_signal("item_collected"):
			for rec in added_records:
				event_bus.item_collected.emit(rec["item_id"], rec["quantity"])

	return true


func is_full() -> bool:
	return get_free_slot_count() == 0


func get_free_slot_count() -> int:
	var count: int = 0
	for slot in _slots:
		if slot.is_empty():
			count += 1
	return count


func get_available_space_for(item_data: ItemData) -> int:
	if item_data == null:
		return 0

	var total_space: int = 0
	for slot in _slots:
		if slot.is_empty():
			total_space += item_data.max_stack
		elif item_data.is_stackable and slot.item_data.item_id == item_data.item_id:
			total_space += maxi(0, item_data.max_stack - slot.quantity)

	return total_space


func can_fit_item(item_data: ItemData, quantity: int = 1) -> bool:
	if item_data == null or quantity <= 0:
		return false
	return get_available_space_for(item_data) >= quantity


## Adds an item to inventory, filling existing stacks first, then empty slots.
## Handles partial insertion if available capacity is less than requested quantity.
## Returns the actual quantity successfully added (0 <= return <= quantity).
func add_item(item_data: ItemData, quantity: int = 1) -> int:
	if item_data == null or quantity <= 0:
		return 0
	if item_data.item_id == &"" or item_data.item_id == "" or item_data.max_stack <= 0:
		return 0
	if not item_data.is_stackable and item_data.max_stack != 1:
		return 0

	var remaining := quantity
	var added_total := 0

	# Step 1: If stackable, try to top up existing stacks of the same item
	if item_data.is_stackable:
		for i in range(_slots.size()):
			var slot := _slots[i]
			if not slot.is_empty() and slot.item_data.item_id == item_data.item_id:
				var space := slot.get_remaining_space()
				if space > 0:
					var to_add := mini(remaining, space)
					slot.quantity += to_add
					remaining -= to_add
					added_total += to_add
					slot_updated.emit(i)
					item_added.emit(item_data, to_add, i)
					if remaining <= 0:
						break

	# Step 2: Use empty slots for remaining quantity
	if remaining > 0:
		for i in range(_slots.size()):
			var slot := _slots[i]
			if slot.is_empty():
				var to_add := mini(remaining, item_data.max_stack)
				slot.item_data = item_data
				slot.quantity = to_add
				remaining -= to_add
				added_total += to_add
				slot_updated.emit(i)
				item_added.emit(item_data, to_add, i)
				if remaining <= 0:
					break

	if added_total > 0 and not _suppress_batch_events:
		inventory_changed.emit()
		var event_bus := _get_event_bus()
		if event_bus and event_bus.has_signal("inventory_updated"):
			event_bus.inventory_updated.emit()
		if event_bus and event_bus.has_signal("item_collected"):
			event_bus.item_collected.emit(item_data.item_id, added_total)

	return added_total


## Removes an amount of an item by item_id across all matching slots.
## Returns true if the full quantity was successfully removed, false otherwise (atomic).
func remove_item(item_id: StringName, quantity: int = 1) -> bool:
	if item_id == &"" or quantity <= 0 or not has_item(item_id, quantity):
		return false

	var remaining := quantity
	for i in range(_slots.size()):
		var slot := _slots[i]
		if not slot.is_empty() and slot.item_data.item_id == item_id:
			var removed := mini(remaining, slot.quantity)
			var item_ref := slot.item_data
			slot.quantity -= removed
			remaining -= removed
			if slot.quantity <= 0:
				slot.clear()
				_favorite_slots.erase(i)
			slot_updated.emit(i)
			item_removed.emit(item_ref, removed, i)
			if remaining <= 0:
				break

	inventory_changed.emit()
	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("inventory_updated"):
		event_bus.inventory_updated.emit()

	return true


## Removes a quantity from a specific slot.
func remove_item_from_slot(slot_index: int, quantity: int = 1) -> bool:
	if not is_valid_slot(slot_index) or quantity <= 0:
		return false

	var slot := _slots[slot_index]
	if slot.is_empty() or slot.quantity < quantity:
		return false

	var item_ref := slot.item_data
	slot.quantity -= quantity
	if slot.quantity <= 0:
		slot.clear()
		_favorite_slots.erase(slot_index)

	slot_updated.emit(slot_index)
	item_removed.emit(item_ref, quantity, slot_index)
	inventory_changed.emit()

	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("inventory_updated"):
		event_bus.inventory_updated.emit()

	return true


func _get_event_bus() -> Node:
	if is_inside_tree():
		return get_node_or_null("/root/EventBus")
	return null


func has_item(item_id: StringName, min_quantity: int = 1) -> bool:
	return get_item_count(item_id) >= min_quantity


func get_item_count(item_id: StringName) -> int:
	var total: int = 0
	for slot in _slots:
		if not slot.is_empty() and slot.item_data.item_id == item_id:
			total += slot.quantity
	return total


## Moves items from from_slot to to_slot.
## Merges stackable items; swaps slots if targets are different.
func move_item(from_slot: int, to_slot: int) -> bool:
	if not is_valid_slot(from_slot) or not is_valid_slot(to_slot) or from_slot == to_slot:
		return false

	var src := _slots[from_slot]
	var dst := _slots[to_slot]

	if src.is_empty():
		return false

	# Case 1: Target slot is empty -> clean move
	if dst.is_empty():
		var src_fav: bool = bool(_favorite_slots.get(from_slot, false))
		dst.item_data = src.item_data
		dst.quantity = src.quantity
		src.clear()
		_favorite_slots.erase(from_slot)
		if src_fav:
			_favorite_slots[to_slot] = true
		slot_updated.emit(from_slot)
		slot_updated.emit(to_slot)
		inventory_changed.emit()
		return true

	# Case 2: Target has same item and is stackable -> merge stack
	if src.item_data.is_stackable and dst.item_data.item_id == src.item_data.item_id:
		var space := dst.get_remaining_space()
		if space > 0:
			var src_fav_m: bool = bool(_favorite_slots.get(from_slot, false))
			var to_transfer := mini(src.quantity, space)
			dst.quantity += to_transfer
			src.quantity -= to_transfer
			if src_fav_m:
				_favorite_slots[to_slot] = true
			if src.quantity <= 0:
				src.clear()
				_favorite_slots.erase(from_slot)
			slot_updated.emit(from_slot)
			slot_updated.emit(to_slot)
			inventory_changed.emit()
			return true

	# Case 3: Target has different item or is non-stackable/full -> swap
	return swap_items(from_slot, to_slot)


## Atomically swaps two inventory slots without data duplication or loss.
func swap_items(slot_a: int, slot_b: int) -> bool:
	if not is_valid_slot(slot_a) or not is_valid_slot(slot_b) or slot_a == slot_b:
		return false

	var a := _slots[slot_a]
	var b := _slots[slot_b]

	var temp_item := a.item_data
	var temp_qty := a.quantity

	a.item_data = b.item_data
	a.quantity = b.quantity

	b.item_data = temp_item
	b.quantity = temp_qty

	var fav_a: bool = bool(_favorite_slots.get(slot_a, false))
	var fav_b: bool = bool(_favorite_slots.get(slot_b, false))
	if fav_b and not a.is_empty():
		_favorite_slots[slot_a] = true
	else:
		_favorite_slots.erase(slot_a)
	if fav_a and not b.is_empty():
		_favorite_slots[slot_b] = true
	else:
		_favorite_slots.erase(slot_b)

	slot_updated.emit(slot_a)
	slot_updated.emit(slot_b)
	inventory_changed.emit()
	return true


## Returns an immutable deep-copy snapshot of inventory slots.
## Each ItemData resource is duplicated to prevent external mutations.
func get_inventory_snapshot() -> Array[Dictionary]:
	var snapshot: Array[Dictionary] = []
	for i in range(_slots.size()):
		var slot := _slots[i]
		snapshot.append({
			"slot_index": i,
			"is_empty": slot.is_empty(),
			"item_data": slot.item_data.duplicate(true) if slot.item_data else null,
			"quantity": slot.quantity
		})
	return snapshot


## Atomically replaces the item in slot_index with new_item and returns the previous internal ItemData.
## Official mutation API for external managers like EquipmentManager.
## Validates new item state before modifying; on failure returns null without modifying the slot.
func replace_slot_item(slot_index: int, new_item: ItemData, new_quantity: int = -1) -> ItemData:
	if not is_valid_slot(slot_index):
		return null

	var target_quantity := new_quantity
	if target_quantity == -1:
		target_quantity = 0 if new_item == null else 1

	if not validate_item_state(new_item, target_quantity):
		return null

	var slot := _slots[slot_index]
	var old_item := slot.item_data
	if new_item != null:
		slot.item_data = new_item
		slot.quantity = target_quantity
	else:
		slot.clear()
		_favorite_slots.erase(slot_index)

	slot_updated.emit(slot_index)
	inventory_changed.emit()
	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("inventory_updated"):
		event_bus.inventory_updated.emit()
	return old_item


## Atomically sets a slot's contents after validating state invariants.
func set_slot(slot_index: int, item_data: ItemData, quantity: int = -1) -> bool:
	if not is_valid_slot(slot_index):
		return false

	var target_quantity := quantity
	if target_quantity == -1:
		target_quantity = 0 if item_data == null else 1

	if not validate_item_state(item_data, target_quantity):
		return false

	var slot := _slots[slot_index]
	if item_data != null:
		slot.item_data = item_data
		slot.quantity = target_quantity
	else:
		slot.clear()
		_favorite_slots.erase(slot_index)

	slot_updated.emit(slot_index)
	inventory_changed.emit()
	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("inventory_updated"):
		event_bus.inventory_updated.emit()
	return true


## Atomically clears a specific slot.
func clear_slot(slot_index: int) -> bool:
	if not is_valid_slot(slot_index):
		return false
	return set_slot(slot_index, null, 0)


func clear_inventory() -> void:
	_favorite_slots.clear()
	for i in range(_slots.size()):
		_slots[i].clear()
		slot_updated.emit(i)
	inventory_changed.emit()


func export_save_data() -> Dictionary:
	var saved_slots: Array[Dictionary] = []
	var fav_indices: Array[int] = []
	for i in range(_slots.size()):
		var slot := _slots[i]
		if not slot.is_empty() and slot.item_data != null:
			saved_slots.append({
				"slot_index": i,
				"item_id": String(slot.item_data.item_id),
				"quantity": slot.quantity
			})
			if bool(_favorite_slots.get(i, false)):
				fav_indices.append(i)
	return {
		"slot_capacity": slot_capacity,
		"slots": saved_slots,
		"favorite_slots": fav_indices
	}


func import_save_data(data: Dictionary, item_resolver: Callable) -> void:
	var raw_cap: int = int(data.get("slot_capacity", DEFAULT_SLOT_CAPACITY))
	# Auto-migrate legacy 20-slot player saves to 40 slots while preserving expanded capacities (40..60)
	if raw_cap == 20:
		raw_cap = DEFAULT_SLOT_CAPACITY
	var target_cap: int = clampi(raw_cap, 1, MAX_SLOT_CAPACITY)
	if target_cap != slot_capacity or _slots.size() != target_cap:
		slot_capacity = target_cap
		initialize_slots()
	else:
		_favorite_slots.clear()
		for i in range(_slots.size()):
			_slots[i].clear()

	var raw_slots: Variant = data.get("slots", [])
	if raw_slots is Array and item_resolver.is_valid():
		for entry in raw_slots:
			if not (entry is Dictionary):
				continue
			var idx: int = int(entry.get("slot_index", -1))
			var item_id := StringName(str(entry.get("item_id", "")))
			var qty: int = int(entry.get("quantity", 0))
			if not is_valid_slot(idx) or item_id == &"" or qty <= 0:
				continue
			var resolved: ItemData = item_resolver.call(item_id) as ItemData
			if resolved and validate_item_state(resolved, qty):
				_slots[idx].item_data = resolved
				_slots[idx].quantity = qty

	var raw_favs: Variant = data.get("favorite_slots", [])
	if raw_favs is Array:
		for f_val in raw_favs:
			var f_idx: int = int(f_val)
			if is_valid_slot(f_idx) and not _slots[f_idx].is_empty():
				_favorite_slots[f_idx] = true

	for i in range(_slots.size()):
		slot_updated.emit(i)
	inventory_changed.emit()
	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("inventory_updated"):
		event_bus.inventory_updated.emit()
