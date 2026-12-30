class_name ConsultationScreenUI
extends Control
## Unified Consultation Room interface integrating Room Prep, Start Consultation, Dialogue, Outcome, and Cleaning Turnover.

signal screen_opened()
signal screen_closed()

@onready var header_lbl: Label = $Center/Card/VBox/HeaderRow/Title
@onready var info_lbl: Label = $Center/Card/VBox/InfoLabel
@onready var tabs: TabContainer = $Center/Card/VBox/Tabs
@onready var prep_panel: RoomPreparationPanel = $Center/Card/VBox/Tabs/Preparation
@onready var dlg_panel: ConsultationDialoguePanel = $Center/Card/VBox/Tabs/Dialogue
@onready var out_panel: ConsultationOutcomePanel = $Center/Card/VBox/Tabs/Outcome
@onready var equip_details: RichTextLabel = $Center/Card/VBox/Tabs/Equipment/Details
@onready var summary_text: RichTextLabel = $Center/Card/VBox/Tabs/Summary/SummaryText
@onready var action_btn: Button = $Center/Card/VBox/FooterRow/PrimaryActionBtn
@onready var status_lbl: Label = $Center/Card/VBox/StatusLabel

var _cmgr: ConsultationManager = null
var _room_id: String = "consultation_room_01"
var is_open: bool = false


func _ready() -> void:
	visible = false
	($Center/Card/VBox/HeaderRow/CloseBtn as Button).pressed.connect(close_screen)
	action_btn.pressed.connect(_on_primary_action)
	prep_panel.room_ready_confirmed.connect(func(_rid: String) -> void:
		var enc := _cmgr.get_active_encounter_for_room(_room_id) if _cmgr != null else null
		if enc != null:
			_cmgr.mark_room_prepared(enc.encounter_id)
		refresh()
	)
	dlg_panel.dialogue_finished.connect(func() -> void:
		tabs.current_tab = 2 # Outcome tab
	)
	out_panel.outcome_selected.connect(_on_outcome_selected)


func bind_manager(cmgr: ConsultationManager) -> void:
	_cmgr = cmgr
	dlg_panel.bind_dialogue(cmgr.dialogue_mgr)


func open_for_room(room_id: String = "consultation_room_01") -> void:
	_room_id = room_id
	if _cmgr != null:
		prep_panel.bind_room(_cmgr.prep_mgr, room_id)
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


func _unhandled_input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed("ui_cancel"):
		close_screen()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_open:
		close_screen()


func refresh() -> void:
	if _cmgr == null:
		return
	var rinfo := _cmgr.room_mgr.get_room(_room_id)
	var rstate := ConsultationRoomManager.get_state_label(rinfo.get("state", 0))
	header_lbl.text = str(rinfo.get("display_name", "Consultation Room"))

	var enc := _cmgr.get_active_encounter_for_room(_room_id)
	if enc == null:
		info_lbl.text = "Room State: %s | No active encounter assigned." % rstate
		action_btn.text = "Complete Cleaning Now" if rstate == "CLEANING" else "Waiting for Assigned Patient"
		action_btn.disabled = (rstate != "CLEANING")
	else:
		info_lbl.text = "Encounter: %s | Patient: %s | Visit: %s | State: %s" % [
			enc.encounter_id, enc.patient_id, enc.visit_id, enc.get_state_label()
		]
		if enc.state in [ConsultationData.EncounterState.ROOM_PREPARATION, ConsultationData.EncounterState.ENCOUNTER_READY, ConsultationData.EncounterState.PATIENT_SEATED]:
			action_btn.text = "Start Consultation"
			action_btn.disabled = false
		else:
			action_btn.text = "Encounter In Progress"
			action_btn.disabled = true

	prep_panel.refresh()
	dlg_panel.refresh()

	var eq_lines: Array[String] = []
	for eq_id in rinfo.get("equipment_ids", []):
		var st_int := _cmgr.get_equipment_state(str(eq_id))
		var st_name: String = str(MedicalEquipmentInteractable.EquipmentState.keys()[clampi(st_int, 0, 4)])
		eq_lines.append("• [b]%s[/b]: %s" % [str(eq_id), st_name])
	equip_details.text = "\n".join(eq_lines) if not eq_lines.is_empty() else "No equipment registered."

	summary_text.text = (
		"Total Encounters: %d | Completed: %d | Follow-Ups: %d | Referrals: %d\n"
		+ "Average Duration: %.1f in-game min | Management Points: %d"
	) % [
		_cmgr.stats_mgr.total_encounters,
		_cmgr.stats_mgr.completed_encounters,
		_cmgr.stats_mgr.follow_up_appointments,
		_cmgr.stats_mgr.referral_count,
		_cmgr.stats_mgr.get_average_duration_minutes(),
		_cmgr.stats_mgr.management_service_points,
	]


func _on_primary_action() -> void:
	if _cmgr == null:
		return
	var rinfo := _cmgr.room_mgr.get_room(_room_id)
	if int(rinfo.get("state", 0)) == ConsultationRoomManager.RoomState.CLEANING:
		_cmgr.room_mgr.complete_cleaning_now(_room_id)
		status_lbl.text = "Room cleaning completed — ROOM READY."
		refresh()
		return

	var enc := _cmgr.get_active_encounter_for_room(_room_id)
	if enc == null:
		return
	var res := _cmgr.start_consultation(enc.encounter_id)
	if bool(res["ok"]):
		status_lbl.text = "Consultation started (%s)." % enc.encounter_id
		tabs.current_tab = 1 # Dialogue tab
	else:
		status_lbl.text = "Error: " + str(res["error"])
	refresh()


func _on_outcome_selected(outcome: ConsultationOutcome.OutcomeType) -> void:
	if _cmgr == null:
		return
	var enc := _cmgr.get_active_encounter_for_room(_room_id)
	if enc == null:
		status_lbl.text = "No active encounter to finalize."
		return
	var res := _cmgr.record_outcome_and_complete(enc.encounter_id, outcome)
	status_lbl.text = ("Outcome recorded: " + ConsultationOutcome.get_label(outcome)) if bool(res["ok"]) else ("Error: " + str(res["error"]))
	tabs.current_tab = 4 # Summary tab
	refresh()
