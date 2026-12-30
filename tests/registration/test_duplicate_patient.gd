extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	var r1 := rec.registration_mgr.register_patient("Marisol Reyes", "Adult")
	var r2 := rec.registration_mgr.register_patient("marisol reyes", "Adult")
	assert_fn.call(bool(r1["ok"]) and not bool(r2["ok"]), "DuplicatePatient: blocks duplicate profile case-insensitively")
	assert_fn.call(rec.registration_mgr.get_profile_count(false) == 1, "DuplicatePatient: preserves single profile record")
