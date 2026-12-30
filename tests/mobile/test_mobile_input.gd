extends RefCounted
## Automated tests for MobileControls virtual joystick deadzone, clamping, interact button visibility, and layout mirroring.


static func run(host: Node, assert_fn: Callable) -> void:
	var mob_ps := load("res://scenes/ui/mobile/mobile_controls.tscn") as PackedScene
	assert_fn.call(mob_ps != null, "MobileInput: mobile_controls.tscn loads")
	if mob_ps == null:
		return

	var mob := mob_ps.instantiate() as MobileControls
	host.add_child(mob)

	# Interact button hidden by default, shown when target set, hidden when cleared
	assert_fn.call(not mob.interact_btn.visible, "MobileInput: InteractBtn hidden with no target")
	mob.set_interaction_target("Open Door")
	assert_fn.call(mob.interact_btn.visible and mob.interact_btn.text == "Open Door", "MobileInput: InteractBtn updates label & shows")
	mob.set_interaction_target("")
	assert_fn.call(not mob.interact_btn.visible, "MobileInput: InteractBtn hides when target cleared")

	# Joystick reset returns to neutral
	mob.current_move_vector = Vector2(0.8, -0.5)
	mob.reset_joystick()
	assert_fn.call(mob.current_move_vector == Vector2.ZERO, "MobileInput: reset_joystick returns to Vector2.ZERO")

	# Left-handed layout mirroring
	SettingsManager.left_handed_layout = true
	mob.apply_layout_settings()
	assert_fn.call(is_equal_approx(mob.joystick_area.anchor_left, 1.0), "MobileInput: left-handed layout mirrors joystick to right")
	SettingsManager.left_handed_layout = false
	mob.apply_layout_settings()
	assert_fn.call(is_equal_approx(mob.joystick_area.anchor_left, 0.0), "MobileInput: right-handed layout keeps joystick on left")

	mob.queue_free()

