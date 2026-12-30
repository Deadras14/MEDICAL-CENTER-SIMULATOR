extends RefCounted
static func run(dm: DentalEncounterManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	var r := dm.create_encounter("RHU-000012", "Sofia Lim", "VIS-D012", "DENTAL-GENERAL")
	var enc: DentalEncounterData = r["encounter"]
	var fail_prep := dm.prepare_room_and_reserve_supplies(enc.encounter_id)
	assert_fn.call(not fail_prep["ok"], "DentalPrep: blocks room ready when dentist not assigned")
	em.hire_role_direct("dentist", "Dr. Marco Villar")
	dm.assign_dentist(enc.encounter_id)
	var ok_prep := dm.prepare_room_and_reserve_supplies(enc.encounter_id)
	assert_fn.call(ok_prep["ok"] and enc.room_ready, "DentalPrep: marks DENTAL ROOM READY once dentist & supplies verified")
