class_name TreatmentScreenUI
extends Control
## Abstract fictional Treatment Room interface (room prep + station progress bar + completion).

signal screen_opened()
signal screen_closed()

@onready var info_lbl: Label = $Center/Card/VBox/InfoLabel
@onready var progress_bar: ProgressBar = $Center/Card/VBox/ProgressBar
@onready var start_btn: Button = $Center/Card/VBox/Buttons/StartBtn
@onready var complete_btn: Button = $Center/Card/VBox/Buttons/CompleteBtn
@onready var status_lbl: Label = $Center/Card/VBox/StatusLabel

var _tmgr: TreatmentRoomManager = null
var _cmgr: ConsultationManager = null
var is_open: bool = false


func _ready() -> void:
	visible = false
	($Center/Card/VBox/HeaderRow/CloseBtn as Button).pressed.connect(close_screen)
	start_btn.pressed.connect(_on_start_pressed)
	complete_btn.pressed.connect(_on_complete_pressed)


func bind_managers(cmgr: ConsultationManager, tmgr: TreatmentRoomManager) -> void:
	_cmgr = cmgr
	_tmgr = tmgr
	_tmgr.treatment_progress_changed.connect(func(_eid: String, ratio: float) -> void:
		progress_bar.value = ratio * 100.0
	)
	_tmgr.treatment_sequence_finished.connect(func(_eid: String) -> void:
		status_lbl.text = "Abstract service sequence finished. Confirm completion."
		complete_btn.disabled = false
	)


func open_screen() -> void:
	refresh()
	visible = true
	is_open = true
	screen_opened.emit()


func close_screen() -> void:
	if not is_open:
		return
	visible = false
	is_open = false
	screen_closed.emit()


func refresh() -> void:
	if _cmgr == null:
		return
	var enc := _cmgr.get_active_encounter_for_room("treatment_room_01")
	if enc == null:
		info_lbl.text = "Treatment Room 01 — No active patient assigned."
		start_btn.disabled = true
		complete_btn.disabled = true
		progress_bar.value = 0.0
	else:
		info_lbl.text = "Encounter %s | Patient %s | State: %s" % [enc.encounter_id, enc.patient_id, enc.get_state_label()]
		start_btn.disabled = false
		complete_btn.disabled = _tmgr.progress_ratio < 1.0


func _on_start_pressed() -> void:
	if _cmgr == null or _tmgr == null:
		return
	var enc := _cmgr.get_active_encounter_for_room("treatment_room_01")
	if enc == null:
		return
	_cmgr.prep_mgr.complete_all_valid_tasks("treatment_room_01")
	var res := _tmgr.begin_abstract_station_activity(enc.encounter_id)
	status_lbl.text = "Running abstract station service..." if bool(res["ok"]) else ("Error: " + str(res["error"]))
	refresh()


func _on_complete_pressed() -> void:
	if _cmgr == null or _tmgr == null:
		return
	var enc := _cmgr.get_active_encounter_for_room("treatment_room_01")
	if enc == null:
		return
	var res := _tmgr.complete_treatment(enc.encounter_id)
	status_lbl.text = "Treatment encounter completed." if bool(res["ok"]) else ("Error: " + str(res["error"]))
	refresh()
