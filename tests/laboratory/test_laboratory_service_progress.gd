extends RefCounted
static func run(dm: DiagnosticOrderManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("lab_technician", "Tech. Ana Reyes")
	var o: LaboratoryOrderData = dm.lab_order_mgr.create_order("RHU-000003", "Liza Bautista", "VIS-L003", "LAB-GENERAL")["order"]
	dm.lab_order_mgr.assign_technician(o.order_id)
	dm.lab_order_mgr.prepare_and_reserve(o.order_id)
	var st := dm.lab_order_mgr.start_service(o.order_id)
	assert_fn.call(bool(st.get("ok", false)), "LabProgress: starts abstract laboratory activity")
	for _i in range(4):
		dm.lab_order_mgr.advance_progress(o.order_id, 25.0)
	assert_fn.call(o.progress_pct >= 100.0 and o.state == LaboratoryOrderData.OrderState.RESULT_PENDING, "LabProgress: reaches 100% and enters RESULT_PENDING")
