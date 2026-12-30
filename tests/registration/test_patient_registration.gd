extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	var res := rec.registration_mgr.register_patient("Mateo Santos", "Adult", "Mat", "First visit")
	assert_fn.call(bool(res["ok"]), "PatientRegistration: creates valid new patient profile")
	var p: PatientProfileData = res["profile"]
	assert_fn.call(p.patient_id == "RHU-000001", "PatientRegistration: generates RHU-000001 permanent ID")
	var bad := rec.registration_mgr.register_patient("   ", "Adult")
	assert_fn.call(not bool(bad["ok"]), "PatientRegistration: rejects blank display name")
	var bad_age := rec.registration_mgr.register_patient("Ana Cruz", "UnknownAge")
	assert_fn.call(not bool(bad_age["ok"]), "PatientRegistration: rejects invalid age category")
