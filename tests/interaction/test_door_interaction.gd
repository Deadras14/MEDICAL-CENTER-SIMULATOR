extends RefCounted
## Automated tests for DoorInteractable open/close states, prompt updates, and lock behavior.


static func run(host: Node, assert_fn: Callable) -> void:
	var door_ps := load("res://scenes/interactive/door.tscn") as PackedScene
	assert_fn.call(door_ps != null, "DoorInteraction: door.tscn loads")
	if door_ps == null:
		return

	var door_root := door_ps.instantiate()
	host.add_child(door_root)
	var door := door_root.get_node("HingePivot/DoorBody") as DoorInteractable
	assert_fn.call(door != null and door.door_state == DoorInteractable.DoorState.CLOSED, "DoorInteraction: starts CLOSED")
	assert_fn.call(door.get_interaction_text() == "Open Door", "DoorInteraction: prompt says Open Door when closed")

	# Trigger open
	door.interact(host)
	assert_fn.call(door.door_state == DoorInteractable.DoorState.OPENING or door.door_state == DoorInteractable.DoorState.OPEN, "DoorInteraction: transitions to OPENING/OPEN")

	# Simulate finished open state -> close
	door.door_state = DoorInteractable.DoorState.OPEN
	assert_fn.call(door.get_interaction_text() == "Close Door", "DoorInteraction: prompt says Close Door when open")
	door.interact(host)
	assert_fn.call(door.door_state == DoorInteractable.DoorState.CLOSING or door.door_state == DoorInteractable.DoorState.CLOSED, "DoorInteraction: transitions to CLOSING/CLOSED")

	# Locked door blocks interaction
	door.door_state = DoorInteractable.DoorState.CLOSED
	door.is_locked = true
	assert_fn.call(not door.can_interact(host), "DoorInteraction: locked door rejects interaction")

	door_root.queue_free()

