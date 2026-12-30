class_name ReceptionManager
extends Node
## Coordinates Phase 3 Patient Registration, Directory, Visits, Appointments, Queue Tickets, NPC sync,
## daily reception statistics, and offline persistence under user://medical_center_data/.

signal reception_updated()
signal operation_notice(message: String)

var registration_mgr: PatientRegistrationManager = null
var directory_mgr: PatientDirectoryManager = null
var visit_mgr: PatientVisitManager = null
var appointment_mgr: AppointmentManager = null
var queue_mgr: PatientQueueManager = null
var spawn_mgr: PatientSpawnManager = null
var seat_mgr: WaitingSeatManager = null
var call_mgr: PatientCallManager = null

var data_dir_override: String = ReceptionPersistence.DATA_DIR
var save_error_count: int = 0


func _ready() -> void:
	registration_mgr = PatientRegistrationManager.new()
	registration_mgr.name = "PatientRegistrationManager"
	add_child(registration_mgr)

	directory_mgr = PatientDirectoryManager.new()
	directory_mgr.name = "PatientDirectoryManager"
	add_child(directory_mgr)

	visit_mgr = PatientVisitManager.new()
	visit_mgr.name = "PatientVisitManager"
	add_child(visit_mgr)

	appointment_mgr = AppointmentManager.new()
	appointment_mgr.name = "AppointmentManager"
	add_child(appointment_mgr)

	directory_mgr.bind_managers(registration_mgr, visit_mgr)

	registration_mgr.profile_created.connect(func(_p: PatientProfileData) -> void: reception_updated.emit())
	visit_mgr.visit_created.connect(func(_v: PatientVisitData) -> void: reception_updated.emit())
	visit_mgr.visit_status_changed.connect(func(_v: PatientVisitData, _o: int, _n: int) -> void: reception_updated.emit())
	appointment_mgr.appointment_booked.connect(func(_a: AppointmentData) -> void: reception_updated.emit())
	appointment_mgr.appointment_updated.connect(func(_a: AppointmentData) -> void: reception_updated.emit())


func bind_world_managers(q_mgr: PatientQueueManager, s_mgr: PatientSpawnManager, st_mgr: WaitingSeatManager, c_mgr: PatientCallManager) -> void:
	queue_mgr = q_mgr
	spawn_mgr = s_mgr
	seat_mgr = st_mgr
	call_mgr = c_mgr

	if queue_mgr != null:
		queue_mgr.queue_updated.connect(func() -> void: reception_updated.emit())
	if call_mgr != null:
		call_mgr.patient_called.connect(_on_npc_called)
		call_mgr.demo_service_completed.connect(_on_npc_demo_completed)
	if spawn_mgr != null:
		spawn_mgr.patient_departed.connect(_on_npc_departed)


func register_walkin(display_name: String, age_category: String, service_id: String, npc: PatientNPC = null, existing_patient_id: String = "") -> Dictionary:
	var prof: PatientProfileData = null
	if not existing_patient_id.is_empty():
		prof = registration_mgr.get_profile(existing_patient_id)
		if prof == null:
			return _fail("Selected patient profile %s not found." % existing_patient_id)
	else:
		prof = registration_mgr.find_or_register_patient(display_name, age_category)
		if prof == null:
			return _fail("Invalid patient profile information.")

	var stage := int(GameManager.current_stage)
	var vres := visit_mgr.create_visit(prof.patient_id, service_id, "", stage)
	if not bool(vres["ok"]):
		return _fail(str(vres["error"]))

	var visit: PatientVisitData = vres["visit"]
	visit_mgr.transition_visit(visit.visit_id, PatientVisitData.VisitStatus.CHECKED_IN)

	var npc_id := npc.data.patient_id if npc != null else visit.visit_id
	var ticket := _issue_queue_ticket(visit, prof.display_name, npc_id, false)
	if ticket == null:
		visit_mgr.transition_visit(visit.visit_id, PatientVisitData.VisitStatus.CANCELLED)
		return _fail("Failed to issue queue ticket; visit rolled back.")

	visit_mgr.attach_ticket(visit.visit_id, ticket.ticket_id)
	visit_mgr.transition_visit(visit.visit_id, PatientVisitData.VisitStatus.WAITING)
	registration_mgr.record_visit_on_profile(prof.patient_id, visit.visit_day, visit.service_category)

	if npc != null:
		_sync_npc_after_registration(npc, prof, visit, ticket)

	var msg := "Registered %s (%s) — Ticket %s" % [prof.display_name, prof.patient_id, ticket.ticket_id]
	operation_notice.emit(msg)
	reception_updated.emit()
	return {"ok": true, "error": "", "profile": prof, "visit": visit, "ticket": ticket}


func check_in_appointment(appointment_id: String, npc: PatientNPC = null) -> Dictionary:
	var apt := appointment_mgr.get_appointment(appointment_id)
	if apt == null:
		return _fail("Appointment not found.")
	var check := appointment_mgr.can_check_in(appointment_id)
	if not bool(check["ok"]):
		return _fail(str(check["error"]))

	var prof := registration_mgr.get_profile(apt.patient_id)
	if prof == null:
		return _fail("Linked patient profile %s is missing." % apt.patient_id)

	var stage := int(GameManager.current_stage)
	var vres := visit_mgr.create_visit(prof.patient_id, apt.service_id, apt.appointment_id, stage)
	if not bool(vres["ok"]):
		return _fail(str(vres["error"]))

	var visit: PatientVisitData = vres["visit"]
	visit_mgr.transition_visit(visit.visit_id, PatientVisitData.VisitStatus.CHECKED_IN)

	var npc_id := npc.data.patient_id if npc != null else visit.visit_id
	var ticket := _issue_queue_ticket(visit, prof.display_name, npc_id, true)
	if ticket == null:
		visit_mgr.transition_visit(visit.visit_id, PatientVisitData.VisitStatus.CANCELLED)
		return _fail("Ticket issuance failed; appointment check-in rolled back.")

	var mres := appointment_mgr.mark_checked_in(appointment_id, visit.visit_id)
	if not bool(mres["ok"]):
		visit_mgr.transition_visit(visit.visit_id, PatientVisitData.VisitStatus.CANCELLED)
		if queue_mgr != null:
			queue_mgr.remove_ticket(ticket.ticket_id)
		return _fail(str(mres["error"]))

	visit_mgr.attach_ticket(visit.visit_id, ticket.ticket_id)
	visit_mgr.transition_visit(visit.visit_id, PatientVisitData.VisitStatus.WAITING)
	registration_mgr.record_visit_on_profile(prof.patient_id, visit.visit_day, visit.service_category)

	if npc != null:
		_sync_npc_after_registration(npc, prof, visit, ticket)

	var msg := "Checked in %s (%s) — Ticket %s" % [prof.display_name, apt.appointment_id, ticket.ticket_id]
	operation_notice.emit(msg)
	reception_updated.emit()
	return {"ok": true, "error": "", "appointment": apt, "visit": visit, "ticket": ticket}


func cancel_visit_and_queue(visit_id: String) -> bool:
	var v := visit_mgr.get_visit(visit_id)
	if v == null:
		return false
	visit_mgr.transition_visit(visit_id, PatientVisitData.VisitStatus.CANCELLED)
	if queue_mgr != null and not v.queue_ticket_id.is_empty():
		queue_mgr.remove_ticket(v.queue_ticket_id)
	reception_updated.emit()
	return true


func get_arrived_unregistered_npcs() -> Array[PatientNPC]:
	var out: Array[PatientNPC] = []
	if spawn_mgr == null:
		return out
	for npc in spawn_mgr.get_all_patients():
		if npc.get_current_state() in [PatientStateMachine.State.AWAITING_REGISTRATION, PatientStateMachine.State.WAITING_FOR_RECEPTION]:
			out.append(npc)
	return out


func get_daily_statistics(day_num: int = -1, department_filter: String = "") -> Dictionary:
	var d := day_num if day_num > 0 else (TimeManager.current_day if has_node("/root/TimeManager") else 1)
	var visits := visit_mgr.get_visits_for_day(d, department_filter)
	var apts := appointment_mgr.get_appointments_for_day(d, department_filter)

	var walkins := 0
	var checked_in := 0
	var waiting := 0
	var called := 0
	var completed := 0
	for v in visits:
		if v.appointment_id.is_empty():
			walkins += 1
		if v.status in [PatientVisitData.VisitStatus.CHECKED_IN, PatientVisitData.VisitStatus.WAITING, PatientVisitData.VisitStatus.CALLED, PatientVisitData.VisitStatus.IN_SERVICE, PatientVisitData.VisitStatus.COMPLETED, PatientVisitData.VisitStatus.DEPARTED]:
			checked_in += 1
		if v.status == PatientVisitData.VisitStatus.WAITING:
			waiting += 1
		elif v.status == PatientVisitData.VisitStatus.CALLED or v.status == PatientVisitData.VisitStatus.IN_SERVICE:
			called += 1
		elif v.status == PatientVisitData.VisitStatus.COMPLETED or v.status == PatientVisitData.VisitStatus.DEPARTED:
			completed += 1

	var cancelled_apts := 0
	var no_shows := 0
	for a in apts:
		if a.status == AppointmentData.AppointmentStatus.CANCELLED:
			cancelled_apts += 1
		elif a.status == AppointmentData.AppointmentStatus.NO_SHOW:
			no_shows += 1

	return {
		"day": d,
		"total_registered_today": visits.size(),
		"walkins_today": walkins,
		"appointments_today": apts.size(),
		"checked_in": checked_in,
		"waiting": waiting,
		"called": called,
		"completed": completed,
		"cancelled_appointments": cancelled_apts,
		"no_shows": no_shows,
	}


func save_all_records() -> bool:
	var ok := true
	ok = ReceptionPersistence.save_json_file(ReceptionPersistence.FILE_PROFILES, registration_mgr.serialize(), data_dir_override) and ok
	ok = ReceptionPersistence.save_json_file(ReceptionPersistence.FILE_APPOINTMENTS, appointment_mgr.serialize(), data_dir_override) and ok
	ok = ReceptionPersistence.save_json_file(ReceptionPersistence.FILE_VISITS, visit_mgr.serialize(), data_dir_override) and ok
	var q_blob := queue_mgr.serialize_history() if queue_mgr != null else {"schema_version": 1, "history": []}
	ok = ReceptionPersistence.save_json_file(ReceptionPersistence.FILE_QUEUE_HISTORY, q_blob, data_dir_override) and ok
	var set_blob := {
		"schema_version": 1,
		"early_checkin_window_min": appointment_mgr.early_checkin_window_min,
		"late_allowance_min": appointment_mgr.late_allowance_min,
		"time": TimeManager.serialize() if has_node("/root/TimeManager") else {},
	}
	ok = ReceptionPersistence.save_json_file(ReceptionPersistence.FILE_SETTINGS, set_blob, data_dir_override) and ok
	if not ok:
		save_error_count += 1
	return ok


func load_all_records() -> Dictionary:
	var prof_data := ReceptionPersistence.load_json_file(ReceptionPersistence.FILE_PROFILES, data_dir_override)
	var apt_data := ReceptionPersistence.load_json_file(ReceptionPersistence.FILE_APPOINTMENTS, data_dir_override)
	var vis_data := ReceptionPersistence.load_json_file(ReceptionPersistence.FILE_VISITS, data_dir_override)
	var q_data := ReceptionPersistence.load_json_file(ReceptionPersistence.FILE_QUEUE_HISTORY, data_dir_override)
	var set_data := ReceptionPersistence.load_json_file(ReceptionPersistence.FILE_SETTINGS, data_dir_override)

	var p_cnt := registration_mgr.deserialize(prof_data) if not prof_data.is_empty() else 0
	var a_cnt := appointment_mgr.deserialize(apt_data) if not apt_data.is_empty() else 0
	var v_cnt := visit_mgr.deserialize(vis_data) if not vis_data.is_empty() else 0
	if queue_mgr != null and not q_data.is_empty():
		queue_mgr.deserialize_history(q_data)
	if not set_data.is_empty():
		appointment_mgr.early_checkin_window_min = int(set_data.get("early_checkin_window_min", 30))
		appointment_mgr.late_allowance_min = int(set_data.get("late_allowance_min", 15))
		if set_data.has("time") and typeof(set_data["time"]) == TYPE_DICTIONARY and has_node("/root/TimeManager"):
			TimeManager.deserialize(set_data["time"])
	reception_updated.emit()
	return {"profiles": p_cnt, "appointments": a_cnt, "visits": v_cnt}


func _issue_queue_ticket(visit: PatientVisitData, patient_name: String, npc_id: String, is_apt: bool) -> QueueTicketData:
	if queue_mgr == null:
		return null
	return queue_mgr.issue_department_ticket(visit, patient_name, npc_id, is_apt)


func _sync_npc_after_registration(npc: PatientNPC, prof: PatientProfileData, visit: PatientVisitData, ticket: QueueTicketData) -> void:
	npc.data.display_name = prof.display_name
	npc.data.queue_number = ticket.sequence_number
	npc.data.assigned_destination = visit.department_id
	npc.set_meta("profile_id", prof.patient_id)
	npc.set_meta("visit_id", visit.visit_id)
	npc.set_meta("ticket_id", ticket.ticket_id)
	if spawn_mgr != null:
		spawn_mgr.complete_npc_registration(npc)


func _on_npc_called(npc: PatientNPC) -> void:
	if npc.has_meta("visit_id"):
		visit_mgr.transition_visit(str(npc.get_meta("visit_id")), PatientVisitData.VisitStatus.CALLED)


func _on_npc_demo_completed(npc: PatientNPC) -> void:
	if npc.has_meta("visit_id"):
		var vid := str(npc.get_meta("visit_id"))
		visit_mgr.transition_visit(vid, PatientVisitData.VisitStatus.IN_SERVICE)
		visit_mgr.transition_visit(vid, PatientVisitData.VisitStatus.COMPLETED)


func _on_npc_departed(npc_id: String, _reason: String) -> void:
	# Mark linked active visit as DEPARTED if present
	if queue_mgr != null:
		queue_mgr.remove_patient(npc_id, false)


func _fail(msg: String) -> Dictionary:
	operation_notice.emit("ERROR: " + msg)
	return {"ok": false, "error": msg}
