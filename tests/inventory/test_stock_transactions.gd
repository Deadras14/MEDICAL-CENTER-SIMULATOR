extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	var before := pm.inv_mgr.tx_mgr.get_count()
	pm.inv_mgr.add_stock("PHR-000001", 10, "PHARMACY-SHELF-01", 40, InventoryTransactionData.TransactionType.DELIVERY_RECEIVED, "PO-TEST")
	assert_fn.call(pm.inv_mgr.tx_mgr.get_count() == before + 1, "StockTxn: records delivery transaction")
	var filtered := pm.inv_mgr.tx_mgr.filter_transactions("PHR-000001", int(InventoryTransactionData.TransactionType.DELIVERY_RECEIVED))
	assert_fn.call(filtered.size() == 1 and filtered[0].quantity_change == 10, "StockTxn: filter returns exact +10 delivery txn")
