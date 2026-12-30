extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	assert_fn.call(pm.inv_mgr.get_total_available_units() > 250, "StockInit: starter stock populated across catalog")
	assert_fn.call(pm.inv_mgr.tx_mgr.get_count() >= 12, "StockInit: records STOCK_INITIALIZED transactions")
