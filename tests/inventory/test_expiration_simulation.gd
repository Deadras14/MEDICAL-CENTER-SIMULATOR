extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(false)
	pm.inv_mgr.add_stock("PHR-000001", 10, "PHARMACY-SHELF-01", 10)
	pm.inv_mgr.add_stock("PHR-000001", 12, "PHARMACY-SHELF-01", 30)
	var expired := pm.inv_mgr.run_expiration_check(15)
	assert_fn.call(expired.size() == 1, "Expiration: marks Day 10 batch expired on Day 15")
	assert_fn.call(pm.inv_mgr.get_item("PHR-000001").get_available_stock() == 12, "Expiration: only Day 30 batch (12 units) remains available")
