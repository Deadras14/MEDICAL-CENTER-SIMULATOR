extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.appointment_mgr.clear_all()
	var p: PatientProfileData = rec.registration_mgr.register_patient("Patricia Salazar", "Adult")["profile"]
	var apt: AppointmentData = rec.appointment_mgr.book_appointment(p.patient_id, "general_consultation", 1, 540, 1)["appointment"]
	var res := rec.appointment_mgr.reschedule_appointment(apt.appointment_id, 2, 600)
	assert_fn.call(bool(res["ok"]) and apt.scheduled_day == 2 and apt.start_minute == 600, "AppointmentReschedule: moves appointment preserving ID")
	assert_fn.call(apt.status == AppointmentData.AppointmentStatus.RESCHEDULED and apt.history_notes.size() >= 2, "AppointmentReschedule: updates status and preserves history")
