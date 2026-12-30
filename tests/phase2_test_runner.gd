extends Node
## Master Phase 2 Godot 4.8 Automated Test Runner + 6-Patient Simulation Performance Check.

const TestSpawn = preload("res://tests/patients/test_patient_spawn.gd")
const TestFSM = preload("res://tests/patients/test_patient_state_machine.gd")
const TestNav = preload("res://tests/patients/test_patient_navigation.gd")
const TestQueue = preload("res://tests/patients/test_patient_queue.gd")
const TestSeats = preload("res://tests/patients/test_waiting_seats.gd")
const TestCall = preload("res://tests/patients/test_patient_calling.gd")
const TestPatience = preload("res://tests/patients/test_patient_patience.gd")
const TestDepart = preload("res://tests/patients/test_patient_departure.gd")
const TestSave = preload("res://tests/patients/test_patient_save_restore.gd")

var passed: int = 0
var failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		passed += 1
		print("[PASS] ", label)
	else:
		failed += 1
		printerr("[FAIL] ", label)


func _ready() -> void:
	print("=== MEDICAL CENTER SIMULATOR — PHASE 2 TEST SUITE ===")
	var fn := Callable(self, "_assert")

	var rhu_ps := load("res://scenes/facilities/rhu/rhu_main.tscn") as PackedScene
	_assert(rhu_ps != null, "Phase2Setup: rhu_main.tscn loads cleanly")
	if rhu_ps == null:
		get_tree().quit(1)
		return

	var rhu := rhu_ps.instantiate()
	add_child(rhu)

	TestSpawn.run(rhu, fn)
	TestFSM.run(rhu, fn)
	TestNav.run(rhu, fn)
	TestQueue.run(rhu, fn)
	TestSeats.run(rhu, fn)
	TestCall.run(rhu, fn)
	TestPatience.run(rhu, fn)
	TestDepart.run(rhu, fn)
	TestSave.run(rhu, fn)

	# 6-patient simultaneous CPU tick benchmark & player interaction compatibility check
	var spawn_mgr := rhu.get_node("PatientSpawnSystem") as PatientSpawnManager
	spawn_mgr.clear_all_patients()
	var spawned6 := spawn_mgr.spawn_multiple(6)
	_assert(spawned6 == 6, "SixPatientPerf: spawned 6 simultaneous rigged patients")

	var t0 := Time.get_ticks_usec()
	for _step in range(30):
		for npc in spawn_mgr.get_all_patients():
			npc._physics_process(1.0 / 60.0)
	var elapsed_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var per_tick_ms := elapsed_ms / 30.0
	print("[PERF] 6 simultaneous patients x 30 physics ticks: total=%.2f ms (avg=%.3f ms/tick)" % [elapsed_ms, per_tick_ms])
	_assert(per_tick_ms < 10.0, "SixPatientPerf: avg CPU tick time under 10ms budget (%.3f ms)" % per_tick_ms)

	# Verify player interaction compatibility with active patient
	var first_npc := spawn_mgr.get_all_patients()[0]
	var pdata := first_npc.interaction_body.get_panel_data()
	_assert(pdata.has("name") and str(pdata["category"]).begins_with("Patient"), "PlayerPatientInteraction: PatientInteractable panel payload valid")

	# Verify Queue Display & AI Debugger mounted in HUD
	_assert(rhu.get_node_or_null("HUD/PatientQueueDisplay") != null, "Phase2UI: PatientQueueDisplay mounted in HUD")
	_assert(rhu.get_node_or_null("HUD/PatientAIDebugger") != null, "Phase2UI: PatientAIDebugger mounted in HUD")

	rhu.queue_free()
	print("=== PHASE 2 SUMMARY: %d passed, %d failed ===" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
