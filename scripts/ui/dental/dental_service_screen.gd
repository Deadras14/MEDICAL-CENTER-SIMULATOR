class_name DentalServiceScreenUI
extends Control
## Interactive non-clinical Dental Service Screen (room prep, dialogue, abstract 4-step progress, outcomes).

signal screen_opened()
signal screen_closed()

@onready var title_lbl: Label = $Center/Card/VBox/HeaderRow/Title
@onready var close_btn: Button = $Center/Card/VBox/HeaderRow/CloseBtn
@onready var info_text: RichTextLabel = $Center/Card/VBox/InfoText
@onready var dialogue_text: RichTextLabel = $Center/Card/VBox/DialogueText
@onready var progress_bar: ProgressBar = $Center/Card/VBox/ProgressBar
@onready var step_btn: Button = $Center/Card/VBox/ActionRow/StepBtn
@onready var complete_btn: Button = $Center/Card/VBox/ActionRow/CompleteBtn
@onready var followup_btn: Button = $Center/Card/VBox/ActionRow/FollowupBtn
@onready var cancel_btn: Button = $Center/Card/VBox/ActionRow/CancelBtn
@onready var status_lbl: Label = $Center/Card/VBox/StatusLabel

var _den_mgr: DentalEncounterManager = null
var _active_encounter_id: String = ""
var is_open: bool = false


func _ready() -> void:
	visible = false
	close_btn.pressed.connect(close_screen)
	step_btn.pressed.connect(_on_step_pressed)
	complete_btn.pressed.connect(func() -> void: _finish(DentalEncounterData.DentalOutcome.COMPLETED))
	followup_btn.pressed.connect(func() -> void: _finish(DentalEncounterData.DentalOutcome.FOLLOWUP_SCHEDULED))
	cancel_btn.pressed.connect(_on_cancel_pressed)


func bind_manager(den_mgr: DentalEncounterManager) -> void:
	_den_mgr = den_mgr


func open_for_encounter(encounter_id: String) -> void:
	_active_encounter_id = encounter_id
	visible = true
	is_open = true
	refresh()
	screen_opened.emit()


func close_screen() -> void:
	visible = false
	is_open = false
	screen_closed.emit()


func refresh() -> void:
	if _den_mgr == null:
		return
	var enc := _den_mgr.get_encounter(_active_encounter_id)
	if enc == null:
		info_text.text = "No active dental encounter selected."
		progress_bar.value = 0.0
		step_btn.disabled = true
		complete_btn.disabled = true
		followup_btn.disabled = true
		cancel_btn.disabled = true
		return

	title_lbl.text = "DENTAL SERVICE — %s" % enc.encounter_id
	info_text.text = (
		"[b]Patient:[/b] %s (%s)  |  [b]Visit:[/b] %s\n"
		+ "[b]Service:[/b] %s  |  [b]Room:[/b] %s  |  [b]Dentist:[/b] %s\n"
		+ "[b]State:[/b] %s  |  [b]Supply:[/b] %s (x%d)"
	) % [
		enc.patient_name, enc.patient_id, enc.visit_id,
		enc.service_id, enc.room_id, enc.dentist_id if not enc.dentist_id.is_empty() else "Unassigned",
		enc.get_state_label(), enc.supply_sku, enc.supply_qty,
	]

	var dlines: Array[String] = []
	for dl in _den_mgr.service_mgr.get_dialogue_lines():
		dlines.append("[b]%s:[/b] \"%s\"" % [str(dl["speaker"]), str(dl["text"])])
	dialogue_text.text = "\n".join(dlines)

	progress_bar.value = enc.service_progress_pct
	var steps := _den_mgr.service_mgr.get_abstract_steps()
	var step_idx := clampi(int(enc.service_progress_pct / 25.0), 0, steps.size() - 1)
	if not enc.room_ready:
		step_btn.text = "Prepare Room & Reserve Supplies"
	elif enc.state == DentalEncounterData.EncounterState.READY:
		step_btn.text = "Start Dental Service"
	elif enc.service_progress_pct < 100.0:
		step_btn.text = "Confirm: %s" % steps[step_idx]
	else:
		step_btn.text = "Service Ready for Outcome"

	step_btn.disabled = (not enc.is_active()) or enc.service_progress_pct >= 100.0
	var can_finish := enc.is_active() and enc.state in [DentalEncounterData.EncounterState.ENCOUNTER_ACTIVE, DentalEncounterData.EncounterState.SERVICE_PROGRESS]
	complete_btn.disabled = not can_finish
	followup_btn.disabled = not can_finish
	cancel_btn.disabled = not enc.is_active()


func _on_step_pressed() -> void:
	if _den_mgr == null:
		return
	var enc := _den_mgr.get_encounter(_active_encounter_id)
	if enc == null:
		return
	if enc.dentist_id.is_empty():
		var d_res := _den_mgr.assign_dentist(enc.encounter_id)
		if not d_res["ok"]:
			status_lbl.text = str(d_res["error"])
			refresh()
			return
	if not enc.room_ready:
		var p_res := _den_mgr.prepare_room_and_reserve_supplies(enc.encounter_id)
		status_lbl.text = "DENTAL ROOM READY — Supplies reserved." if p_res["ok"] else str(p_res["error"])
	elif enc.state == DentalEncounterData.EncounterState.READY:
		var s_res := _den_mgr.start_service(enc.encounter_id)
		status_lbl.text = "Fictional dental service started." if s_res["ok"] else str(s_res["error"])
	else:
		var a_res := _den_mgr.advance_service_progress(enc.encounter_id, 25.0)
		status_lbl.text = "Progress: %d%%" % int(a_res.get("progress_pct", 0.0)) if a_res["ok"] else str(a_res["error"])
	refresh()


func _finish(outcome: DentalEncounterData.DentalOutcome) -> void:
	if _den_mgr == null:
		return
	var res := _den_mgr.complete_encounter(_active_encounter_id, outcome)
	status_lbl.text = "Encounter completed (%s)!" % DentalEncounterData.DentalOutcome.keys()[int(outcome)] if res["ok"] else str(res["error"])
	refresh()


func _on_cancel_pressed() -> void:
	if _den_mgr == null:
		return
	var res := _den_mgr.cancel_encounter(_active_encounter_id, "Cancelled from Dental Service UI")
	status_lbl.text = "Encounter cancelled & resources released." if res["ok"] else str(res["error"])
	refresh()
