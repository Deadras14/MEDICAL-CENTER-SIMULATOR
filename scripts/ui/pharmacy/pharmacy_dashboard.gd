class_name PharmacyDashboardUI
extends Control
## Main tabbed RHU Pharmacy Management Dashboard (Overview, Inventory, Locations/Batches, Alerts, Purchasing, Receiving, Service Orders).

signal dashboard_opened()
signal dashboard_closed()

@onready var tabs: TabContainer = $Center/Card/VBox/Tabs
@onready var close_btn: Button = $Center/Card/VBox/HeaderRow/CloseBtn
@onready var overview_text: RichTextLabel = $Center/Card/VBox/Tabs/Overview/OverviewText
@onready var save_btn: Button = $Center/Card/VBox/Tabs/Overview/SavePharmacyBtn
@onready var inv_screen: InventoryScreenUI = $Center/Card/VBox/Tabs/Inventory
@onready var loc_text: RichTextLabel = $Center/Card/VBox/Tabs/Locations/LocText
@onready var batch_text: RichTextLabel = $Center/Card/VBox/Tabs/Batches/BatchText
@onready var alert_text: RichTextLabel = $Center/Card/VBox/Tabs/Alerts/AlertText
@onready var sup_screen: SupplierCatalogScreenUI = $Center/Card/VBox/Tabs/Purchasing
@onready var recv_screen: DeliveryReceivingScreenUI = $Center/Card/VBox/Tabs/Receiving
@onready var so_screen: ServiceOrderScreenUI = $Center/Card/VBox/Tabs/ServiceOrders

var _ph_mgr: PharmacyManager = null
var is_open: bool = false


func _ready() -> void:
	visible = false
	close_btn.pressed.connect(close_dashboard)
	save_btn.pressed.connect(func() -> void:
		if _ph_mgr != null:
			_ph_mgr.save_all_pharmacy_data()
			refresh_all()
	)


func bind_manager(ph_mgr: PharmacyManager) -> void:
	_ph_mgr = ph_mgr
	inv_screen.bind_manager(ph_mgr)
	sup_screen.bind_manager(ph_mgr)
	recv_screen.bind_manager(ph_mgr)
	so_screen.bind_manager(ph_mgr)
	if not ph_mgr.pharmacy_state_changed.is_connected(refresh_all):
		ph_mgr.pharmacy_state_changed.connect(refresh_all)
	refresh_all()


func open_dashboard(initial_tab: int = 0) -> void:
	visible = true
	is_open = true
	if initial_tab >= 0 and initial_tab < tabs.get_tab_count():
		tabs.current_tab = initial_tab
	refresh_all()
	dashboard_opened.emit()


func close_dashboard() -> void:
	visible = false
	is_open = false
	dashboard_closed.emit()


func refresh_all() -> void:
	if _ph_mgr == null:
		return
	var st := _ph_mgr.stats_mgr.get_summary()
	overview_text.text = (
		"[b]RHU PHARMACY OPERATIONS OVERVIEW[/b]\n\n"
		+ "• Total Catalog SKUs: [b]%d[/b]  |  Available Units: [b]%d[/b]  |  Reserved: [b]%d[/b]\n"
		+ "• Estimated Inventory Value: [b]₱%d[/b]\n"
		+ "• Low Stock Items: [b]%d[/b]  |  Out of Stock: [b]%d[/b]  |  Expired Batches: [b]%d[/b]\n"
		+ "• Pending Purchase Orders: [b]%d[/b]  |  Pending Deliveries: [b]%d[/b]\n"
		+ "• Pending Service Orders: [b]%d[/b]  |  Completed Handovers: [b]%d[/b]\n"
		+ "• Total Audit Transactions: [b]%d[/b]"
	) % [
		int(st.get("total_skus", 0)), int(st.get("total_available_units", 0)), int(st.get("total_reserved_units", 0)),
		int(st.get("total_inventory_value_php", 0)),
		int(st.get("low_stock_count", 0)), int(st.get("out_of_stock_count", 0)), int(st.get("expired_batch_count", 0)),
		int(st.get("pending_purchase_orders", 0)), int(st.get("pending_deliveries", 0)),
		int(st.get("unfulfilled_service_orders", 0)), int(st.get("completed_service_orders", 0)),
		int(st.get("total_transactions", 0)),
	]

	var llines: Array[String] = []
	for loc in _ph_mgr.inv_mgr.location_mgr.get_all_locations():
		var pct := int(round(_ph_mgr.inv_mgr.location_mgr.get_fill_ratio(str(loc["location_id"])) * 100.0))
		llines.append("• [b]%s[/b] (%s): %d / %d units (%d%% full)" % [loc["display_name"], loc["location_id"], int(loc["occupied"]), int(loc["capacity"]), pct])
	loc_text.text = "\n".join(llines)

	var blines: Array[String] = []
	for b in _ph_mgr.inv_mgr.batch_mgr.get_all_batches():
		var exp_s := ("Day %d" % b.expiration_day) if b.expiration_day > 0 else "No Exp"
		blines.append("• [b]%s[/b] (%s): %d rem (%d res) | %s | %s | [%s]" % [b.batch_id, b.item_id, b.remaining_quantity, b.reserved_quantity, exp_s, b.location_id, b.get_status_label()])
	batch_text.text = "\n".join(blines) if not blines.is_empty() else "No stock batches recorded."

	var alines: Array[String] = []
	for a in _ph_mgr.inv_mgr.alert_mgr.get_active_alerts():
		alines.append("• [b][%s][/b] %s" % [str(a["type"]), str(a["message"])])
	alert_text.text = "\n".join(alines) if not alines.is_empty() else "All pharmacy stock levels are healthy. No active alerts."

	inv_screen.refresh()
	sup_screen.refresh()
	recv_screen.refresh()
	so_screen.refresh()
