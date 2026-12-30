class_name PurchaseOrderData
extends Resource
## Fictional supplier purchase order record (PO-000001+) with validated lifecycle transitions.

enum POStatus {
	DRAFT,
	CONFIRMED,
	PROCESSING,
	IN_TRANSIT,
	ARRIVED,
	PARTIALLY_RECEIVED,
	RECEIVED,
	CANCELLED,
}

@export var purchase_order_id: String = ""
@export var supplier_id: String = ""
@export var supplier_name: String = ""
# Each line: {"item_id": String, "quantity": int, "received_quantity": int, "unit_cost_php": int}
@export var lines: Array[Dictionary] = []
@export var total_cost_php: int = 0
@export var created_day: int = 1
@export var created_minute: int = 480
@export var expected_arrival_day: int = 1
@export var expected_arrival_minute: int = 540
@export var status: POStatus = POStatus.DRAFT
@export var delivery_id: String = ""


func get_status_label() -> String:
	return POStatus.keys()[clampi(int(status), 0, POStatus.size() - 1)]


func recalculate_total() -> int:
	var total := 0
	for l in lines:
		total += int(l.get("quantity", 0)) * int(l.get("unit_cost_php", 0))
	total_cost_php = total
	return total


func is_fully_received() -> bool:
	if lines.is_empty():
		return false
	for l in lines:
		if int(l.get("received_quantity", 0)) < int(l.get("quantity", 0)):
			return false
	return true


func to_dict() -> Dictionary:
	return {
		"purchase_order_id": purchase_order_id,
		"supplier_id": supplier_id,
		"supplier_name": supplier_name,
		"lines": lines.duplicate(true),
		"total_cost_php": total_cost_php,
		"created_day": created_day,
		"created_minute": created_minute,
		"expected_arrival_day": expected_arrival_day,
		"expected_arrival_minute": expected_arrival_minute,
		"status": int(status),
		"delivery_id": delivery_id,
	}


static func from_dict(d: Dictionary) -> PurchaseOrderData:
	var po := PurchaseOrderData.new()
	po.purchase_order_id = str(d.get("purchase_order_id", ""))
	po.supplier_id = str(d.get("supplier_id", ""))
	po.supplier_name = str(d.get("supplier_name", ""))
	var raw_lines: Variant = d.get("lines", [])
	if typeof(raw_lines) == TYPE_ARRAY:
		for l in raw_lines:
			if typeof(l) == TYPE_DICTIONARY:
				po.lines.append((l as Dictionary).duplicate(true))
	po.total_cost_php = maxi(0, int(d.get("total_cost_php", 0)))
	po.created_day = maxi(1, int(d.get("created_day", 1)))
	po.created_minute = clampi(int(d.get("created_minute", 480)), 0, 1439)
	po.expected_arrival_day = maxi(1, int(d.get("expected_arrival_day", 1)))
	po.expected_arrival_minute = clampi(int(d.get("expected_arrival_minute", 540)), 0, 1439)
	po.status = clampi(int(d.get("status", 0)), 0, POStatus.size() - 1) as POStatus
	po.delivery_id = str(d.get("delivery_id", ""))
	return po
