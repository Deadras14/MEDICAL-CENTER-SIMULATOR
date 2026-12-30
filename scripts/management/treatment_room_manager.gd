class_name TreatmentRoomManager
extends Node
## Fictional abstract treatment-room station controller built on top of ConsultationManager.
## Uses an abstract progress sequence with zero real clinical procedures or medication dosages.

signal treatment_progress_changed(encounter_id: String, progress_ratio: float)
signal treatment_sequence_finished(encounter_id: String)

var _consultation_mgr: ConsultationManager = null
var active_treatment_encounter_id: String = ""
var progress_ratio: float = 0.0
var is_running_sequence: bool = false
@export var abstract_duration_sec: float = 3.0


func bind_consultation_manager(cmgr: ConsultationManager) -> void:
	_consultation_mgr = cmgr


func start_treatment_encounter(visit_id: String, npc: PatientNPC = null) -> Dictionary:
	if _consultation_mgr == null:
		return {"ok": false, "error": "ConsultationManager not bound."}
	var res := _consultation_mgr.assign_patient_to_room(visit_id, npc, "treatment_room_01")
	if not bool(res["ok"]):
		return res
	var enc: ConsultationData = res["encounter"]
	active_treatment_encounter_id = enc.encounter_id
	progress_ratio = 0.0
	is_running_sequence = false
	return res


func begin_abstract_station_activity(encounter_id: String) -> Dictionary:
	if _consultation_mgr == null:
		return {"ok": false, "error": "ConsultationManager not bound."}
	var sres := _consultation_mgr.start_consultation(encounter_id)
	if not bool(sres["ok"]):
		return sres
	active_treatment_encounter_id = encounter_id
	progress_ratio = 0.0
	is_running_sequence = true
	return sres


func _process(delta: float) -> void:
	if not is_running_sequence or active_treatment_encounter_id.is_empty():
		return
	progress_ratio = minf(1.0, progress_ratio + delta / maxf(0.5, abstract_duration_sec))
	treatment_progress_changed.emit(active_treatment_encounter_id, progress_ratio)
	if progress_ratio >= 1.0:
		is_running_sequence = false
		treatment_sequence_finished.emit(active_treatment_encounter_id)


func complete_treatment(encounter_id: String) -> Dictionary:
	if _consultation_mgr == null:
		return {"ok": false, "error": "ConsultationManager not bound."}
	is_running_sequence = false
	progress_ratio = 1.0
	var res := _consultation_mgr.record_outcome_and_complete(encounter_id, ConsultationOutcome.OutcomeType.COMPLETED, {"notes": "Abstract treatment-room service completed."})
	if bool(res["ok"]):
		active_treatment_encounter_id = ""
	return res
