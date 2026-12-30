extends RefCounted
## Automated tests for ChairInteractable sitting, state lock, and standing restoration.


static func run(host: Node, assert_fn: Callable) -> void:
	var player_ps := load("res://scenes/player/player.tscn") as PackedScene
	var chair_ps := load("res://scenes/furniture/waiting_area/waiting_room_chairs.tscn") as PackedScene
	var player := player_ps.instantiate() as PlayerController
	var chair_root := chair_ps.instantiate()
	host.add_child(player)
	host.add_child(chair_root)

	var chair := chair_root.get_node("Interactable") as ChairInteractable
	assert_fn.call(chair != null, "ChairInteraction: WaitingRoomChairs uses ChairInteractable")

	chair.interact(player)
	assert_fn.call(player.current_state == PlayerState.State.SITTING, "ChairInteraction: player enters SITTING state")
	assert_fn.call(not PlayerState.can_move_in_state(player.current_state), "ChairInteraction: normal walking disabled while SITTING")

	player.request_interact()
	assert_fn.call(player.current_state == PlayerState.State.IDLE, "ChairInteraction: Stand Up restores IDLE state")

	player.queue_free()
	chair_root.queue_free()

