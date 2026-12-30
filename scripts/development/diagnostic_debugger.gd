class_name DiagnosticDebuggerUI
extends PanelContainer
## Development debugger overlay for Diagnostic Department & Equipment (Toggle: F10).

var _diag_mgr: DiagnosticOrderManager = null
var _label: Label = null


func _ready() -> void:
	visible = false
	_label = get_node_or_null("VBox/StatsLabel") as Label


func bind_manager(diag_mgr: DiagnosticOrderManager) -> void:
	_diag_mgr = diag_mgr


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F10:
		visible = not visible
		if visible:
			_refresh()


func _refresh() -> void:
	if _diag_mgr == null or _label == null:
		return
	var st := _diag_mgr.diag_stats_mgr
	_label.text = "DIAGNOSTIC DEBUG (F10)\nOrders: %d | Completed: %d | Cancelled: %d\nEquipment Units: %d | Maint Events: %d | Results: %d" % [
		st.total_orders, st.completed_orders, st.cancelled_orders,
		_diag_mgr.equipment_mgr.get_all_equipment().size(), st.maintenance_events,
		_diag_mgr.result_mgr.get_all_results("diagnostic").size()
	]
