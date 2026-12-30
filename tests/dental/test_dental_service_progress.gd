extends RefCounted
static func run(dm: DentalEncounterManager, em: EmployeeManager, pm: PharmacyManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("dentist", "Dr. Marco Villar")
	var enc: DentalEncounterData = dm.create_encounter("RHU-000014", "Lea Santos", "VIS-D014", "DENTAL-GENERAL")["encounter"]
	dm.assign_dentist(enc.encounter_id)
	dm.prepare_room_and_reserve_supplies(enc.encounter_id)
	var sres := dm.start_service(enc.encounter_id)
	assert_fn.call(sres["ok"] and enc.state == DentalEncounterData.EncounterState.ENCOUNTER_ACTIVE, "DentalProgress: starts active service cleanly")
	var p1 := dm.advance_service_progress(enc.encounter_id, 50.0)
	var p2 := dm.advance_service_progress(enc.encounter_id, 50.0)
	assert_fn.call(p1["ok"] and p2["ok"] and bool(p2["ready_to_complete"]), "DentalProgress: reaches 100% abstract service progress")
