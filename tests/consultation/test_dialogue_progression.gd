extends RefCounted


static func run(rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()
	var v: PatientVisitData = rec.register_walkin("Dialogue Pat", "Adult", "general_consultation")["visit"]
	var enc: ConsultationData = cmgr.assign_patient_to_room(v.visit_id)["encounter"]
	cmgr.prep_mgr.complete_all_valid_tasks(enc.assigned_room_id)
	var sres := cmgr.start_consultation(enc.encounter_id)
	assert_fn.call(bool(sres["ok"]) and cmgr.dialogue_mgr.is_active(), "DialogueProgression: starts fictional dialogue on consultation start")
	var total := cmgr.dialogue_mgr.get_total_lines()
	assert_fn.call(total >= 4, "DialogueProgression: has multi-step fictional dialogue sequence")
	cmgr.dialogue_mgr.next_line()
	assert_fn.call(cmgr.dialogue_mgr.get_line_index() == 1, "DialogueProgression: next_line advances index")
	cmgr.dialogue_mgr.previous_line()
	assert_fn.call(cmgr.dialogue_mgr.get_line_index() == 0, "DialogueProgression: previous_line rewinds index")
