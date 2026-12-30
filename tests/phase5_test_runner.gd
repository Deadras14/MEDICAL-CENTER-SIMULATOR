extends Node
## Master Phase 5 Godot 4.8 Automated Test Runner — executes all 19 Phase 5 test suites + 5-Staff & 6-Patient Perf Check.

const TId = preload("res://tests/employees/test_employee_id_generation.gd")
const TCand = preload("res://tests/employees/test_candidate_generation.gd")
const THire = preload("res://tests/employees/test_employee_hiring.gd")
const TDup = preload("res://tests/employees/test_duplicate_hiring.gd")
const TRoles = preload("res://tests/employees/test_employee_roles.gd")
const TDept = preload("res://tests/employees/test_department_assignment.gd")
const TWs = preload("res://tests/employees/test_workstation_assignment.gd")
const TSch = preload("res://tests/employees/test_schedule_validation.gd")
const TAtt = preload("res://tests/employees/test_attendance.gd")
const TAI = preload("res://tests/employees/test_employee_ai_states.gd")
const TNav = preload("res://tests/employees/test_staff_navigation.gd")
const TTask = preload("res://tests/employees/test_employee_task_assignment.gd")
const TBreak = preload("res://tests/employees/test_employee_breaks.gd")
const TPay = preload("res://tests/employees/test_payroll_calculation.gd")
const TPayDup = preload("res://tests/employees/test_payroll_duplicate_payment.gd")
const TTerm = preload("res://tests/employees/test_employee_termination.gd")
const TCons = preload("res://tests/employees/test_staff_consultation_integration.gd")
const TClean = preload("res://tests/employees/test_room_cleaning_assignment.gd")
const TSave = preload("res://tests/employees/test_employee_save_load.gd")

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
	print("=== MEDICAL CENTER SIMULATOR — PHASE 5 TEST SUITE ===")
	var fn := Callable(self, "_assert")

	var rhu_ps := load("res://scenes/facilities/rhu/rhu_main.tscn") as PackedScene
	_assert(rhu_ps != null, "Phase5Setup: rhu_main.tscn loads cleanly")
	if rhu_ps == null:
		get_tree().quit(1)
		return

	var rhu := rhu_ps.instantiate()
	add_child(rhu)
	var rec := rhu.get_node("ReceptionManager") as ReceptionManager
	var cmgr := rhu.get_node("ConsultationManager") as ConsultationManager
	var em := rhu.get_node("EmployeeManager") as EmployeeManager
	rec.data_dir_override = "user://qa_medical_center_data/"
	cmgr.data_dir_override = "user://qa_medical_center_data/"
	em.data_dir_override = "user://qa_medical_center_data/"

	TId.run(em, fn)
	TCand.run(em, fn)
	THire.run(em, fn)
	TDup.run(em, fn)
	TRoles.run(em, fn)
	TDept.run(em, fn)
	TWs.run(em, fn)
	TSch.run(em, fn)
	TAtt.run(em, fn)
	TAI.run(em, fn)
	TNav.run(em, fn)
	TTask.run(em, fn)
	TBreak.run(em, fn)
	TPay.run(em, fn)
	TPayDup.run(em, fn)
	TTerm.run(em, fn)
	TCons.run(rec, cmgr, em, fn)
	TClean.run(cmgr, em, fn)
	TSave.run(em, fn)

	# 5 Staff + 6 Patients simultaneous CPU tick benchmark
	em.clear_all()
	var spawn_mgr := rhu.get_node("PatientSpawnSystem") as PatientSpawnManager
	spawn_mgr.clear_all_patients()
	em.hire_role_direct("receptionist", "Perf Rec")
	em.hire_role_direct("general_physician", "Perf Doc")
	em.hire_role_direct("nurse", "Perf Nurse")
	em.hire_role_direct("dentist", "Perf Dentist")
	em.hire_role_direct("cleaner", "Perf Cleaner")
	spawn_mgr.spawn_multiple(6)

	var t0 := Time.get_ticks_usec()
	for _s in range(30):
		for p in spawn_mgr.get_all_patients():
			p._physics_process(1.0 / 60.0)
		for e in em.get_all_employees(false):
			var snpc := em.get_staff_npc(e.employee_id)
			if snpc != null:
				snpc._physics_process(1.0 / 60.0)
	var elapsed_ms := float(Time.get_ticks_usec() - t0) / 1000.0
	var avg_ms := elapsed_ms / 30.0
	print("[PERF] 5 Staff + 6 Patients x 30 ticks: total=%.2f ms (avg=%.3f ms/tick)" % [elapsed_ms, avg_ms])
	_assert(avg_ms < 10.0, "WorkforcePerf: 5 staff + 6 patients avg tick under 10ms (%.3f ms)" % avg_ms)

	# Verify Staff Management Dashboard & Debugger mount cleanly
	var escr := rhu.get_node_or_null("HUD/EmployeeManagementScreen") as EmployeeManagementScreenUI
	_assert(escr != null, "Phase5UI: EmployeeManagementScreen mounted in HUD")
	if escr != null:
		escr.open_screen()
		_assert(escr.is_open and escr.visible, "Phase5UI: EmployeeManagementScreen opens cleanly")
		escr.close_screen()
		_assert(not escr.is_open and not escr.visible, "Phase5UI: EmployeeManagementScreen closes cleanly")
	_assert(rhu.get_node_or_null("HUD/StaffAIDebugger") != null, "Phase5UI: StaffAIDebugger mounted in HUD")

	rhu.queue_free()
	print("=== PHASE 5 SUMMARY: %d passed, %d failed ===" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
