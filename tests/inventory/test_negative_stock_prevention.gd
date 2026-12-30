extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	var r1 := pm.inv_mgr.adjust_stock_down("PHR-000001", 9999, InventoryTransactionData.TransactionType.STOCK_ADJUSTED)
	assert_fn.call(not r1["ok"], "NegStock: blocks deduction exceeding available stock")
	var r2 := pm.inv_mgr.add_stock("PHR-000001", -5)
	assert_fn.call(not r2["ok"], "NegStock: blocks negative stock addition")
	assert_fn.call(pm.inv_mgr.get_item("PHR-000001").total_stock >= 0, "NegStock: stock never negative")
