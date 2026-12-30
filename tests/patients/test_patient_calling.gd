extends RefCounted
## Tests PatientCallManager calling next patient, seat release, consultation slot lock, and demo service completion.


static func run(rhu: Node, assert_fn: Callable) -> void:
	var spawn_mgr := rhu.get_node("PatientSpawnSystem") as PatientSpawnManager
	var seat_mgr := rhu.get_node("WaitingAreaSeats") as WaitingSeatManager
	var call_mgr := rhu.get_node("PatientCallManager") as PatientCallManager
	spawn_mgr.clear_all_patients()

	# Empty queue notice
	assert_fn.call(call_mgr.call_next_patient() == "NO PATIENTS WAITING", "PatientCalling: reports NO PATIENTS WAITING when empty")

	var p1 := spawn_mgr.spawn_one_patient()
	var p2 := spawn_mgr.spawn_one_patient()
	# Simulate p1 seated in waiting area
	p1.transition_to(PatientStateMachine.State.QUEUED)
	var sid := seat_mgr.reserve_best_seat(p1.data.patient_id, p1.global_position)
	p1.data.reserved_seat_id = sid
	seat_mgr.mark_seat_occupied(sid, p1.data.patient_id)
	p1.transition_to(PatientStateMachine.State.WALKING_TO_SEAT)
	p1.transition_to(PatientStateMachine.State.SITTING)
	p1.transition_to(PatientStateMachine.State.WAITING_FOR_SERVICE)

	var res := call_mgr.call_next_patient()
	assert_fn.call(res.begins_with("CALLING #001"), "PatientCalling: calls #001 first")
	assert_fn.call(p1.get_current_state() == PatientStateMachine.State.WALKING_TO_CONSULTATION, "PatientCalling: transitions called patient to WALKING_TO_CONSULTATION")
	assert_fn.call(seat_mgr.get_seat_state(sid) == WaitingSeatManager.SeatState.AVAILABLE, "PatientCalling: releases occupied chair on call")

	# Second call blocked while consultation slot occupied
	var res2 := call_mgr.call_next_patient()
	assert_fn.call(res2.begins_with("CONSULTATION SLOT OCCUPIED"), "PatientCalling: prevents two patients in same consultation slot")

	# Complete demo service sends p1 to exit
	var comp := call_mgr.complete_demo_service()
	assert_fn.call(comp.begins_with("DEMO SERVICE COMPLETED"), "PatientCalling: complete_demo_service executes cleanly")
	assert_fn.call(p1.get_current_state() == PatientStateMachine.State.WALKING_TO_EXIT, "PatientCalling: completed patient walks to exit")

	spawn_mgr.clear_all_patients()
