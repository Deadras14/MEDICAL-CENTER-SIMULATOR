extends RefCounted


static func run(rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()
	var v: PatientVisitData = rec.register_walkin("Referral Pat", "Adult", "general_consultation")["visit"]
	var enc: ConsultationData = cmgr.assign_patient_to_room(v.visit_id)["encounter"]
	cmgr.prep_mgr.complete_all_valid_tasks(enc.assigned_room_id)
	cmgr.start_consultation(enc.encounter_id)
	# Invalid/locked referral rejected
	var bad := cmgr.record_outcome_and_complete(enc.encounter_id, ConsultationOutcome.OutcomeType.REFERRED_TO_ANOTHER_DEPARTMENT, {"referral_service_id": "locked_ct_scan"}, false)
	assert_fn.call(not bool(bad["ok"]), "Referral: blocks referral to invalid/locked service")
	# Valid unlocked referral succeeds
	var good := cmgr.record_outcome_and_complete(enc.encounter_id, ConsultationOutcome.OutcomeType.REFERRED_TO_ANOTHER_DEPARTMENT, {"referral_service_id": "medicine_pharmacy"}, false)
	assert_fn.call(bool(good["ok"]) and cmgr.stats_mgr.referral_count == 1, "Referral: completes referral to unlocked pharmacy service")
