extends RefCounted
static func run(dm: DiagnosticOrderManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all(1)
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("diagnostic_technician", "Tech. Paulo Diaz")
	var o: DiagnosticOrderData = dm.create_order("RHU-000012", "Sofia Aquino", "VIS-D104", "DIA-ECG", "", 1)["order"]
	dm.assign_technician(o.order_id)
	var prep := dm.prepare_and_reserve(o.order_id, 1)
	assert_fn.call(bool(prep.get("ok", false)), "DiagProgress: reserves ECG & supply cleanly")
	dm.start_service(o.order_id)
	for _i in range(4):
		dm.advance_progress(o.order_id, 25.0)
	assert_fn.call(o.progress_pct >= 100.0 and o.state == DiagnosticOrderData.OrderState.RESULT_PENDING, "DiagProgress: reaches 100% abstract progress")
