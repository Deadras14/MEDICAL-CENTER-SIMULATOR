extends RefCounted


static func run(rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()
	TimeManager.set_simulation_time(1, 500)

	var v1: PatientVisitData = rec.register_walkin("Turn Pat 1", "Adult", "general_consultation")["visit"]
	var v2: PatientVisitData = rec.register_walkin("Turn Pat 2", "Adult", "general_consultation")["visit"]
	var enc: ConsultationData = cmgr.assign_patient_to_room(v1.visit_id)["encounter"]
	cmgr.prep_mgr.complete_all_valid_tasks(enc.assigned_room_id)
	cmgr.start_consultation(enc.encounter_id)
	cmgr.record_outcome_and_complete(enc.encounter_id, ConsultationOutcome.OutcomeType.COMPLETED, {}, true)

	# Room is CLEANING and cannot be reserved yet
	assert_fn.call(cmgr.room_mgr.get_room("consultation_room_01")["state"] == ConsultationRoomManager.RoomState.CLEANING, "RoomTurnover: room enters CLEANING after encounter")
	var blocked := cmgr.assign_patient_to_room(v2.visit_id)
	assert_fn.call(not bool(blocked["ok"]), "RoomTurnover: blocks reservation while CLEANING")

	# Advance simulation clock past 5-minute cleaning duration -> AVAILABLE
	TimeManager.advance_minutes(6)
	assert_fn.call(cmgr.room_mgr.get_room("consultation_room_01")["state"] == ConsultationRoomManager.RoomState.AVAILABLE, "RoomTurnover: returns to AVAILABLE after cleaning timer")
	var allowed := cmgr.assign_patient_to_room(v2.visit_id)
	assert_fn.call(bool(allowed["ok"]), "RoomTurnover: next patient can reserve room after cleaning")
