class_name EmployeeRecruitmentManager
extends Node
## Manages candidate pool generation, role filtering, hiring validation, duplicate prevention, and capacity limits.

signal candidates_refreshed()
signal employee_hired(employee: EmployeeData, contract: EmployeeContractData)
signal hiring_rejected(reason: String)

const NAMES_POOL: Array[String] = [
	"Dr. Elena Bautista", "Dr. Ramon Santos", "Nurse Angelica Dizon", "Nurse Paolo Cruz",
	"Dr. Miguel Soriano", "RPh. Liza Mercado", "Carlo Mendoza", "Sofia Villanueva",
	"Diego Aquino", "Patricia Reyes", "Jerome Pascual", "Camille Ocampo",
]

var _candidates: Dictionary = {} # candidate_id -> Dictionary
var next_candidate_number: int = 1
var next_employee_number: int = 1
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func generate_candidates(count: int = 6, facility_stage: int = 1) -> Array[Dictionary]:
	_candidates.clear()
	var roles := EmployeeRoleCatalog.get_unlocked_roles(facility_stage)
	if roles.is_empty():
		return []

	var out: Array[Dictionary] = []
	for i in range(count):
		var role := roles[i % roles.size()]
		var cid := "CAN-%06d" % next_candidate_number
		next_candidate_number += 1
		var app_path := role.appearance_paths[i % role.appearance_paths.size()] if not role.appearance_paths.is_empty() else ""
		var cand := {
			"candidate_id": cid,
			"display_name": NAMES_POOL[(next_candidate_number + i) % NAMES_POOL.size()],
			"role_id": role.role_id,
			"role_name": role.display_name,
			"department_id": role.eligible_department,
			"appearance_path": app_path,
			"is_rigged": role.is_rigged_appearance,
			"requested_salary_php": role.default_salary_php,
			"experience_xp": _rng.randi_range(0, 140),
			"employment_type": int(EmployeeContractData.EmploymentType.FULL_TIME),
			"available": true,
		}
		_candidates[cid] = cand
		out.append(cand)
	candidates_refreshed.emit()
	return out


func get_candidates(role_filter: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var keys := _candidates.keys()
	keys.sort()
	for cid in keys:
		var c: Dictionary = _candidates[cid]
		if bool(c.get("available", false)) and (role_filter.is_empty() or c["role_id"] == role_filter):
			out.append(c)
	return out


func reject_candidate(candidate_id: String) -> bool:
	if not _candidates.has(candidate_id):
		return false
	_candidates[candidate_id]["available"] = false
	candidates_refreshed.emit()
	return true


func hire_candidate(candidate_id: String, current_workforce_count: int, max_capacity: int, facility_stage: int, contract_mgr: EmployeeContractManager, schedule_mgr: EmployeeScheduleManager, emp_type: EmployeeContractData.EmploymentType = EmployeeContractData.EmploymentType.FULL_TIME) -> Dictionary:
	if not _candidates.has(candidate_id):
		return _fail("Candidate %s not found." % candidate_id)
	var cand: Dictionary = _candidates[candidate_id]
	if not bool(cand.get("available", false)):
		return _fail("Candidate %s is no longer available (already hired or rejected)." % candidate_id)

	var role_id := str(cand["role_id"])
	if not EmployeeRoleCatalog.is_role_unlocked(role_id, facility_stage):
		return _fail("Role '%s' is locked for Stage %d." % [role_id, facility_stage])

	if current_workforce_count >= max_capacity:
		return _fail("Facility staffing capacity reached (%d / %d). Upgrade facility to hire more staff." % [current_workforce_count, max_capacity])

	var salary := int(cand["requested_salary_php"])
	if salary <= 0:
		return _fail("Invalid salary configuration.")

	var eid := "EMP-%06d" % next_employee_number
	next_employee_number += 1

	var emp := EmployeeData.new()
	emp.employee_id = eid
	emp.display_name = str(cand["display_name"])
	emp.appearance_model_path = str(cand["appearance_path"])
	emp.is_rigged_model = bool(cand["is_rigged"])
	emp.role_id = role_id
	emp.primary_department_id = str(cand["department_id"])
	emp.status = EmployeeData.EmploymentStatus.ON_DUTY
	emp.hired_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	emp.employment_type = EmployeeContractData.EmploymentType.keys()[int(emp_type)]
	emp.base_salary_php = salary
	emp.experience_points = int(cand["experience_xp"])
	emp.skill_level_name = EmployeeSkillData.get_tier_name(emp.experience_points)

	var contract := contract_mgr.create_contract(eid, role_id, emp.primary_department_id, salary, emp_type)
	if contract != null:
		emp.contract_id = contract.contract_id

	if schedule_mgr != null:
		var sres := schedule_mgr.set_schedule(eid, [0, 1, 2, 3, 4], 420, 900, 720, 30, emp.primary_department_id, "")
		if bool(sres["ok"]):
			emp.schedule_id = (sres["schedule"] as EmployeeScheduleData).schedule_id

	cand["available"] = false
	employee_hired.emit(emp, contract)
	candidates_refreshed.emit()
	return {"ok": true, "error": "", "employee": emp, "contract": contract}


func hire_role_direct(role_id: String, display_name: String, current_workforce_count: int, max_capacity: int, facility_stage: int, contract_mgr: EmployeeContractManager, schedule_mgr: EmployeeScheduleManager) -> Dictionary:
	if not EmployeeRoleCatalog.is_role_unlocked(role_id, facility_stage):
		return _fail("Role '%s' is locked for Stage %d." % [role_id, facility_stage])
	if current_workforce_count >= max_capacity:
		return _fail("Facility staffing capacity reached (%d / %d)." % [current_workforce_count, max_capacity])
	var role := EmployeeRoleCatalog.get_role(role_id)
	var cid := "CAN-%06d" % next_candidate_number
	next_candidate_number += 1
	_candidates[cid] = {
		"candidate_id": cid,
		"display_name": display_name,
		"role_id": role.role_id,
		"role_name": role.display_name,
		"department_id": role.eligible_department,
		"appearance_path": role.appearance_paths[0] if not role.appearance_paths.is_empty() else "",
		"is_rigged": role.is_rigged_appearance,
		"requested_salary_php": role.default_salary_php,
		"experience_xp": 0,
		"employment_type": int(EmployeeContractData.EmploymentType.FULL_TIME),
		"available": true,
	}
	return hire_candidate(cid, current_workforce_count, max_capacity, facility_stage, contract_mgr, schedule_mgr)


func clear_all() -> void:
	_candidates.clear()
	next_candidate_number = 1
	next_employee_number = 1


func _fail(msg: String) -> Dictionary:
	hiring_rejected.emit(msg)
	return {"ok": false, "error": msg, "employee": null}
