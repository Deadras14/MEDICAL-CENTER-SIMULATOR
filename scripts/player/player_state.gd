class_name PlayerState
extends RefCounted
## Defines the Phase 1 player locomotion and interaction state machine states.

enum State {
	IDLE,
	WALKING,
	FAST_WALKING,
	INTERACTING,
	SITTING,
	LYING,
	GETTING_UP,
}


static func get_state_name(state: State) -> String:
	return State.keys()[clampi(int(state), 0, State.size() - 1)]


static func can_move_in_state(state: State) -> bool:
	return state == State.IDLE or state == State.WALKING or state == State.FAST_WALKING
