extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.registration_mgr.clear_all()
	rec.appointment_mgr.clear_all()
	var p1: PatientProfileData = rec.registration_mgr.register_patient("Andres Navarro", "Adult")["profile"]
	var p2: PatientProfileData = rec.registration_mgr.register_patient("Bianca Morales", "Adult")["profile"]
	# Dental slot capacity is 1
	var b1 := rec.appointment_mgr.book_appointment(p1.patient_id, "dental_visit", 1, 600, 1)
	var b2 := rec.appointment_mgr.book_appointment(p2.patient_id, "dental_visit", 1, 615, 1) # overlaps 600..630
	assert_fn.call(bool(b1["ok"]) and not bool(b2["ok"]), "AppointmentCapacity: blocks overlapping double booking when slot full")
	# Preventive slot capacity is 2
	var b3 := rec.appointment_mgr.book_appointment(p1.patient_id, "preventive_visit", 2, 540, 1)
	var b4 := rec.appointment_mgr.book_appointment(p2.patient_id, "preventive_visit", 2, 540, 1)
	assert_fn.call(bool(b3["ok"]) and bool(b4["ok"]), "AppointmentCapacity: allows 2 bookings for capacity-2 preventive service")
