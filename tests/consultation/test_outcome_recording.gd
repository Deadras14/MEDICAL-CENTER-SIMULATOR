extends RefCounted


static func run(rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()
	var v: PatientVisitData = rec.register_walkin("Outcome Pat", "Adult", "general_consultation")["visit"]
	var enc: ConsultationData = cmgr.assign_patient_to_room(v.visit_id)["encounter"]
	cmgr.prep_mgr.complete_all_valid_tasks(enc.assigned_room_id)
	cmgr.start_consultation(enc.encounter_id)
	var ores := cmgr.record_outcome_and_complete(enc.encounter_id, ConsultationOutcome.OutcomeType.COMPLETED)
	assert_fn.call(bool(ores["ok"]) and enc.state == ConsultationData.EncounterState.COMPLETED, "OutcomeRecording: records COMPLETED and finalizes encounter")
	assert_fn.call(cmgr.stats_mgr.completed_encounters == 1 and cmgr.stats_mgr.management_service_points >= 10, "OutcomeRecording: updates ServiceStatisticsManager & points")
	# Prevent completing same encounter twice
	var dup := cmgr.record_outcome_and_complete(enc.encounter_id, ConsultationOutcome.OutcomeType.COMPLETED)
	assert_fn.call(not bool(dup["ok"]), "OutcomeRecording: prevents double completion")
