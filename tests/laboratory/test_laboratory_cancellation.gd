extends RefCounted
static func run(dm: DiagnosticOrderManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("lab_technician", "Tech. Ana Reyes")
	var before := pm.inv_mgr.get_item("PHR-000006").total_stock
	var o: LaboratoryOrderData = dm.lab_order_mgr.create_order("RHU-000006", "Mateo Ramos", "VIS-L006", "LAB-GENERAL")["order"]
	dm.lab_order_mgr.assign_technician(o.order_id)
	dm.lab_order_mgr.prepare_and_reserve(o.order_id)
	var cancel := dm.lab_order_mgr.cancel_order(o.order_id)
	assert_fn.call(bool(cancel.get("ok", false)), "LabCancel: cancels active laboratory order")
	assert_fn.call(pm.inv_mgr.get_item("PHR-000006").total_stock == before and pm.inv_mgr.get_item("PHR-000006").reserved_stock == 0, "LabCancel: releases reserved supply without deduction")
	var bad_done := dm.lab_order_mgr.complete_order(o.order_id)
	assert_fn.call(not bool(bad_done.get("ok", false)), "LabCancel: blocks completing a cancelled order")
