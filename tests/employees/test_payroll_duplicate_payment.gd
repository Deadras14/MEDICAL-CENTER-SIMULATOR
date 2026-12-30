extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	var emp: EmployeeData = em.hire_role_direct("nurse", "DupPay Nurse")["employee"]
	var ctr := em.contract_mgr.get_active_contract_for_employee(emp.employee_id)
	var p1 := em.payroll_mgr.confirm_payment(emp, ctr, "day_0001")
	var p2 := em.payroll_mgr.confirm_payment(emp, ctr, "day_0001")
	assert_fn.call(bool(p1["ok"]) and not bool(p2["ok"]), "PayrollDupPayment: blocks duplicate payment for same period")
