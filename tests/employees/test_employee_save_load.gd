extends RefCounted


static func run(em: EmployeeManager, assert_fn: Callable) -> void:
	em.data_dir_override = "user://qa_medical_center_data/"
	em.clear_all()
	var e1: EmployeeData = em.hire_role_direct("receptionist", "Persist Rec")["employee"]
	var e2: EmployeeData = em.hire_role_direct("general_physician", "Persist Doc")["employee"]
	var ctr := em.contract_mgr.get_active_contract_for_employee(e1.employee_id)
	em.payroll_mgr.confirm_payment(e1, ctr, "day_0001")
	assert_fn.call(em.save_all_employee_data(), "EmployeeSaveLoad: saves all 8 employee JSON files offline")

	var res := em.load_all_employee_data()
	assert_fn.call(int(res["employees"]) == 2 and em.get_active_workforce_count() == 2, "EmployeeSaveLoad: reloads exact 2 employees without duplicates")
	assert_fn.call(int(res["contracts"]) == 2 and int(res["schedules"]) == 2 and int(res["payroll"]) == 1, "EmployeeSaveLoad: restores contracts, schedules, and payroll history")
	# Reload a second time -> still 2 employees (zero duplicates)
	var res2 := em.load_all_employee_data()
	assert_fn.call(int(res2["employees"]) == 2 and em.get_active_workforce_count() == 2, "EmployeeSaveLoad: repeated load produces zero duplicates")
