class_name AppointmentManager
extends Node
## Offline simulation appointment scheduler with capacity checks, double-booking prevention,
## rescheduling, cancellation, check-in windows, and automatic no-show detection.

signal appointment_booked(apt: AppointmentData)
signal appointment_updated(apt: AppointmentData)
signal appointment_cancelled(apt: AppointmentData)
signal appointment_no_show(apt: AppointmentData)
signal appointment_error(message: String)

@export var early_checkin_window_min: int = 30
@export var late_allowance_min: int = 15

var _appointments: Dictionary = {} # appointment_id -> AppointmentData
var next_appointment_number: int = 1


func _ready() -> void:
	if has_node("/root/TimeManager"):
		TimeManager.minute_changed.connect(_on_minute_changed)


func book_appointment(patient_id: String, service_id: String, scheduled_day: int, start_minute: int, facility_stage: int = 1) -> Dictionary:
	if patient_id.strip_edges().is_empty():
		return _fail("Cannot book appointment: invalid patient ID.")

	var svc := ServiceCatalog.get_service(service_id)
	if svc == null or not svc.enabled or svc.facility_stage_required > facility_stage:
		return _fail("Service '%s' is unavailable or locked for Stage %d." % [service_id, facility_stage])

	var end_minute := start_minute + svc.slot_duration_minutes
	if has_node("/root/TimeManager") and not TimeManager.is_within_operating_hours(scheduled_day, start_minute, end_minute):
		return _fail("Selected time is outside RHU operating hours.")

	if not is_slot_available(svc.department_id, scheduled_day, start_minute, end_minute):
		return _fail("Time slot is at full capacity for %s." % svc.display_name)

	# Prevent same patient double-booking overlapping slot
	for aid in _appointments:
		var existing: AppointmentData = _appointments[aid]
		if existing.patient_id == patient_id and existing.occupies_slot() and existing.scheduled_day == scheduled_day:
			if _overlaps(existing.start_minute, existing.end_minute, start_minute, end_minute):
				return _fail("Patient already has an overlapping appointment (%s)." % existing.appointment_id)

	var aid_new := _allocate_unique_id()
	var apt := AppointmentData.new()
	apt.appointment_id = aid_new
	apt.patient_id = patient_id
	apt.department_id = svc.department_id
	apt.service_id = svc.service_id
	apt.service_category = svc.display_name
	apt.scheduled_day = scheduled_day
	apt.start_minute = start_minute
	apt.duration_minutes = svc.slot_duration_minutes
	apt.end_minute = end_minute
	apt.service_area = svc.required_room
	apt.status = AppointmentData.AppointmentStatus.BOOKED
	apt.created_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	apt.history_notes.append("Booked for Day %d at %s" % [scheduled_day, _fmt_min(start_minute)])

	_appointments[aid_new] = apt
	appointment_booked.emit(apt)
	return {"ok": true, "error": "", "appointment": apt}


func is_slot_available(department_id: String, day_num: int, start_min: int, end_min: int, exclude_apt_id: String = "") -> bool:
	var cap := ServiceCatalog.get_slot_capacity_for_department(department_id)
	var occupied := 0
	for aid in _appointments:
		if aid == exclude_apt_id:
			continue
		var a: AppointmentData = _appointments[aid]
		if a.department_id == department_id and a.scheduled_day == day_num and a.occupies_slot():
			if _overlaps(a.start_minute, a.end_minute, start_min, end_min):
				occupied += 1
	return occupied < cap


func reschedule_appointment(appointment_id: String, new_day: int, new_start_minute: int) -> Dictionary:
	var apt := get_appointment(appointment_id)
	if apt == null:
		return _fail("Appointment not found.")
	if not apt.can_transition_to(AppointmentData.AppointmentStatus.RESCHEDULED):
		return _fail("Appointment in status %s cannot be rescheduled." % apt.get_status_label())

	var new_end := new_start_minute + apt.duration_minutes
	if has_node("/root/TimeManager") and not TimeManager.is_within_operating_hours(new_day, new_start_minute, new_end):
		return _fail("New time is outside RHU operating hours.")

	if not is_slot_available(apt.department_id, new_day, new_start_minute, new_end, appointment_id):
		return _fail("Requested reschedule slot is full.")

	var old_desc := "Day %d %s" % [apt.scheduled_day, _fmt_min(apt.start_minute)]
	apt.scheduled_day = new_day
	apt.start_minute = new_start_minute
	apt.end_minute = new_end
	apt.status = AppointmentData.AppointmentStatus.RESCHEDULED
	apt.history_notes.append("Rescheduled from %s to Day %d %s" % [old_desc, new_day, _fmt_min(new_start_minute)])
	appointment_updated.emit(apt)
	return {"ok": true, "error": "", "appointment": apt}


func cancel_appointment(appointment_id: String, reason: String = "Cancelled at reception") -> Dictionary:
	var apt := get_appointment(appointment_id)
	if apt == null:
		return _fail("Appointment not found.")
	if not apt.can_transition_to(AppointmentData.AppointmentStatus.CANCELLED):
		return _fail("Appointment in status %s cannot be cancelled." % apt.get_status_label())

	apt.status = AppointmentData.AppointmentStatus.CANCELLED
	apt.history_notes.append("Cancelled: " + reason)
	appointment_cancelled.emit(apt)
	appointment_updated.emit(apt)
	return {"ok": true, "error": "", "appointment": apt}


func can_check_in(appointment_id: String, current_day: int = -1, current_minute: int = -1) -> Dictionary:
	var apt := get_appointment(appointment_id)
	if apt == null:
		return {"ok": false, "error": "Appointment not found."}
	if not apt.can_transition_to(AppointmentData.AppointmentStatus.CHECKED_IN):
		return {"ok": false, "error": "Appointment status %s cannot check in." % apt.get_status_label()}

	var day_now := current_day if current_day > 0 else (TimeManager.current_day if has_node("/root/TimeManager") else 1)
	var min_now := current_minute if current_minute >= 0 else (TimeManager.current_minute if has_node("/root/TimeManager") else 480)

	if apt.scheduled_day != day_now:
		return {"ok": false, "error": "Appointment is scheduled for Day %d (today is Day %d)." % [apt.scheduled_day, day_now]}
	if min_now < apt.start_minute - early_checkin_window_min:
		return {"ok": false, "error": "Too early to check in (opens %d min before slot)." % early_checkin_window_min}
	if min_now > apt.start_minute + late_allowance_min:
		return {"ok": false, "error": "Check-in window passed (late allowance: %d min)." % late_allowance_min}
	return {"ok": true, "error": ""}


func mark_checked_in(appointment_id: String, linked_visit_id: String) -> Dictionary:
	var check := can_check_in(appointment_id)
	if not bool(check["ok"]):
		return _fail(str(check["error"]))
	var apt := get_appointment(appointment_id)
	apt.status = AppointmentData.AppointmentStatus.CHECKED_IN
	apt.linked_visit_id = linked_visit_id
	apt.check_in_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480
	apt.history_notes.append("Checked in at %s (Visit %s)" % [_fmt_min(apt.check_in_minute), linked_visit_id])
	appointment_updated.emit(apt)
	return {"ok": true, "error": "", "appointment": apt}


func evaluate_no_shows(day_now: int = -1, min_now: int = -1) -> int:
	var d := day_now if day_now > 0 else (TimeManager.current_day if has_node("/root/TimeManager") else 1)
	var m := min_now if min_now >= 0 else (TimeManager.current_minute if has_node("/root/TimeManager") else 480)
	var marked := 0
	for aid in _appointments:
		var apt: AppointmentData = _appointments[aid]
		if apt.status in [AppointmentData.AppointmentStatus.BOOKED, AppointmentData.AppointmentStatus.CONFIRMED, AppointmentData.AppointmentStatus.RESCHEDULED]:
			var expired := (apt.scheduled_day < d) or (apt.scheduled_day == d and m > apt.start_minute + late_allowance_min)
			if expired:
				apt.status = AppointmentData.AppointmentStatus.NO_SHOW
				apt.history_notes.append("Marked NO_SHOW at Day %d %s" % [d, _fmt_min(m)])
				appointment_no_show.emit(apt)
				appointment_updated.emit(apt)
				marked += 1
	return marked


func _on_minute_changed(day: int, minute_of_day: int) -> void:
	evaluate_no_shows(day, minute_of_day)


func get_appointment(appointment_id: String) -> AppointmentData:
	return _appointments.get(appointment_id, null) as AppointmentData


func get_appointments_for_day(day_num: int, department_filter: String = "") -> Array[AppointmentData]:
	var out: Array[AppointmentData] = []
	var keys := _appointments.keys()
	keys.sort()
	for aid in keys:
		var a: AppointmentData = _appointments[aid]
		if a.scheduled_day == day_num and (department_filter.is_empty() or a.department_id == department_filter):
			out.append(a)
	return out


func get_appointments_for_week(start_day: int, department_filter: String = "") -> Array[AppointmentData]:
	var out: Array[AppointmentData] = []
	var keys := _appointments.keys()
	keys.sort()
	for aid in keys:
		var a: AppointmentData = _appointments[aid]
		if a.scheduled_day >= start_day and a.scheduled_day < start_day + 7 and (department_filter.is_empty() or a.department_id == department_filter):
			out.append(a)
	return out


func get_all_appointments() -> Array[AppointmentData]:
	var out: Array[AppointmentData] = []
	var keys := _appointments.keys()
	keys.sort()
	for aid in keys:
		out.append(_appointments[aid] as AppointmentData)
	return out


func clear_all() -> void:
	_appointments.clear()
	next_appointment_number = 1


func _overlaps(s1: int, e1: int, s2: int, e2: int) -> bool:
	return s1 < e2 and s2 < e1


func _fmt_min(m: int) -> String:
	return TimeManager.format_minute(m) if has_node("/root/TimeManager") else ("%d min" % m)


func _allocate_unique_id() -> String:
	var cand := "APT-%06d" % next_appointment_number
	while _appointments.has(cand):
		next_appointment_number += 1
		cand = "APT-%06d" % next_appointment_number
	next_appointment_number += 1
	return cand


func _fail(msg: String) -> Dictionary:
	appointment_error.emit(msg)
	return {"ok": false, "error": msg, "appointment": null}


func serialize() -> Dictionary:
	var list: Array[Dictionary] = []
	for a in get_all_appointments():
		list.append(a.to_dict())
	return {
		"schema_version": 1,
		"next_appointment_number": next_appointment_number,
		"appointments": list,
	}


func deserialize(data: Dictionary) -> int:
	_appointments.clear()
	next_appointment_number = maxi(1, int(data.get("next_appointment_number", 1)))
	var raw: Variant = data.get("appointments", [])
	if typeof(raw) != TYPE_ARRAY:
		return 0
	var loaded := 0
	for item in raw:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var a := AppointmentData.from_dict(item)
		if not a.appointment_id.is_empty() and not _appointments.has(a.appointment_id):
			_appointments[a.appointment_id] = a
			loaded += 1
			if a.appointment_id.begins_with("APT-"):
				next_appointment_number = maxi(next_appointment_number, int(a.appointment_id.substr(4)) + 1)
	return loaded
