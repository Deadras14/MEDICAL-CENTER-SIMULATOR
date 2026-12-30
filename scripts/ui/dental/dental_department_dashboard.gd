class_name DentalDepartmentDashboardUI
extends Control
## Main tabbed Dental Department Dashboard (Overview, Queue/Encounters, Rooms/Equipment, Supplies, Staff/History).

signal dashboard_opened()
signal dashboard_closed()
signal open_service_requested(encounter_id: String)

@onready var tabs: TabContainer = $Center/Card/VBox/Tabs
@onready var close_btn: Button = $Center/Card/VBox/HeaderRow/CloseBtn
@onready var overview_text: RichTextLabel = $Center/Card/VBox/Tabs/Overview/OverviewText
@onready var save_btn: Button = $Center/Card/VBox/Tabs/Overview/SaveDentalBtn
@onready var enc_list: ItemList = $Center/Card/VBox/Tabs/Encounters/EncList
@onready var open_svc_btn: Button = $Center/Card/VBox/Tabs/Encounters/BtnRow/OpenSvcBtn
@onready var clean_btn: Button = $Center/Card/VBox/Tabs/Encounters/BtnRow/CleanBtn
@onready var room_text: RichTextLabel = $Center/Card/VBox/Tabs/RoomsEquipment/RoomText
@onready var supply_text: RichTextLabel = $Center/Card/VBox/Tabs/Supplies/SupplyText
@onready var staff_text: RichTextLabel = $Center/Card/VBox/Tabs/StaffHistory/StaffText

var _den_mgr: DentalEncounterManager = null
var _inv_mgr: InventoryManager = null
var _emp_mgr: EmployeeManager = null
var _enc_ids: Array[String] = []
var is_open: bool = false


func _ready() -> void:
	visible = false
	close_btn.pressed.connect(close_dashboard)
	save_btn.pressed.connect(func() -> void:
		if _den_mgr != null:
			_den_mgr.save_all_dental_data()
			refresh_all()
	)
	open_svc_btn.pressed.connect(func() -> void:
		var sel := enc_list.get_selected_items()
		if not sel.is_empty():
			var eid := _enc_ids[sel[0]]
			close_dashboard()
			open_service_requested.emit(eid)
	)
	clean_btn.pressed.connect(func() -> void:
		if _den_mgr != null:
			_den_mgr.room_mgr.complete_room_cleaning("dental_room_01", _emp_mgr)
			refresh_all()
	)


func bind_managers(den_mgr: DentalEncounterManager, inv_mgr: InventoryManager, emp_mgr: EmployeeManager) -> void:
	_den_mgr = den_mgr
	_inv_mgr = inv_mgr
	_emp_mgr = emp_mgr
	if not den_mgr.encounter_updated.is_connected(func(_e: DentalEncounterData) -> void: refresh_all()):
		den_mgr.encounter_updated.connect(func(_e: DentalEncounterData) -> void: refresh_all())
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
	if _den_mgr == null:
		return
	var st := _den_mgr.stats_mgr.get_summary()
	var dent := _den_mgr.get_available_dentist()
	var dent_status := ("Available (%s)" % dent.display_name) if dent != null else "NO DENTIST AVAILABLE"
	overview_text.text = (
		"[b]RHU DENTAL DEPARTMENT OVERVIEW[/b]\n\n"
		+ "• Department Status: [b]%s[/b]\n"
		+ "• Available Dental Rooms: [b]%d / %d[/b]  |  Dentist: [b]%s[/b]\n"
		+ "• Active Encounters: [b]%d[/b]  |  Completed: [b]%d[/b]  |  Cancelled: [b]%d[/b]\n"
		+ "• Scheduled Follow-ups: [b]%d[/b]  |  Avg Duration: [b]%d min[/b]\n"
		+ "• Supplies Consumed: [b]%d[/b]  |  Inventory Shortages: [b]%d[/b]"
	) % [
		"OPERATIONAL" if _den_mgr.is_department_unlocked() else "LOCKED",
		int(st.get("available_rooms", 0)), int(st.get("total_rooms", 1)), dent_status,
		int(st.get("active_encounters", 0)), int(st.get("completed_encounters", 0)), int(st.get("cancelled_encounters", 0)),
		int(st.get("followup_appointments", 0)), int(st.get("avg_duration_minutes", 0)),
		int(st.get("supplies_consumed", 0)), int(st.get("inventory_shortages", 0)),
	]

	enc_list.clear()
	_enc_ids.clear()
	for e in _den_mgr.get_all_encounters():
		_enc_ids.append(e.encounter_id)
		enc_list.add_item("%s | %s (%s) | %s | [%s] (%s)" % [
			e.encounter_id, e.patient_name, e.visit_id, e.service_id, e.get_state_label(), e.get_outcome_label()
		])

	var rlines: Array[String] = ["[b]Dental Rooms & Equipment[/b]\n"]
	for r in _den_mgr.room_mgr.get_all_rooms():
		var st_lbl := str(DentalRoomManager.RoomState.keys()[int(r["state"])])
		rlines.append("• [b]%s[/b]: %s | Clean: %s" % [str(r["display_name"]), st_lbl, "Yes" if bool(r["clean"]) else "Needs Cleaning"])
	for eq in _den_mgr.room_mgr.get_all_equipment():
		rlines.append("• %s (%s): [b]%s[/b]" % [eq.display_name, eq.equipment_id, eq.get_state_label()])
	room_text.text = "\n".join(rlines)

	var slines: Array[String] = ["[b]Authoritative Dental Supplies (Phase 6 InventoryManager)[/b]\n"]
	if _inv_mgr != null:
		for sku in ["PHR-000005", "PHR-000004", "PHR-000008"]:
			var it := _inv_mgr.get_item(sku)
			if it != null:
				slines.append("• [b]%s[/b] (%s): Avail %d | Reserved %d | [%s]" % [it.display_name, it.sku, it.get_available_stock(), it.reserved_stock, it.get_stock_status_label()])
	supply_text.text = "\n".join(slines)

	var flines: Array[String] = ["[b]Dental Staff & Encounter History[/b]\n"]
	if _emp_mgr != null:
		for emp in _emp_mgr.get_all_employees(false):
			if emp.role_id == "dentist":
				flines.append("• Dentist: [b]%s[/b] (%s) — %s" % [emp.display_name, emp.employee_id, emp.get_status_label()])
	staff_text.text = "\n".join(flines)
