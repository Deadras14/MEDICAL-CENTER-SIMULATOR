extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	var rep0 := em.staffing_mgr.evaluate_department("general_consultation", em.get_all_employees(false), 1)
	assert_fn.call(rep0["status"] == DepartmentStaffingManager.StaffingStatus.NO_EMPLOYEE_AVAILABLE, "DeptAssignment: empty dept reports NO_EMPLOYEE_AVAILABLE")
	em.hire_role_direct("general_physician", "Dr. Bautista")
	var rep1 := em.staffing_mgr.evaluate_department("general_consultation", em.get_all_employees(false), 1)
	assert_fn.call(rep1["status"] == DepartmentStaffingManager.StaffingStatus.FULLY_STAFFED, "DeptAssignment: hired physician makes dept FULLY_STAFFED")
	var locked := em.staffing_mgr.evaluate_department("laboratory", em.get_all_employees(false), 1)
	assert_fn.call(locked["status"] == DepartmentStaffingManager.StaffingStatus.LOCKED, "DeptAssignment: Stage 2 lab reports LOCKED in Stage 1")
