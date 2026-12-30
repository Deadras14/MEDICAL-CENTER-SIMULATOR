extends Node
## Headless Phase 7 Automated Test Runner (18 dental test modules + performance benchmark + UI checks).

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] " + label)
	else:
		_failed += 1
		push_error("[FAIL] " + label)
		print("[FAIL] " + label)


func _ready() -> void:
	print("=== MEDICAL CENTER SIMULATOR — PHASE 7 TEST SUITE ===")
	var rhu_ps := load("res://scenes/facilities/rhu/rhu_main.tscn") as PackedScene
	var rhu := rhu_ps.instantiate()
	add_child(rhu)
	await get_tree().process_frame

	var dm := rhu.get_node_or_null("DentalEncounterManager") as DentalEncounterManager
	var em := rhu.get_node_or_null("EmployeeManager") as EmployeeManager
	var rm := rhu.get_node_or_null("ReceptionManager") as ReceptionManager
	var pm := rhu.get_node_or_null("PharmacyManager") as PharmacyManager
	_assert(dm != null and em != null and rm != null and pm != null, "Phase7Setup: rhu_main.tscn mounts DentalEncounterManager cleanly")

	# 18 Dental Automated Test Modules
	load("res://tests/dental/test_dental_department_unlock.gd").run(dm, _assert)
	load("res://tests/dental/test_dental_room_loading.gd").run(rhu, _assert)
	load("res://tests/dental/test_dental_chair_reservation.gd").run(dm, _assert)
	load("res://tests/dental/test_dental_appointment.gd").run(rm, _assert)
	load("res://tests/dental/test_dental_queue.gd").run(rm, _assert)
	load("res://tests/dental/test_dental_patient_navigation.gd").run(rhu, _assert)
	load("res://tests/dental/test_patient_chair_position.gd").run(dm, rhu, _assert)
	load("res://tests/dental/test_dentist_assignment.gd").run(dm, em, _assert)
	load("res://tests/dental/test_dental_room_preparation.gd").run(dm, em, pm, _assert)
	load("res://tests/dental/test_dental_encounter_creation.gd").run(dm, _assert)
	load("res://tests/dental/test_dental_service_progress.gd").run(dm, em, pm, _assert)
	load("res://tests/dental/test_dental_outcome.gd").run(dm, em, pm, rm, _assert)
	load("res://tests/dental/test_dental_supply_reservation.gd").run(dm, em, pm, _assert)
	load("res://tests/dental/test_dental_supply_release.gd").run(dm, em, pm, _assert)
	load("res://tests/dental/test_dental_inventory_deduction.gd").run(dm, em, pm, _assert)
	load("res://tests/dental/test_dental_followup.gd").run(dm, em, pm, rm, _assert)
	load("res://tests/dental/test_dental_room_turnover.gd").run(dm, em, pm, _assert)
	load("res://tests/dental/test_dental_save_load.gd").run(dm, em, pm, _assert)

	# Performance Benchmark: 20 full dental encounter + supply + turnover cycles
	dm.clear_all()
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	em.hire_role_direct("dentist", "Dr. Marco Villar")
	var t0 := Time.get_ticks_usec()
	for i in range(1, 21):
		var enc: DentalEncounterData = dm.create_encounter("RHU-%06d" % i, "Perf Patient %d" % i, "VIS-P%03d" % i, "DENTAL-GENERAL")["encounter"]
		dm.assign_dentist(enc.encounter_id)
		dm.prepare_room_and_reserve_supplies(enc.encounter_id)
		dm.start_service(enc.encounter_id)
		dm.advance_service_progress(enc.encounter_id, 100.0)
		dm.complete_encounter(enc.encounter_id, DentalEncounterData.DentalOutcome.COMPLETED)
		dm.room_mgr.complete_room_cleaning("dental_room_01", em)
	var elapsed_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	print("[PERF] 20 full dental encounters + supply deductions + turnovers: %.2f ms (avg %.2f ms/encounter)" % [elapsed_ms, elapsed_ms / 20.0])
	_assert(elapsed_ms < 200.0, "DentalPerf: 20 encounter cycles under 200ms (%.2f ms)" % elapsed_ms)

	# UI & Debugger Mount Checks
	var hud := rhu.get_node_or_null("HUD")
	var ddash := hud.get_node_or_null("DentalDepartmentDashboard") as DentalDepartmentDashboardUI if hud != null else null
	var dsvc := hud.get_node_or_null("DentalServiceScreen") as DentalServiceScreenUI if hud != null else null
	var ddbg := hud.get_node_or_null("DentalDepartmentDebugger") as DentalDepartmentDebugger if hud != null else null
	_assert(ddash != null and dsvc != null and ddbg != null, "Phase7UI: Dental Dashboard, Service Screen, and F8 Debugger mounted in HUD")
	if ddash != null:
		ddash.open_dashboard(0)
		_assert(ddash.is_open and ddash.visible, "Phase7UI: DentalDepartmentDashboard opens cleanly")
		ddash.close_dashboard()
		_assert(not ddash.is_open and not ddash.visible, "Phase7UI: DentalDepartmentDashboard closes cleanly")

	# Clean reset for gameplay
	dm.clear_all()
	dm.save_all_dental_data()

	print("=== PHASE 7 SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	rhu.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if _failed == 0 else 1)
