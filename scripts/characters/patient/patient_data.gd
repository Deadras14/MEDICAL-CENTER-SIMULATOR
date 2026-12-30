class_name PatientSimulationData
extends Resource
## Typed Phase 2 simulation record for an autonomous patient NPC (fictional data only).

enum AgeCategory {
	ADULT_MALE,
	ADULT_FEMALE,
	ELDERLY_MALE,
	ELDERLY_FEMALE,
	CHILD,
	WHEELCHAIR_USER,
}

enum VisitCategory {
	GENERAL_CONSULTATION,
	DENTAL_VISIT,
	PREVENTIVE_VISIT,
	FOLLOW_UP_VISIT,
}

@export var patient_id: String = ""
@export var display_name: String = ""
@export var age_category: AgeCategory = AgeCategory.ADULT_MALE
@export var visit_category: VisitCategory = VisitCategory.GENERAL_CONSULTATION
@export var appearance_model_path: String = "res://assets/characters/patients/casual-man.glb"
@export var state_id: int = 0
@export var queue_number: int = 0
@export var arrival_time_sec: float = 0.0
@export var waiting_duration_sec: float = 0.0
@export var max_patience_sec: float = 240.0
@export var reserved_seat_id: String = ""
@export var assigned_destination: String = ""
@export var current_task: String = "Arriving at RHU"
@export var departure_reason: String = ""
@export var walk_speed: float = 1.2


func get_formatted_queue_number() -> String:
	if queue_number <= 0:
		return "---"
	return "%03d" % queue_number


func get_visit_label() -> String:
	return VisitCategory.keys()[clampi(int(visit_category), 0, VisitCategory.size() - 1)].replace("_", " ").capitalize()


func to_dict() -> Dictionary:
	return {
		"patient_id": patient_id,
		"display_name": display_name,
		"age_category": int(age_category),
		"visit_category": int(visit_category),
		"appearance_model_path": appearance_model_path,
		"state_id": state_id,
		"queue_number": queue_number,
		"arrival_time_sec": arrival_time_sec,
		"waiting_duration_sec": waiting_duration_sec,
		"max_patience_sec": max_patience_sec,
		"reserved_seat_id": reserved_seat_id,
		"assigned_destination": assigned_destination,
		"current_task": current_task,
		"departure_reason": departure_reason,
		"walk_speed": walk_speed,
	}


static func from_dict(d: Dictionary) -> PatientSimulationData:
	var rec := PatientSimulationData.new()
	rec.patient_id = str(d.get("patient_id", ""))
	rec.display_name = str(d.get("display_name", "Patient"))
	rec.age_category = clampi(int(d.get("age_category", 0)), 0, 5) as AgeCategory
	rec.visit_category = clampi(int(d.get("visit_category", 0)), 0, 3) as VisitCategory
	rec.appearance_model_path = str(d.get("appearance_model_path", "res://assets/characters/patients/casual-man.glb"))
	rec.state_id = int(d.get("state_id", 0))
	rec.queue_number = int(d.get("queue_number", 0))
	rec.arrival_time_sec = float(d.get("arrival_time_sec", 0.0))
	rec.waiting_duration_sec = float(d.get("waiting_duration_sec", 0.0))
	rec.max_patience_sec = maxf(30.0, float(d.get("max_patience_sec", 240.0)))
	rec.reserved_seat_id = str(d.get("reserved_seat_id", ""))
	rec.assigned_destination = str(d.get("assigned_destination", ""))
	rec.current_task = str(d.get("current_task", ""))
	rec.departure_reason = str(d.get("departure_reason", ""))
	rec.walk_speed = clampf(float(d.get("walk_speed", 1.2)), 0.7, 2.2)
	return rec
