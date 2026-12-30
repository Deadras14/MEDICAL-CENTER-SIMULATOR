class_name PatientData
extends Resource
## Reusable data structure for fictional patient NPCs in Medical Center Simulator.

enum AgeCategory {
	CHILD,
	ADULT,
	SENIOR,
}

enum VisitType {
	WALK_IN,
	APPOINTMENT,
}

enum PatientState {
	ARRIVING,
	WAITING_RECEPTION,
	WAITING_TRIAGE,
	WAITING_SERVICE,
	IN_SERVICE,
	WAITING_PHARMACY,
	EXITING,
}

@export var unique_id: String = ""
@export var display_name: String = ""
@export var age_category: AgeCategory = AgeCategory.ADULT
@export var appearance_scene_path: String = ""
@export var visit_type: VisitType = VisitType.WALK_IN
@export var queue_number: int = 0
@export var assigned_department: String = "General Consultation"
@export var current_task: String = "Register at Reception"
@export var state: PatientState = PatientState.ARRIVING
@export var patience_ratio: float = 1.0


func to_dict() -> Dictionary:
	return {
		"unique_id": unique_id,
		"display_name": display_name,
		"age_category": int(age_category),
		"appearance_scene_path": appearance_scene_path,
		"visit_type": int(visit_type),
		"queue_number": queue_number,
		"assigned_department": assigned_department,
		"current_task": current_task,
		"state": int(state),
		"patience_ratio": patience_ratio,
	}


static func from_dict(d: Dictionary) -> PatientData:
	var p := PatientData.new()
	p.unique_id = str(d.get("unique_id", ""))
	p.display_name = str(d.get("display_name", "Patient"))
	p.age_category = clampi(int(d.get("age_category", 1)), 0, 2) as AgeCategory
	p.appearance_scene_path = str(d.get("appearance_scene_path", ""))
	p.visit_type = clampi(int(d.get("visit_type", 0)), 0, 1) as VisitType
	p.queue_number = int(d.get("queue_number", 0))
	p.assigned_department = str(d.get("assigned_department", "General Consultation"))
	p.current_task = str(d.get("current_task", ""))
	p.state = clampi(int(d.get("state", 0)), 0, 6) as PatientState
	p.patience_ratio = clampf(float(d.get("patience_ratio", 1.0)), 0.0, 1.0)
	return p
