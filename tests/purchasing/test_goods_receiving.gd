extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	GameManager.current_budget_php = 150000
	var before := pm.inv_mgr.get_item("PHR-000001").total_stock
	var res := pm.create_and_dispatch_po("SUP-001", [{"item_id": "PHR-000001", "quantity": 10}])
	var did := str((res["delivery"] as Dictionary)["delivery_id"])
	pm.del_mgr.simulate_arrival(did)
	var rres := pm.recv_mgr.receive_delivery(did)
	assert_fn.call(rres["ok"] and int(rres["units_received"]) == 10, "GoodsReceiving: receives 10 ordered units")
	assert_fn.call(pm.inv_mgr.get_item("PHR-000001").total_stock == before + 10, "GoodsReceiving: stock increased by exactly 10")
