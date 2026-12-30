extends RefCounted
## Tests patient patience expiry triggers seat release, queue removal, and exit routing.


static func run(rhu: Node, assert_fn: Callable) -> void:
	var spawn_mgr := rhu.get_node("PatientSpawnSystem") as PatientSpawnManager
	var seat_mgr := rhu.get_node("WaitingAreaSeats") as WaitingSeatManager
	var q_mgr := rhu.get_node("PatientQueueSystem") as PatientQueueManager
	spawn_mgr.clear_all_patients()

	var p := spawn_mgr.spawn_one_patient()
	p.transition_to(PatientStateMachine.State.QUEUED)
	var sid := seat_mgr.reserve_best_seat(p.data.patient_id, p.global_position)
	p.data.reserved_seat_id = sid
	seat_mgr.mark_seat_occupied(sid, p.data.patient_id)
	p.transition_to(PatientStateMachine.State.WALKING_TO_SEAT)
	p.transition_to(PatientStateMachine.State.SITTING)
	p.transition_to(PatientStateMachine.State.WAITING_FOR_SERVICE)

	# Trigger patience expiry
	p.data.max_patience_sec = 10.0
	p.data.waiting_duration_sec = 10.5
	p.patience_expired.emit(p)

	assert_fn.call(p.get_current_state() == PatientStateMachine.State.WALKING_TO_EXIT, "PatientPatience: expired patient transitions to WALKING_TO_EXIT")
	assert_fn.call(seat_mgr.get_seat_state(sid) == WaitingSeatManager.SeatState.AVAILABLE, "PatientPatience: releases waiting seat on expiry")
	assert_fn.call(not q_mgr.has_ticket(p.data.patient_id), "PatientPatience: removes expired patient from active queue")

	spawn_mgr.clear_all_patients()
