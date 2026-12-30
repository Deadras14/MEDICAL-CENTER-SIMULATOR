extends RefCounted


static func run(rec: ReceptionManager, cmgr: ConsultationManager, em: EmployeeManager, assert_fn: Callable) -> void:
	em.clear_all()
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()

	var doc: EmployeeData = em.hire_role_direct("general_physician", "Dr. Live Consult")["employee"]
	var v: PatientVisitData = rec.register_walkin("Consult Sync Pat", "Adult", "general_consultation")["visit"]
	var ares := cmgr.assign_patient_to_room(v.visit_id)
	var enc: ConsultationData = ares["encounter"]
	assert_fn.call(bool(ares["ok"]) and enc.assigned_staff_id == doc.employee_id, "StaffConsultIntegration: ConsultationManager assigns live hired EMP ID")
	assert_fn.call(not doc.current_task_id.is_empty(), "StaffConsultIntegration: hired physician receives active consultation task")

	cmgr.prep_mgr.complete_all_valid_tasks(enc.assigned_room_id)
	cmgr.start_consultation(enc.encounter_id)
	cmgr.record_outcome_and_complete(enc.encounter_id, ConsultationOutcome.OutcomeType.COMPLETED, {}, false)
	assert_fn.call(doc.current_task_id.is_empty() and doc.experience_points > 0, "StaffConsultIntegration: releases physician and awards XP on completion")
