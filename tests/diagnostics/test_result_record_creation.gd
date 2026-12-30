extends RefCounted
static func run(dm: DiagnosticOrderManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all(1)
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("diagnostic_technician", "Tech. Paulo Diaz")
	var o: DiagnosticOrderData = dm.create_order("RHU-000013", "Daniel Torres", "VIS-D105", "DIA-ECG", "", 1)["order"]
	dm.assign_technician(o.order_id)
	dm.prepare_and_reserve(o.order_id, 1)
	dm.start_service(o.order_id)
	dm.advance_progress(o.order_id, 100.0)
	var cres := dm.complete_order(o.order_id)
	assert_fn.call(bool(cres.get("ok", false)) and not o.result_id.is_empty(), "DiagResult: creates fictional RES- result record")
	var r: DiagnosticResultData = cres["result"]
	var d := r.to_dict()
	assert_fn.call(not d.has("diagnosis") and not d.has("clinical_reading"), "DiagResult: strictly non-clinical (no diagnosis or clinical measurement fields)")
	assert_fn.call(dm.equipment_mgr.get_equipment("EQ-ECG-01").status == DiagnosticEquipmentData.EquipmentStatus.AVAILABLE, "DiagResult: releases ECG equipment back to AVAILABLE")
