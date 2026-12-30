extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	var r1 := em.hire_role_direct("receptionist", "Staff One")
	var r2 := em.hire_role_direct("nurse", "Staff Two")
	assert_fn.call(bool(r1["ok"]) and (r1["employee"] as EmployeeData).employee_id == "EMP-000001", "EmployeeIDGen: assigns EMP-000001")
	assert_fn.call(bool(r2["ok"]) and (r2["employee"] as EmployeeData).employee_id == "EMP-000002", "EmployeeIDGen: assigns unique EMP-000002")
