extends RefCounted
static func run(pm: PharmacyManager, em: EmployeeManager, assert_fn: Callable) -> void:
	pm.clear_all()
	em.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	var r := pm.so_mgr.create_service_order("RHU-000004", "Liza Gomez", "VIS-000013", [{"item_id": "PHR-000001", "quantity": 2}])
	var oid := (r["order"] as PharmacyServiceOrderData).service_order_id
	var no_ph := pm.so_mgr.assign_pharmacist(oid)
	assert_fn.call(not no_ph["ok"] and str(no_ph["error"]) == "NO PHARMACIST AVAILABLE", "PharmacistAssign: reports NO PHARMACIST AVAILABLE when none hired")
	var h := em.hire_role_direct("pharmacist", "RPh. Elena Mendoza")
	assert_fn.call(h["ok"], "PharmacistAssign: hires Stage 1 pharmacist cleanly")
	var ares := pm.so_mgr.assign_pharmacist(oid)
	assert_fn.call(ares["ok"], "PharmacistAssign: assigns on-duty pharmacist and creates task")
	pm.so_mgr.prepare_order(oid, false)
	pm.so_mgr.complete_handover(oid)
	var ph: EmployeeData = h["employee"]
	assert_fn.call(ph.current_task_id.is_empty(), "PharmacistAssign: completes task and releases pharmacist after handover")
