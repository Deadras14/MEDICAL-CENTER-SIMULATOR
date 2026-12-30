extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	GameManager.current_budget_php = 150000
	var res := pm.po_mgr.create_purchase_order("SUP-001", [{"item_id": "PHR-000001", "quantity": 10}], true)
	assert_fn.call(res["ok"], "PurchaseOrder: creates & confirms valid PO")
	var po: PurchaseOrderData = res["po"]
	assert_fn.call(po.status == PurchaseOrderData.POStatus.CONFIRMED and po.total_cost_php == 1200, "PurchaseOrder: computes exact PHP 1200 total")
