extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.appointment_mgr.clear_all()
	TimeManager.set_simulation_time(1, 480) # Day 1 (Mon) 08:00 AM
	var p: PatientProfileData = rec.registration_mgr.register_patient("Camille Ramos", "Adult")["profile"]
	var res := rec.appointment_mgr.book_appointment(p.patient_id, "dental_visit", 1, 540, 1) # 09:00 AM (30m)
	assert_fn.call(bool(res["ok"]), "AppointmentCreation: books valid 30m dental appointment")
	var apt: AppointmentData = res["appointment"]
	assert_fn.call(apt.appointment_id == "APT-000001" and apt.end_minute == 570, "AppointmentCreation: assigns APT-000001 with 30m end time")
	# Sunday (Day 7) is closed
	var sun_res := rec.appointment_mgr.book_appointment(p.patient_id, "general_consultation", 7, 540, 1)
	assert_fn.call(not bool(sun_res["ok"]), "AppointmentCreation: blocks booking on closed Sunday")
