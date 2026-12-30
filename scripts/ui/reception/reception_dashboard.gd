class_name ReceptionDashboardUI
extends Control
## Unified tabbed Reception Management Dashboard (Overview, Register, Directory, Appointments, Queue).

signal dashboard_opened()
signal dashboard_closed()

@onready var header_time_lbl: Label = $Center/Card/VBox/HeaderRow/TimeLabel
@onready var clinic_status_lbl: Label = $Center/Card/VBox/HeaderRow/StatusBadge
@onready var overview_stats: RichTextLabel = $Center/Card/VBox/Tabs/Overview/StatsText
@onready var reg_screen: PatientRegistrationScreen = $Center/Card/VBox/Tabs/Register
@onready var dir_screen: PatientDirectoryScreen = $Center/Card/VBox/Tabs/Directory
@onready var apt_screen: AppointmentSchedulerScreen = $Center/Card/VBox/Tabs/Appointments
@onready var queue_screen: QueueManagementScreen = $Center/Card/VBox/Tabs/Queue

var _reception: ReceptionManager = null
var is_open: bool = false


func _ready() -> void:
	visible = false
	($Center/Card/VBox/HeaderRow/CloseBtn as Button).pressed.connect(close_dashboard)
	($Center/Card/VBox/Tabs/Overview/SaveRecordsBtn as Button).pressed.connect(func() -> void:
		if _reception != null:
			var ok := _reception.save_all_records()
			_reception.operation_notice.emit("Reception records saved offline." if ok else "Save failed!")
	)


func bind_reception(rec: ReceptionManager) -> void:
	_reception = rec
	reg_screen.bind_reception(rec)
	dir_screen.bind_reception(rec)
	apt_screen.bind_reception(rec)
	queue_screen.bind_reception(rec)
	rec.reception_updated.connect(refresh_all)
	if has_node("/root/TimeManager"):
		TimeManager.minute_changed.connect(func(_d: int, _m: int) -> void:
			if is_open:
				_refresh_overview()
		)
	refresh_all()


func open_dashboard() -> void:
	if is_open:
		return
	refresh_all()
	visible = true
	is_open = true
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_confirm()
	dashboard_opened.emit()


func close_dashboard() -> void:
	if not is_open:
		return
	visible = false
	is_open = false
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_back()
	dashboard_closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if is_open and event.is_action_pressed("ui_cancel"):
		close_dashboard()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_open:
		close_dashboard()


func refresh_all() -> void:
	if _reception == null:
		return
	_refresh_overview()
	reg_screen.refresh()
	dir_screen.refresh()
	apt_screen.refresh()
	queue_screen.refresh()


func _refresh_overview() -> void:
	if _reception == null:
		return
	var date_str := TimeManager.get_date_string() if has_node("/root/TimeManager") else "Day 1"
	var time_str := TimeManager.get_time_string() if has_node("/root/TimeManager") else "08:00 AM"
	var op_status := TimeManager.get_operating_status() if has_node("/root/TimeManager") else "CLINIC OPEN"
	header_time_lbl.text = "%s — %s" % [date_str, time_str]
	clinic_status_lbl.text = "[ %s ]" % op_status

	var st := _reception.get_daily_statistics()
	overview_stats.text = (
		"[b]DAILY RECEPTION STATISTICS (%s)[/b]\n\n"
		+ "• Total Registered Visits Today: [b]%d[/b]\n"
		+ "• Walk-Ins Today: [b]%d[/b]\n"
		+ "• Appointments Scheduled Today: [b]%d[/b]\n"
		+ "• Checked In: [b]%d[/b]   |   Waiting: [b]%d[/b]   |   Called: [b]%d[/b]\n"
		+ "• Completed Visits: [b]%d[/b]\n"
		+ "• Cancelled Appointments: [b]%d[/b]   |   No-Shows: [b]%d[/b]\n"
		+ "• Total Registered Patient Profiles: [b]%d[/b]"
	) % [
		date_str,
		st["total_registered_today"],
		st["walkins_today"],
		st["appointments_today"],
		st["checked_in"], st["waiting"], st["called"],
		st["completed"],
		st["cancelled_appointments"], st["no_shows"],
		_reception.registration_mgr.get_profile_count(false),
	]
