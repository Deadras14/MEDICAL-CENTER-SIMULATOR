extends RefCounted
## Automated tests for Phase 1 SaveManager v2 player transform/camera save, restore, invalid-position correction, and v1 compatibility.


static func run(host: Node, assert_fn: Callable) -> void:
	var player_ps := load("res://scenes/player/player.tscn") as PackedScene
	var player := player_ps.instantiate() as PlayerController
	host.add_child(player)

	# 1. Save valid player transform & camera zoom
	player.global_position = Vector3(-4.2, 0.1, 3.5)
	player.visual_root.rotation.y = 1.25
	player.camera_controller.set_zoom(2.4)
	var pdata := player.get_save_data()
	var saved := SaveManager.save_game("phase1_qa_slot", {}, pdata)
	assert_fn.call(saved, "PlayerSaveRestore: SaveManager saves v2 slot with player data")

	# 2. Mutate player and restore from disk
	player.global_position = Vector3.ZERO
	player.camera_controller.set_zoom(4.8)
	var loaded := SaveManager.load_game("phase1_qa_slot")
	var pending := SaveManager.consume_pending_player_data()
	var ok := player.restore_save_data(pending, Vector3(0.0, 0.1, 12.2))
	assert_fn.call(not loaded.is_empty() and ok, "PlayerSaveRestore: restores saved player data cleanly")
	assert_fn.call(player.global_position.distance_to(Vector3(-4.2, 0.1, 3.5)) < 0.01, "PlayerSaveRestore: exact position restored")
	assert_fn.call(is_equal_approx(player.camera_controller.desired_zoom, 2.4), "PlayerSaveRestore: camera zoom restored")

	# 3. Verify invalid out-of-bounds saved position falls back to safe default spawn
	var bad_data := {"position": [999.0, -50.0, 999.0], "last_safe_position": [999.0, -50.0, 999.0]}
	var used_saved := player.restore_save_data(bad_data, Vector3(0.0, 0.1, 12.2))
	assert_fn.call(not used_saved and player.global_position.distance_to(Vector3(0.0, 0.1, 12.2)) < 0.01, "PlayerSaveRestore: invalid position corrected to safe default spawn")

	# 4. Verify Phase 0 v1 save payload still passes validation
	var v1_payload := {"schema_version": 1, "game": {"facility_name": "Legacy RHU", "current_stage": 1}}
	assert_fn.call(SaveManager.validate_save_data(v1_payload), "PlayerSaveRestore: backward compatible with Phase 0 v1 saves")

	SaveManager.delete_save("phase1_qa_slot")
	player.queue_free()

