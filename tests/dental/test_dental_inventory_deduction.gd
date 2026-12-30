extends RefCounted
static func run(dm: DentalEncounterManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("dentist", "Dr. Marco Villar")
	var it := pm.inv_mgr.get_item("PHR-000005")
	var before_total := it.total_stock
	var enc: DentalEncounterData = dm.create_encounter("RHU-000017", "Toby Ramos", "VIS-D017", "DENTAL-GENERAL")["encounter"]
	dm.assign_dentist(enc.encounter_id)
	dm.prepare_room_and_reserve_supplies(enc.encounter_id)
	dm.start_service(enc.encounter_id)
	dm.complete_encounter(enc.encounter_id, DentalEncounterData.DentalOutcome.COMPLETED)
	assert_fn.call(it.total_stock == before_total - 1 and it.reserved_stock == 0 and enc.supply_deducted, "DentalInvDeduct: deducts exactly 1 unit once on completion")
