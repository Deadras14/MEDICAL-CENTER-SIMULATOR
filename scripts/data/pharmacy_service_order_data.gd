class_name PharmacyServiceOrderData
extends Resource
## Fictional pharmacy service order linked to a patient visit/encounter (PSO-000001+).
## Represents abstract game inventory package fulfillment only — no clinical instructions.

enum OrderStatus {
	CREATED,
	QUEUED,
	ASSIGNED,
	PREPARING,
	PARTIALLY_FULFILLED,
	READY_FOR_PICKUP,
	HANDED_OVER,
	COMPLETED,
	CANCELLED,
	UNAVAILABLE,
}

@export var service_order_id: String = ""
@export var patient_id: String = ""
@export var patient_name: String = ""
@export var visit_id: String = ""
@export var encounter_id: String = ""
@export var department_id: String = "pharmacy"
# Each line: {"item_id": String, "quantity": int, "reserved": int, "fulfilled": int, "batch_ids": Array}
@export var items: Array[Dictionary] = []
@export var created_day: int = 1
@export var created_minute: int = 480
@export var completed_day: int = 0
@export var completed_minute: int = 0
@export var assigned_pharmacist_id: String = ""
@export var task_id: String = ""
@export var status: OrderStatus = OrderStatus.CREATED
@export var handover_confirmed: bool = false


func get_status_label() -> String:
	return OrderStatus.keys()[clampi(int(status), 0, OrderStatus.size() - 1)]


func is_active() -> bool:
	return status in [OrderStatus.CREATED, OrderStatus.QUEUED, OrderStatus.ASSIGNED, OrderStatus.PREPARING, OrderStatus.PARTIALLY_FULFILLED, OrderStatus.READY_FOR_PICKUP]


func to_dict() -> Dictionary:
	return {
		"service_order_id": service_order_id,
		"patient_id": patient_id,
		"patient_name": patient_name,
		"visit_id": visit_id,
		"encounter_id": encounter_id,
		"department_id": department_id,
		"items": items.duplicate(true),
		"created_day": created_day,
		"created_minute": created_minute,
		"completed_day": completed_day,
		"completed_minute": completed_minute,
		"assigned_pharmacist_id": assigned_pharmacist_id,
		"task_id": task_id,
		"status": int(status),
		"handover_confirmed": handover_confirmed,
	}


static func from_dict(d: Dictionary) -> PharmacyServiceOrderData:
	var o := PharmacyServiceOrderData.new()
	o.service_order_id = str(d.get("service_order_id", ""))
	o.patient_id = str(d.get("patient_id", ""))
	o.patient_name = str(d.get("patient_name", ""))
	o.visit_id = str(d.get("visit_id", ""))
	o.encounter_id = str(d.get("encounter_id", ""))
	o.department_id = str(d.get("department_id", "pharmacy"))
	var raw_items: Variant = d.get("items", [])
	if typeof(raw_items) == TYPE_ARRAY:
		for it in raw_items:
			if typeof(it) == TYPE_DICTIONARY:
				o.items.append((it as Dictionary).duplicate(true))
	o.created_day = maxi(1, int(d.get("created_day", 1)))
	o.created_minute = clampi(int(d.get("created_minute", 480)), 0, 1439)
	o.completed_day = maxi(0, int(d.get("completed_day", 0)))
	o.completed_minute = clampi(int(d.get("completed_minute", 0)), 0, 1439)
	o.assigned_pharmacist_id = str(d.get("assigned_pharmacist_id", ""))
	o.task_id = str(d.get("task_id", ""))
	o.status = clampi(int(d.get("status", 0)), 0, OrderStatus.size() - 1) as OrderStatus
	o.handover_confirmed = bool(d.get("handover_confirmed", false))
	return o
