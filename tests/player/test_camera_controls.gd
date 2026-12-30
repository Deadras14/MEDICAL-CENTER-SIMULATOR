extends RefCounted
## Automated tests for PlayerCameraController orbit, pitch clamping, zoom range, and SpringArm3D setup.


static func run(host: Node, assert_fn: Callable) -> void:
	var ps := load("res://scenes/player/player.tscn") as PackedScene
	if ps == null:
		assert_fn.call(false, "CameraControls: player.tscn loads")
		return
	var player := ps.instantiate() as PlayerController
	host.add_child(player)
	var cam := player.camera_controller

	# Test yaw & pitch clamping (cannot flip upside down)
	cam.apply_look_delta(Vector2(120.0, -5000.0), false)
	assert_fn.call(cam.target_pitch_rad <= deg_to_rad(cam.settings.pitch_max_deg) + 0.001, "CameraControls: pitch clamped at max")
	cam.apply_look_delta(Vector2(-80.0, 5000.0), false)
	assert_fn.call(cam.target_pitch_rad >= deg_to_rad(cam.settings.pitch_min_deg) - 0.001, "CameraControls: pitch clamped at min")

	# Test zoom clamping [1.5, 5.0]
	cam.adjust_zoom(-20.0)
	assert_fn.call(is_equal_approx(cam.desired_zoom, cam.settings.min_zoom), "CameraControls: zoom clamped to min_zoom (1.5m)")
	cam.adjust_zoom(20.0)
	assert_fn.call(is_equal_approx(cam.desired_zoom, cam.settings.max_zoom), "CameraControls: zoom clamped to max_zoom (5.0m)")

	# Verify SpringArm3D collision mask is environment layer 1
	assert_fn.call(cam.spring_arm.collision_mask == 1, "CameraControls: SpringArm3D collides with architecture layer 1")

	player.queue_free()

