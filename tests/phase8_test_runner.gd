extends Node
## Automated Phase 8 Test Runner (Laboratory, Diagnostic Services, Equipment, Maintenance, Save/Load & Perf).

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] " + msg)
	else:
		_failed += 1
		push_error("[FAIL] " + msg)
		print("[FAIL] " + msg)


func _ready() -> void:
	print("=== MEDICAL CENTER SIMULATOR — PHASE 8 TEST SUITE ===")
	var rhu_scene := load("res://scenes/facilities/rhu/rhu_main.tscn") as PackedScene
	var rhu := rhu_scene.instantiate()
	add_child(rhu)
	await get_tree().process_frame

	var dm := rhu.get_node_or_null("DiagnosticOrderManager") as DiagnosticOrderManager
	var em := rhu.get_node_or_null("EmployeeManager") as EmployeeManager
	var pm := rhu.get_node_or_null("PharmacyManager") as PharmacyManager
	var rm := rhu.get_node_or_null("ReceptionManager") as ReceptionManager
	_assert(dm != null and em != null and pm != null and rm != null, "Phase8Setup: rhu_main.tscn mounts DiagnosticOrderManager cleanly")

	# 9 Laboratory tests (Expanded RHU Stage 2 unlocks lab_technician)
	GameManager.current_stage = GameManager.FacilityStage.EXPANDED_RHU
	load("res://tests/laboratory/test_laboratory_room_loading.gd").run(_assert)
	load("res://tests/laboratory/test_laboratory_workstation.gd").run(dm, _assert)
	load("res://tests/laboratory/test_laboratory_order_creation.gd").run(dm, _assert)
	load("res://tests/laboratory/test_laboratory_queue.gd").run(rm, _assert)
	load("res://tests/laboratory/test_laboratory_technician_assignment.gd").run(dm, em, _assert)
	load("res://tests/laboratory/test_laboratory_service_progress.gd").run(dm, em, pm, _assert)
	load("res://tests/laboratory/test_laboratory_result_status.gd").run(dm, em, pm, _assert)
	load("res://tests/laboratory/test_laboratory_inventory_reservation.gd").run(dm, em, pm, _assert)
	load("res://tests/laboratory/test_laboratory_cancellation.gd").run(dm, em, pm, _assert)

	# 10 Diagnostic tests (Stage 1 RHU lock verification + Stage 2 save/load)
	GameManager.current_stage = GameManager.FacilityStage.SMALL_RHU
	load("res://tests/diagnostics/test_diagnostic_equipment_import.gd").run(_assert)
	load("res://tests/diagnostics/test_equipment_reservation.gd").run(dm, _assert)
	load("res://tests/diagnostics/test_equipment_availability.gd").run(dm, _assert)
	load("res://tests/diagnostics/test_diagnostic_order_creation.gd").run(dm, _assert)
	load("res://tests/diagnostics/test_diagnostic_technician_assignment.gd").run(dm, em, _assert)
	load("res://tests/diagnostics/test_diagnostic_service_progress.gd").run(dm, em, pm, _assert)
	load("res://tests/diagnostics/test_result_record_creation.gd").run(dm, em, pm, _assert)
	load("res://tests/diagnostics/test_equipment_maintenance.gd").run(dm, _assert)
	load("res://tests/diagnostics/test_diagnostic_cancellation.gd").run(dm, em, pm, _assert)
	GameManager.current_stage = GameManager.FacilityStage.EXPANDED_RHU
	load("res://tests/diagnostics/test_diagnostic_save_load.gd").run(dm, em, pm, _assert)

	# Performance benchmark: 20 full lab + 20 full diagnostic cycles
	dm.clear_all(1)
	em.clear_all()
	pm.clear_all()
	pm.inv_mgr.initialize_starter_catalog(true)
	pm.inv_mgr.add_stock("PHR-000006", 50, "LAB-STORAGE-01", 0, InventoryTransactionData.TransactionType.STOCK_INITIALIZED, "", "SYSTEM", "Perf test stock")
	pm.inv_mgr.add_stock("PHR-000008", 50, "DIAG-STORAGE-01", 0, InventoryTransactionData.TransactionType.STOCK_INITIALIZED, "", "SYSTEM", "Perf test stock")
	em.hire_role_direct("lab_technician", "Tech. Ana Reyes")
	em.hire_role_direct("diagnostic_technician", "Tech. Paulo Diaz")
	var t0 := Time.get_ticks_usec()
	for i in range(20):
		var lo: LaboratoryOrderData = dm.lab_order_mgr.create_order("RHU-PL-%d" % i, "Lab Pat %d" % i, "VIS-PL-%d" % i, "LAB-GENERAL")["order"]
		dm.lab_order_mgr.assign_technician(lo.order_id)
		dm.lab_order_mgr.prepare_and_reserve(lo.order_id)
		dm.lab_order_mgr.start_service(lo.order_id)
		dm.lab_order_mgr.advance_progress(lo.order_id, 100.0)
		dm.lab_order_mgr.complete_order(lo.order_id)

		var dio: DiagnosticOrderData = dm.create_order("RHU-PD-%d" % i, "Diag Pat %d" % i, "VIS-PD-%d" % i, "DIA-ECG", "", 1)["order"]
		dm.assign_technician(dio.order_id)
		dm.prepare_and_reserve(dio.order_id, 1)
		dm.start_service(dio.order_id)
		dm.advance_progress(dio.order_id, 100.0)
		dm.complete_order(dio.order_id)
		if dm.equipment_mgr.get_equipment("EQ-ECG-01").status == DiagnosticEquipmentData.EquipmentStatus.MAINTENANCE_REQUIRED:
			dm.maintenance_mgr.complete_maintenance("EQ-ECG-01")
	var elapsed_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	print("[PERF] 20 Lab + 20 Diagnostic full cycles + results + stock deductions: %.2f ms (avg %.2f ms/cycle)" % [elapsed_ms, elapsed_ms / 40.0])
	_assert(elapsed_ms < 300.0, "Phase8Perf: 40 full lab/diagnostic cycles under 300ms (%.2f ms)" % elapsed_ms)

	# UI mounting check
	var hud := rhu.get_node_or_null("HUD")
	var ldash := hud.get_node_or_null("LaboratoryDashboard") as LaboratoryDashboardUI
	var ddash := hud.get_node_or_null("DiagnosticDashboard") as DiagnosticDashboardUI
	var ldbg := hud.get_node_or_null("LaboratoryDebugger") as LaboratoryDebuggerUI
	var ddbg := hud.get_node_or_null("DiagnosticDebugger") as DiagnosticDebuggerUI
	_assert(ldash != null and ddash != null and ldbg != null and ddbg != null, "Phase8UI: Lab & Diagnostic Dashboards + F9/F10 Debuggers mounted in HUD")
	ldash.open_dashboard()
	ddash.open_dashboard()
	_assert(ldash.visible and ddash.visible, "Phase8UI: Lab & Diagnostic Dashboards open cleanly")
	ldash.close_dashboard()
	ddash.close_dashboard()
	_assert(not ldash.visible and not ddash.visible, "Phase8UI: Lab & Diagnostic Dashboards close cleanly")

	GameManager.current_stage = GameManager.FacilityStage.SMALL_RHU
	print("=== PHASE 8 SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	rhu.queue_free()
	get_tree().quit(0 if _failed == 0 else 1)
