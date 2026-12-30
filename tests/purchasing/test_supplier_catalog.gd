extends RefCounted
static func run(pm: PharmacyManager, assert_fn: Callable) -> void:
	pm.clear_all()
	assert_fn.call(pm.sup_mgr.get_all_suppliers(true).size() == 5, "SupplierCatalog: loads 5 fictional Filipino suppliers")
	var s := pm.sup_mgr.get_supplier("SUP-001")
	assert_fn.call(s != null and s.display_name == "San Isidro Medical Supplies", "SupplierCatalog: SUP-001 is San Isidro Medical Supplies")
