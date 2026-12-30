class_name LaboratoryDashboardUI
extends PanelContainer
## Mobile-friendly Laboratory Department Dashboard (Overview, Queue/Orders, Workstations, Results).

signal dashboard_opened()
signal dashboard_closed()

var _diag_mgr: DiagnosticOrderManager = null
var _summary_label: Label = null
var _orders_box: VBoxContainer = null
var _status_label: Label = null


func _ready() -> void:
	visible = false
	_summary_label = get_node_or_null("VBox/SummaryLabel") as Label
	_orders_box = get_node_or_null("VBox/OrdersScroll/OrdersBox") as VBoxContainer
	_status_label = get_node_or_null("VBox/StatusLabel") as Label
	var close_btn := get_node_or_null("VBox/Header/CloseBtn") as Button
	if close_btn != null:
		close_btn.pressed.connect(close_dashboard)
	var new_btn := get_node_or_null("VBox/Actions/NewOrderBtn") as Button
	if new_btn != null:
		new_btn.pressed.connect(_on_quick_lab_order)


func bind_manager(diag_mgr: DiagnosticOrderManager) -> void:
	_diag_mgr = diag_mgr
	if _diag_mgr != null and _diag_mgr.lab_order_mgr != null:
		_diag_mgr.lab_order_mgr.laboratory_order_updated.connect(func(_o: LaboratoryOrderData) -> void:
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
	var orders := _diag_mgr.lab_order_mgr.get_all_orders()
	var active_c := 0
	var done_c := 0
	for o in orders:
		if o.state == LaboratoryOrderData.OrderState.COMPLETED:
			done_c += 1
		elif o.is_active():
			active_c += 1
	var ws_avail := 0
	for st in _diag_mgr.workstation_mgr.get_all_stations():
		if int(st.get("state", 0)) == int(LaboratoryWorkstationManager.StationState.AVAILABLE):
			ws_avail += 1
	if _summary_label != null:
		_summary_label.text = "Active Orders: %d  •  Completed: %d  •  Workstations Free: %d  •  Results: %d" % [
			active_c, done_c, ws_avail, _diag_mgr.result_mgr.get_all_results("laboratory").size()
		]
	if _orders_box != null:
		for c in _orders_box.get_children():
			c.queue_free()
		for o in orders:
			var lbl := Label.new()
			lbl.text = "%s | %s (%s) — %s [%.0f%%] %s" % [o.order_id, o.patient_name, o.service_name, o.get_state_label(), o.progress_pct, o.result_id]
			_orders_box.add_child(lbl)


func _on_quick_lab_order() -> void:
	if _diag_mgr == null:
		return
	var res := _diag_mgr.lab_order_mgr.create_order("RHU-WALKIN", "Walk-In Lab Patient", "VIS-LAB-%d" % (Time.get_ticks_msec() % 10000), "LAB-GENERAL")
	if _status_label != null:
		_status_label.text = "Created %s" % (res["order"] as LaboratoryOrderData).order_id if bool(res.get("ok", false)) else str(res.get("error", ""))
	_refresh()
