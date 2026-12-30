extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	var it := pm.inv_mgr.get_item("PHR-000001")
	var before_avail := it.get_available_stock()
	var r := pm.so_mgr.create_service_order("RHU-000003", "Ana Lim", "VIS-000012", [{"item_id": "PHR-000001", "quantity": 4}])
	var oid := (r["order"] as PharmacyServiceOrderData).service_order_id
	pm.so_mgr.prepare_order(oid, false)
	assert_fn.call(it.reserved_stock == 4, "OrderCancel: reserved 4 units prior to cancel")
	var cres := pm.so_mgr.cancel_order(oid)
	assert_fn.call(cres["ok"] and it.reserved_stock == 0 and it.get_available_stock() == before_avail, "OrderCancel: releases all 4 reserved units cleanly")
