class_name LaboratoryDebuggerUI
extends PanelContainer
## Development debugger overlay for Laboratory Department (Toggle: F9).

var _diag_mgr: DiagnosticOrderManager = null
var _label: Label = null


func _ready() -> void:
	visible = false
	_label = get_node_or_null("VBox/StatsLabel") as Label


func bind_manager(diag_mgr: DiagnosticOrderManager) -> void:
	_diag_mgr = diag_mgr


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		visible = not visible
		if visible:
			_refresh()


func _refresh() -> void:
	if _diag_mgr == null or _label == null:
		return
	var st := _diag_mgr.lab_stats_mgr
	_label.text = "LAB DEBUG (F9)\nOrders: %d | Completed: %d | Cancelled: %d\nSupplies Used: %d | Results: %d | Save Errors: %d" % [
		st.total_orders, st.completed_orders, st.cancelled_orders, st.supplies_consumed,
		_diag_mgr.result_mgr.get_all_results("laboratory").size(), _diag_mgr.save_errors
	]
