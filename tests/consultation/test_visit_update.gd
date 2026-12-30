extends RefCounted


static func run(rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()
	var v: PatientVisitData = rec.register_walkin("VisitSync Pat", "Adult", "general_consultation")["visit"]
	var enc: ConsultationData = cmgr.assign_patient_to_room(v.visit_id)["encounter"]
	assert_fn.call(v.status == PatientVisitData.VisitStatus.CALLED, "VisitUpdate: visit updates to CALLED on assignment")
	cmgr.prep_mgr.complete_all_valid_tasks(enc.assigned_room_id)
	cmgr.start_consultation(enc.encounter_id)
	assert_fn.call(v.status == PatientVisitData.VisitStatus.IN_SERVICE, "VisitUpdate: visit updates to IN_SERVICE on consultation start")
	cmgr.record_outcome_and_complete(enc.encounter_id, ConsultationOutcome.OutcomeType.COMPLETED)
	assert_fn.call(v.status == PatientVisitData.VisitStatus.COMPLETED, "VisitUpdate: visit updates to COMPLETED on finish")
