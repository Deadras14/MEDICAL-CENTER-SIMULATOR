extends RefCounted


static func run(rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	rec.appointment_mgr.clear_all()
	cmgr.clear_all()
	TimeManager.set_simulation_time(1, 500)

	var v: PatientVisitData = rec.register_walkin("FollowUp Pat", "Adult", "general_consultation")["visit"]
	var enc: ConsultationData = cmgr.assign_patient_to_room(v.visit_id)["encounter"]
	cmgr.prep_mgr.complete_all_valid_tasks(enc.assigned_room_id)
	cmgr.start_consultation(enc.encounter_id)
	var ores := cmgr.record_outcome_and_complete(enc.encounter_id, ConsultationOutcome.OutcomeType.FOLLOW_UP_SCHEDULED, {"follow_up_day": 2, "follow_up_minute": 540}, false)
	assert_fn.call(bool(ores["ok"]) and rec.appointment_mgr.get_appointments_for_day(2).size() == 1, "FollowUpAppointment: books future follow-up appointment via AppointmentManager")
	assert_fn.call(cmgr.stats_mgr.follow_up_appointments == 1, "FollowUpAppointment: updates statistics counter")
