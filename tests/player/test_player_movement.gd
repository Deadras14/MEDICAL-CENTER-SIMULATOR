extends RefCounted
## Automated tests for Phase 1 PlayerController movement, diagonal normalization, states, and rigged animations.


static func run(host: Node, assert_fn: Callable) -> void:
	var ps := load("res://scenes/player/player.tscn") as PackedScene
	assert_fn.call(ps != null, "PlayerMovement: player.tscn loads")
	if ps == null:
		return

	var player := ps.instantiate() as PlayerController
	host.add_child(player)

	# Verify rigged visual model loaded with compatible animations
	assert_fn.call(player.animation_controller.has_valid_rig, "PlayerMovement: configured visual has valid Skeleton3D + AnimationPlayer")
	var clips := player.animation_controller.get_available_clips()
	assert_fn.call(clips.has("Idle") and clips.has("Walk") and clips.has("Run"), "PlayerMovement: verified Idle, Walk, Run clips exist")

	# Diagonal input must be clamped to unit length (never faster than straight)
	player.set_virtual_move_input(Vector2(1.0, 1.0))
	assert_fn.call(player._virtual_move_input.length() <= 1.001, "PlayerMovement: diagonal virtual input normalized <= 1.0")

	# Walk speed vs Fast-walk speed configuration
	assert_fn.call(is_equal_approx(player.movement_settings.walk_speed, 3.5), "PlayerMovement: default walk_speed == 3.5 m/s")
	assert_fn.call(is_equal_approx(player.movement_settings.fast_walk_speed, 5.0), "PlayerMovement: default fast_walk_speed == 5.0 m/s")

	# Movement lock stops virtual input
	player.set_movement_locked(true)
	assert_fn.call(player._virtual_move_input == Vector2.ZERO, "PlayerMovement: movement lock clears virtual input")
	player.set_movement_locked(false)

	player.queue_free()

