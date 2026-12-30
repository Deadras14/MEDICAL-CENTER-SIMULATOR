extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	var it := pm.inv_mgr.get_item("PHR-000001")
	var before := it.total_stock
	var r := pm.so_mgr.create_service_order("RHU-000001", "Maria Cruz", "VIS-000010", [{"item_id": "PHR-000001", "quantity": 3}])
	var oid := (r["order"] as PharmacyServiceOrderData).service_order_id
	var prep := pm.so_mgr.prepare_order(oid, false)
	assert_fn.call(prep["ok"] and it.reserved_stock == 3, "StockFulfill: reserves 3 units during preparation")
	var hand := pm.so_mgr.complete_handover(oid)
	assert_fn.call(hand["ok"] and it.total_stock == before - 3 and it.reserved_stock == 0, "StockFulfill: deducts 3 units on handover")
	var dup_hand := pm.so_mgr.complete_handover(oid)
	assert_fn.call(not dup_hand["ok"], "StockFulfill: blocks duplicate handover")
