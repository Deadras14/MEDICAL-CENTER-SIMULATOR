extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(false)
	pm.inv_mgr.add_stock("PHR-000001", 15, "PHARMACY-SHELF-01", 30)
	pm.inv_mgr.adjust_stock_down("PHR-000001", 10, InventoryTransactionData.TransactionType.STOCK_ADJUSTED)
	var count1 := pm.inv_mgr.alert_mgr.alert_history_count
	pm.inv_mgr.alert_mgr.evaluate_item(pm.inv_mgr.get_item("PHR-000001"))
	var count2 := pm.inv_mgr.alert_mgr.alert_history_count
	assert_fn.call(pm.inv_mgr.get_low_stock_items().size() >= 1, "LowStockAlert: detects low stock below min")
	assert_fn.call(count1 == count2, "LowStockAlert: does not duplicate active alert on re-evaluation")
	pm.inv_mgr.add_stock("PHR-000001", 20, "PHARMACY-SHELF-01", 30)
	assert_fn.call(pm.inv_mgr.get_item("PHR-000001").get_stock_status_label() == "AVAILABLE", "LowStockAlert: resolves alert after replenishment")
