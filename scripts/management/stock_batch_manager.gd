class_name StockBatchManager
extends Node
## Manages batch-level inventory (BCH-000001+), FEFO earliest-expiration selection, and in-game expiration checks.

signal batch_created(batch: InventoryBatchData)
signal batch_expired(batch: InventoryBatchData, expired_qty: int)

var _batches: Dictionary = {} # batch_id -> InventoryBatchData
var next_batch_number: int = 1


func create_batch(
	item_id: String,
	qty: int,
	location_id: String,
	expiration_day: int = 0,
	po_id: String = "",
	explicit_batch_id: String = ""
) -> Dictionary:
	if item_id.is_empty() or qty <= 0:
		return {"ok": false, "error": "Invalid batch item or quantity."}
	var bid := explicit_batch_id
	if bid.is_empty():
		bid = "BCH-%06d" % next_batch_number
		next_batch_number += 1
	if _batches.has(bid):
		return {"ok": false, "error": "Duplicate batch ID: %s" % bid}

	var b := InventoryBatchData.new()
	b.batch_id = bid
	b.item_id = item_id
	b.received_quantity = qty
	b.remaining_quantity = qty
	b.reserved_quantity = 0
	b.purchase_order_id = po_id
	b.received_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	b.expiration_day = maxi(0, expiration_day)
	b.location_id = location_id
	b.status = InventoryBatchData.BatchStatus.AVAILABLE
	_batches[bid] = b
	batch_created.emit(b)
	return {"ok": true, "error": "", "batch": b}


func get_batch(batch_id: String) -> InventoryBatchData:
	return _batches.get(batch_id, null) as InventoryBatchData


func get_all_batches() -> Array[InventoryBatchData]:
	var out: Array[InventoryBatchData] = []
	var keys := _batches.keys()
	keys.sort()
	for k in keys:
		out.append(_batches[k] as InventoryBatchData)
	return out


func get_batches_for_item(item_id: String, usable_only: bool = false) -> Array[InventoryBatchData]:
	var out: Array[InventoryBatchData] = []
	for b in get_all_batches():
		if b.item_id != item_id:
			continue
		if usable_only and not b.is_usable():
			continue
		out.append(b)
	# FEFO: earliest expiration day first (0 = non-expiring goes last)
	out.sort_custom(func(a: InventoryBatchData, b_item: InventoryBatchData) -> bool:
		var ea := a.expiration_day if a.expiration_day > 0 else 999999
		var eb := b_item.expiration_day if b_item.expiration_day > 0 else 999999
		if ea != eb:
			return ea < eb
		return a.batch_id < b_item.batch_id
	)
	return out


func get_valid_total_for_item(item_id: String) -> int:
	var total := 0
	for b in get_batches_for_item(item_id, true):
		total += b.remaining_quantity
	return total


func get_reserved_total_for_item(item_id: String) -> int:
	var total := 0
	for b in get_batches_for_item(item_id, true):
		total += b.reserved_quantity
	return total


func reserve_fefo(item_id: String, qty: int) -> Dictionary:
	if qty <= 0:
		return {"ok": false, "error": "Quantity must be positive."}
	var eligible := get_batches_for_item(item_id, true)
	var total_avail := 0
	for b in eligible:
		total_avail += b.get_available_quantity()
	if total_avail < qty:
		return {"ok": false, "error": "Insufficient valid batch stock for %s (need %d, have %d)." % [item_id, qty, total_avail]}

	var need := qty
	var allocations: Array[Dictionary] = []
	for b in eligible:
		if need <= 0:
			break
		var avail := b.get_available_quantity()
		if avail <= 0:
			continue
		var take := mini(avail, need)
		b.reserved_quantity += take
		if b.get_available_quantity() == 0:
			b.status = InventoryBatchData.BatchStatus.RESERVED
		allocations.append({"batch_id": b.batch_id, "quantity": take})
		need -= take
	return {"ok": true, "error": "", "allocations": allocations}


func release_allocations(allocations: Array) -> int:
	var released := 0
	for raw in allocations:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var a: Dictionary = raw
		var b := get_batch(str(a.get("batch_id", "")))
		var q := maxi(0, int(a.get("quantity", 0)))
		if b != null and q > 0:
			var actual := mini(b.reserved_quantity, q)
			b.reserved_quantity -= actual
			if b.is_usable() and b.get_available_quantity() > 0:
				b.status = InventoryBatchData.BatchStatus.AVAILABLE
			released += actual
	return released


func deduct_allocations(allocations: Array) -> int:
	var deducted := 0
	for raw in allocations:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var a: Dictionary = raw
		var b := get_batch(str(a.get("batch_id", "")))
		var q := maxi(0, int(a.get("quantity", 0)))
		if b != null and q > 0 and b.is_usable():
			var actual := mini(b.remaining_quantity, q)
			b.remaining_quantity -= actual
			b.reserved_quantity = maxi(0, b.reserved_quantity - actual)
			if b.remaining_quantity <= 0:
				b.remaining_quantity = 0
				b.reserved_quantity = 0
				b.status = InventoryBatchData.BatchStatus.DEPLETED
			elif b.get_available_quantity() > 0:
				b.status = InventoryBatchData.BatchStatus.AVAILABLE
			deducted += actual
	return deducted


func check_expirations(current_day: int) -> Array[Dictionary]:
	var expired_events: Array[Dictionary] = []
	for b in get_all_batches():
		if not b.is_usable():
			continue
		if b.expiration_day > 0 and current_day >= b.expiration_day:
			var lost_qty := b.remaining_quantity
			b.reserved_quantity = 0
			b.status = InventoryBatchData.BatchStatus.EXPIRED
			expired_events.append({"batch": b, "item_id": b.item_id, "quantity": lost_qty})
			batch_expired.emit(b, lost_qty)
	return expired_events


func mark_batch_damaged(batch_id: String, damaged_qty: int = -1) -> Dictionary:
	var b := get_batch(batch_id)
	if b == null or not b.is_usable():
		return {"ok": false, "error": "Batch not usable."}
	var loss := b.remaining_quantity if damaged_qty <= 0 else mini(b.remaining_quantity, damaged_qty)
	b.remaining_quantity -= loss
	b.reserved_quantity = mini(b.reserved_quantity, b.remaining_quantity)
	if b.remaining_quantity <= 0:
		b.status = InventoryBatchData.BatchStatus.DAMAGED
	return {"ok": true, "error": "", "quantity": loss, "batch": b}


func get_expired_batch_count() -> int:
	var c := 0
	for b in _batches.values():
		if (b as InventoryBatchData).status == InventoryBatchData.BatchStatus.EXPIRED:
			c += 1
	return c


func clear_all() -> void:
	_batches.clear()
	next_batch_number = 1


func serialize() -> Dictionary:
	var arr: Array = []
	for b in get_all_batches():
		arr.append(b.to_dict())
	return {"schema_version": 1, "next_batch_number": next_batch_number, "batches": arr}


func deserialize(d: Dictionary) -> void:
	clear_all()
	next_batch_number = maxi(1, int(d.get("next_batch_number", 1)))
	var arr: Variant = d.get("batches", [])
	if typeof(arr) == TYPE_ARRAY:
		for raw in arr:
			if typeof(raw) == TYPE_DICTIONARY:
				var b := InventoryBatchData.from_dict(raw as Dictionary)
				if not b.batch_id.is_empty():
					_batches[b.batch_id] = b
