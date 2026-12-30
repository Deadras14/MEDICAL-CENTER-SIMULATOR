extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	var emp: EmployeeData = em.hire_role_direct("receptionist", "Term Rec")["employee"]
	var ws := emp.assigned_workstation_id
	var res := em.terminate_employee(emp.employee_id)
	assert_fn.call(bool(res["ok"]) and emp.status == EmployeeData.EmploymentStatus.TERMINATED, "EmployeeTermination: marks employee TERMINATED")
	assert_fn.call(bool(em.workstation_mgr.get_workstation(ws)["available"]), "EmployeeTermination: releases assigned workstation")
	assert_fn.call(em.get_employee(emp.employee_id) != null, "EmployeeTermination: preserves historical employee record")
