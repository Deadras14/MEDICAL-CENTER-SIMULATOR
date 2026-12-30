extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.appointment_mgr.clear_all()
	var p1: PatientProfileData = rec.registration_mgr.register_patient("Marco Pascual", "Adult")["profile"]
	var p2: PatientProfileData = rec.registration_mgr.register_patient("Hannah Flores", "Adult")["profile"]
	var apt: AppointmentData = rec.appointment_mgr.book_appointment(p1.patient_id, "dental_visit", 1, 660, 1)["appointment"]
	var cres := rec.appointment_mgr.cancel_appointment(apt.appointment_id, "Patient called to cancel")
	assert_fn.call(bool(cres["ok"]) and apt.status == AppointmentData.AppointmentStatus.CANCELLED, "AppointmentCancel: marks CANCELLED and retains history")
	# Slot is now free for p2
	var b2 := rec.appointment_mgr.book_appointment(p2.patient_id, "dental_visit", 1, 660, 1)
	assert_fn.call(bool(b2["ok"]), "AppointmentCancel: frees time slot capacity immediately")
