class_name InventoryManager
extends Node
## Single authoritative source of truth for all RHU pharmacy inventory, SKUs, stock balances,
## reservations, deductions, batch expirations, locations, alerts, economy signals, and offline persistence.

signal inventory_changed(item_id: String)
signal inventory_value_changed(total_value_php: int)
signal inventory_purchase_requested(po_id: String, amount_php: int)
signal inventory_purchase_completed(po_id: String, amount_php: int)
signal pharmacy_order_fulfilled(order_id: String, total_value_php: int)
signal pharmacy_stock_written_off(item_id: String, qty: int, reason: String)
signal pharmacy_notice(message: String)

const SAVE_DIR: String = "user://medical_center_data/"

var tx_mgr: InventoryTransactionManager
var batch_mgr: StockBatchManager
var location_mgr: StockLocationManager
var alert_mgr: StockAlertManager

var _items: Dictionary = {} # item_id (= sku) -> InventoryItemData
var next_sku_number: int = 1
var negative_stock_errors: int = 0
var duplicate_id_warnings: int = 0
var reservation_errors: int = 0
var save_errors: int = 0


func _ready() -> void:
	tx_mgr = InventoryTransactionManager.new()
	tx_mgr.name = "InventoryTransactionManager"
	add_child(tx_mgr)

	batch_mgr = StockBatchManager.new()
	batch_mgr.name = "StockBatchManager"
	add_child(batch_mgr)

	location_mgr = StockLocationManager.new()
	location_mgr.name = "StockLocationManager"
	add_child(location_mgr)

	alert_mgr = StockAlertManager.new()
	alert_mgr.name = "StockAlertManager"
	add_child(alert_mgr)

	if has_node("/root/TimeManager"):
		TimeManager.day_changed.connect(_on_day_changed)


func initialize_starter_catalog(seed_initial_stock: bool = true) -> void:
	for raw in PharmacyCatalogDefaults.get_starter_items():
		var sku := str(raw["sku"])
		if _items.has(sku):
			continue
		var res := register_item({
			"sku": sku,
			"display_name": raw["display_name"],
			"brand_label": raw["brand_label"],
			"category": raw["category"],
			"description": raw["description"],
			"unit_type": raw["unit_type"],
			"package_size": raw["package_size"],
			"min_stock_level": raw["min_stock"],
			"preferred_stock_level": raw["preferred"],
			"max_stock_level": raw["max"],
			"reorder_quantity": raw["reorder"],
			"purchase_cost_php": raw["cost"],
			"selling_value_php": raw["value"],
			"default_location_id": raw["location"],
			"storage_class": raw["storage"],
			"expiration_tracking_enabled": raw["exp_enabled"],
			"default_shelf_life_days": raw["shelf_life"],
		})
		if res["ok"] and seed_initial_stock:
			var init_q := int(raw["initial_stock"])
			var cur_day := TimeManager.current_day if has_node("/root/TimeManager") else 1
			var exp_day := (cur_day + int(raw["shelf_life"])) if bool(raw["exp_enabled"]) else 0
			add_stock(sku, init_q, str(raw["location"]), exp_day, InventoryTransactionData.TransactionType.STOCK_INITIALIZED, "", "SYSTEM", "Initial RHU starter stock")


func register_item(spec: Dictionary) -> Dictionary:
	var sku := str(spec.get("sku", ""))
	if sku.is_empty():
		sku = "PHR-%06d" % next_sku_number
		next_sku_number += 1
	else:
		# Keep monotonic sequence ahead of any supplied PHR-###### SKU
		if sku.begins_with("PHR-"):
			var num := int(sku.substr(4))
			if num >= next_sku_number:
				next_sku_number = num + 1
	if _items.has(sku):
		duplicate_id_warnings += 1
		return {"ok": false, "error": "Duplicate SKU: %s" % sku}

	var dname := str(spec.get("display_name", "")).strip_edges()
	if dname.is_empty():
		return {"ok": false, "error": "Display name cannot be blank."}

	var it := InventoryItemData.from_dict(spec)
	it.item_id = sku
	it.sku = sku
	it.total_stock = 0
	it.reserved_stock = 0
	_items[sku] = it
	alert_mgr.evaluate_item(it)
	inventory_changed.emit(sku)
	return {"ok": true, "error": "", "item": it}


func get_item(item_id: String) -> InventoryItemData:
	return _items.get(item_id, null) as InventoryItemData


func get_all_items() -> Array[InventoryItemData]:
	var out: Array[InventoryItemData] = []
	var keys := _items.keys()
	keys.sort()
	for k in keys:
		out.append(_items[k] as InventoryItemData)
	return out


func add_stock(
	item_id: String,
	qty: int,
	location_id: String = "",
	expiration_day: int = -1,
	tx_type: InventoryTransactionData.TransactionType = InventoryTransactionData.TransactionType.DELIVERY_RECEIVED,
	ref_id: String = "",
	actor: String = "PLAYER",
	reason: String = "Stock received",
	explicit_batch_id: String = ""
) -> Dictionary:
	var item := get_item(item_id)
	if item == null:
		return {"ok": false, "error": "Item not found: %s" % item_id}
	if qty <= 0:
		negative_stock_errors += 1
		return {"ok": false, "error": "Stock addition quantity must be positive."}

	var loc := location_id if not location_id.is_empty() else item.default_location_id
	var cap := location_mgr.can_accept_stock(loc, qty)
	if not cap["ok"]:
		return cap

	var exp := expiration_day
	if exp < 0:
		var cur_day := TimeManager.current_day if has_node("/root/TimeManager") else 1
		exp = (cur_day + item.default_shelf_life_days) if item.expiration_tracking_enabled else 0

	var prev := item.total_stock
	var bres := batch_mgr.create_batch(item_id, qty, loc, exp, ref_id, explicit_batch_id)
	if not bres["ok"]:
		return bres
	var batch: InventoryBatchData = bres["batch"]

	_recalculate_item_balance(item_id)
	tx_mgr.record(item_id, tx_type, qty, prev, item.total_stock, batch.batch_id, ref_id, actor, reason)
	location_mgr.recalculate_occupancy(batch_mgr.get_all_batches())
	alert_mgr.evaluate_item(item)
	inventory_changed.emit(item_id)
	inventory_value_changed.emit(get_total_inventory_value_php())
	return {"ok": true, "error": "", "batch": batch, "new_total": item.total_stock}


func reserve_stock(item_id: String, qty: int, ref_id: String = "", actor: String = "SYSTEM") -> Dictionary:
	var item := get_item(item_id)
	if item == null:
		reservation_errors += 1
		return {"ok": false, "error": "Item not found: %s" % item_id}
	if qty <= 0:
		reservation_errors += 1
		return {"ok": false, "error": "Reservation quantity must be positive."}
	if item.get_available_stock() < qty:
		reservation_errors += 1
		return {"ok": false, "error": "Insufficient available stock for %s (need %d, available %d)." % [item.display_name, qty, item.get_available_stock()]}

	var prev_avail := item.get_available_stock()
	var r := batch_mgr.reserve_fefo(item_id, qty)
	if not r["ok"]:
		reservation_errors += 1
		return r

	_recalculate_item_balance(item_id)
	tx_mgr.record(item_id, InventoryTransactionData.TransactionType.STOCK_RESERVED, -qty, prev_avail, item.get_available_stock(), "", ref_id, actor, "Reserved for order %s" % ref_id)
	alert_mgr.evaluate_item(item)
	inventory_changed.emit(item_id)
	return {"ok": true, "error": "", "allocations": r["allocations"]}


func release_reserved_stock(item_id: String, allocations: Array, ref_id: String = "", actor: String = "SYSTEM") -> Dictionary:
	var item := get_item(item_id)
	if item == null:
		return {"ok": false, "error": "Item not found: %s" % item_id}
	var prev_avail := item.get_available_stock()
	var released := batch_mgr.release_allocations(allocations)
	_recalculate_item_balance(item_id)
	if released > 0:
		tx_mgr.record(item_id, InventoryTransactionData.TransactionType.STOCK_RELEASED, released, prev_avail, item.get_available_stock(), "", ref_id, actor, "Released reservation for %s" % ref_id)
		alert_mgr.evaluate_item(item)
		inventory_changed.emit(item_id)
	return {"ok": true, "released": released}


func deduct_reserved_stock(item_id: String, allocations: Array, ref_id: String = "", actor: String = "SYSTEM") -> Dictionary:
	var item := get_item(item_id)
	if item == null:
		return {"ok": false, "error": "Item not found: %s" % item_id}
	var prev := item.total_stock
	var deducted := batch_mgr.deduct_allocations(allocations)
	_recalculate_item_balance(item_id)
	if deducted > 0:
		tx_mgr.record(item_id, InventoryTransactionData.TransactionType.ORDER_FULFILLED, -deducted, prev, item.total_stock, "", ref_id, actor, "Fulfilled service order %s" % ref_id)
		location_mgr.recalculate_occupancy(batch_mgr.get_all_batches())
		alert_mgr.evaluate_item(item)
		inventory_changed.emit(item_id)
		inventory_value_changed.emit(get_total_inventory_value_php())
	return {"ok": true, "deducted": deducted}


func adjust_stock_down(item_id: String, qty: int, tx_type: InventoryTransactionData.TransactionType, reason: String = "Adjustment", actor: String = "PLAYER") -> Dictionary:
	var item := get_item(item_id)
	if item == null:
		return {"ok": false, "error": "Item not found."}
	if qty <= 0 or qty > item.get_available_stock():
		negative_stock_errors += 1
		return {"ok": false, "error": "Invalid deduction quantity (cannot make stock negative)."}
	var res := batch_mgr.reserve_fefo(item_id, qty)
	if not res["ok"]:
		negative_stock_errors += 1
		return res
	var prev := item.total_stock
	var deducted := batch_mgr.deduct_allocations(res["allocations"])
	_recalculate_item_balance(item_id)
	tx_mgr.record(item_id, tx_type, -deducted, prev, item.total_stock, "", "", actor, reason)
	location_mgr.recalculate_occupancy(batch_mgr.get_all_batches())
	alert_mgr.evaluate_item(item)
	if tx_type == InventoryTransactionData.TransactionType.STOCK_DAMAGED or tx_type == InventoryTransactionData.TransactionType.STOCK_EXPIRED:
		pharmacy_stock_written_off.emit(item_id, deducted, reason)
	inventory_changed.emit(item_id)
	inventory_value_changed.emit(get_total_inventory_value_php())
	return {"ok": true, "deducted": deducted, "new_total": item.total_stock}


func run_expiration_check(day_override: int = -1) -> Array[Dictionary]:
	var day := day_override if day_override > 0 else (TimeManager.current_day if has_node("/root/TimeManager") else 1)
	var events := batch_mgr.check_expirations(day)
	for ev in events:
		var item_id := str(ev["item_id"])
		var lost := int(ev["quantity"])
		var batch: InventoryBatchData = ev["batch"]
		var item := get_item(item_id)
		if item != null:
			var prev := item.total_stock
			_recalculate_item_balance(item_id)
			tx_mgr.record(item_id, InventoryTransactionData.TransactionType.STOCK_EXPIRED, -lost, prev, item.total_stock, batch.batch_id, "", "SYSTEM", "Expired on Day %d" % day)
			alert_mgr.raise_expiration_alert(batch, item.display_name, lost)
			alert_mgr.evaluate_item(item)
			pharmacy_stock_written_off.emit(item_id, lost, "Expired batch %s" % batch.batch_id)
			pharmacy_notice.emit("Batch %s (%s) expired (%d units)." % [batch.batch_id, item.display_name, lost])
			inventory_changed.emit(item_id)
	if not events.is_empty():
		location_mgr.recalculate_occupancy(batch_mgr.get_all_batches())
		inventory_value_changed.emit(get_total_inventory_value_php())
	return events


func _on_day_changed(new_day: int) -> void:
	run_expiration_check(new_day)


func _recalculate_item_balance(item_id: String) -> void:
	var item := get_item(item_id)
	if item == null:
		return
	item.total_stock = batch_mgr.get_valid_total_for_item(item_id)
	item.reserved_stock = mini(item.total_stock, batch_mgr.get_reserved_total_for_item(item_id))


func recalculate_all_balances() -> void:
	for k in _items:
		_recalculate_item_balance(k)
		alert_mgr.evaluate_item(_items[k] as InventoryItemData)
	location_mgr.recalculate_occupancy(batch_mgr.get_all_batches())


func get_total_available_units() -> int:
	var total := 0
	for it in _items.values():
		total += (it as InventoryItemData).get_available_stock()
	return total


func get_total_reserved_units() -> int:
	var total := 0
	for it in _items.values():
		total += (it as InventoryItemData).reserved_stock
	return total


func get_total_inventory_value_php() -> int:
	var total := 0
	for it in _items.values():
		var item := it as InventoryItemData
		total += item.total_stock * item.purchase_cost_php
	return total


func get_low_stock_items() -> Array[InventoryItemData]:
	var out: Array[InventoryItemData] = []
	for it in get_all_items():
		if it.get_available_stock() > 0 and it.get_available_stock() < it.min_stock_level:
			out.append(it)
	return out


func get_out_of_stock_items() -> Array[InventoryItemData]:
	var out: Array[InventoryItemData] = []
	for it in get_all_items():
		if it.get_available_stock() <= 0:
			out.append(it)
	return out


func clear_all() -> void:
	_items.clear()
	next_sku_number = 1
	negative_stock_errors = 0
	duplicate_id_warnings = 0
	reservation_errors = 0
	tx_mgr.clear_all()
	batch_mgr.clear_all()
	alert_mgr.clear_all()
	location_mgr.register_default_locations()


func save_inventory_files() -> bool:
	var ok := true
	var items_arr: Array = []
	for it in get_all_items():
		items_arr.append(it.to_dict())
	ok = _write_json("inventory_items.json", {"schema_version": 1, "next_sku_number": next_sku_number, "items": items_arr}) and ok
	ok = _write_json("inventory_batches.json", batch_mgr.serialize()) and ok
	ok = _write_json("inventory_transactions.json", tx_mgr.serialize()) and ok
	ok = _write_json("stock_locations.json", location_mgr.serialize()) and ok
	ok = _write_json("stock_alerts.json", alert_mgr.serialize()) and ok
	return ok


func load_inventory_files() -> bool:
	var d_items := _read_json("inventory_items.json")
	if d_items.is_empty():
		return false
	clear_all()
	next_sku_number = maxi(1, int(d_items.get("next_sku_number", 1)))
	var arr: Variant = d_items.get("items", [])
	if typeof(arr) == TYPE_ARRAY:
		for raw in arr:
			if typeof(raw) == TYPE_DICTIONARY:
				var it := InventoryItemData.from_dict(raw as Dictionary)
				if not it.sku.is_empty():
					_items[it.sku] = it
	location_mgr.deserialize(_read_json("stock_locations.json"))
	batch_mgr.deserialize(_read_json("inventory_batches.json"))
	tx_mgr.deserialize(_read_json("inventory_transactions.json"))
	alert_mgr.deserialize(_read_json("stock_alerts.json"))
	recalculate_all_balances()
	return true


func _write_json(filename: String, payload: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))
	var path := SAVE_DIR + filename
	var tmp := path + ".tmp"
	var bak := path + ".bak"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		save_errors += 1
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	var abs_path := ProjectSettings.globalize_path(path)
	var abs_tmp := ProjectSettings.globalize_path(tmp)
	var abs_bak := ProjectSettings.globalize_path(bak)
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(abs_path, abs_bak)
	var err := DirAccess.rename_absolute(abs_tmp, abs_path)
	if err != OK:
		save_errors += 1
		return false
	return true


func _read_json(filename: String) -> Dictionary:
	var path := SAVE_DIR + filename
	if not FileAccess.file_exists(path):
		return {}
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		save_errors += 1
		return {}
	return parsed as Dictionary
