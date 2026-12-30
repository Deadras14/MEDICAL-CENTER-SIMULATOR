extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.data_dir_override = "user://qa_medical_center_data/"
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	rec.appointment_mgr.clear_all()
	rec.queue_mgr.reset_queue()
	TimeManager.set_simulation_time(1, 500)

	var r := rec.register_walkin("Visit Persist", "Adult", "general_consultation")
	var v: PatientVisitData = r["visit"]
	assert_fn.call(rec.save_all_records(), "VisitHistorySaveLoad: saves visits.json & queue_history.json")

	rec.visit_mgr.clear_all()
	var loaded := rec.load_all_records()
	var restored := rec.visit_mgr.get_visit(v.visit_id)
	assert_fn.call(int(loaded["visits"]) == 1 and restored != null and restored.queue_ticket_id == "GEN-001", "VisitHistorySaveLoad: restores visit history and ticket linkage")
