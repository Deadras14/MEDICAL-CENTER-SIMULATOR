extends RefCounted
static func run(dm: DentalEncounterManager, em: EmployeeManager, pm: PharmacyManager, rm: ReceptionManager, assert_fn: Callable) -> void:
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("dentist", "Dr. Marco Villar")
	var reg: Dictionary = rm.registration_mgr.register_patient("Gina Flores", "Adult")
	var prof: PatientProfileData = reg["profile"]
	var enc: DentalEncounterData = dm.create_encounter(prof.patient_id, prof.display_name, "VIS-D018", "DENTAL-GENERAL")["encounter"]
	dm.assign_dentist(enc.encounter_id)
	dm.prepare_room_and_reserve_supplies(enc.encounter_id)
	dm.start_service(enc.encounter_id)
	var f_day := TimeManager.current_day + 2
	var cres := dm.complete_encounter(enc.encounter_id, DentalEncounterData.DentalOutcome.FOLLOWUP_SCHEDULED, f_day, 600)
	assert_fn.call(cres["ok"] and not enc.followup_appointment_id.is_empty(), "DentalFollowup: schedules linked follow-up appointment via Phase 3 AppointmentManager")
