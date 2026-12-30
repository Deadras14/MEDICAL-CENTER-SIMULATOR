extends RefCounted
## Tests Phase 2 patient spawning, population cap (6), duplicate ID prevention, and model/animation validity.


static func run(rhu: Node, assert_fn: Callable) -> void:
	var spawn_mgr := rhu.get_node("PatientSpawnSystem") as PatientSpawnManager
	spawn_mgr.pause_spawning()
	spawn_mgr.clear_all_patients()

	var p1 := spawn_mgr.spawn_one_patient()
	assert_fn.call(p1 != null, "PatientSpawn: spawns valid PatientNPC")
	assert_fn.call(p1.anim_controller.has_valid_rig, "PatientSpawn: spawned patient has verified Skeleton3D + AnimationPlayer")
	assert_fn.call(p1.get_current_state() == PatientStateMachine.State.WALKING_TO_RECEPTION, "PatientSpawn: enters WALKING_TO_RECEPTION")

	# Duplicate ID rejected
	var dup_profile := PatientSimulationData.from_dict(p1.data.to_dict())
	var dup_npc := spawn_mgr.spawn_one_patient(dup_profile)
	assert_fn.call(dup_npc == null, "PatientSpawn: duplicate patient_id rejected")

	# Population cap respected (max_active_patients = 6)
	spawn_mgr.spawn_multiple(10)
	assert_fn.call(spawn_mgr.get_active_count() == spawn_mgr.settings.max_active_patients, "PatientSpawn: enforces max_active_patients (6)")

	spawn_mgr.clear_all_patients()
	assert_fn.call(spawn_mgr.get_active_count() == 0, "PatientSpawn: clear_all_patients empties population")
