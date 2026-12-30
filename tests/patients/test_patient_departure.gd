extends RefCounted
## Tests patient exit completion removes NPC from active population only upon reaching LEFT state.


static func run(rhu: Node, assert_fn: Callable) -> void:
	var spawn_mgr := rhu.get_node("PatientSpawnSystem") as PatientSpawnManager
	spawn_mgr.clear_all_patients()

	var p := spawn_mgr.spawn_one_patient()
	assert_fn.call(spawn_mgr.get_active_count() == 1, "PatientDeparture: active count is 1 after spawn")
	p.transition_to(PatientStateMachine.State.WALKING_TO_EXIT)
	assert_fn.call(spawn_mgr.get_active_count() == 1, "PatientDeparture: still counted while WALKING_TO_EXIT")
	p.transition_to(PatientStateMachine.State.LEFT)
	assert_fn.call(spawn_mgr.get_active_count() == 0, "PatientDeparture: removed from active population upon LEFT")
