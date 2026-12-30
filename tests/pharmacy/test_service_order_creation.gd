extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	var r1 := pm.so_mgr.create_service_order("RHU-000001", "Juan Santos", "VIS-000001", [{"item_id": "PHR-000001", "quantity": 2}])
	assert_fn.call(r1["ok"], "ServiceOrder: creates valid fictional service order")
	var dup := pm.so_mgr.create_service_order("RHU-000001", "Juan Santos", "VIS-000001", [{"item_id": "PHR-000001", "quantity": 1}])
	assert_fn.call(not dup["ok"], "ServiceOrder: blocks duplicate active order for same visit")
