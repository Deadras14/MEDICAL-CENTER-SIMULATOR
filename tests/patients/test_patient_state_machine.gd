extends RefCounted
## Tests PatientStateMachine valid transitions and rejection of illegal transitions.


static func run(_rhu: Node, assert_fn: Callable) -> void:
	var fsm := PatientStateMachine.new()
	assert_fn.call(fsm.current_state == PatientStateMachine.State.SPAWNING, "PatientFSM: starts in SPAWNING")
	assert_fn.call(fsm.transition_to(PatientStateMachine.State.ENTERING_FACILITY), "PatientFSM: SPAWNING -> ENTERING_FACILITY allowed")
	assert_fn.call(fsm.transition_to(PatientStateMachine.State.WALKING_TO_RECEPTION), "PatientFSM: ENTERING -> WALKING_TO_RECEPTION allowed")
	assert_fn.call(fsm.transition_to(PatientStateMachine.State.QUEUED), "PatientFSM: WALKING_TO_RECEPTION -> QUEUED allowed")
	assert_fn.call(fsm.transition_to(PatientStateMachine.State.WALKING_TO_EXIT), "PatientFSM: QUEUED -> WALKING_TO_EXIT allowed")
	# Illegal: cannot be called once leaving
	assert_fn.call(not fsm.transition_to(PatientStateMachine.State.CALLED), "PatientFSM: blocks illegal WALKING_TO_EXIT -> CALLED")
	assert_fn.call(fsm.transition_to(PatientStateMachine.State.LEFT), "PatientFSM: WALKING_TO_EXIT -> LEFT allowed")
	assert_fn.call(not fsm.transition_to(PatientStateMachine.State.QUEUED), "PatientFSM: blocks any transition out of LEFT")
	fsm.free()
