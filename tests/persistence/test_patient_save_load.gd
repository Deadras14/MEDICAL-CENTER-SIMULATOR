extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.data_dir_override = "user://qa_medical_center_data/"
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	rec.appointment_mgr.clear_all()

	var p1: PatientProfileData = rec.registration_mgr.register_patient("Persist Patient A", "Adult", "PatA")["profile"]
	var p2: PatientProfileData = rec.registration_mgr.register_patient("Persist Patient B", "Senior")["profile"]
	assert_fn.call(rec.save_all_records(), "PatientSaveLoad: saves patient_profiles.json offline")

	rec.registration_mgr.clear_all()
	var loaded := rec.load_all_records()
	assert_fn.call(int(loaded["profiles"]) == 2 and rec.registration_mgr.get_profile(p1.patient_id) != null and rec.registration_mgr.get_profile(p2.patient_id) != null, "PatientSaveLoad: reloads exact profiles with preserved RHU IDs")
