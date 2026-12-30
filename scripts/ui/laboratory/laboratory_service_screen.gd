class_name LaboratoryServiceScreenUI
extends PanelContainer
## Abstract non-clinical Laboratory service progress UI (4 checklist steps, 0% -> 100%).

signal screen_closed()

var _diag_mgr: DiagnosticOrderManager = null
var _order_id: String = ""
var _info_label: Label = null
var _progress_bar: ProgressBar = null


func _ready() -> void:
	visible = false
	_info_label = get_node_or_null("VBox/InfoLabel") as Label
	_progress_bar = get_node_or_null("VBox/ProgressBar") as ProgressBar
	var step_btn := get_node_or_null("VBox/Actions/StepBtn") as Button
	if step_btn != null:
		step_btn.pressed.connect(_on_advance_step)
	var done_btn := get_node_or_null("VBox/Actions/CompleteBtn") as Button
	if done_btn != null:
		done_btn.pressed.connect(_on_complete)
	var close_btn := get_node_or_null("VBox/Header/CloseBtn") as Button
	if close_btn != null:
		close_btn.pressed.connect(func() -> void:
			visible = false
			screen_closed.emit()
		)


func open_for_order(diag_mgr: DiagnosticOrderManager, order_id: String) -> void:
	_diag_mgr = diag_mgr
	_order_id = order_id
	visible = true
	_refresh()


func _refresh() -> void:
	if _diag_mgr == null:
		return
	var o := _diag_mgr.lab_order_mgr.get_order(_order_id)
	if o == null:
		return
	if _info_label != null:
		_info_label.text = "%s — %s (%s) | State: %s" % [o.order_id, o.patient_name, o.service_name, o.get_state_label()]
	if _progress_bar != null:
		_progress_bar.value = o.progress_pct


func _on_advance_step() -> void:
	if _diag_mgr == null or _order_id.is_empty():
		return
	_diag_mgr.lab_order_mgr.advance_progress(_order_id, 25.0)
	_refresh()


func _on_complete() -> void:
	if _diag_mgr == null or _order_id.is_empty():
		return
	_diag_mgr.lab_order_mgr.complete_order(_order_id)
	_refresh()
