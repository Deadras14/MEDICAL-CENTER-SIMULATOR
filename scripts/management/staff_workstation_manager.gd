class_name StaffWorkstationManager
extends Node
## Manages RHU staff workstations with role compatibility and strict single-occupancy enforcement.

signal workstation_changed(workstation_id: String, employee_id: String)

var _stations: Dictionary = {} # workstation_id -> Dictionary
var invalid_assignment_count: int = 0


func _ready() -> void:
	_register_default_rhu_workstations()


func _register_default_rhu_workstations() -> void:
	register_workstation("ReceptionDesk_01", "RHU Reception Desk", "reception", ["receptionist"], Vector3(-7.5, 0.05, 3.2), 0.0, 1)
	register_workstation("DoctorDesk_01", "Consultation Room 01 Desk", "general_consultation", ["general_physician"], Vector3(-9.15, 0.05, -5.05), 0.0, 1)
	register_workstation("NurseStation_01", "Treatment & Triage Station", "basic_treatment", ["nurse"], Vector3(-5.3, 0.05, -4.2), 0.0, 1)
	register_workstation("DentalWorkstation_01", "Dental Room 01 Chair", "dental", ["dentist"], Vector3(-1.0, 0.05, -5.2), 0.0, 1)
	register_workstation("PharmacyCounter_01", "RHU Pharmacy Dispensing Counter", "pharmacy", ["pharmacist"], Vector3(2.0, 0.05, -4.6), 0.0, 1)
	register_workstation("FacilityCleaningStation_01", "Facility Support Station", "facility_support", ["cleaner", "nurse"], Vector3(6.0, 0.05, -4.5), 0.0, 1)


func register_workstation(ws_id: String, display_name: String, dept_id: String, compatible_roles: Array[String], world_pos: Vector3, face_yaw: float, stage_req: int) -> void:
	_stations[ws_id] = {
		"workstation_id": ws_id,
		"display_name": display_name,
		"department_id": dept_id,
		"compatible_roles": compatible_roles,
		"position": world_pos,
		"face_yaw": face_yaw,
		"stage_required": stage_req,
		"available": true,
		"assigned_employee_id": "",
	}


func assign_employee(ws_id: String, emp: EmployeeData, facility_stage: int = 1) -> Dictionary:
	if emp == null or not emp.is_employed():
		invalid_assignment_count += 1
		return {"ok": false, "error": "Employee is not active."}
	if not _stations.has(ws_id):
		invalid_assignment_count += 1
		return {"ok": false, "error": "Workstation %s does not exist." % ws_id}

	var st: Dictionary = _stations[ws_id]
	if int(st["stage_required"]) > facility_stage:
		invalid_assignment_count += 1
		return {"ok": false, "error": "Workstation %s is locked for Stage %d." % [ws_id, facility_stage]}
	if not (st["compatible_roles"] as Array).has(emp.role_id):
		invalid_assignment_count += 1
		return {"ok": false, "error": "Role '%s' is not compatible with %s." % [emp.role_id, ws_id]}
	if not bool(st["available"]) and str(st["assigned_employee_id"]) != emp.employee_id:
		invalid_assignment_count += 1
		return {"ok": false, "error": "Workstation %s is already occupied by %s." % [ws_id, str(st["assigned_employee_id"])]}

	# Release any previous workstation held by this employee
	release_employee_workstation(emp.employee_id)

	st["available"] = false
	st["assigned_employee_id"] = emp.employee_id
	emp.assigned_workstation_id = ws_id
	workstation_changed.emit(ws_id, emp.employee_id)
	return {"ok": true, "error": "", "workstation": st}


func release_employee_workstation(employee_id: String) -> void:
	for ws_id in _stations:
		if str(_stations[ws_id]["assigned_employee_id"]) == employee_id:
			_stations[ws_id]["assigned_employee_id"] = ""
			_stations[ws_id]["available"] = true
			workstation_changed.emit(ws_id, "")


func find_available_workstation_for_role(role_id: String, facility_stage: int = 1) -> String:
	var keys := _stations.keys()
	keys.sort()
	for ws_id in keys:
		var st: Dictionary = _stations[ws_id]
		if bool(st["available"]) and int(st["stage_required"]) <= facility_stage and (st["compatible_roles"] as Array).has(role_id):
			return ws_id
	return ""


func get_workstation(ws_id: String) -> Dictionary:
	return _stations.get(ws_id, {})


func get_all_workstations() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var keys := _stations.keys()
	keys.sort()
	for k in keys:
		out.append(_stations[k])
	return out


func reset_all() -> void:
	for ws_id in _stations:
		_stations[ws_id]["assigned_employee_id"] = ""
		_stations[ws_id]["available"] = true
	invalid_assignment_count = 0
