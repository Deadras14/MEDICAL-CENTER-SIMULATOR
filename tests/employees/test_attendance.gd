extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	var emp: EmployeeData = em.hire_role_direct("nurse", "Attend Nurse")["employee"]
	em.schedule_mgr.set_schedule(emp.employee_id, [0, 1, 2, 3, 4], 420, 900, 720, 30, "basic_treatment", "")
	var sch := em.schedule_mgr.get_schedule(emp.employee_id)
	# Shift start 07:00 (420) -> PRESENT / ON_DUTY
	var st1 := em.attendance_mgr.evaluate_employee(emp, sch, 1, 420)
	assert_fn.call(st1 == EmployeeAttendanceManager.AttendanceStatus.PRESENT and emp.status == EmployeeData.EmploymentStatus.ON_DUTY, "Attendance: clocks in ON_DUTY at shift start")
	# Break 12:00 (720) -> ON_BREAK
	var st2 := em.attendance_mgr.evaluate_employee(emp, sch, 1, 725)
	assert_fn.call(st2 == EmployeeAttendanceManager.AttendanceStatus.ON_BREAK and emp.status == EmployeeData.EmploymentStatus.ON_BREAK, "Attendance: enters ON_BREAK during break window")
	# Shift end 15:00 (900) -> CLOCKED_OUT / OFF_DUTY
	var st3 := em.attendance_mgr.evaluate_employee(emp, sch, 1, 905)
	assert_fn.call(st3 == EmployeeAttendanceManager.AttendanceStatus.CLOCKED_OUT and emp.status == EmployeeData.EmploymentStatus.OFF_DUTY, "Attendance: clocks out OFF_DUTY at shift end")
