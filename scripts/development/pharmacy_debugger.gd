class_name PharmacyDebugger
extends PanelContainer
## Development-only F7 overlay for inspecting pharmacy inventory, batches, deliveries, service orders, and errors.

@onready var stats_label: RichTextLabel = $VBox/StatsLabel
@onready var init_btn: Button = $VBox/Row1/InitBtn
@onready var po_btn: Button = $VBox/Row1/POBtn
@onready var arrive_btn: Button = $VBox/Row1/ArriveBtn
@onready var recv_btn: Button = $VBox/Row2/RecvBtn
@onready var exp_btn: Button = $VBox/Row2/ExpBtn
@onready var so_btn: Button = $VBox/Row2/SOBtn
@onready var clear_btn: Button = $VBox/Row2/ClearBtn

var _ph_mgr: PharmacyManager = null
var _confirm_clear: bool = false


func _ready() -> void:
	visible = false
	init_btn.pressed.connect(func() -> void:
		if _ph_mgr != null:
			_ph_mgr.inv_mgr.initialize_starter_catalog(true)
			_refresh()
	)
	po_btn.pressed.connect(func() -> void:
		if _ph_mgr != null:
			_ph_mgr.create_and_dispatch_po("SUP-001", [{"item_id": "PHR-000001", "quantity": 10}])
			_refresh()
	)
	arrive_btn.pressed.connect(func() -> void:
		if _ph_mgr != null:
			for d in _ph_mgr.del_mgr.get_all_deliveries():
				if int(d["status"]) == int(DeliveryManager.DeliveryStatus.PENDING):
					_ph_mgr.del_mgr.simulate_arrival(str(d["delivery_id"]))
					break
			_refresh()
	)
	recv_btn.pressed.connect(func() -> void:
		if _ph_mgr != null:
			for d in _ph_mgr.del_mgr.get_all_deliveries():
				if int(d["status"]) == int(DeliveryManager.DeliveryStatus.DELIVERED):
					_ph_mgr.recv_mgr.receive_delivery(str(d["delivery_id"]))
					break
			_refresh()
	)
	exp_btn.pressed.connect(func() -> void:
		if _ph_mgr != null:
			_ph_mgr.inv_mgr.run_expiration_check((TimeManager.current_day if has_node("/root/TimeManager") else 1) + 40)
			_refresh()
	)
	so_btn.pressed.connect(func() -> void:
		if _ph_mgr != null:
			_ph_mgr.so_mgr.create_service_order("RHU-999999", "Debug Patient", "VIS-DBG-%d" % randi_range(100, 999), [{"item_id": "PHR-000001", "quantity": 2}])
			_refresh()
	)
	clear_btn.pressed.connect(func() -> void:
		if _ph_mgr == null:
			return
		if not _confirm_clear:
			_confirm_clear = true
			clear_btn.text = "Confirm Clear?"
			return
		_confirm_clear = false
		clear_btn.text = "Clear Test Data"
		_ph_mgr.clear_all()
		_refresh()
	)


func bind_manager(ph_mgr: PharmacyManager) -> void:
	_ph_mgr = ph_mgr
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if (event as InputEventKey).keycode == KEY_F7:
			visible = not visible
			if visible:
				_refresh()


func _refresh() -> void:
	if _ph_mgr == null or stats_label == null:
		return
	var st := _ph_mgr.stats_mgr.get_summary()
	stats_label.text = (
		"[b]PHARMACY DEBUGGER (F7)[/b]\n"
		+ "SKUs: %d | Batches: %d | Avail: %d | Res: %d\n"
		+ "Low: %d | OOS: %d | Expired Batches: %d\n"
		+ "Pending POs: %d | Deliveries: %d | Open SOs: %d\n"
		+ "Txns: %d | DupWarn: %d | NegErr: %d | ResErr: %d | SaveErr: %d"
	) % [
		int(st.get("total_skus", 0)), _ph_mgr.inv_mgr.batch_mgr.get_all_batches().size(),
		int(st.get("total_available_units", 0)), int(st.get("total_reserved_units", 0)),
		int(st.get("low_stock_count", 0)), int(st.get("out_of_stock_count", 0)), int(st.get("expired_batch_count", 0)),
		int(st.get("pending_purchase_orders", 0)), int(st.get("pending_deliveries", 0)), int(st.get("unfulfilled_service_orders", 0)),
		int(st.get("total_transactions", 0)), _ph_mgr.inv_mgr.duplicate_id_warnings,
		_ph_mgr.inv_mgr.negative_stock_errors, _ph_mgr.inv_mgr.reservation_errors, _ph_mgr.inv_mgr.save_errors,
	]
