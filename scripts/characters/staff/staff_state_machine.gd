class_name StaffStateMachine
extends Node
## Reusable 14-state autonomous Employee AI state machine with validated transitions.

signal state_changed(old_state: State, new_state: State)

enum State {
	OFF_DUTY,
	CLOCKING_IN,
	WALKING_TO_WORKSTATION,
	WORKING,
	IDLE_AT_WORKSTATION,
	ASSISTING_PATIENT,
	MOVING_TO_ASSIGNED_TASK,
	PREPARING_ROOM,
	ON_BREAK,
	RETURNING_FROM_BREAK,
	FINISHING_SHIFT,
	WALKING_TO_EXIT,
	UNAVAILABLE,
	STAFF_BLOCKED,
}

const ALLOWED: Dictionary = {
	State.OFF_DUTY: [State.CLOCKING_IN, State.UNAVAILABLE],
	State.CLOCKING_IN: [State.WALKING_TO_WORKSTATION, State.IDLE_AT_WORKSTATION, State.UNAVAILABLE],
	State.WALKING_TO_WORKSTATION: [State.IDLE_AT_WORKSTATION, State.WORKING, State.STAFF_BLOCKED, State.FINISHING_SHIFT],
	State.IDLE_AT_WORKSTATION: [State.WORKING, State.ASSISTING_PATIENT, State.MOVING_TO_ASSIGNED_TASK, State.PREPARING_ROOM, State.ON_BREAK, State.FINISHING_SHIFT, State.UNAVAILABLE],
	State.WORKING: [State.IDLE_AT_WORKSTATION, State.ASSISTING_PATIENT, State.MOVING_TO_ASSIGNED_TASK, State.ON_BREAK, State.FINISHING_SHIFT],
	State.ASSISTING_PATIENT: [State.IDLE_AT_WORKSTATION, State.WORKING, State.FINISHING_SHIFT],
	State.MOVING_TO_ASSIGNED_TASK: [State.WORKING, State.PREPARING_ROOM, State.ASSISTING_PATIENT, State.IDLE_AT_WORKSTATION, State.STAFF_BLOCKED],
	State.PREPARING_ROOM: [State.IDLE_AT_WORKSTATION, State.WALKING_TO_WORKSTATION, State.ON_BREAK, State.FINISHING_SHIFT],
	State.ON_BREAK: [State.RETURNING_FROM_BREAK, State.FINISHING_SHIFT, State.UNAVAILABLE],
	State.RETURNING_FROM_BREAK: [State.WALKING_TO_WORKSTATION, State.IDLE_AT_WORKSTATION],
	State.FINISHING_SHIFT: [State.WALKING_TO_EXIT, State.OFF_DUTY],
	State.WALKING_TO_EXIT: [State.OFF_DUTY, State.STAFF_BLOCKED],
	State.UNAVAILABLE: [State.OFF_DUTY, State.CLOCKING_IN],
	State.STAFF_BLOCKED: [State.IDLE_AT_WORKSTATION, State.WALKING_TO_WORKSTATION, State.WALKING_TO_EXIT, State.UNAVAILABLE],
}

var current_state: State = State.OFF_DUTY


func can_transition_to(next_st: State) -> bool:
	if next_st == current_state:
		return false
	return (ALLOWED.get(current_state, []) as Array).has(next_st)


func transition_to(next_st: State) -> bool:
	if not can_transition_to(next_st):
		return false
	var prev := current_state
	current_state = next_st
	state_changed.emit(prev, next_st)
	return true


func force_state(st: State) -> void:
	var prev := current_state
	current_state = st
	state_changed.emit(prev, st)


static func get_state_name(st: State) -> String:
	return State.keys()[clampi(int(st), 0, State.size() - 1)]
