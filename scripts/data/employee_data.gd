class_name EmployeeData
extends Resource
## Permanent fictional employee profile (ID format: EMP-000001) with validated employment status.

enum EmploymentStatus {
	CANDIDATE,
	AVAILABLE_FOR_HIRE,
	ACTIVE,
	ON_DUTY,
	ON_BREAK,
	OFF_DUTY,
	UNAVAILABLE,
	ON_LEAVE,
	SUSPENDED,
	TERMINATED,
}

@export var employee_id: String = ""
@export var display_name: String = ""
@export var appearance_model_path: String = "res://assets/characters/doctors/female-doctor-character.glb"
@export var is_rigged_model: bool = false
@export var role_id: String = "nurse"
@export var primary_department_id: String = "general_consultation"
@export var secondary_department_id: String = ""
@export var status: EmploymentStatus = EmploymentStatus.ACTIVE
@export var hired_day: int = 1
@export var employment_type: String = "FULL_TIME"
@export var assigned_workstation_id: String = ""
@export var schedule_id: String = ""
@export var contract_id: String = ""
@export var base_salary_php: int = 18000
@export var skill_level_name: String = "BEGINNER"
@export var experience_points: int = 0
@export var performance_rating: float = 75.0
@export var energy: float = 100.0
@export var morale: float = 80.0
@export var efficiency: float = 75.0
@export var current_task_id: String = ""
@export var current_ai_state: String = "OFF_DUTY"


func is_employed() -> bool:
	return status != EmploymentStatus.CANDIDATE and status != EmploymentStatus.AVAILABLE_FOR_HIRE and status != EmploymentStatus.TERMINATED


func is_available_for_work() -> bool:
	return status == EmploymentStatus.ON_DUTY or status == EmploymentStatus.ACTIVE


func get_status_label() -> String:
	return EmploymentStatus.keys()[clampi(int(status), 0, EmploymentStatus.size() - 1)]


func to_dict() -> Dictionary:
	return {
		"employee_id": employee_id,
		"display_name": display_name,
		"appearance_model_path": appearance_model_path,
		"is_rigged_model": is_rigged_model,
		"role_id": role_id,
		"primary_department_id": primary_department_id,
		"secondary_department_id": secondary_department_id,
		"status": int(status),
		"hired_day": hired_day,
		"employment_type": employment_type,
		"assigned_workstation_id": assigned_workstation_id,
		"schedule_id": schedule_id,
		"contract_id": contract_id,
		"base_salary_php": base_salary_php,
		"skill_level_name": skill_level_name,
		"experience_points": experience_points,
		"performance_rating": performance_rating,
		"energy": energy,
		"morale": morale,
		"efficiency": efficiency,
		"current_task_id": current_task_id,
		"current_ai_state": current_ai_state,
	}


static func from_dict(d: Dictionary) -> EmployeeData:
	var e := EmployeeData.new()
	e.employee_id = str(d.get("employee_id", ""))
	e.display_name = str(d.get("display_name", "Staff"))
	e.appearance_model_path = str(d.get("appearance_model_path", ""))
	e.is_rigged_model = bool(d.get("is_rigged_model", false))
	e.role_id = str(d.get("role_id", "nurse"))
	e.primary_department_id = str(d.get("primary_department_id", "general_consultation"))
	e.secondary_department_id = str(d.get("secondary_department_id", ""))
	e.status = clampi(int(d.get("status", 2)), 0, EmploymentStatus.size() - 1) as EmploymentStatus
	e.hired_day = maxi(1, int(d.get("hired_day", 1)))
	e.employment_type = str(d.get("employment_type", "FULL_TIME"))
	e.assigned_workstation_id = str(d.get("assigned_workstation_id", ""))
	e.schedule_id = str(d.get("schedule_id", ""))
	e.contract_id = str(d.get("contract_id", ""))
	e.base_salary_php = maxi(0, int(d.get("base_salary_php", 18000)))
	e.skill_level_name = str(d.get("skill_level_name", "BEGINNER"))
	e.experience_points = maxi(0, int(d.get("experience_points", 0)))
	e.performance_rating = clampf(float(d.get("performance_rating", 75.0)), 0.0, 100.0)
	e.energy = clampf(float(d.get("energy", 100.0)), 0.0, 100.0)
	e.morale = clampf(float(d.get("morale", 80.0)), 0.0, 100.0)
	e.efficiency = clampf(float(d.get("efficiency", 75.0)), 0.0, 100.0)
	e.current_task_id = str(d.get("current_task_id", ""))
	e.current_ai_state = str(d.get("current_ai_state", "OFF_DUTY"))
	return e
