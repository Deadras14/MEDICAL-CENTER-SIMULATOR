extends RefCounted


static func run(rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()
	var v: PatientVisitData = rec.register_walkin("Prep Pat", "Adult", "general_consultation")["visit"]
	var enc: ConsultationData = cmgr.assign_patient_to_room(v.visit_id)["encounter"]
	# Cannot start before prep is complete
	var early := cmgr.start_consultation(enc.encounter_id)
	assert_fn.call(not bool(early["ok"]), "RoomPreparation: blocks starting encounter before checklist complete")
	# Missing equipment blocks READY
	cmgr.prep_mgr.set_check_item(enc.assigned_room_id, "equipment_present", false)
	cmgr.prep_mgr.complete_all_valid_tasks(enc.assigned_room_id)
	assert_fn.call(cmgr.prep_mgr.evaluate_status(enc.assigned_room_id) == RoomPreparationManager.PrepStatus.MISSING_EQUIPMENT, "RoomPreparation: missing required equipment prevents READY")
	# Restore equipment -> READY
	cmgr.prep_mgr.set_check_item(enc.assigned_room_id, "equipment_present", true)
	assert_fn.call(cmgr.prep_mgr.is_room_ready(enc.assigned_room_id), "RoomPreparation: valid checklist + equipment marks ROOM READY")
