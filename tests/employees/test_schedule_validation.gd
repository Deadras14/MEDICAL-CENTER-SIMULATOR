extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	var e1: EmployeeData = em.hire_role_direct("receptionist", "Rec 1")["employee"]
	var ok := em.schedule_mgr.set_schedule(e1.employee_id, [0, 1, 2, 3, 4], 420, 900, 720, 30, "reception", "ReceptionDesk_01")
	assert_fn.call(bool(ok["ok"]), "ScheduleValidation: accepts valid Mon-Fri 07:00-15:00 shift")
	# End before start rejected
	var bad1 := em.schedule_mgr.set_schedule(e1.employee_id, [0], 900, 420, 720, 30, "reception", "")
	assert_fn.call(not bool(bad1["ok"]), "ScheduleValidation: rejects shift end before start")
	# Closed Sunday rejected
	var bad2 := em.schedule_mgr.set_schedule(e1.employee_id, [6], 480, 720, 600, 15, "reception", "")
	assert_fn.call(not bool(bad2["ok"]), "ScheduleValidation: rejects shift on closed Sunday")
	# Workstation conflict rejected
	var e2: EmployeeData = em.hire_role_direct("receptionist", "Rec 2")["employee"]
	var conflict := em.schedule_mgr.set_schedule(e2.employee_id, [0, 1], 480, 840, 660, 30, "reception", "ReceptionDesk_01")
	assert_fn.call(not bool(conflict["ok"]), "ScheduleValidation: blocks conflicting workstation schedule overlap")
