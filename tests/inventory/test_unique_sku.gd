extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	var r1 := pm.inv_mgr.register_item({"display_name": "Custom Pack X"})
	var r2 := pm.inv_mgr.register_item({"display_name": "Custom Pack Y"})
	assert_fn.call(r1["ok"] and (r1["item"] as InventoryItemData).sku == "PHR-000001", "UniqueSKU: assigns PHR-000001")
	assert_fn.call(r2["ok"] and (r2["item"] as InventoryItemData).sku == "PHR-000002", "UniqueSKU: assigns unique PHR-000002")
	var dup := pm.inv_mgr.register_item({"sku": "PHR-000001", "display_name": "Duplicate SKU"})
	assert_fn.call(not dup["ok"], "UniqueSKU: blocks duplicate SKU")
