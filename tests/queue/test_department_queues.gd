extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.visit_mgr.clear_all()
	rec.appointment_mgr.clear_all()
	rec.queue_mgr.reset_queue()
	TimeManager.set_simulation_time(1, 530)

	# 2 walk-ins first, then 2 checked-in appointments
	rec.register_walkin("WalkIn One", "Adult", "general_consultation")
	rec.register_walkin("WalkIn Two", "Adult", "general_consultation")
	var pa1: PatientProfileData = rec.registration_mgr.register_patient("Appt One", "Adult")["profile"]
	var pa2: PatientProfileData = rec.registration_mgr.register_patient("Appt Two", "Adult")["profile"]
	var a1: AppointmentData = rec.appointment_mgr.book_appointment(pa1.patient_id, "general_consultation", 1, 540, 1)["appointment"]
	var a2: AppointmentData = rec.appointment_mgr.book_appointment(pa2.patient_id, "general_consultation", 1, 555, 1)["appointment"]
	rec.check_in_appointment(a1.appointment_id)
	rec.check_in_appointment(a2.appointment_id)

	var gen_q := rec.queue_mgr.get_active_tickets("general_consultation")
	assert_fn.call(gen_q.size() == 4, "DepartmentQueues: 4 tickets in general_consultation queue")
	assert_fn.call(gen_q[0].is_appointment and gen_q[1].is_appointment and not gen_q[2].is_appointment, "DepartmentQueues: checked-in appointments prioritized ahead of walk-ins")
