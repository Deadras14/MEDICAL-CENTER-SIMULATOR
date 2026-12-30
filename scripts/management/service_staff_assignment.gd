class_name ServiceStaffAssignment
extends Node
## Connects Phase 4 ConsultationManager to Phase 5 EmployeeManager (with fallback roster when no staff hired yet).

var _employee_mgr: Node = null
var _assigned_emp_by_room: Dictionary = {}

var _fallback_roster: Dictionary = {
	"stf_001": {"staff_id": "stf_001", "display_name": "Dr. Elena Bautista", "role": "PHYSICIAN", "compatible_departments": ["general_consultation", "preventive"], "is_rigged": false, "available": true, "assigned_room": ""},
	"stf_002": {"staff_id": "stf_002", "display_name": "Nurse Paolo Cruz", "role": "NURSE", "compatible_departments": ["basic_treatment", "general_consultation"], "is_rigged": false, "available": true, "assigned_room": ""},
	"stf_004": {"staff_id": "stf_004", "display_name": "Dr. Miguel Soriano, DMD", "role": "DENTIST", "compatible_departments": ["dental"], "is_rigged": false, "available": true, "assigned_room": ""},
}


func bind_employee_manager(emp_mgr: Node) -> void:
	_employee_mgr = emp_mgr


func find_available_staff_for_department(department_id: String) -> String:
	# Prefer hired on-duty Phase 5 employees when EmployeeManager has active staff
	if _employee_mgr != null and _employee_mgr.has_method("get_all_employees"):
		var hired: Array = _employee_mgr.call("get_all_employees", false)
		if not hired.is_empty():
			for e in hired:
				var emp: EmployeeData = e
				if emp.is_available_for_work() and emp.current_task_id.is_empty() and (emp.primary_department_id == department_id or emp.secondary_department_id == department_id):
					return emp.employee_id
			return ""

	var keys := _fallback_roster.keys()
	keys.sort()
	for sid in keys:
		var s: Dictionary = _fallback_roster[sid]
		if bool(s["available"]) and (s["compatible_departments"] as Array).has(department_id):
			return sid
	return ""


func assign_staff(staff_id: String, room_id: String) -> bool:
	if _employee_mgr != null and _employee_mgr.has_method("get_employee"):
		var emp: EmployeeData = _employee_mgr.call("get_employee", staff_id)
		if emp != null:
			if not emp.is_available_for_work() or not emp.current_task_id.is_empty():
				return false
			var tmgr: EmployeeTaskManager = _employee_mgr.get("task_mgr")
			var t := tmgr.create_task("CONSULTATION_ENCOUNTER", emp.role_id, Vector3.ZERO, room_id, 1, room_id)
			var res := tmgr.assign_task(str(t["task_id"]), emp)
			if bool(res["ok"]):
				_assigned_emp_by_room[staff_id] = str(t["task_id"])
				return true
			return false

	if not _fallback_roster.has(staff_id):
		return false
	var s: Dictionary = _fallback_roster[staff_id]
	if not bool(s["available"]):
		return false
	s["available"] = false
	s["assigned_room"] = room_id
	return true


func release_staff(staff_id: String) -> void:
	if _employee_mgr != null and _employee_mgr.has_method("get_employee"):
		var emp: EmployeeData = _employee_mgr.call("get_employee", staff_id)
		if emp != null:
			var tid := str(_assigned_emp_by_room.get(staff_id, emp.current_task_id))
			if not tid.is_empty():
				var tmgr: EmployeeTaskManager = _employee_mgr.get("task_mgr")
				tmgr.complete_task(tid, emp)
				var pmgr: EmployeePerformanceManager = _employee_mgr.get("performance_mgr")
				pmgr.record_task_completed(emp, 25)
			_assigned_emp_by_room.erase(staff_id)
			return

	if _fallback_roster.has(staff_id):
		_fallback_roster[staff_id]["available"] = true
		_fallback_roster[staff_id]["assigned_room"] = ""


func release_all() -> void:
	_assigned_emp_by_room.clear()
	for sid in _fallback_roster:
		_fallback_roster[sid]["available"] = true
		_fallback_roster[sid]["assigned_room"] = ""


func get_staff_info(staff_id: String) -> Dictionary:
	if _employee_mgr != null and _employee_mgr.has_method("get_employee"):
		var emp: EmployeeData = _employee_mgr.call("get_employee", staff_id)
		if emp != null:
			return emp.to_dict()
	return _fallback_roster.get(staff_id, {})
