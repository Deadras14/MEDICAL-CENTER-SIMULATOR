class_name AppointmentData
extends Resource
## Scheduled appointment record (ID format: APT-000001) using offline simulation calendar time.

enum AppointmentStatus {
	BOOKED,
	CONFIRMED,
	CHECKED_IN,
	IN_SERVICE,
	COMPLETED,
	CANCELLED,
	RESCHEDULED,
	NO_SHOW,
}

const ALLOWED_TRANSITIONS: Dictionary = {
	AppointmentStatus.BOOKED: [AppointmentStatus.CONFIRMED, AppointmentStatus.CHECKED_IN, AppointmentStatus.CANCELLED, AppointmentStatus.RESCHEDULED, AppointmentStatus.NO_SHOW],
	AppointmentStatus.CONFIRMED: [AppointmentStatus.CHECKED_IN, AppointmentStatus.CANCELLED, AppointmentStatus.RESCHEDULED, AppointmentStatus.NO_SHOW],
	AppointmentStatus.RESCHEDULED: [AppointmentStatus.BOOKED, AppointmentStatus.CONFIRMED, AppointmentStatus.CHECKED_IN, AppointmentStatus.CANCELLED, AppointmentStatus.NO_SHOW],
	AppointmentStatus.CHECKED_IN: [AppointmentStatus.IN_SERVICE, AppointmentStatus.COMPLETED, AppointmentStatus.CANCELLED],
	AppointmentStatus.IN_SERVICE: [AppointmentStatus.COMPLETED],
	AppointmentStatus.COMPLETED: [],
	AppointmentStatus.CANCELLED: [],
	AppointmentStatus.NO_SHOW: [],
}

@export var appointment_id: String = ""
@export var patient_id: String = ""
@export var department_id: String = ""
@export var service_id: String = ""
@export var service_category: String = ""
@export var scheduled_day: int = 1
@export var start_minute: int = 480
@export var end_minute: int = 495
@export var duration_minutes: int = 15
@export var status: AppointmentStatus = AppointmentStatus.BOOKED
@export var created_day: int = 1
@export var check_in_minute: int = 0
@export var linked_visit_id: String = ""
@export var service_area: String = ""
@export var history_notes: Array[String] = []


func occupies_slot() -> bool:
	return status in [
		AppointmentStatus.BOOKED,
		AppointmentStatus.CONFIRMED,
		AppointmentStatus.RESCHEDULED,
		AppointmentStatus.CHECKED_IN,
		AppointmentStatus.IN_SERVICE,
	]


func can_transition_to(next_status: AppointmentStatus) -> bool:
	var allowed: Array = ALLOWED_TRANSITIONS.get(status, [])
	return allowed.has(next_status)


func get_status_label() -> String:
	return AppointmentStatus.keys()[clampi(int(status), 0, AppointmentStatus.size() - 1)]


func to_dict() -> Dictionary:
	return {
		"appointment_id": appointment_id,
		"patient_id": patient_id,
		"department_id": department_id,
		"service_id": service_id,
		"service_category": service_category,
		"scheduled_day": scheduled_day,
		"start_minute": start_minute,
		"end_minute": end_minute,
		"duration_minutes": duration_minutes,
		"status": int(status),
		"created_day": created_day,
		"check_in_minute": check_in_minute,
		"linked_visit_id": linked_visit_id,
		"service_area": service_area,
		"history_notes": history_notes.duplicate(),
	}


static func from_dict(d: Dictionary) -> AppointmentData:
	var a := AppointmentData.new()
	a.appointment_id = str(d.get("appointment_id", ""))
	a.patient_id = str(d.get("patient_id", ""))
	a.department_id = str(d.get("department_id", ""))
	a.service_id = str(d.get("service_id", ""))
	a.service_category = str(d.get("service_category", ""))
	a.scheduled_day = maxi(1, int(d.get("scheduled_day", 1)))
	a.start_minute = clampi(int(d.get("start_minute", 480)), 0, 1439)
	a.duration_minutes = maxi(5, int(d.get("duration_minutes", 15)))
	a.end_minute = int(d.get("end_minute", a.start_minute + a.duration_minutes))
	a.status = clampi(int(d.get("status", 0)), 0, AppointmentStatus.size() - 1) as AppointmentStatus
	a.created_day = maxi(1, int(d.get("created_day", 1)))
	a.check_in_minute = int(d.get("check_in_minute", 0))
	a.linked_visit_id = str(d.get("linked_visit_id", ""))
	a.service_area = str(d.get("service_area", ""))
	var raw_notes: Variant = d.get("history_notes", [])
	if typeof(raw_notes) == TYPE_ARRAY:
		for n in raw_notes:
			a.history_notes.append(str(n))
	return a
