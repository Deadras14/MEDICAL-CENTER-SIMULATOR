extends RefCounted
static func run(dm: DentalEncounterManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("dentist", "Dr. Marco Villar")
	var enc: DentalEncounterData = dm.create_encounter("RHU-000020", "Save Dental Patient", "VIS-D020", "DENTAL-GENERAL")["encounter"]
	dm.assign_dentist(enc.encounter_id)
	dm.prepare_room_and_reserve_supplies(enc.encounter_id)
	dm.start_service(enc.encounter_id)
	assert_fn.call(dm.save_all_dental_data(), "DentalSaveLoad: saves all 5 dental JSON files offline")
	dm.clear_all()
	assert_fn.call(dm.load_all_dental_data(), "DentalSaveLoad: reloads dental files cleanly")
	var loaded := dm.get_encounter(enc.encounter_id)
	assert_fn.call(loaded != null and loaded.state == DentalEncounterData.EncounterState.READY, "DentalSaveLoad: interrupted active encounter recovers safely to READY (not auto-completed)")
	dm.load_all_dental_data()
	assert_fn.call(dm.get_all_encounters().size() == 1, "DentalSaveLoad: repeated load produces zero duplicates")
