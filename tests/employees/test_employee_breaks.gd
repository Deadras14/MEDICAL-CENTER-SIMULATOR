extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	var emp: EmployeeData = em.hire_role_direct("nurse", "Break Nurse")["employee"]
	emp.energy = 60.0
	# Active encounter blocks break
	var blocked := em.break_mgr.start_break(emp, em.task_mgr, true)
	assert_fn.call(not bool(blocked["ok"]), "EmployeeBreaks: does not interrupt active patient encounter")
	# Normal break starts -> recovers energy -> ends cleanly
	var ok := em.break_mgr.start_break(emp, em.task_mgr, false)
	assert_fn.call(bool(ok["ok"]) and emp.status == EmployeeData.EmploymentStatus.ON_BREAK, "EmployeeBreaks: enters ON_BREAK")
	em.break_mgr.tick_break_recovery(emp, 10.0)
	assert_fn.call(emp.energy > 60.0, "EmployeeBreaks: gradually recovers energy during break")
	assert_fn.call(em.break_mgr.end_break(emp) and emp.status == EmployeeData.EmploymentStatus.ON_DUTY, "EmployeeBreaks: returns ON_DUTY after break")
