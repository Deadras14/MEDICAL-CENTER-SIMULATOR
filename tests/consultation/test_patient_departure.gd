extends RefCounted


static func run(rhu: Node, rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	var spawn_mgr := rhu.get_node("PatientSpawnSystem") as PatientSpawnManager
	spawn_mgr.pause_spawning()
	spawn_mgr.clear_all_patients()
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()

	var npc := spawn_mgr.spawn_one_patient()
	var v: PatientVisitData = rec.register_walkin(npc.data.display_name, "Adult", "general_consultation", npc)["visit"]
	var enc: ConsultationData = cmgr.assign_patient_to_room(v.visit_id, npc)["encounter"]
	cmgr.prep_mgr.complete_all_valid_tasks(enc.assigned_room_id)
	cmgr.start_consultation(enc.encounter_id)
	cmgr.record_outcome_and_complete(enc.encounter_id, ConsultationOutcome.OutcomeType.COMPLETED)
	assert_fn.call(npc.get_current_state() == PatientStateMachine.State.WALKING_TO_EXIT, "PatientConsultationDeparture: NPC begins walking to exit on completion")
	spawn_mgr.clear_all_patients()
