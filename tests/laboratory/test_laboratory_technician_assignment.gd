extends RefCounted
static func run(dm: DiagnosticOrderManager, em: EmployeeManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	var o: LaboratoryOrderData = dm.lab_order_mgr.create_order("RHU-000002", "Juan Dela Cruz", "VIS-L002", "LAB-GENERAL")["order"]
	var fail := dm.lab_order_mgr.assign_technician(o.order_id)
	assert_fn.call(not bool(fail.get("ok", false)), "LabTechAssign: rejects when no lab technician hired")
	var h: Dictionary = em.hire_role_direct("lab_technician", "Tech. Ana Reyes")
	var emp: EmployeeData = h["employee"]
	emp.status = EmployeeData.EmploymentStatus.ON_BREAK
	var brk := dm.lab_order_mgr.assign_technician(o.order_id)
	assert_fn.call(not bool(brk.get("ok", false)), "LabTechAssign: rejects lab technician currently on break")
	emp.status = EmployeeData.EmploymentStatus.ON_DUTY
	var ok := dm.lab_order_mgr.assign_technician(o.order_id)
	assert_fn.call(bool(ok.get("ok", false)), "LabTechAssign: assigns on-duty available lab technician")
