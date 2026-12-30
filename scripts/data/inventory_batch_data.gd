class_name InventoryBatchData
extends Resource
## Batch-level stock record (BCH-000001+) with in-game receiving/expiration dates and FEFO tracking.

enum BatchStatus {
	AVAILABLE,
	RESERVED,
	LOW_STOCK,
	EXPIRED,
	DAMAGED,
	QUARANTINED,
	DEPLETED,
}

@export var batch_id: String = ""
@export var item_id: String = ""
@export var received_quantity: int = 0
@export var remaining_quantity: int = 0
@export var reserved_quantity: int = 0
@export var purchase_order_id: String = ""
@export var received_day: int = 1
@export var expiration_day: int = 31 # 0 = no expiration tracking
@export var status: BatchStatus = BatchStatus.AVAILABLE
@export var location_id: String = "PHARMACY-SHELF-01"


func get_available_quantity() -> int:
	if status in [BatchStatus.EXPIRED, BatchStatus.DAMAGED, BatchStatus.QUARANTINED, BatchStatus.DEPLETED]:
		return 0
	return maxi(0, remaining_quantity - reserved_quantity)


func is_usable() -> bool:
	return status in [BatchStatus.AVAILABLE, BatchStatus.RESERVED, BatchStatus.LOW_STOCK] and remaining_quantity > 0


func get_status_label() -> String:
	return BatchStatus.keys()[clampi(int(status), 0, BatchStatus.size() - 1)]


func to_dict() -> Dictionary:
	return {
		"batch_id": batch_id,
		"item_id": item_id,
		"received_quantity": received_quantity,
		"remaining_quantity": remaining_quantity,
		"reserved_quantity": reserved_quantity,
		"purchase_order_id": purchase_order_id,
		"received_day": received_day,
		"expiration_day": expiration_day,
		"status": int(status),
		"location_id": location_id,
	}


static func from_dict(d: Dictionary) -> InventoryBatchData:
	var b := InventoryBatchData.new()
	b.batch_id = str(d.get("batch_id", ""))
	b.item_id = str(d.get("item_id", ""))
	b.received_quantity = maxi(0, int(d.get("received_quantity", 0)))
	b.remaining_quantity = maxi(0, int(d.get("remaining_quantity", 0)))
	b.reserved_quantity = maxi(0, int(d.get("reserved_quantity", 0)))
	b.purchase_order_id = str(d.get("purchase_order_id", ""))
	b.received_day = maxi(1, int(d.get("received_day", 1)))
	b.expiration_day = maxi(0, int(d.get("expiration_day", 0)))
	b.status = clampi(int(d.get("status", 0)), 0, BatchStatus.size() - 1) as BatchStatus
	b.location_id = str(d.get("location_id", "PHARMACY-SHELF-01"))
	return b
