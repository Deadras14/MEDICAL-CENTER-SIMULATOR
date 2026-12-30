class_name DentalEncounterData
extends Resource
## Fictional dental service encounter record (DEN-ENC-000001+) with validated 15-state lifecycle & 6 outcomes.

enum EncounterState {
	CREATED,
	PATIENT_ASSIGNED,
	ROOM_RESERVED,
	ROOM_PREPARATION,
	PATIENT_ENTERING,
	PATIENT_SEATED,
	DENTIST_ASSIGNED,
	READY,
	ENCOUNTER_ACTIVE,
	SERVICE_PROGRESS,
	OUTCOME_RECORDED,
	COMPLETED,
	FOLLOWUP_REQUIRED,
	CANCELLED,
	PATIENT_DEPARTING,
}

enum DentalOutcome {
	NONE,
	COMPLETED,
	FOLLOWUP_SCHEDULED,
	RESCHEDULED,
	CANCELLED,
	SERVICE_UNAVAILABLE,
	REFERRED,
}

@export var encounter_id: String = ""
@export var patient_id: String = ""
@export var patient_name: String = ""
@export var visit_id: String = ""
@export var appointment_id: String = ""
@export var department_id: String = "dental"
@export var room_id: String = "dental_room_01"
@export var chair_id: String = "DENTAL-CHAIR-01"
@export var dentist_id: String = ""
@export var task_id: String = ""
@export var service_id: String = "DENTAL-GENERAL"
@export var created_day: int = 1
@export var created_minute: int = 480
@export var start_minute: int = 0
@export var completion_minute: int = 0
@export var state: EncounterState = EncounterState.CREATED
@export var outcome: DentalOutcome = DentalOutcome.NONE
@export var supply_sku: String = "PHR-000005"
@export var supply_qty: int = 1
@export var supply_allocations: Array = []
@export var supply_deducted: bool = false
@export var room_ready: bool = false
@export var service_progress_pct: float = 0.0
@export var followup_appointment_id: String = ""
@export var cancel_reason: String = ""


func get_state_label() -> String:
	return EncounterState.keys()[clampi(int(state), 0, EncounterState.size() - 1)]


func get_outcome_label() -> String:
	return DentalOutcome.keys()[clampi(int(outcome), 0, DentalOutcome.size() - 1)]


func is_active() -> bool:
	return state not in [EncounterState.COMPLETED, EncounterState.FOLLOWUP_REQUIRED, EncounterState.CANCELLED]


func to_dict() -> Dictionary:
	return {
		"encounter_id": encounter_id,
		"patient_id": patient_id,
		"patient_name": patient_name,
		"visit_id": visit_id,
		"appointment_id": appointment_id,
		"department_id": department_id,
		"room_id": room_id,
		"chair_id": chair_id,
		"dentist_id": dentist_id,
		"task_id": task_id,
		"service_id": service_id,
		"created_day": created_day,
		"created_minute": created_minute,
		"start_minute": start_minute,
		"completion_minute": completion_minute,
		"state": int(state),
		"outcome": int(outcome),
		"supply_sku": supply_sku,
		"supply_qty": supply_qty,
		"supply_allocations": supply_allocations.duplicate(true),
		"supply_deducted": supply_deducted,
		"room_ready": room_ready,
		"service_progress_pct": service_progress_pct,
		"followup_appointment_id": followup_appointment_id,
		"cancel_reason": cancel_reason,
	}


static func from_dict(d: Dictionary) -> DentalEncounterData:
	var e := DentalEncounterData.new()
	e.encounter_id = str(d.get("encounter_id", ""))
	e.patient_id = str(d.get("patient_id", ""))
	e.patient_name = str(d.get("patient_name", ""))
	e.visit_id = str(d.get("visit_id", ""))
	e.appointment_id = str(d.get("appointment_id", ""))
	e.department_id = str(d.get("department_id", "dental"))
	e.room_id = str(d.get("room_id", "dental_room_01"))
	e.chair_id = str(d.get("chair_id", "DENTAL-CHAIR-01"))
	e.dentist_id = str(d.get("dentist_id", ""))
	e.task_id = str(d.get("task_id", ""))
	e.service_id = str(d.get("service_id", "DENTAL-GENERAL"))
	e.created_day = maxi(1, int(d.get("created_day", 1)))
	e.created_minute = clampi(int(d.get("created_minute", 480)), 0, 1439)
	e.start_minute = clampi(int(d.get("start_minute", 0)), 0, 1439)
	e.completion_minute = clampi(int(d.get("completion_minute", 0)), 0, 1439)
	e.state = clampi(int(d.get("state", 0)), 0, EncounterState.size() - 1) as EncounterState
	e.outcome = clampi(int(d.get("outcome", 0)), 0, DentalOutcome.size() - 1) as DentalOutcome
	e.supply_sku = str(d.get("supply_sku", "PHR-000005"))
	e.supply_qty = maxi(1, int(d.get("supply_qty", 1)))
	var raw_alloc: Variant = d.get("supply_allocations", [])
	if typeof(raw_alloc) == TYPE_ARRAY:
		e.supply_allocations = (raw_alloc as Array).duplicate(true)
	e.supply_deducted = bool(d.get("supply_deducted", false))
	e.room_ready = bool(d.get("room_ready", false))
	e.service_progress_pct = clampf(float(d.get("service_progress_pct", 0.0)), 0.0, 100.0)
	e.followup_appointment_id = str(d.get("followup_appointment_id", ""))
	e.cancel_reason = str(d.get("cancel_reason", ""))
	return e
