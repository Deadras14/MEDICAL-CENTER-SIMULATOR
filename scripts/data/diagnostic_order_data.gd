class_name DiagnosticOrderData
extends Resource
## Fictional diagnostic service order record (DIA-000001+) linked to a valid patient, visit & equipment.
## Abstract management gameplay only — no clinical imaging protocols or radiation instructions.

enum OrderState {
	CREATED,
	QUEUED,
	ASSIGNED,
	ROOM_RESERVED,
	EQUIPMENT_RESERVED,
	PATIENT_ENTERING,
	READY,
	IN_PROGRESS,
	RESULT_PENDING,
	COMPLETED,
	CANCELLED,
	UNAVAILABLE,
}

@export var order_id: String = ""
@export var patient_id: String = ""
@export var patient_name: String = ""
@export var visit_id: String = ""
@export var encounter_id: String = ""
@export var department_id: String = "diagnostic"
@export var service_id: String = "DIA-MONITOR"
@export var service_name: String = "Basic Patient Monitoring Service"
@export var required_equipment_id: String = "EQ-MONITOR-01"
@export var room_id: String = "DIAG-ROOM-01"
@export var technician_id: String = ""
@export var task_id: String = ""
@export var ticket_id: String = ""
@export var supply_sku: String = "PHR-000008"
@export var supply_allocations: Array = []
@export var supply_deducted: bool = false
@export var state: OrderState = OrderState.CREATED
@export var progress_pct: float = 0.0
@export var created_day: int = 1
@export var created_minute: int = 480
@export var completion_minute: int = 0
@export var result_id: String = ""
@export var notes: String = ""


func get_state_label() -> String:
	return OrderState.keys()[int(state)]


func is_active() -> bool:
	return state not in [OrderState.COMPLETED, OrderState.CANCELLED, OrderState.UNAVAILABLE]


func to_dict() -> Dictionary:
	return {
		"order_id": order_id,
		"patient_id": patient_id,
		"patient_name": patient_name,
		"visit_id": visit_id,
		"encounter_id": encounter_id,
		"department_id": department_id,
		"service_id": service_id,
		"service_name": service_name,
		"required_equipment_id": required_equipment_id,
		"room_id": room_id,
		"technician_id": technician_id,
		"task_id": task_id,
		"ticket_id": ticket_id,
		"supply_sku": supply_sku,
		"supply_allocations": supply_allocations,
		"supply_deducted": supply_deducted,
		"state": int(state),
		"progress_pct": progress_pct,
		"created_day": created_day,
		"created_minute": created_minute,
		"completion_minute": completion_minute,
		"result_id": result_id,
		"notes": notes,
	}


static func from_dict(d: Dictionary) -> DiagnosticOrderData:
	var o := DiagnosticOrderData.new()
	o.order_id = str(d.get("order_id", ""))
	o.patient_id = str(d.get("patient_id", ""))
	o.patient_name = str(d.get("patient_name", ""))
	o.visit_id = str(d.get("visit_id", ""))
	o.encounter_id = str(d.get("encounter_id", ""))
	o.department_id = str(d.get("department_id", "diagnostic"))
	o.service_id = str(d.get("service_id", "DIA-MONITOR"))
	o.service_name = str(d.get("service_name", "Basic Patient Monitoring Service"))
	o.required_equipment_id = str(d.get("required_equipment_id", "EQ-MONITOR-01"))
	o.room_id = str(d.get("room_id", "DIAG-ROOM-01"))
	o.technician_id = str(d.get("technician_id", ""))
	o.task_id = str(d.get("task_id", ""))
	o.ticket_id = str(d.get("ticket_id", ""))
	o.supply_sku = str(d.get("supply_sku", "PHR-000008"))
	var raw_alloc: Variant = d.get("supply_allocations", [])
	o.supply_allocations = raw_alloc if raw_alloc is Array else []
	o.supply_deducted = bool(d.get("supply_deducted", false))
	o.state = int(d.get("state", OrderState.CREATED)) as OrderState
	o.progress_pct = float(d.get("progress_pct", 0.0))
	o.created_day = int(d.get("created_day", 1))
	o.created_minute = int(d.get("created_minute", 480))
	o.completion_minute = int(d.get("completion_minute", 0))
	o.result_id = str(d.get("result_id", ""))
	o.notes = str(d.get("notes", ""))
	return o
