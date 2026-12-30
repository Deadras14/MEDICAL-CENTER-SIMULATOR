extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	var it := pm.inv_mgr.get_item("PHR-000001")
	var init_avail := it.get_available_stock()
	var r := pm.inv_mgr.reserve_stock("PHR-000001", 6, "PSO-REL")
	pm.inv_mgr.release_reserved_stock("PHR-000001", r["allocations"], "PSO-REL")
	assert_fn.call(it.reserved_stock == 0 and it.get_available_stock() == init_avail, "StockRelease: restores exact available balance")
