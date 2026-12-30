class_name StaffData
extends Resource
## Reusable data structure for fictional medical center staff members.

enum StaffRole {
	PHYSICIAN,
	NURSE,
	DENTIST,
	PHARMACIST,
	MEDICAL_TECHNOLOGIST,
	SURGEON,
	PARAMEDIC,
	RECEPTIONIST,
}

enum EmploymentStatus {
	ACTIVE,
	OFF_DUTY,
	ON_BREAK,
	VACANT,
}

@export var unique_id: String = ""
@export var display_name: String = ""
@export var role: StaffRole = StaffRole.NURSE
@export var appearance_scene_path: String = ""
@export var animation_source_path: String = ""
@export var is_rigged: bool = false
@export var assigned_department: String = "Reception"
@export var work_schedule: String = "08:00 - 17:00"
@export var current_activity: String = "Stationed"
@export var employment_status: EmploymentStatus = EmploymentStatus.ACTIVE


func to_dict() -> Dictionary:
	return {
		"unique_id": unique_id,
		"display_name": display_name,
		"role": int(role),
		"appearance_scene_path": appearance_scene_path,
		"animation_source_path": animation_source_path,
		"is_rigged": is_rigged,
		"assigned_department": assigned_department,
		"work_schedule": work_schedule,
		"current_activity": current_activity,
		"employment_status": int(employment_status),
	}
