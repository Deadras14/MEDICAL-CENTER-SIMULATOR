extends RefCounted


static func run(rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	cmgr.data_dir_override = "user://qa_medical_center_data/"
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()

	var v: PatientVisitData = rec.register_walkin("SaveEnc Pat", "Adult", "general_consultation")["visit"]
	var enc: ConsultationData = cmgr.assign_patient_to_room(v.visit_id)["encounter"]
	cmgr.prep_mgr.complete_all_valid_tasks(enc.assigned_room_id)
	cmgr.start_consultation(enc.encounter_id)
	cmgr.record_outcome_and_complete(enc.encounter_id, ConsultationOutcome.OutcomeType.COMPLETED, {}, false)

	assert_fn.call(cmgr.save_encounters(), "EncounterSaveLoad: saves consultation_encounters.json")
	cmgr.clear_all()
	var res := cmgr.load_encounters()
	var restored := cmgr.get_encounter(enc.encounter_id)
	assert_fn.call(int(res["loaded"]) == 1 and restored != null and restored.state == ConsultationData.EncounterState.COMPLETED, "EncounterSaveLoad: restores completed encounter cleanly")
