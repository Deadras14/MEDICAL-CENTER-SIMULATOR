extends RefCounted


static func run(rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	cmgr.data_dir_override = "user://qa_medical_center_data/"
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()

	# Create an ACTIVE encounter and save mid-session (simulating abrupt close)
	var v: PatientVisitData = rec.register_walkin("Interrupted Pat", "Adult", "general_consultation")["visit"]
	var enc: ConsultationData = cmgr.assign_patient_to_room(v.visit_id)["encounter"]
	cmgr.prep_mgr.complete_all_valid_tasks(enc.assigned_room_id)
	cmgr.start_consultation(enc.encounter_id)
	assert_fn.call(cmgr.save_encounters(), "InterruptedRecovery: saves active mid-session encounter")

	# Reload -> must NOT falsely mark COMPLETED; must recover safely & release room
	var res := cmgr.load_encounters()
	var restored := cmgr.get_encounter(enc.encounter_id)
	assert_fn.call(int(res["recovered"]) == 1, "InterruptedRecovery: detects 1 interrupted active encounter")
	assert_fn.call(restored != null and restored.state == ConsultationData.EncounterState.CANCELLED, "InterruptedRecovery: marks interrupted encounter CANCELLED (never falsely COMPLETED)")
	assert_fn.call(cmgr.room_mgr.get_room("consultation_room_01")["state"] == ConsultationRoomManager.RoomState.AVAILABLE, "InterruptedRecovery: releases stale room reservation")
