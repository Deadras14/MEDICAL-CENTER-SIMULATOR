extends RefCounted


static func run(rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	rec.queue_mgr.reset_queue()
	cmgr.clear_all()

	var reg := rec.register_walkin("Enc Test A", "Adult", "general_consultation")
	var v: PatientVisitData = reg["visit"]
	var res := cmgr.assign_patient_to_room(v.visit_id)
	assert_fn.call(bool(res["ok"]), "EncounterCreation: creates valid consultation encounter")
	var enc: ConsultationData = res["encounter"]
	assert_fn.call(enc.encounter_id == "ENC-000001" and enc.visit_id == v.visit_id, "EncounterCreation: generates ENC-000001 linked to visit")
	# Duplicate encounter for same visit rejected
	var dup := cmgr.assign_patient_to_room(v.visit_id)
	assert_fn.call(not bool(dup["ok"]), "EncounterCreation: blocks duplicate encounter for same active visit")
