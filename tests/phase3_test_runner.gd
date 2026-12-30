extends Node
## Master Phase 3 Godot 4.8 Automated Test Runner executing all 16 Phase 3 test suites + UI verification.

const TReg = preload("res://tests/registration/test_patient_registration.gd")
const TDup = preload("res://tests/registration/test_duplicate_patient.gd")
const TSearch = preload("res://tests/registration/test_patient_search.gd")
const TVisit = preload("res://tests/registration/test_visit_creation.gd")
const TAptCreate = preload("res://tests/appointments/test_appointment_creation.gd")
const TAptCap = preload("res://tests/appointments/test_appointment_capacity.gd")
const TAptResch = preload("res://tests/appointments/test_appointment_reschedule.gd")
const TAptCancel = preload("res://tests/appointments/test_appointment_cancel.gd")
const TAptCheckIn = preload("res://tests/appointments/test_appointment_checkin.gd")
const TNoShow = preload("res://tests/appointments/test_no_show.gd")
const TTicket = preload("res://tests/queue/test_queue_ticket_generation.gd")
const TDeptQ = preload("res://tests/queue/test_department_queues.gd")
const TNPCSync = preload("res://tests/queue/test_queue_patient_synchronization.gd")
const TSavePat = preload("res://tests/persistence/test_patient_save_load.gd")
const TSaveApt = preload("res://tests/persistence/test_appointment_save_load.gd")
const TSaveVis = preload("res://tests/persistence/test_visit_history_save_load.gd")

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
	print("=== MEDICAL CENTER SIMULATOR — PHASE 3 TEST SUITE ===")
	var fn := Callable(self, "_assert")

	var rhu_ps := load("res://scenes/facilities/rhu/rhu_main.tscn") as PackedScene
	_assert(rhu_ps != null, "Phase3Setup: rhu_main.tscn loads cleanly")
	if rhu_ps == null:
		get_tree().quit(1)
		return

	var rhu := rhu_ps.instantiate()
	add_child(rhu)
	var rec := rhu.get_node("ReceptionManager") as ReceptionManager
	rec.data_dir_override = "user://qa_medical_center_data/"

	TReg.run(rec, fn)
	TDup.run(rec, fn)
	TSearch.run(rec, fn)
	TVisit.run(rec, fn)
	TAptCreate.run(rec, fn)
	TAptCap.run(rec, fn)
	TAptResch.run(rec, fn)
	TAptCancel.run(rec, fn)
	TAptCheckIn.run(rec, fn)
	TNoShow.run(rec, fn)
	TTicket.run(rec, fn)
	TDeptQ.run(rec, fn)
	TNPCSync.run(rhu, rec, fn)
	TSavePat.run(rec, fn)
	TSaveApt.run(rec, fn)
	TSaveVis.run(rec, fn)

	# Verify Reception Dashboard & Debugger UI mount and open/close cleanly
	var rdash := rhu.get_node_or_null("HUD/ReceptionDashboard") as ReceptionDashboardUI
	_assert(rdash != null, "Phase3UI: ReceptionDashboard mounted in HUD")
	if rdash != null:
		rdash.open_dashboard()
		_assert(rdash.is_open and rdash.visible, "Phase3UI: ReceptionDashboard opens cleanly")
		rdash.close_dashboard()
		_assert(not rdash.is_open and not rdash.visible, "Phase3UI: ReceptionDashboard closes cleanly")
	_assert(rhu.get_node_or_null("HUD/ReceptionDebugger") != null, "Phase3UI: ReceptionDebugger mounted in HUD")

	rhu.queue_free()
	print("=== PHASE 3 SUMMARY: %d passed, %d failed ===" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
