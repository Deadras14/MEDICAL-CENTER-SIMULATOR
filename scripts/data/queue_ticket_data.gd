class_name QueueTicketData
extends Resource
## Daily department-prefixed queue ticket (e.g., GEN-001, DEN-001, PRE-001, PHR-001).

@export var ticket_id: String = ""
@export var sequence_number: int = 0
@export var department_id: String = "general_consultation"
@export var visit_id: String = ""
@export var patient_id: String = ""
@export var npc_id: String = ""
@export var patient_name: String = ""
@export var visit_category: String = "General Consultation"
@export var is_appointment: bool = false
@export var priority_level: int = 0 # 0 = standard walk-in, 1 = checked-in appointment, 2 = preset scenario priority
@export var issued_day: int = 1
@export var issued_minute: int = 0
@export var status: String = "WAITING"


func to_dict() -> Dictionary:
	return {
		"ticket_id": ticket_id,
		"sequence_number": sequence_number,
		"department_id": department_id,
		"visit_id": visit_id,
		"patient_id": patient_id,
		"npc_id": npc_id,
		"patient_name": patient_name,
		"visit_category": visit_category,
		"is_appointment": is_appointment,
		"priority_level": priority_level,
		"issued_day": issued_day,
		"issued_minute": issued_minute,
		"status": status,
	}


static func from_dict(d: Dictionary) -> QueueTicketData:
	var q := QueueTicketData.new()
	q.ticket_id = str(d.get("ticket_id", ""))
	q.sequence_number = int(d.get("sequence_number", 0))
	q.department_id = str(d.get("department_id", "general_consultation"))
	q.visit_id = str(d.get("visit_id", ""))
	q.patient_id = str(d.get("patient_id", ""))
	q.npc_id = str(d.get("npc_id", ""))
	q.patient_name = str(d.get("patient_name", ""))
	q.visit_category = str(d.get("visit_category", "General Consultation"))
	q.is_appointment = bool(d.get("is_appointment", false))
	q.priority_level = int(d.get("priority_level", 0))
	q.issued_day = maxi(1, int(d.get("issued_day", 1)))
	q.issued_minute = int(d.get("issued_minute", 0))
	q.status = str(d.get("status", "WAITING"))
	return q
