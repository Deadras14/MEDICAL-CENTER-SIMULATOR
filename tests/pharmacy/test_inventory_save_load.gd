extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	GameManager.current_budget_php = 150000
	var po_res := pm.create_and_dispatch_po("SUP-001", [{"item_id": "PHR-000001", "quantity": 10}])
	var did := str((po_res["delivery"] as Dictionary)["delivery_id"])
	pm.del_mgr.simulate_arrival(did)
	pm.recv_mgr.receive_delivery(did)
	var so_res := pm.so_mgr.create_service_order("RHU-000010", "Save Test Patient", "VIS-000099", [{"item_id": "PHR-000001", "quantity": 2}])
	var oid := (so_res["order"] as PharmacyServiceOrderData).service_order_id
	pm.so_mgr.prepare_order(oid, false)
	pm.so_mgr.complete_handover(oid)

	var expected_stock := pm.inv_mgr.get_item("PHR-000001").total_stock
	var expected_tx := pm.inv_mgr.tx_mgr.get_count()
	assert_fn.call(pm.save_all_pharmacy_data(), "PharmacySaveLoad: saves all 10 pharmacy JSON files offline")
	pm.clear_all()
	assert_fn.call(pm.load_all_pharmacy_data(), "PharmacySaveLoad: reloads pharmacy files cleanly")
	assert_fn.call(pm.inv_mgr.get_item("PHR-000001").total_stock == expected_stock, "PharmacySaveLoad: exact stock balance restored")
	assert_fn.call(pm.inv_mgr.tx_mgr.get_count() == expected_tx, "PharmacySaveLoad: exact transaction history preserved")
	assert_fn.call(pm.recv_mgr.receive_delivery(did)["ok"] == false, "PharmacySaveLoad: prevents duplicate receipt after reload")
	pm.load_all_pharmacy_data()
	assert_fn.call(pm.inv_mgr.get_all_items().size() == 12, "PharmacySaveLoad: repeated load produces zero duplicates")
