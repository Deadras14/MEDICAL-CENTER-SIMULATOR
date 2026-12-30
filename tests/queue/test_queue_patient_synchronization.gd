extends RefCounted


static func run(rhu: Node, rec: ReceptionManager, assert_fn: Callable) -> void:
	var spawn_mgr := rhu.get_node("PatientSpawnSystem") as PatientSpawnManager
	spawn_mgr.pause_spawning()
	spawn_mgr.clear_all_patients()
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	rec.queue_mgr.reset_queue()
	TimeManager.set_simulation_time(1, 500)

	var npc := spawn_mgr.spawn_one_patient()
	npc.transition_to(PatientStateMachine.State.AWAITING_REGISTRATION)
	var reg := rec.register_walkin(npc.data.display_name, "Adult", "general_consultation", npc)
	assert_fn.call(bool(reg["ok"]), "QueueNPCSync: registers spawned NPC as walk-in")
	assert_fn.call(npc.get_current_state() == PatientStateMachine.State.WALKING_TO_SEAT, "QueueNPCSync: registered NPC assigned seat and transitions to WALKING_TO_SEAT")
	assert_fn.call(not npc.data.reserved_seat_id.is_empty(), "QueueNPCSync: NPC receives waiting seat reservation")

	var call_msg := rec.call_mgr.call_next_patient()
	assert_fn.call(call_msg.begins_with("CALLING"), "QueueNPCSync: calling next patient synchronizes NPC")
	var v: PatientVisitData = reg["visit"]
	assert_fn.call(v.status == PatientVisitData.VisitStatus.CALLED, "QueueNPCSync: visit status updates to CALLED in sync with NPC")
	spawn_mgr.clear_all_patients()
