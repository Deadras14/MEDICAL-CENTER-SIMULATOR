class_name DeliveryManager
extends Node
## Tracks supplier deliveries (DEL-000001+) using the authoritative in-game TimeManager clock.

signal delivery_created(delivery: Dictionary)
signal delivery_arrived(delivery: Dictionary)
signal delivery_completed(delivery: Dictionary)

enum DeliveryStatus {
	PENDING,
	ARRIVING,
	DELIVERED,
	RECEIVING,
	COMPLETED,
}

var _deliveries: Dictionary = {} # delivery_id -> Dictionary
var next_delivery_number: int = 1
var _po_mgr: PurchaseOrderManager = null


func bind_po_manager(po_mgr: PurchaseOrderManager) -> void:
	_po_mgr = po_mgr


func schedule_delivery_for_po(po: PurchaseOrderData) -> Dictionary:
	if po == null or po.status == PurchaseOrderData.POStatus.CANCELLED:
		return {"ok": false, "error": "Cannot schedule delivery for invalid or cancelled PO."}
	if not po.delivery_id.is_empty() and _deliveries.has(po.delivery_id):
		return {"ok": false, "error": "Duplicate delivery already scheduled for %s." % po.purchase_order_id}

	var did := "DEL-%06d" % next_delivery_number
	next_delivery_number += 1
	var del := {
		"delivery_id": did,
		"purchase_order_id": po.purchase_order_id,
		"supplier_id": po.supplier_id,
		"supplier_name": po.supplier_name,
		"eta_day": po.expected_arrival_day,
		"eta_minute": po.expected_arrival_minute,
		"arrived_day": 0,
		"arrived_minute": 0,
		"status": int(DeliveryStatus.PENDING),
		"received": false,
	}
	_deliveries[did] = del
	po.delivery_id = did
	if _po_mgr != null:
		_po_mgr.set_status(po.purchase_order_id, PurchaseOrderData.POStatus.IN_TRANSIT)
	delivery_created.emit(del)
	return {"ok": true, "error": "", "delivery": del}


func simulate_arrival(delivery_id: String) -> Dictionary:
	if not _deliveries.has(delivery_id):
		return {"ok": false, "error": "Delivery not found."}
	var del: Dictionary = _deliveries[delivery_id]
	if int(del["status"]) == int(DeliveryStatus.COMPLETED):
		return {"ok": false, "error": "Delivery %s is already completed." % delivery_id}
	if _po_mgr != null:
		var po := _po_mgr.get_order(str(del["purchase_order_id"]))
		if po != null and po.status == PurchaseOrderData.POStatus.CANCELLED:
			return {"ok": false, "error": "Associated purchase order was cancelled."}
		if po != null:
			_po_mgr.set_status(po.purchase_order_id, PurchaseOrderData.POStatus.ARRIVED)

	del["status"] = int(DeliveryStatus.DELIVERED)
	del["arrived_day"] = TimeManager.current_day if has_node("/root/TimeManager") else 1
	del["arrived_minute"] = TimeManager.current_minute if has_node("/root/TimeManager") else 480
	delivery_arrived.emit(del)
	return {"ok": true, "error": "", "delivery": del}


func update_time_tick(cur_day: int, cur_minute: int) -> void:
	for did in _deliveries:
		var del: Dictionary = _deliveries[did]
		if int(del["status"]) in [int(DeliveryStatus.PENDING), int(DeliveryStatus.ARRIVING)]:
			var eta_d := int(del["eta_day"])
			var eta_m := int(del["eta_minute"])
			if cur_day > eta_d or (cur_day == eta_d and cur_minute >= eta_m):
				simulate_arrival(did)


func mark_completed(delivery_id: String) -> bool:
	if not _deliveries.has(delivery_id):
		return false
	var del: Dictionary = _deliveries[delivery_id]
	del["status"] = int(DeliveryStatus.COMPLETED)
	del["received"] = true
	delivery_completed.emit(del)
	return true


func get_delivery(delivery_id: String) -> Dictionary:
	return _deliveries.get(delivery_id, {})


func get_all_deliveries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var keys := _deliveries.keys()
	keys.sort()
	for k in keys:
		out.append(_deliveries[k])
	return out


func get_pending_delivery_count() -> int:
	var c := 0
	for d in _deliveries.values():
		if int((d as Dictionary)["status"]) != int(DeliveryStatus.COMPLETED):
			c += 1
	return c


func clear_all() -> void:
	_deliveries.clear()
	next_delivery_number = 1


func serialize() -> Dictionary:
	return {"schema_version": 1, "next_delivery_number": next_delivery_number, "deliveries": _deliveries.duplicate(true)}


func deserialize(d: Dictionary) -> void:
	clear_all()
	next_delivery_number = maxi(1, int(d.get("next_delivery_number", 1)))
	var raw: Variant = d.get("deliveries", {})
	if typeof(raw) == TYPE_DICTIONARY:
		_deliveries = (raw as Dictionary).duplicate(true)
