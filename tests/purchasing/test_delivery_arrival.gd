extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	GameManager.current_budget_php = 150000
	var res := pm.create_and_dispatch_po("SUP-001", [{"item_id": "PHR-000001", "quantity": 10}])
	var del: Dictionary = res["delivery"]
	var ares := pm.del_mgr.simulate_arrival(str(del["delivery_id"]))
	assert_fn.call(ares["ok"] and int(del["status"]) == int(DeliveryManager.DeliveryStatus.DELIVERED), "DeliveryArrival: marks delivery DELIVERED")
