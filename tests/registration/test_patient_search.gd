extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	var p1: PatientProfileData = rec.registration_mgr.register_patient("Roberto Villanueva", "Senior", "Bert")["profile"]
	var p2: PatientProfileData = rec.registration_mgr.register_patient("Clarissa Mendoza", "Adult", "Cla")["profile"]
	rec.registration_mgr.record_visit_on_profile(p2.patient_id, 1, "Dental Visit")
	rec.registration_mgr.record_visit_on_profile(p2.patient_id, 2, "General Consultation")

	var by_id := rec.directory_mgr.search("rhu-000001")
	assert_fn.call(by_id.size() == 1 and by_id[0].patient_id == p1.patient_id, "PatientSearch: case-insensitive search by ID")
	var by_pref := rec.directory_mgr.search("bert")
	assert_fn.call(by_pref.size() == 1 and by_pref[0].patient_id == p1.patient_id, "PatientSearch: search by preferred name")
	var ret_only := rec.directory_mgr.search("", PatientDirectoryManager.DirectoryFilter.RETURNING_PATIENTS)
	assert_fn.call(ret_only.size() == 1 and ret_only[0].patient_id == p2.patient_id, "PatientSearch: filters returning patients accurately")
