extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(false)
	var bad_loc := pm.inv_mgr.add_stock("PHR-000001", 5, "INVALID-SHELF-99")
	assert_fn.call(not bad_loc["ok"], "StockLoc: rejects invalid storage location")
	var over_cap := pm.inv_mgr.add_stock("PHR-000011", 500, "PHARMACY-FRIDGE-01")
	assert_fn.call(not over_cap["ok"], "StockLoc: rejects stock exceeding fridge capacity")
	var ok_add := pm.inv_mgr.add_stock("PHR-000011", 20, "PHARMACY-FRIDGE-01")
	assert_fn.call(ok_add["ok"] and pm.inv_mgr.location_mgr.get_fill_ratio("PHARMACY-FRIDGE-01") > 0.0, "StockLoc: updates location occupancy ratio")
