extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	GameManager.current_budget_php = 150000
	var res := pm.create_and_dispatch_po("SUP-001", [{"item_id": "PHR-000001", "quantity": 10}])
	var did := str((res["delivery"] as Dictionary)["delivery_id"])
	pm.del_mgr.simulate_arrival(did)
	var r1 := pm.recv_mgr.receive_delivery(did)
	var r2 := pm.recv_mgr.receive_delivery(did)
	assert_fn.call(r1["ok"], "DupDelivery: first receipt succeeds")
	assert_fn.call(not r2["ok"], "DupDelivery: blocks duplicate receipt of same delivery")
