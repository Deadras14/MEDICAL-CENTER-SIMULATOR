extends RefCounted


static func run(_em: EmployeeManager, assert_fn: Callable) -> void:
	var fsm := StaffStateMachine.new()
	assert_fn.call(fsm.current_state == StaffStateMachine.State.OFF_DUTY, "StaffAIStates: starts OFF_DUTY")
	assert_fn.call(fsm.transition_to(StaffStateMachine.State.CLOCKING_IN), "StaffAIStates: OFF_DUTY -> CLOCKING_IN allowed")
	assert_fn.call(fsm.transition_to(StaffStateMachine.State.WALKING_TO_WORKSTATION), "StaffAIStates: CLOCKING_IN -> WALKING_TO_WORKSTATION allowed")
	assert_fn.call(fsm.transition_to(StaffStateMachine.State.IDLE_AT_WORKSTATION), "StaffAIStates: WALKING -> IDLE_AT_WORKSTATION allowed")
	assert_fn.call(fsm.transition_to(StaffStateMachine.State.ON_BREAK), "StaffAIStates: IDLE -> ON_BREAK allowed")
	assert_fn.call(not fsm.transition_to(StaffStateMachine.State.WORKING), "StaffAIStates: blocks direct ON_BREAK -> WORKING without returning")
	fsm.free()
