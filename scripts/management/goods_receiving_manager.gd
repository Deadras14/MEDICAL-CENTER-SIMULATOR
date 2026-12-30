class_name GoodsReceivingManager
extends Node
## Validates and processes incoming deliveries into authoritative InventoryManager stock & batches.
## Prevents duplicate receipt, over-receiving without adjustment, cancelled-PO receipt, and invalid storage.

signal goods_received(delivery_id: String, po_id: String, total_units: int)

var _inv_mgr: InventoryManager = null
var _po_mgr: PurchaseOrderManager = null
var _del_mgr: DeliveryManager = null
var total_units_received: int = 0


func bind_managers(inv_mgr: InventoryManager, po_mgr: PurchaseOrderManager, del_mgr: DeliveryManager) -> void:
	_inv_mgr = inv_mgr
	_po_mgr = po_mgr
	_del_mgr = del_mgr


func receive_delivery(delivery_id: String, custom_quantities: Dictionary = {}, location_overrides: Dictionary = {}, actor: String = "PLAYER") -> Dictionary:
	if _inv_mgr == null or _po_mgr == null or _del_mgr == null:
		return {"ok": false, "error": "GoodsReceivingManager not bound."}
	var del := _del_mgr.get_delivery(delivery_id)
	if del.is_empty():
		return {"ok": false, "error": "Delivery not found: %s" % delivery_id}
	if bool(del.get("received", false)) or int(del.get("status", 0)) == int(DeliveryManager.DeliveryStatus.COMPLETED):
		return {"ok": false, "error": "Delivery %s has already been received (duplicate blocked)." % delivery_id}
	if int(del.get("status", 0)) != int(DeliveryManager.DeliveryStatus.DELIVERED):
		return {"ok": false, "error": "Delivery %s has not arrived yet." % delivery_id}

	var po_id := str(del.get("purchase_order_id", ""))
	var po := _po_mgr.get_order(po_id)
	if po == null:
		return {"ok": false, "error": "Linked purchase order %s not found." % po_id}
	if po.status == PurchaseOrderData.POStatus.CANCELLED:
		return {"ok": false, "error": "Cannot receive cancelled purchase order %s." % po_id}

	# Validate every line before mutating inventory
	var plan: Array[Dictionary] = []
	for i in po.lines.size():
		var l: Dictionary = po.lines[i]
		var iid := str(l["item_id"])
		var remaining_ordered := int(l["quantity"]) - int(l["received_quantity"])
		if remaining_ordered <= 0:
			continue
		var recv_qty := int(custom_quantities.get(iid, remaining_ordered))
		if recv_qty <= 0:
			continue
		if recv_qty > remaining_ordered:
			return {"ok": false, "error": "Cannot receive more than ordered for %s (%d > %d)." % [iid, recv_qty, remaining_ordered]}
		var item := _inv_mgr.get_item(iid)
		if item == null:
			return {"ok": false, "error": "Item %s missing from catalog." % iid}
		var loc := str(location_overrides.get(iid, item.default_location_id))
		var cap := _inv_mgr.location_mgr.can_accept_stock(loc, recv_qty)
		if not cap["ok"]:
			return cap
		plan.append({"line_idx": i, "item_id": iid, "qty": recv_qty, "loc": loc})

	if plan.is_empty():
		return {"ok": false, "error": "No receivable quantities remaining on %s." % po_id}

	var units_added := 0
	var created_batches: Array[InventoryBatchData] = []
	for p in plan:
		var res := _inv_mgr.add_stock(
			str(p["item_id"]),
			int(p["qty"]),
			str(p["loc"]),
			-1,
			InventoryTransactionData.TransactionType.DELIVERY_RECEIVED,
			po_id,
			actor,
			"Received via delivery %s" % delivery_id
		)
		if not res["ok"]:
			return res
		var line: Dictionary = po.lines[int(p["line_idx"])]
		line["received_quantity"] = int(line["received_quantity"]) + int(p["qty"])
		units_added += int(p["qty"])
		created_batches.append(res["batch"])

	total_units_received += units_added
	if po.is_fully_received():
		_po_mgr.set_status(po_id, PurchaseOrderData.POStatus.RECEIVED)
		_del_mgr.mark_completed(delivery_id)
	else:
		_po_mgr.set_status(po_id, PurchaseOrderData.POStatus.PARTIALLY_RECEIVED)

	goods_received.emit(delivery_id, po_id, units_added)
	return {"ok": true, "error": "", "units_received": units_added, "batches": created_batches, "po": po}
