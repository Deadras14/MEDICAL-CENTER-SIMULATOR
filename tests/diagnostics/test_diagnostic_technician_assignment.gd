extends RefCounted
static func run(dm: DiagnosticOrderManager, em: EmployeeManager, assert_fn: Callable) -> void:
	dm.clear_all(1)
	em.clear_all()
	var o: DiagnosticOrderData = dm.create_order("RHU-000011", "Mark Villanueva", "VIS-D103", "DIA-ECG", "", 1)["order"]
	var fail := dm.assign_technician(o.order_id)
	assert_fn.call(not bool(fail.get("ok", false)), "DiagTechAssign: rejects when no diagnostic technician hired")
	var h: Dictionary = em.hire_role_direct("diagnostic_technician", "Tech. Paulo Diaz")
	var emp: EmployeeData = h["employee"]
	emp.status = EmployeeData.EmploymentStatus.OFF_DUTY
	var off := dm.assign_technician(o.order_id)
	assert_fn.call(not bool(off.get("ok", false)), "DiagTechAssign: rejects off-duty diagnostic technician")
	emp.status = EmployeeData.EmploymentStatus.ON_DUTY
	var ok := dm.assign_technician(o.order_id)
	assert_fn.call(bool(ok.get("ok", false)), "DiagTechAssign: assigns on-duty diagnostic technician")
