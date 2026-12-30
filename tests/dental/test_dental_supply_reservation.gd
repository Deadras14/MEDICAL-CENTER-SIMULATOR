extends RefCounted
static func run(dm: DentalEncounterManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("dentist", "Dr. Marco Villar")
	var it := pm.inv_mgr.get_item("PHR-000005")
	var before_avail := it.get_available_stock()
	var enc: DentalEncounterData = dm.create_encounter("RHU-000015", "Ben Cruz", "VIS-D015", "DENTAL-GENERAL")["encounter"]
	dm.assign_dentist(enc.encounter_id)
	var prep := dm.prepare_room_and_reserve_supplies(enc.encounter_id)
	assert_fn.call(prep["ok"] and it.reserved_stock == 1 and it.get_available_stock() == before_avail - 1, "DentalSupplyRes: reserves 1 PHR-000005 via Phase 6 InventoryManager")
