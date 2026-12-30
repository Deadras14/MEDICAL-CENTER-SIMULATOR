extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	var p: PatientProfileData = rec.registration_mgr.register_patient("Lorenzo Bautista", "Adult")["profile"]
	var v1 := rec.visit_mgr.create_visit(p.patient_id, "general_consultation", "", 1)
	assert_fn.call(bool(v1["ok"]) and (v1["visit"] as PatientVisitData).visit_id == "VIS-000001", "VisitCreation: creates VIS-000001")
	# Prevent two simultaneous active visits for same patient
	var v2 := rec.visit_mgr.create_visit(p.patient_id, "dental_visit", "", 1)
	assert_fn.call(not bool(v2["ok"]), "VisitCreation: blocks second simultaneous active visit for same patient")
	# Complete visit -> cannot return to WAITING
	var vid: String = (v1["visit"] as PatientVisitData).visit_id
	rec.visit_mgr.transition_visit(vid, PatientVisitData.VisitStatus.CHECKED_IN)
	rec.visit_mgr.transition_visit(vid, PatientVisitData.VisitStatus.WAITING)
	rec.visit_mgr.transition_visit(vid, PatientVisitData.VisitStatus.CALLED)
	rec.visit_mgr.transition_visit(vid, PatientVisitData.VisitStatus.IN_SERVICE)
	rec.visit_mgr.transition_visit(vid, PatientVisitData.VisitStatus.COMPLETED)
	assert_fn.call(not rec.visit_mgr.transition_visit(vid, PatientVisitData.VisitStatus.WAITING), "VisitCreation: blocks completed visit returning to WAITING")
