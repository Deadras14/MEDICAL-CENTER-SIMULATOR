class_name DepartmentStaffingManager
extends Node
## Evaluates department staffing coverage (FULLY_STAFFED, PARTIALLY_STAFFED, NO_EMPLOYEE_AVAILABLE, NOT_OPERATIONAL, LOCKED).

enum StaffingStatus {
	FULLY_STAFFED,
	PARTIALLY_STAFFED,
	NO_EMPLOYEE_AVAILABLE,
	NOT_OPERATIONAL,
	LOCKED,
}

# Configurable Stage 1 RHU target positions per department (game balance values)
var department_requirements: Dictionary = {
	"reception": {"display_name": "Reception & Registration", "required": 1, "stage_req": 1},
	"general_consultation": {"display_name": "General Consultation", "required": 1, "stage_req": 1},
	"basic_treatment": {"display_name": "Basic Treatment", "required": 1, "stage_req": 1},
	"dental": {"display_name": "Dental Care", "required": 1, "stage_req": 1},
	"facility_support": {"display_name": "Facility Support", "required": 1, "stage_req": 1},
	"pharmacy": {"display_name": "Expanded Pharmacy", "required": 1, "stage_req": 2},
	"laboratory": {"display_name": "Diagnostic Laboratory", "required": 1, "stage_req": 2},
}


func evaluate_department(dept_id: String, employees: Array[EmployeeData], facility_stage: int = 1) -> Dictionary:
	if not department_requirements.has(dept_id):
		return {"department_id": dept_id, "display_name": dept_id, "status": StaffingStatus.NOT_OPERATIONAL, "status_label": "NOT_OPERATIONAL", "filled": 0, "required": 0, "on_duty": 0, "vacant": 0}
	var cfg: Dictionary = department_requirements[dept_id]
	var req := int(cfg["required"])
	if int(cfg["stage_req"]) > facility_stage:
		return {"department_id": dept_id, "display_name": cfg["display_name"], "status": StaffingStatus.LOCKED, "status_label": "LOCKED", "filled": 0, "required": req, "on_duty": 0, "vacant": req}

	var filled := 0
	var on_duty := 0
	for e in employees:
		if e.is_employed() and (e.primary_department_id == dept_id or e.secondary_department_id == dept_id):
			filled += 1
			if e.is_available_for_work():
				on_duty += 1

	var st := StaffingStatus.NO_EMPLOYEE_AVAILABLE
	if on_duty >= req:
		st = StaffingStatus.FULLY_STAFFED
	elif on_duty > 0 or filled > 0:
		st = StaffingStatus.PARTIALLY_STAFFED

	return {
		"department_id": dept_id,
		"display_name": cfg["display_name"],
		"status": st,
		"status_label": StaffingStatus.keys()[st],
		"filled": filled,
		"required": req,
		"vacant": maxi(0, req - filled),
		"on_duty": on_duty,
	}


func get_all_department_reports(employees: Array[EmployeeData], facility_stage: int = 1) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var keys := department_requirements.keys()
	keys.sort()
	for k in keys:
		out.append(evaluate_department(k, employees, facility_stage))
	return out
