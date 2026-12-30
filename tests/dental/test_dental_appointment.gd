extends RefCounted
static func run(rm: ReceptionManager, assert_fn: Callable) -> void:
	var reg: Dictionary = rm.registration_mgr.register_patient("Elena Reyes", "Adult")
	var prof: PatientProfileData = reg["profile"]
	var book: Dictionary = rm.appointment_mgr.book_appointment(prof.patient_id, "dental_visit", TimeManager.current_day, 540)
	assert_fn.call(bool(book.get("ok", false)), "DentalAppt: books dental appointment via Phase 3 AppointmentManager")
	var apt: AppointmentData = book["appointment"]
	TimeManager.current_minute = 530
	var ci: Dictionary = rm.check_in_appointment(apt.appointment_id)
	assert_fn.call(bool(ci.get("ok", false)), "DentalAppt: checks in appointment cleanly")
	var dup_ci: Dictionary = rm.check_in_appointment(apt.appointment_id)
	assert_fn.call(not bool(dup_ci.get("ok", false)), "DentalAppt: blocks duplicate check-in")
