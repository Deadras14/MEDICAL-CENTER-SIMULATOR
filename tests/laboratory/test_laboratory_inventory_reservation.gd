extends RefCounted
static func run(dm: DiagnosticOrderManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("lab_technician", "Tech. Ana Reyes")
	var before := pm.inv_mgr.get_item("PHR-000006").total_stock
	var o: LaboratoryOrderData = dm.lab_order_mgr.create_order("RHU-000005", "Rosa Lim", "VIS-L005", "LAB-GENERAL")["order"]
	dm.lab_order_mgr.assign_technician(o.order_id)
	var prep := dm.lab_order_mgr.prepare_and_reserve(o.order_id)
	assert_fn.call(bool(prep.get("ok", false)) and pm.inv_mgr.get_item("PHR-000006").reserved_stock == 1, "LabInv: reserves 1 unit via Phase 6 InventoryManager")
	dm.lab_order_mgr.start_service(o.order_id)
	dm.lab_order_mgr.complete_order(o.order_id)
	assert_fn.call(pm.inv_mgr.get_item("PHR-000006").total_stock == before - 1 and pm.inv_mgr.get_item("PHR-000006").reserved_stock == 0, "LabInv: deducts exactly 1 unit once on completion")
