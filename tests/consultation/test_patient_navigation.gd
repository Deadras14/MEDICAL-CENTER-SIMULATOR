extends RefCounted


static func run(rhu: Node, rec: ReceptionManager, cmgr: ConsultationManager, assert_fn: Callable) -> void:
	var spawn_mgr := rhu.get_node("PatientSpawnSystem") as PatientSpawnManager
	spawn_mgr.pause_spawning()
	spawn_mgr.clear_all_patients()
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()

	var npc := spawn_mgr.spawn_one_patient()
	var reg := rec.register_walkin(npc.data.display_name, "Adult", "general_consultation", npc)
	var v: PatientVisitData = reg["visit"]
	var ares := cmgr.assign_patient_to_room(v.visit_id, npc)
	assert_fn.call(bool(ares["ok"]), "PatientConsultationNav: assigns live NPC to consultation room")
	assert_fn.call(npc.get_current_state() == PatientStateMachine.State.WALKING_TO_CONSULTATION, "PatientConsultationNav: NPC navigates via WALKING_TO_CONSULTATION")
	assert_fn.call(npc.navigation.has_active_destination(), "PatientConsultationNav: NavigationAgent3D has active room destination")
	spawn_mgr.clear_all_patients()
