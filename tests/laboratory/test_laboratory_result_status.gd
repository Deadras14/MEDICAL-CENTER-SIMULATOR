extends RefCounted
static func run(dm: DiagnosticOrderManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("lab_technician", "Tech. Ana Reyes")
	var o: LaboratoryOrderData = dm.lab_order_mgr.create_order("RHU-000004", "Pedro Garcia", "VIS-L004", "LAB-GENERAL")["order"]
	dm.lab_order_mgr.assign_technician(o.order_id)
	dm.lab_order_mgr.prepare_and_reserve(o.order_id)
	dm.lab_order_mgr.start_service(o.order_id)
	dm.lab_order_mgr.advance_progress(o.order_id, 100.0)
	var cres := dm.lab_order_mgr.complete_order(o.order_id)
	assert_fn.call(bool(cres.get("ok", false)) and not o.result_id.is_empty(), "LabResult: generates RES- fictional result-status record on completion")
	var r: DiagnosticResultData = cres["result"]
	assert_fn.call(r.patient_id == "RHU-000004" and r.visit_id == "VIS-L004", "LabResult: links patient_id & visit_id cleanly")
	var vres := dm.result_mgr.verify_and_release_result(r.result_id)
	assert_fn.call(bool(vres.get("ok", false)) and r.verified and r.released, "LabResult: completes administrative verification & release")
