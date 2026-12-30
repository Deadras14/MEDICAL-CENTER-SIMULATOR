extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	var emp: EmployeeData = em.hire_role_direct("general_physician", "Pay Doc")["employee"]
	var ctr := em.contract_mgr.get_active_contract_for_employee(emp.employee_id)
	var prev := em.payroll_mgr.preview_payroll(em.get_all_employees(false), em.contract_mgr, "day_0001")
	assert_fn.call(prev.size() == 1 and int(prev[0]["total_payable_php"]) == ctr.base_salary_php, "PayrollCalc: previews exact contract salary in PHP")
	var pay := em.payroll_mgr.confirm_payment(emp, ctr, "day_0001", 1000, 0)
	assert_fn.call(bool(pay["ok"]) and int(pay["record"]["total_paid_php"]) == ctr.base_salary_php + 1000, "PayrollCalc: posts payroll with adjustments cleanly")
