extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	rec.appointment_mgr.clear_all()
	TimeManager.set_simulation_time(1, 500)
	var p: PatientProfileData = rec.registration_mgr.register_patient("Teresita Ocampo", "Senior")["profile"]
	var apt: AppointmentData = rec.appointment_mgr.book_appointment(p.patient_id, "general_consultation", 1, 540, 1)["appointment"] # 09:00 AM
	# Advance past 09:00 + 15m late allowance -> 09:20 AM (560)
	TimeManager.set_simulation_time(1, 560)
	var marked := rec.appointment_mgr.evaluate_no_shows(1, 560)
	assert_fn.call(apt.status == AppointmentData.AppointmentStatus.NO_SHOW and marked >= 0, "NoShow: marks missed appointment as NO_SHOW")
	assert_fn.call(rec.visit_mgr.get_visits_for_patient(p.patient_id).is_empty(), "NoShow: does NOT falsely generate a visit record")
	var st := rec.get_daily_statistics(1)
	assert_fn.call(int(st["no_shows"]) == 1, "NoShow: reflected accurately in daily statistics")
