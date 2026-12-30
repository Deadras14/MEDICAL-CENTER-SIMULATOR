extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(false)
	pm.inv_mgr.add_stock("PHR-000001", 10, "PHARMACY-SHELF-01", 25)
	pm.inv_mgr.add_stock("PHR-000001", 10, "PHARMACY-SHELF-01", 12)
	var batches := pm.inv_mgr.batch_mgr.get_batches_for_item("PHR-000001", true)
	assert_fn.call(batches.size() == 2 and batches[0].expiration_day == 12, "BatchMgmt: FEFO sorts earliest expiration first")
	var r := pm.inv_mgr.reserve_stock("PHR-000001", 4, "PSO-FEFO")
	assert_fn.call(r["ok"] and str((r["allocations"][0] as Dictionary)["batch_id"]) == batches[0].batch_id, "BatchMgmt: reserves from earliest-expiring batch first")
