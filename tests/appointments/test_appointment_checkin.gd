extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	rec.appointment_mgr.clear_all()
	if rec.queue_mgr != null:
		rec.queue_mgr.reset_queue()

	TimeManager.set_simulation_time(1, 520) # 08:40 AM
	var p: PatientProfileData = rec.registration_mgr.register_patient("Gabriel Aquino", "Adult")["profile"]
	var apt: AppointmentData = rec.appointment_mgr.book_appointment(p.patient_id, "general_consultation", 1, 540, 1)["appointment"] # 09:00 AM
	var ci := rec.check_in_appointment(apt.appointment_id)
	assert_fn.call(bool(ci["ok"]), "AppointmentCheckIn: checks in within 30m early window")
	assert_fn.call(apt.status == AppointmentData.AppointmentStatus.CHECKED_IN and not apt.linked_visit_id.is_empty(), "AppointmentCheckIn: links visit and sets CHECKED_IN")
	# Second check-in rejected
	var ci2 := rec.check_in_appointment(apt.appointment_id)
	assert_fn.call(not bool(ci2["ok"]), "AppointmentCheckIn: prevents duplicate check-in and duplicate ticket")
