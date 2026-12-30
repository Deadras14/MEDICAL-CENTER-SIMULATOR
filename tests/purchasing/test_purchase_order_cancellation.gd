extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	GameManager.current_budget_php = 150000
	var before_stock := pm.inv_mgr.get_item("PHR-000001").total_stock
	var res := pm.create_and_dispatch_po("SUP-001", [{"item_id": "PHR-000001", "quantity": 10}])
	var po: PurchaseOrderData = res["po"]
	var cres := pm.po_mgr.cancel_order(po.purchase_order_id)
	assert_fn.call(cres["ok"] and po.status == PurchaseOrderData.POStatus.CANCELLED, "POCancel: cancels PO cleanly")
	assert_fn.call(pm.inv_mgr.get_item("PHR-000001").total_stock == before_stock, "POCancel: cancelled PO does not increase stock")
	assert_fn.call(GameManager.current_budget_php == 150000, "POCancel: refunds RHU budget")
