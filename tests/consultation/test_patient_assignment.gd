extends RefCounted


static func run(rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()
	var v: PatientVisitData = rec.register_walkin("Assign Pat", "Adult", "general_consultation")["visit"]
	var res := cmgr.assign_patient_to_room(v.visit_id)
	var enc: ConsultationData = res["encounter"]
	assert_fn.call(enc != null and enc.assigned_room_id == "consultation_room_01", "PatientAssignment: assigns general_consultation to consultation_room_01")
	assert_fn.call(enc.assigned_staff_id == "stf_001", "PatientAssignment: assigns compatible physician staff_id")
