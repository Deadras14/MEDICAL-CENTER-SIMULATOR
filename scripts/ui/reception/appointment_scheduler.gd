class_name AppointmentSchedulerScreen
extends VBoxContainer
## Appointment Calendar, Booking, Reschedule, Cancel, and Check-In screen driven by simulation TimeManager.

@onready var patient_option: OptionButton = $BookRow/PatientOption
@onready var service_option: OptionButton = $BookRow/ServiceOption
@onready var day_spin: SpinBox = $BookRow/DaySpin
@onready var time_option: OptionButton = $BookRow/TimeOption
@onready var apt_list: ItemList = $AptList
@onready var status_lbl: Label = $StatusLabel

var _reception: ReceptionManager = null
var _profiles: Array[PatientProfileData] = []
var _services: Array[ServiceDefinition] = []
var _displayed_apts: Array[AppointmentData] = []
var _time_slots: Array[int] = [480, 510, 540, 570, 600, 630, 660, 780, 810, 840, 870, 900]


func _ready() -> void:
	time_option.clear()
	for m in _time_slots:
		time_option.add_item(TimeManager.format_minute(m) if has_node("/root/TimeManager") else ("%d" % m))

	($BookRow/BookBtn as Button).pressed.connect(_on_book_pressed)
	($ActionRow/CheckInBtn as Button).pressed.connect(_on_checkin_pressed)
	($ActionRow/RescheduleBtn as Button).pressed.connect(_on_reschedule_pressed)
	($ActionRow/CancelBtn as Button).pressed.connect(_on_cancel_pressed)


func bind_reception(rec: ReceptionManager) -> void:
	_reception = rec
	if has_node("/root/TimeManager"):
		day_spin.value = TimeManager.current_day
	refresh()


func refresh() -> void:
	if _reception == null:
		return
	_profiles = _reception.registration_mgr.get_all_profiles(false)
	patient_option.clear()
	for p in _profiles:
		patient_option.add_item("%s — %s" % [p.patient_id, p.display_name])

	_services = ServiceCatalog.get_available_services(int(GameManager.current_stage))
	service_option.clear()
	for s in _services:
		service_option.add_item("%s (%dm)" % [s.display_name, s.slot_duration_minutes])

	_displayed_apts = _reception.appointment_mgr.get_all_appointments()
	apt_list.clear()
	for a in _displayed_apts:
		var prof := _reception.registration_mgr.get_profile(a.patient_id)
		var pname := prof.display_name if prof != null else a.patient_id
		var tstr := TimeManager.format_minute(a.start_minute) if has_node("/root/TimeManager") else str(a.start_minute)
		apt_list.add_item("%s | Day %d %s | %s | %s | [%s]" % [
			a.appointment_id, a.scheduled_day, tstr, pname, a.service_category, a.get_status_label()
		])


func _on_book_pressed() -> void:
	if _reception == null or _profiles.is_empty() or _services.is_empty():
		status_lbl.text = "Register a patient profile first before booking."
		return
	var p := _profiles[clampi(patient_option.selected, 0, _profiles.size() - 1)]
	var s := _services[clampi(service_option.selected, 0, _services.size() - 1)]
	var start_min := _time_slots[clampi(time_option.selected, 0, _time_slots.size() - 1)]
	var res := _reception.appointment_mgr.book_appointment(p.patient_id, s.service_id, int(day_spin.value), start_min, int(GameManager.current_stage))
	if bool(res["ok"]):
		var apt: AppointmentData = res["appointment"]
		status_lbl.text = "Booked %s for %s" % [apt.appointment_id, p.display_name]
		refresh()
	else:
		status_lbl.text = "Error: " + str(res["error"])


func _get_selected_apt() -> AppointmentData:
	var sel := apt_list.get_selected_items()
	if sel.is_empty() or sel[0] < 0 or sel[0] >= _displayed_apts.size():
		return null
	return _displayed_apts[sel[0]]


func _on_checkin_pressed() -> void:
	var apt := _get_selected_apt()
	if apt == null or _reception == null:
		return
	var res := _reception.check_in_appointment(apt.appointment_id)
	status_lbl.text = ("Checked in! Ticket: " + (res["ticket"] as QueueTicketData).ticket_id) if bool(res["ok"]) else ("Error: " + str(res["error"]))
	refresh()


func _on_reschedule_pressed() -> void:
	var apt := _get_selected_apt()
	if apt == null or _reception == null:
		return
	var start_min := _time_slots[clampi(time_option.selected, 0, _time_slots.size() - 1)]
	var res := _reception.appointment_mgr.reschedule_appointment(apt.appointment_id, int(day_spin.value), start_min)
	status_lbl.text = ("Rescheduled " + apt.appointment_id) if bool(res["ok"]) else ("Error: " + str(res["error"]))
	refresh()


func _on_cancel_pressed() -> void:
	var apt := _get_selected_apt()
	if apt == null or _reception == null:
		return
	var res := _reception.appointment_mgr.cancel_appointment(apt.appointment_id)
	status_lbl.text = ("Cancelled " + apt.appointment_id) if bool(res["ok"]) else ("Error: " + str(res["error"]))
	refresh()
