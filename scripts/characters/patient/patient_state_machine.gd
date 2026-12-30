class_name PatientStateMachine
extends Node
## Centralized Phase 2 Patient AI finite state machine with strict transition validation.

signal state_changed(old_state: State, new_state: State)
signal invalid_transition_blocked(from_state: State, to_state: State)

enum State {
	SPAWNING,
	ENTERING_FACILITY,
	WALKING_TO_RECEPTION,
	AWAITING_REGISTRATION,
	WAITING_FOR_RECEPTION,
	QUEUED,
	WALKING_TO_SEAT,
	SITTING,
	WAITING_FOR_SERVICE,
	CALLED,
	WALKING_TO_CONSULTATION,
	AWAITING_SERVICE,
	SERVICE_IN_PROGRESS,
	SERVICE_COMPLETED,
	WALKING_TO_EXIT,
	LEAVING,
	LEFT,
	PATIENT_BLOCKED,
	PATIENT_UNAVAILABLE,
}

# Explicit allowed transition graph preventing illegal states (e.g., LEAVING -> CALLED)
const ALLOWED_TRANSITIONS: Dictionary = {
	State.SPAWNING: [State.ENTERING_FACILITY, State.WALKING_TO_RECEPTION, State.WALKING_TO_SEAT, State.WAITING_FOR_SERVICE, State.WALKING_TO_EXIT, State.PATIENT_UNAVAILABLE],
	State.ENTERING_FACILITY: [State.WALKING_TO_RECEPTION, State.WALKING_TO_EXIT, State.PATIENT_BLOCKED, State.PATIENT_UNAVAILABLE],
	State.WALKING_TO_RECEPTION: [State.AWAITING_REGISTRATION, State.WAITING_FOR_RECEPTION, State.QUEUED, State.WALKING_TO_EXIT, State.PATIENT_BLOCKED],
	State.AWAITING_REGISTRATION: [State.WAITING_FOR_RECEPTION, State.QUEUED, State.WALKING_TO_SEAT, State.WALKING_TO_EXIT, State.LEAVING],
	State.WAITING_FOR_RECEPTION: [State.AWAITING_REGISTRATION, State.QUEUED, State.WALKING_TO_SEAT, State.WALKING_TO_EXIT, State.LEAVING],
	State.QUEUED: [State.WALKING_TO_SEAT, State.WAITING_FOR_SERVICE, State.CALLED, State.WALKING_TO_EXIT, State.LEAVING],
	State.WALKING_TO_SEAT: [State.SITTING, State.WAITING_FOR_SERVICE, State.CALLED, State.WALKING_TO_EXIT, State.PATIENT_BLOCKED],
	State.SITTING: [State.WAITING_FOR_SERVICE, State.CALLED, State.WALKING_TO_EXIT, State.LEAVING],
	State.WAITING_FOR_SERVICE: [State.CALLED, State.WALKING_TO_EXIT, State.LEAVING],
	State.CALLED: [State.WALKING_TO_CONSULTATION, State.AWAITING_SERVICE, State.WALKING_TO_EXIT],
	State.WALKING_TO_CONSULTATION: [State.AWAITING_SERVICE, State.SERVICE_IN_PROGRESS, State.WALKING_TO_EXIT, State.PATIENT_BLOCKED],
	State.AWAITING_SERVICE: [State.SERVICE_IN_PROGRESS, State.SERVICE_COMPLETED, State.WALKING_TO_EXIT],
	State.SERVICE_IN_PROGRESS: [State.SERVICE_COMPLETED],
	State.SERVICE_COMPLETED: [State.WALKING_TO_EXIT, State.LEAVING],
	State.WALKING_TO_EXIT: [State.LEAVING, State.LEFT, State.PATIENT_BLOCKED],
	State.LEAVING: [State.WALKING_TO_EXIT, State.LEFT],
	State.LEFT: [],
	State.PATIENT_BLOCKED: [State.WALKING_TO_RECEPTION, State.WALKING_TO_SEAT, State.WALKING_TO_CONSULTATION, State.WALKING_TO_EXIT, State.LEAVING, State.PATIENT_UNAVAILABLE],
	State.PATIENT_UNAVAILABLE: [State.WALKING_TO_EXIT, State.LEFT],
}

var current_state: State = State.SPAWNING
var verbose_logging: bool = false


func can_transition_to(next_state: State) -> bool:
	if next_state == current_state:
		return false
	var allowed: Array = ALLOWED_TRANSITIONS.get(current_state, [])
	return allowed.has(next_state)


func transition_to(next_state: State) -> bool:
	if not can_transition_to(next_state):
		invalid_transition_blocked.emit(current_state, next_state)
		return false
	var prev := current_state
	current_state = next_state
	if verbose_logging:
		print("[PatientFSM] %s -> %s" % [get_state_name(prev), get_state_name(next_state)])
	state_changed.emit(prev, next_state)
	return true


func force_state(state: State) -> void:
	## Used strictly during SaveManager restoration to place a restored NPC into its saved state.
	var prev := current_state
	current_state = state
	state_changed.emit(prev, state)


func is_departing_or_left() -> bool:
	return current_state == State.WALKING_TO_EXIT or current_state == State.LEAVING or current_state == State.LEFT


func is_waiting_for_call() -> bool:
	return current_state == State.QUEUED or current_state == State.WAITING_FOR_SERVICE or current_state == State.SITTING


static func get_state_name(s: State) -> String:
	return State.keys()[clampi(int(s), 0, State.size() - 1)]
