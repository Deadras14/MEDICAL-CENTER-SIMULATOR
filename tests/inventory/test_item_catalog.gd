extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(false)
	assert_fn.call(pm.inv_mgr.get_all_items().size() == 12, "ItemCatalog: loads 12 fictional starter SKUs")
	var it := pm.inv_mgr.get_item("PHR-000001")
	assert_fn.call(it != null and it.display_name == "Basic Care Pack A", "ItemCatalog: PHR-000001 is Basic Care Pack A")
