extends RefCounted
static func run(dm: DiagnosticOrderManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all(1)
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("diagnostic_technician", "Tech. Paulo Diaz")
	var before := pm.inv_mgr.get_item("PHR-000008").total_stock
	var o: DiagnosticOrderData = dm.create_order("RHU-000014", "Grace Morales", "VIS-D106", "DIA-ECG", "", 1)["order"]
	dm.assign_technician(o.order_id)
	dm.prepare_and_reserve(o.order_id, 1)
	var cancel := dm.cancel_order(o.order_id)
	assert_fn.call(bool(cancel.get("ok", false)), "DiagCancel: cancels active diagnostic order")
	assert_fn.call(dm.equipment_mgr.get_equipment("EQ-ECG-01").status == DiagnosticEquipmentData.EquipmentStatus.AVAILABLE, "DiagCancel: releases ECG equipment immediately")
	assert_fn.call(pm.inv_mgr.get_item("PHR-000008").total_stock == before and pm.inv_mgr.get_item("PHR-000008").reserved_stock == 0, "DiagCancel: releases reserved supply with zero deduction")
