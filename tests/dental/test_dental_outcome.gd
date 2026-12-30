extends RefCounted
static func run(dm: DentalEncounterManager, em: EmployeeManager, pm: PharmacyManager, rm: ReceptionManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("dentist", "Dr. Marco Villar")
	var reg: Dictionary = rm.register_walkin("Nina Lopez", "Adult", "dental_visit")
	var prof: PatientProfileData = reg["profile"]
	var vis: PatientVisitData = reg["visit"]
	var enc: DentalEncounterData = dm.create_encounter(prof.patient_id, prof.display_name, vis.visit_id, "DENTAL-GENERAL")["encounter"]
	dm.assign_dentist(enc.encounter_id)
	dm.prepare_room_and_reserve_supplies(enc.encounter_id)
	dm.start_service(enc.encounter_id)
	var cres := dm.complete_encounter(enc.encounter_id, DentalEncounterData.DentalOutcome.COMPLETED)
	assert_fn.call(cres["ok"] and enc.outcome == DentalEncounterData.DentalOutcome.COMPLETED, "DentalOutcome: completes encounter cleanly")
	assert_fn.call(vis.status == PatientVisitData.VisitStatus.COMPLETED, "DentalOutcome: updates linked PatientVisitData to COMPLETED")
	var dup := dm.complete_encounter(enc.encounter_id, DentalEncounterData.DentalOutcome.COMPLETED)
	assert_fn.call(not dup["ok"], "DentalOutcome: blocks double completion")
