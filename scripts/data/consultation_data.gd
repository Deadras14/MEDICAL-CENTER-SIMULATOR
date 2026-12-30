class_name ConsultationData
extends Resource
## Consultation / Treatment encounter record (ID format: ENC-000001) with validated 15-state lifecycle.

enum EncounterState {
	CREATED,
	PATIENT_ASSIGNED,
	ROOM_RESERVED,
	ROOM_PREPARATION,
	PATIENT_ENTERING,
	PATIENT_SEATED,
	ENCOUNTER_READY,
	CONSULTATION_ACTIVE,
	DIALOGUE_ACTIVE,
	OUTCOME_RECORDED,
	SERVICE_COMPLETED,
	PATIENT_DEPARTING,
	COMPLETED,
	CANCELLED,
	BLOCKED,
}

const ALLOWED_TRANSITIONS: Dictionary = {
	EncounterState.CREATED: [EncounterState.PATIENT_ASSIGNED, EncounterState.ROOM_RESERVED, EncounterState.CANCELLED, EncounterState.BLOCKED],
	EncounterState.PATIENT_ASSIGNED: [EncounterState.ROOM_RESERVED, EncounterState.ROOM_PREPARATION, EncounterState.CANCELLED, EncounterState.BLOCKED],
	EncounterState.ROOM_RESERVED: [EncounterState.ROOM_PREPARATION, EncounterState.PATIENT_ENTERING, EncounterState.CANCELLED, EncounterState.BLOCKED],
	EncounterState.ROOM_PREPARATION: [EncounterState.PATIENT_ENTERING, EncounterState.ENCOUNTER_READY, EncounterState.CANCELLED, EncounterState.BLOCKED],
	EncounterState.PATIENT_ENTERING: [EncounterState.PATIENT_SEATED, EncounterState.ENCOUNTER_READY, EncounterState.CANCELLED, EncounterState.BLOCKED],
	EncounterState.PATIENT_SEATED: [EncounterState.ENCOUNTER_READY, EncounterState.CONSULTATION_ACTIVE, EncounterState.CANCELLED],
	EncounterState.ENCOUNTER_READY: [EncounterState.CONSULTATION_ACTIVE, EncounterState.DIALOGUE_ACTIVE, EncounterState.CANCELLED],
	EncounterState.CONSULTATION_ACTIVE: [EncounterState.DIALOGUE_ACTIVE, EncounterState.OUTCOME_RECORDED, EncounterState.CANCELLED],
	EncounterState.DIALOGUE_ACTIVE: [EncounterState.OUTCOME_RECORDED, EncounterState.CONSULTATION_ACTIVE, EncounterState.CANCELLED],
	EncounterState.OUTCOME_RECORDED: [EncounterState.SERVICE_COMPLETED, EncounterState.CANCELLED],
	EncounterState.SERVICE_COMPLETED: [EncounterState.PATIENT_DEPARTING, EncounterState.COMPLETED],
	EncounterState.PATIENT_DEPARTING: [EncounterState.COMPLETED],
	EncounterState.COMPLETED: [],
	EncounterState.CANCELLED: [],
	EncounterState.BLOCKED: [EncounterState.ROOM_PREPARATION, EncounterState.CANCELLED],
}

@export var encounter_id: String = ""
@export var patient_id: String = ""
@export var visit_id: String = ""
@export var department_id: String = ""
@export var service_id: String = ""
@export var visit_category: String = ""
@export var assigned_room_id: String = ""
@export var assigned_staff_id: String = ""
@export var created_day: int = 1
@export var created_minute: int = 480
@export var start_minute: int = 0
@export var completion_minute: int = 0
@export var state: EncounterState = EncounterState.CREATED
@export var outcome: ConsultationOutcome.OutcomeType = ConsultationOutcome.OutcomeType.NONE
@export var outcome_notes: String = ""
@export var is_treatment_room: bool = false


func is_active() -> bool:
	return state != EncounterState.COMPLETED and state != EncounterState.CANCELLED


func can_transition_to(next_state: EncounterState) -> bool:
	if next_state == state:
		return false
	var allowed: Array = ALLOWED_TRANSITIONS.get(state, [])
	return allowed.has(next_state)


func get_state_label() -> String:
	return EncounterState.keys()[clampi(int(state), 0, EncounterState.size() - 1)]


func to_dict() -> Dictionary:
	return {
		"encounter_id": encounter_id,
		"patient_id": patient_id,
		"visit_id": visit_id,
		"department_id": department_id,
		"service_id": service_id,
		"visit_category": visit_category,
		"assigned_room_id": assigned_room_id,
		"assigned_staff_id": assigned_staff_id,
		"created_day": created_day,
		"created_minute": created_minute,
		"start_minute": start_minute,
		"completion_minute": completion_minute,
		"state": int(state),
		"outcome": int(outcome),
		"outcome_notes": outcome_notes,
		"is_treatment_room": is_treatment_room,
	}


static func from_dict(d: Dictionary) -> ConsultationData:
	var c := ConsultationData.new()
	c.encounter_id = str(d.get("encounter_id", ""))
	c.patient_id = str(d.get("patient_id", ""))
	c.visit_id = str(d.get("visit_id", ""))
	c.department_id = str(d.get("department_id", ""))
	c.service_id = str(d.get("service_id", ""))
	c.visit_category = str(d.get("visit_category", ""))
	c.assigned_room_id = str(d.get("assigned_room_id", ""))
	c.assigned_staff_id = str(d.get("assigned_staff_id", ""))
	c.created_day = maxi(1, int(d.get("created_day", 1)))
	c.created_minute = int(d.get("created_minute", 480))
	c.start_minute = int(d.get("start_minute", 0))
	c.completion_minute = int(d.get("completion_minute", 0))
	c.state = clampi(int(d.get("state", 0)), 0, EncounterState.size() - 1) as EncounterState
	c.outcome = clampi(int(d.get("outcome", 0)), 0, ConsultationOutcome.OutcomeType.size() - 1) as ConsultationOutcome.OutcomeType
	c.outcome_notes = str(d.get("outcome_notes", ""))
	c.is_treatment_room = bool(d.get("is_treatment_room", false))
	return c
