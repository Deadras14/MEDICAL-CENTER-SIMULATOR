class_name PatientVisitData
extends Resource
## Visit record data model (ID format: VIS-000001) with validated lifecycle state transitions.

enum VisitStatus {
	CREATED,
	REGISTERED,
	CHECKED_IN,
	WAITING,
	CALLED,
	IN_SERVICE,
	COMPLETED,
	CANCELLED,
	DEPARTED,
	NO_SHOW,
}

const ALLOWED_TRANSITIONS: Dictionary = {
	VisitStatus.CREATED: [VisitStatus.REGISTERED, VisitStatus.CHECKED_IN, VisitStatus.CANCELLED],
	VisitStatus.REGISTERED: [VisitStatus.CHECKED_IN, VisitStatus.WAITING, VisitStatus.CANCELLED, VisitStatus.DEPARTED],
	VisitStatus.CHECKED_IN: [VisitStatus.WAITING, VisitStatus.CALLED, VisitStatus.CANCELLED, VisitStatus.DEPARTED],
	VisitStatus.WAITING: [VisitStatus.CALLED, VisitStatus.CANCELLED, VisitStatus.DEPARTED],
	VisitStatus.CALLED: [VisitStatus.IN_SERVICE, VisitStatus.COMPLETED, VisitStatus.CANCELLED, VisitStatus.DEPARTED],
	VisitStatus.IN_SERVICE: [VisitStatus.COMPLETED, VisitStatus.CANCELLED],
	VisitStatus.COMPLETED: [VisitStatus.DEPARTED],
	VisitStatus.CANCELLED: [],
	VisitStatus.DEPARTED: [],
	VisitStatus.NO_SHOW: [],
}

@export var visit_id: String = ""
@export var patient_id: String = ""
@export var visit_day: int = 1
@export var service_id: String = ""
@export var service_category: String = ""
@export var department_id: String = ""
@export var appointment_id: String = ""
@export var queue_ticket_id: String = ""
@export var check_in_minute: int = 0
@export var queue_entry_minute: int = 0
@export var called_minute: int = 0
@export var service_start_minute: int = 0
@export var completion_minute: int = 0
@export var departure_minute: int = 0
@export var status: VisitStatus = VisitStatus.CREATED
@export var assigned_service_area: String = ""


func is_active() -> bool:
	return status in [
		VisitStatus.CREATED,
		VisitStatus.REGISTERED,
		VisitStatus.CHECKED_IN,
		VisitStatus.WAITING,
		VisitStatus.CALLED,
		VisitStatus.IN_SERVICE,
	]


func can_transition_to(next_status: VisitStatus) -> bool:
	var allowed: Array = ALLOWED_TRANSITIONS.get(status, [])
	return allowed.has(next_status)


func get_status_label() -> String:
	return VisitStatus.keys()[clampi(int(status), 0, VisitStatus.size() - 1)]


func to_dict() -> Dictionary:
	return {
		"visit_id": visit_id,
		"patient_id": patient_id,
		"visit_day": visit_day,
		"service_id": service_id,
		"service_category": service_category,
		"department_id": department_id,
		"appointment_id": appointment_id,
		"queue_ticket_id": queue_ticket_id,
		"check_in_minute": check_in_minute,
		"queue_entry_minute": queue_entry_minute,
		"called_minute": called_minute,
		"service_start_minute": service_start_minute,
		"completion_minute": completion_minute,
		"departure_minute": departure_minute,
		"status": int(status),
		"assigned_service_area": assigned_service_area,
	}


static func from_dict(d: Dictionary) -> PatientVisitData:
	var v := PatientVisitData.new()
	v.visit_id = str(d.get("visit_id", ""))
	v.patient_id = str(d.get("patient_id", ""))
	v.visit_day = maxi(1, int(d.get("visit_day", 1)))
	v.service_id = str(d.get("service_id", ""))
	v.service_category = str(d.get("service_category", ""))
	v.department_id = str(d.get("department_id", ""))
	v.appointment_id = str(d.get("appointment_id", ""))
	v.queue_ticket_id = str(d.get("queue_ticket_id", ""))
	v.check_in_minute = int(d.get("check_in_minute", 0))
	v.queue_entry_minute = int(d.get("queue_entry_minute", 0))
	v.called_minute = int(d.get("called_minute", 0))
	v.service_start_minute = int(d.get("service_start_minute", 0))
	v.completion_minute = int(d.get("completion_minute", 0))
	v.departure_minute = int(d.get("departure_minute", 0))
	v.status = clampi(int(d.get("status", 0)), 0, VisitStatus.size() - 1) as VisitStatus
	v.assigned_service_area = str(d.get("assigned_service_area", ""))
	return v
