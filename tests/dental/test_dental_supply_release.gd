extends RefCounted
static func run(dm: DentalEncounterManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("dentist", "Dr. Marco Villar")
	var it := pm.inv_mgr.get_item("PHR-000005")
	var before_avail := it.get_available_stock()
	var enc: DentalEncounterData = dm.create_encounter("RHU-000016", "Rosa Diaz", "VIS-D016", "DENTAL-GENERAL")["encounter"]
	dm.assign_dentist(enc.encounter_id)
	dm.prepare_room_and_reserve_supplies(enc.encounter_id)
	var cres := dm.cancel_encounter(enc.encounter_id, "Patient cancelled")
	assert_fn.call(cres["ok"] and it.reserved_stock == 0 and it.get_available_stock() == before_avail, "DentalSupplyRel: cancellation releases reserved stock & chair")
	assert_fn.call(dm.room_mgr.is_room_available("dental_room_01"), "DentalSupplyRel: room immediately available after cancel")
