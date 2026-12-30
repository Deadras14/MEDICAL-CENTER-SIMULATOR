extends RefCounted


static func run(rec: ReceptionManager, assert_fn: Callable) -> void:
	rec.data_dir_override = "user://qa_medical_center_data/"
	rec.registration_mgr.clear_all()
	rec.appointment_mgr.clear_all()
	TimeManager.set_simulation_time(1, 480)
	var p: PatientProfileData = rec.registration_mgr.register_patient("Appt Persist", "Adult")["profile"]
	var apt: AppointmentData = rec.appointment_mgr.book_appointment(p.patient_id, "dental_visit", 2, 540, 1)["appointment"]
	assert_fn.call(rec.save_all_records(), "AppointmentSaveLoad: saves appointments.json offline")

	rec.appointment_mgr.clear_all()
	var loaded := rec.load_all_records()
	var restored := rec.appointment_mgr.get_appointment(apt.appointment_id)
	assert_fn.call(int(loaded["appointments"]) == 1 and restored != null and restored.scheduled_day == 2 and restored.start_minute == 540, "AppointmentSaveLoad: restores exact appointment schedule")
