class_name DiagnosticDashboardUI
extends PanelContainer
## Mobile-friendly Diagnostic Department Dashboard (Orders, Equipment Availability, Maintenance, Results).

signal dashboard_opened()
signal dashboard_closed()

var _diag_mgr: DiagnosticOrderManager = null
var _summary_label: Label = null
var _list_box: VBoxContainer = null
var _status_label: Label = null


func _ready() -> void:
	visible = false
	_summary_label = get_node_or_null("VBox/SummaryLabel") as Label
	_list_box = get_node_or_null("VBox/Scroll/ListBox") as VBoxContainer
	_status_label = get_node_or_null("VBox/StatusLabel") as Label
	var close_btn := get_node_or_null("VBox/Header/CloseBtn") as Button
	if close_btn != null:
		close_btn.pressed.connect(close_dashboard)
	var new_btn := get_node_or_null("VBox/Actions/NewOrderBtn") as Button
	if new_btn != null:
		new_btn.pressed.connect(_on_quick_diag_order)


func bind_manager(diag_mgr: DiagnosticOrderManager) -> void:
	_diag_mgr = diag_mgr
	if _diag_mgr != null:
		_diag_mgr.diagnostic_order_updated.connect(func(_o: DiagnosticOrderData) -> void:
			if visible: _refresh()
		)


func open_dashboard() -> void:
	visible = true
	_refresh()
	dashboard_opened.emit()


func close_dashboard() -> void:
	visible = false
	dashboard_closed.emit()


func _refresh() -> void:
	if _diag_mgr == null:
		return
	var orders := _diag_mgr.get_all_orders()
	var eqs := _diag_mgr.equipment_mgr.get_all_equipment("diagnostic")
	var avail_eq := 0
	for eq in eqs:
		if eq.status == DiagnosticEquipmentData.EquipmentStatus.AVAILABLE:
			avail_eq += 1
	if _summary_label != null:
		_summary_label.text = "Diagnostic Orders: %d  •  Equipment Ready: %d/%d  •  Results: %d" % [
			orders.size(), avail_eq, eqs.size(), _diag_mgr.result_mgr.get_all_results("diagnostic").size()
		]
	if _list_box != null:
		for c in _list_box.get_children():
			c.queue_free()
		for eq in eqs:
			var el := Label.new()
			el.text = "[EQ] %s (Stage %d) — %s" % [eq.display_name, eq.required_facility_stage, eq.get_status_label()]
			_list_box.add_child(el)
		for o in orders:
			var ol := Label.new()
			ol.text = "[ORD] %s | %s (%s) — %s [%.0f%%] %s" % [o.order_id, o.patient_name, o.service_name, o.get_state_label(), o.progress_pct, o.result_id]
			_list_box.add_child(ol)


func _on_quick_diag_order() -> void:
	if _diag_mgr == null:
		return
	var res := _diag_mgr.create_order("RHU-WALKIN", "Walk-In Diagnostic Patient", "VIS-DIA-%d" % (Time.get_ticks_msec() % 10000), "DIA-ECG")
	if _status_label != null:
		_status_label.text = "Created %s" % (res["order"] as DiagnosticOrderData).order_id if bool(res.get("ok", false)) else str(res.get("error", ""))
	_refresh()
