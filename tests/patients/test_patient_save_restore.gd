extends RefCounted
## Tests Phase 2 SaveManager v3 patient simulation save & restore without duplicating NPCs or conflicting seats.


static func run(rhu: Node, assert_fn: Callable) -> void:
	var spawn_mgr := rhu.get_node("PatientSpawnSystem") as PatientSpawnManager
	var seat_mgr := rhu.get_node("WaitingAreaSeats") as WaitingSeatManager
	var q_mgr := rhu.get_node("PatientQueueSystem") as PatientQueueManager
	spawn_mgr.clear_all_patients()

	var p1 := spawn_mgr.spawn_one_patient()
	var p2 := spawn_mgr.spawn_one_patient()
	var s1 := seat_mgr.reserve_best_seat(p1.data.patient_id, p1.global_position)
	seat_mgr.mark_seat_occupied(s1, p1.data.patient_id)
	p1.data.reserved_seat_id = s1

	var sim_blob := spawn_mgr.serialize_simulation()
	var saved := SaveManager.save_game("phase2_qa_slot", {}, {}, sim_blob)
	assert_fn.call(saved, "PatientSaveRestore: SaveManager v3 saves patient simulation")

	# Load twice to verify zero duplication
	var loaded := SaveManager.load_game("phase2_qa_slot")
	var pending := SaveManager.consume_pending_patients_data()
	var count := spawn_mgr.restore_simulation(pending)
	assert_fn.call(not loaded.is_empty() and count == 2 and spawn_mgr.get_active_count() == 2, "PatientSaveRestore: restores exact 2 patients without duplicates")
	assert_fn.call(seat_mgr.get_seat_state(s1) == WaitingSeatManager.SeatState.OCCUPIED, "PatientSaveRestore: restores occupied seat without conflict")
	assert_fn.call(q_mgr.get_waiting_count() == 2, "PatientSaveRestore: rebuilds queue tickets cleanly")

	# Re-restoring same blob clears first and does not duplicate
	var count2 := spawn_mgr.restore_simulation(pending)
	assert_fn.call(count2 == 2 and spawn_mgr.get_active_count() == 2, "PatientSaveRestore: repeated load produces zero duplicate NPCs")

	SaveManager.delete_save("phase2_qa_slot")
	spawn_mgr.clear_all_patients()
