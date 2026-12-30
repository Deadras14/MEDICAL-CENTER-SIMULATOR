class_name DentalDepartmentDebugger
extends PanelContainer
## Development-only F8 overlay for inspecting dental encounters, room/chair status, dentist availability, and supplies.

@onready var stats_label: RichTextLabel = $VBox/StatsLabel
@onready var create_btn: Button = $VBox/Row1/CreateBtn
@onready var start_btn: Button = $VBox/Row1/StartBtn
@onready var complete_btn: Button = $VBox/Row1/CompleteBtn
@onready var turnover_btn: Button = $VBox/Row2/TurnoverBtn
@onready var clear_btn: Button = $VBox/Row2/ClearBtn

var _den_mgr: DentalEncounterManager = null
var _emp_mgr: EmployeeManager = null
var _confirm_clear: bool = false


func _ready() -> void:
	visible = false
	create_btn.pressed.connect(func() -> void:
		if _den_mgr != null:
			_den_mgr.create_encounter("RHU-999001", "Debug Dental Patient", "VIS-DEN-%d" % randi_range(100, 999), "DENTAL-GENERAL")
			_refresh()
	)
	start_btn.pressed.connect(func() -> void:
		if _den_mgr == null:
			return
		var enc := _den_mgr.get_active_encounter_for_room("dental_room_01")
		if enc != null:
			_den_mgr.assign_dentist(enc.encounter_id)
			_den_mgr.prepare_room_and_reserve_supplies(enc.encounter_id)
			_den_mgr.start_service(enc.encounter_id)
			_refresh()
	)
	complete_btn.pressed.connect(func() -> void:
		if _den_mgr == null:
			return
		var enc := _den_mgr.get_active_encounter_for_room("dental_room_01")
		if enc != null:
			_den_mgr.advance_service_progress(enc.encounter_id, 100.0)
			_den_mgr.complete_encounter(enc.encounter_id, DentalEncounterData.DentalOutcome.COMPLETED)
			_refresh()
	)
	turnover_btn.pressed.connect(func() -> void:
		if _den_mgr != null:
			_den_mgr.room_mgr.complete_room_cleaning("dental_room_01", _emp_mgr)
			_refresh()
	)
	clear_btn.pressed.connect(func() -> void:
		if _den_mgr == null:
			return
		if not _confirm_clear:
			_confirm_clear = true
			clear_btn.text = "Confirm Clear?"
			return
		_confirm_clear = false
		clear_btn.text = "Clear Data"
		_den_mgr.clear_all()
		_refresh()
	)


func bind_managers(den_mgr: DentalEncounterManager, emp_mgr: EmployeeManager) -> void:
	_den_mgr = den_mgr
	_emp_mgr = emp_mgr
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		if (event as InputEventKey).keycode == KEY_F8:
			visible = not visible
			if visible:
				_refresh()


func _refresh() -> void:
	if _den_mgr == null or stats_label == null:
		return
	var st := _den_mgr.stats_mgr.get_summary()
	var dent := _den_mgr.get_available_dentist()
	stats_label.text = (
		"[b]DENTAL DEBUGGER (F8)[/b]\n"
		+ "Unlocked: %s | Avail Rooms: %d/%d | Dentist: %s\n"
		+ "Active: %d | Completed: %d | Cancelled: %d | Follow-ups: %d\n"
		+ "Supplies Used: %d | Shortages: %d | InvResErr: %d | SaveErr: %d"
	) % [
		"YES" if _den_mgr.is_department_unlocked() else "NO",
		int(st.get("available_rooms", 0)), int(st.get("total_rooms", 1)),
		dent.employee_id if dent != null else "NONE",
		int(st.get("active_encounters", 0)), int(st.get("completed_encounters", 0)),
		int(st.get("cancelled_encounters", 0)), int(st.get("followup_appointments", 0)),
		int(st.get("supplies_consumed", 0)), int(st.get("inventory_shortages", 0)),
		_den_mgr.room_mgr.invalid_reservation_count, _den_mgr.save_errors,
	]
