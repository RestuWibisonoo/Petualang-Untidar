class_name InventoryManager
extends Node

## InventoryManager.gd
## Central controller for player inventory management.
## Manages bounded slot capacity, item stacking, atomic slot operations, and signal events.

signal item_added(item_data: ItemData, quantity: int, slot_index: int)
signal item_removed(item_data: ItemData, quantity: int, slot_index: int)
signal inventory_changed
signal slot_updated(slot_index: int)

@export var slot_capacity: int = 20

var _slots: Array[InventorySlot] = []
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
	for i in range(slot_capacity):
		_slots.append(InventorySlot.new())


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
		"item_data": slot.item_data.duplicate(true) if slot.item_data else null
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
		dst.item_data = src.item_data
		dst.quantity = src.quantity
		src.clear()
		slot_updated.emit(from_slot)
		slot_updated.emit(to_slot)
		inventory_changed.emit()
		return true

	# Case 2: Target has same item and is stackable -> merge stack
	if src.item_data.is_stackable and dst.item_data.item_id == src.item_data.item_id:
		var space := dst.get_remaining_space()
		if space > 0:
			var to_transfer := mini(src.quantity, space)
			dst.quantity += to_transfer
			src.quantity -= to_transfer
			if src.quantity <= 0:
				src.clear()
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
	for i in range(_slots.size()):
		_slots[i].clear()
		slot_updated.emit(i)
	inventory_changed.emit()


func export_save_data() -> Dictionary:
	var saved_slots: Array[Dictionary] = []
	for i in range(_slots.size()):
		var slot := _slots[i]
		if not slot.is_empty() and slot.item_data != null:
			saved_slots.append({
				"slot_index": i,
				"item_id": String(slot.item_data.item_id),
				"quantity": slot.quantity
			})
	return {
		"slot_capacity": slot_capacity,
		"slots": saved_slots
	}


func import_save_data(data: Dictionary, item_resolver: Callable) -> void:
	var target_cap: int = maxi(1, int(data.get("slot_capacity", slot_capacity)))
	if target_cap != slot_capacity or _slots.size() != target_cap:
		slot_capacity = target_cap
		initialize_slots()
	else:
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

	for i in range(_slots.size()):
		slot_updated.emit(i)
	inventory_changed.emit()
	var event_bus := _get_event_bus()
	if event_bus and event_bus.has_signal("inventory_updated"):
		event_bus.inventory_updated.emit()
