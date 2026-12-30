class_name PurchaseOrderManager
extends Node
## Manages supplier purchase orders (PO-000001+) with validated state transitions and budget integration.

signal purchase_order_created(po: PurchaseOrderData)
signal purchase_order_status_changed(po: PurchaseOrderData, old_status: int, new_status: int)

var _orders: Dictionary = {} # po_id -> PurchaseOrderData
var next_po_number: int = 1
var _inv_mgr: InventoryManager = null
var _sup_mgr: SupplierManager = null


func bind_managers(inv_mgr: InventoryManager, sup_mgr: SupplierManager) -> void:
	_inv_mgr = inv_mgr
	_sup_mgr = sup_mgr


func create_purchase_order(supplier_id: String, requested_lines: Array[Dictionary], auto_confirm: bool = true) -> Dictionary:
	if _inv_mgr == null or _sup_mgr == null:
		return {"ok": false, "error": "PurchaseOrderManager not bound."}
	var sup := _sup_mgr.get_supplier(supplier_id)
	if sup == null or not sup.is_available:
		return {"ok": false, "error": "Supplier %s is unavailable." % supplier_id}
	if requested_lines.is_empty():
		return {"ok": false, "error": "Purchase order must contain at least one item."}

	var built_lines: Array[Dictionary] = []
	var total_cost := 0
	for raw in requested_lines:
		var item_id := str(raw.get("item_id", ""))
		var qty := int(raw.get("quantity", 0))
		var item := _inv_mgr.get_item(item_id)
		if item == null or not item.is_active:
			return {"ok": false, "error": "Invalid or inactive item: %s" % item_id}
		if qty <= 0:
			return {"ok": false, "error": "Quantity must be positive for %s." % item_id}
		if not sup.supplies_item(item_id):
			return {"ok": false, "error": "Supplier %s does not carry %s." % [sup.display_name, item_id]}
		var unit_price := sup.get_unit_price(item.purchase_cost_php)
		built_lines.append({
			"item_id": item_id,
			"quantity": qty,
			"received_quantity": 0,
			"unit_cost_php": unit_price,
		})
		total_cost += qty * unit_price

	if total_cost <= 0:
		return {"ok": false, "error": "Total order cost must be positive."}
	if total_cost < sup.minimum_order_php:
		return {"ok": false, "error": "Order total (PHP %d) is below supplier minimum (PHP %d)." % [total_cost, sup.minimum_order_php]}
	if has_node("/root/GameManager") and GameManager.current_budget_php < total_cost:
		return {"ok": false, "error": "Insufficient RHU budget (need PHP %d, have PHP %d)." % [total_cost, GameManager.current_budget_php]}

	var po := PurchaseOrderData.new()
	po.purchase_order_id = "PO-%06d" % next_po_number
	next_po_number += 1
	po.supplier_id = sup.supplier_id
	po.supplier_name = sup.display_name
	po.lines = built_lines
	po.total_cost_php = total_cost
	po.created_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	po.created_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480
	var eta_min := po.created_minute + sup.delivery_minutes_min
	po.expected_arrival_day = po.created_day + floori(float(eta_min) / 1440.0)
	po.expected_arrival_minute = eta_min % 1440
	po.status = PurchaseOrderData.POStatus.DRAFT

	_orders[po.purchase_order_id] = po
	purchase_order_created.emit(po)
	_inv_mgr.inventory_purchase_requested.emit(po.purchase_order_id, po.total_cost_php)

	if auto_confirm:
		var conf := confirm_order(po.purchase_order_id)
		if not conf["ok"]:
			return conf

	return {"ok": true, "error": "", "po": po}


func confirm_order(po_id: String) -> Dictionary:
	var po := get_order(po_id)
	if po == null:
		return {"ok": false, "error": "Purchase order not found."}
	if po.status != PurchaseOrderData.POStatus.DRAFT:
		return {"ok": false, "error": "Only DRAFT purchase orders can be confirmed."}
	if has_node("/root/GameManager"):
		if GameManager.current_budget_php < po.total_cost_php:
			return {"ok": false, "error": "Insufficient RHU budget to confirm PO."}
		GameManager.set_budget(GameManager.current_budget_php - po.total_cost_php)

	_transition(po, PurchaseOrderData.POStatus.CONFIRMED)
	if _inv_mgr != null:
		_inv_mgr.inventory_purchase_completed.emit(po.purchase_order_id, po.total_cost_php)
		for l in po.lines:
			var iid := str(l["item_id"])
			var it := _inv_mgr.get_item(iid)
			var bal := it.total_stock if it != null else 0
			_inv_mgr.tx_mgr.record(iid, InventoryTransactionData.TransactionType.PURCHASE_ORDER_CREATED, 0, bal, bal, "", po.purchase_order_id, "PLAYER", "PO confirmed (%d units)" % int(l["quantity"]))
	return {"ok": true, "error": "", "po": po}


func cancel_order(po_id: String) -> Dictionary:
	var po := get_order(po_id)
	if po == null:
		return {"ok": false, "error": "Purchase order not found."}
	if po.status in [PurchaseOrderData.POStatus.RECEIVED, PurchaseOrderData.POStatus.PARTIALLY_RECEIVED, PurchaseOrderData.POStatus.CANCELLED]:
		return {"ok": false, "error": "Cannot cancel purchase order in state %s." % po.get_status_label()}
	var was_paid := po.status in [PurchaseOrderData.POStatus.CONFIRMED, PurchaseOrderData.POStatus.PROCESSING, PurchaseOrderData.POStatus.IN_TRANSIT, PurchaseOrderData.POStatus.ARRIVED]
	_transition(po, PurchaseOrderData.POStatus.CANCELLED)
	if was_paid and has_node("/root/GameManager"):
		GameManager.set_budget(GameManager.current_budget_php + po.total_cost_php)
	return {"ok": true, "error": "", "po": po}


func set_status(po_id: String, new_status: PurchaseOrderData.POStatus) -> bool:
	var po := get_order(po_id)
	if po == null or po.status == PurchaseOrderData.POStatus.CANCELLED:
		return false
	_transition(po, new_status)
	return true


func _transition(po: PurchaseOrderData, new_status: PurchaseOrderData.POStatus) -> void:
	var old := int(po.status)
	po.status = new_status
	purchase_order_status_changed.emit(po, old, int(new_status))


func get_order(po_id: String) -> PurchaseOrderData:
	return _orders.get(po_id, null) as PurchaseOrderData


func get_all_orders() -> Array[PurchaseOrderData]:
	var out: Array[PurchaseOrderData] = []
	var keys := _orders.keys()
	keys.sort()
	for k in keys:
		out.append(_orders[k] as PurchaseOrderData)
	return out


func get_pending_order_count() -> int:
	var c := 0
	for po in _orders.values():
		var p := po as PurchaseOrderData
		if p.status in [PurchaseOrderData.POStatus.CONFIRMED, PurchaseOrderData.POStatus.PROCESSING, PurchaseOrderData.POStatus.IN_TRANSIT, PurchaseOrderData.POStatus.ARRIVED, PurchaseOrderData.POStatus.PARTIALLY_RECEIVED]:
			c += 1
	return c


func clear_all() -> void:
	_orders.clear()
	next_po_number = 1


func serialize() -> Dictionary:
	var arr: Array = []
	for po in get_all_orders():
		arr.append(po.to_dict())
	return {"schema_version": 1, "next_po_number": next_po_number, "orders": arr}


func deserialize(d: Dictionary) -> void:
	clear_all()
	next_po_number = maxi(1, int(d.get("next_po_number", 1)))
	var arr: Variant = d.get("orders", [])
	if typeof(arr) == TYPE_ARRAY:
		for raw in arr:
			if typeof(raw) == TYPE_DICTIONARY:
				var po := PurchaseOrderData.from_dict(raw as Dictionary)
				if not po.purchase_order_id.is_empty():
					_orders[po.purchase_order_id] = po
