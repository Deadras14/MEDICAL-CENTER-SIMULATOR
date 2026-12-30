extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(false)
	pm.inv_mgr.add_stock("PHR-000001", 3, "PHARMACY-SHELF-01", 30)
	var r := pm.so_mgr.create_service_order("RHU-000002", "Pedro Reyes", "VIS-000011", [{"item_id": "PHR-000001", "quantity": 5}])
	var oid := (r["order"] as PharmacyServiceOrderData).service_order_id
	var strict_fail := pm.so_mgr.prepare_order(oid, false)
	assert_fn.call(not strict_fail["ok"] and pm.inv_mgr.get_item("PHR-000001").get_available_stock() == 3, "PartialFulfill: blocks strict fulfillment when stock insufficient")
	var part := pm.so_mgr.prepare_order(oid, true)
	assert_fn.call(part["ok"] and bool(part["partial"]) and (r["order"] as PharmacyServiceOrderData).status == PharmacyServiceOrderData.OrderStatus.PARTIALLY_FULFILLED, "PartialFulfill: reserves available 3 units in partial mode")
