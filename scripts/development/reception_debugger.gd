class_name ReceptionDebugger
extends PanelContainer
## Development-only Reception & Persistence Debugger (hidden in production; toggle with F4 in debug builds).

@onready var stats_lbl: RichTextLabel = $VBox/StatsLabel

var _reception: ReceptionManager = null
var _seq: int = 1


func _ready() -> void:
	visible = false
	($VBox/Row1/TestPatBtn as Button).pressed.connect(func() -> void:
		if _reception != null:
			_reception.registration_mgr.register_patient("QA Patient %d" % _seq, "Adult")
			_seq += 1
			_refresh()
	)
	($VBox/Row1/TestWalkinBtn as Button).pressed.connect(func() -> void:
		if _reception != null:
			_reception.register_walkin("Walk-In QA %d" % _seq, "Adult", "general_consultation")
			_seq += 1
			_refresh()
	)
	($VBox/Row2/TestAptBtn as Button).pressed.connect(func() -> void:
		if _reception != null:
			var p := _reception.registration_mgr.find_or_register_patient("Appt QA %d" % _seq, "Adult")
			_seq += 1
			_reception.appointment_mgr.book_appointment(p.patient_id, "dental_visit", TimeManager.current_day, 540)
			_refresh()
	)
	($VBox/Row2/SaveBtn as Button).pressed.connect(func() -> void:
		if _reception != null:
			_reception.save_all_records()
			_refresh()
	)
	($VBox/ClearBtn as Button).pressed.connect(func() -> void:
		if _reception != null:
			_reception.registration_mgr.clear_all()
			_reception.visit_mgr.clear_all()
			_reception.appointment_mgr.clear_all()
			if _reception.queue_mgr != null:
				_reception.queue_mgr.reset_queue()
			_refresh()
	)


func bind_reception(rec: ReceptionManager) -> void:
	_reception = rec
	_reception.reception_updated.connect(_refresh)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if OS.is_debug_build() and event is InputEventKey:
		var k := event as InputEventKey
		if k.pressed and not k.echo and k.keycode == KEY_F4:
			visible = not visible
			if visible:
				_refresh()


func _refresh() -> void:
	if _reception == null or stats_lbl == null:
		return
	var st := _reception.get_daily_statistics()
	var w_q := _reception.queue_mgr.get_walkin_queue_count() if _reception.queue_mgr != null else 0
	var a_q := _reception.queue_mgr.get_appointment_queue_count() if _reception.queue_mgr != null else 0
	stats_lbl.text = (
		"Profiles: %d | Active Visits: %d\n"
		+ "Appointments: %d | Checked-In: %d\n"
		+ "Walk-In Queue: %d | Appt Queue: %d\n"
		+ "Cancelled: %d | No-Shows: %d\n"
		+ "Dup Warnings: %d | Invalid Refs: %d | Save Errs: %d"
	) % [
		_reception.registration_mgr.get_profile_count(false),
		_reception.visit_mgr.get_active_visit_count(),
		_reception.appointment_mgr.get_all_appointments().size(),
		st["checked_in"],
		w_q, a_q,
		st["cancelled_appointments"], st["no_shows"],
		_reception.registration_mgr.duplicate_id_warnings,
		_reception.visit_mgr.invalid_reference_count,
		_reception.save_error_count,
	]
