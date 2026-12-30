extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	var it := pm.inv_mgr.get_item("PHR-000001")
	var init_avail := it.get_available_stock()
	var r := pm.inv_mgr.reserve_stock("PHR-000001", 5, "PSO-TEST")
	assert_fn.call(r["ok"], "StockReserve: reserves 5 valid units")
	assert_fn.call(it.reserved_stock == 5 and it.get_available_stock() == init_avail - 5, "StockReserve: available = total - reserved")
