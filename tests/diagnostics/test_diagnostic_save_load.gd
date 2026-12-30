extends RefCounted
static func run(dm: DiagnosticOrderManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	var test_dir := "user://phase8_test_save/"
	dm.clear_all(1)
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("lab_technician", "Tech. Ana Reyes")
	em.hire_role_direct("diagnostic_technician", "Tech. Paulo Diaz")

	var lo: LaboratoryOrderData = dm.lab_order_mgr.create_order("RHU-000020", "Lina Soriano", "VIS-S1", "LAB-GENERAL")["order"]
	dm.lab_order_mgr.assign_technician(lo.order_id)
	dm.lab_order_mgr.prepare_and_reserve(lo.order_id)
	dm.lab_order_mgr.start_service(lo.order_id)

	var dio: DiagnosticOrderData = dm.create_order("RHU-000021", "Rico Salazar", "VIS-S2", "DIA-ECG", "", 1)["order"]
	dm.assign_technician(dio.order_id)
	dm.prepare_and_reserve(dio.order_id, 1)
	dm.start_service(dio.order_id)

	var saved := dm.save_all_phase8_data(test_dir)
	assert_fn.call(saved, "DiagSaveLoad: saves all 7 Phase 8 JSON files offline")
	dm.clear_all(1)
	var loaded := dm.load_all_phase8_data(test_dir)
	assert_fn.call(loaded, "DiagSaveLoad: reloads Phase 8 JSON files cleanly")
	var rlo := dm.lab_order_mgr.get_order(lo.order_id)
	var rdio := dm.get_order(dio.order_id)
	assert_fn.call(rlo != null and rlo.state == LaboratoryOrderData.OrderState.READY, "DiagSaveLoad: interrupted lab order recovers safely to READY (not auto-completed)")
	assert_fn.call(rdio != null and rdio.state == DiagnosticOrderData.OrderState.READY, "DiagSaveLoad: interrupted diagnostic order recovers safely to READY (not auto-completed)")
	dm.load_all_phase8_data(test_dir)
	assert_fn.call(dm.lab_order_mgr.get_all_orders().size() == 1 and dm.get_all_orders().size() == 1, "DiagSaveLoad: repeated load produces zero duplicates")
