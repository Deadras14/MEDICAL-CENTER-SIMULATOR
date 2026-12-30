extends Node
## Master Phase 4 Godot 4.8 Automated Test Runner — executes all 15 Phase 4 suites + Treatment Room + UI checks.

const TEnc = preload("res://tests/consultation/test_encounter_creation.gd")
const TAssign = preload("res://tests/consultation/test_patient_assignment.gd")
const TRoomRes = preload("res://tests/consultation/test_room_reservation.gd")
const TRoomPrep = preload("res://tests/consultation/test_room_preparation.gd")
const TPatNav = preload("res://tests/consultation/test_patient_navigation.gd")
const TDlg = preload("res://tests/consultation/test_dialogue_progression.gd")
const TOut = preload("res://tests/consultation/test_outcome_recording.gd")
const TVisUp = preload("res://tests/consultation/test_visit_update.gd")
const TDep = preload("res://tests/consultation/test_patient_departure.gd")
const TTurn = preload("res://tests/consultation/test_room_turnover.gd")
const TFollow = preload("res://tests/consultation/test_followup_appointment.gd")
const TRef = preload("res://tests/consultation/test_referral.gd")
const TEquip = preload("res://tests/consultation/test_equipment_reservation.gd")
const TSave = preload("res://tests/consultation/test_encounter_save_load.gd")
const TRecov = preload("res://tests/consultation/test_interrupted_encounter_recovery.gd")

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
	print("=== MEDICAL CENTER SIMULATOR — PHASE 4 TEST SUITE ===")
	var fn := Callable(self, "_assert")

	var rhu_ps := load("res://scenes/facilities/rhu/rhu_main.tscn") as PackedScene
	_assert(rhu_ps != null, "Phase4Setup: rhu_main.tscn loads cleanly")
	if rhu_ps == null:
		get_tree().quit(1)
		return

	var rhu := rhu_ps.instantiate()
	add_child(rhu)
	var rec := rhu.get_node("ReceptionManager") as ReceptionManager
	var cmgr := rhu.get_node("ConsultationManager") as ConsultationManager
	var tmgr := rhu.get_node("TreatmentRoomManager") as TreatmentRoomManager
	rec.data_dir_override = "user://qa_medical_center_data/"
	cmgr.data_dir_override = "user://qa_medical_center_data/"

	TEnc.run(rec, cmgr, fn)
	TAssign.run(rec, cmgr, fn)
	TRoomRes.run(rec, cmgr, fn)
	TRoomPrep.run(rec, cmgr, fn)
	TPatNav.run(rhu, rec, cmgr, fn)
	TDlg.run(rec, cmgr, fn)
	TOut.run(rec, cmgr, fn)
	TVisUp.run(rec, cmgr, fn)
	TDep.run(rhu, rec, cmgr, fn)
	TTurn.run(rec, cmgr, fn)
	TFollow.run(rec, cmgr, fn)
	TRef.run(rec, cmgr, fn)
	TEquip.run(cmgr, fn)
	TSave.run(rec, cmgr, fn)
	TRecov.run(rec, cmgr, fn)

	# Treatment Room end-to-end check + Room Module scenes + UI screens check
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	cmgr.clear_all()
	var tv: PatientVisitData = rec.register_walkin("Treatment Pat", "Adult", "basic_treatment")["visit"]
	var tres := tmgr.start_treatment_encounter(tv.visit_id)
	_assert(bool(tres["ok"]), "TreatmentRoom: assigns basic_treatment visit to treatment_room_01")
	var tenc: ConsultationData = tres["encounter"]
	cmgr.prep_mgr.complete_all_valid_tasks("treatment_room_01")
	_assert(bool(tmgr.begin_abstract_station_activity(tenc.encounter_id)["ok"]), "TreatmentRoom: starts abstract station activity")
	_assert(bool(tmgr.complete_treatment(tenc.encounter_id)["ok"]), "TreatmentRoom: completes treatment encounter")

	var tr_scene := load("res://scenes/facilities/rooms/treatment_room.tscn") as PackedScene
	_assert(tr_scene != null, "Phase4Scenes: scenes/facilities/rooms/treatment_room.tscn loads")
	var cscr := rhu.get_node_or_null("HUD/ConsultationScreen") as ConsultationScreenUI
	var tscr := rhu.get_node_or_null("HUD/TreatmentScreen") as TreatmentScreenUI
	_assert(cscr != null and tscr != null, "Phase4UI: ConsultationScreen & TreatmentScreen mounted in HUD")
	if cscr != null:
		cscr.open_for_room("consultation_room_01")
		_assert(cscr.is_open and cscr.visible, "Phase4UI: ConsultationScreen opens cleanly")
		cscr.close_screen()
		_assert(not cscr.is_open and not cscr.visible, "Phase4UI: ConsultationScreen closes cleanly")

	rhu.queue_free()
	print("=== PHASE 4 SUMMARY: %d passed, %d failed ===" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)
