class_name DentalEncounterManager
extends Node
## Authoritative Phase 7 Dental Department Coordinator (DEN-ENC-000001+).
## Reuses Phase 3 Appointments/Visits/Queue, Phase 5 Dentist Staff/Tasks, Phase 6 InventoryManager, and offline persistence.

signal encounter_created(enc: DentalEncounterData)
signal encounter_updated(enc: DentalEncounterData)
signal encounter_completed(enc: DentalEncounterData)
signal dental_notice(message: String)

const SAVE_DIR: String = "user://medical_center_data/"

@export var department_config: DentalDepartmentData = preload("res://resources/departments/dental_department.tres")

var room_mgr: DentalRoomManager
var service_mgr: DentalServiceManager
var stats_mgr: DentalStatisticsManager
var patient_anim_ctrl: DentalPatientAnimationController

var _encounters: Dictionary = {} # encounter_id -> DentalEncounterData
var next_encounter_number: int = 1
var save_errors: int = 0

var _emp_mgr: EmployeeManager = null
var _rec_mgr: ReceptionManager = null
var _inv_mgr: InventoryManager = null


func _ready() -> void:
	if department_config == null:
		department_config = DentalDepartmentData.new()

	room_mgr = DentalRoomManager.new()
	room_mgr.name = "DentalRoomManager"
	add_child(room_mgr)

	service_mgr = DentalServiceManager.new()
	service_mgr.name = "DentalServiceManager"
	add_child(service_mgr)

	stats_mgr = DentalStatisticsManager.new()
	stats_mgr.name = "DentalStatisticsManager"
	add_child(stats_mgr)
	stats_mgr.bind_sources(get_all_encounters, room_mgr)

	patient_anim_ctrl = DentalPatientAnimationController.new()
	patient_anim_ctrl.name = "DentalPatientAnimationController"
	add_child(patient_anim_ctrl)


func bind_world_managers(emp_mgr: EmployeeManager, rec_mgr: ReceptionManager, inv_mgr: InventoryManager) -> void:
	_emp_mgr = emp_mgr
	_rec_mgr = rec_mgr
	_inv_mgr = inv_mgr
	# Register dental storage locations inside the authoritative Phase 6 InventoryManager
	if _inv_mgr != null and _inv_mgr.location_mgr != null:
		_inv_mgr.location_mgr.register_location("DENTAL-CABINET-01", "Dental Supply Cabinet 01", InventoryItemData.StorageClass.CABINET, 160, "DentalRoom")
		_inv_mgr.location_mgr.register_location("DENTAL-DRAWER-01", "Dental Drawer Storage 01", InventoryItemData.StorageClass.DRAWER_STORAGE, 120, "DentalRoom")
		_inv_mgr.location_mgr.register_location("DENTAL-STORAGE-01", "Dental Bulk Storage 01", InventoryItemData.StorageClass.GENERAL_SHELF, 180, "DentalRoom")


func is_department_unlocked(facility_stage: int = -1) -> bool:
	var st := facility_stage if facility_stage > 0 else (int(GameManager.current_stage) if has_node("/root/GameManager") else 1)
	return department_config.is_unlocked_for_stage(st)


func get_available_dentist() -> EmployeeData:
	if _emp_mgr == null:
		return null
	for e in _emp_mgr.get_all_employees(false):
		if e.role_id == "dentist" and e.is_available_for_work() and e.current_task_id.is_empty():
			return e
	return null


func create_encounter(patient_id: String, patient_name: String, visit_id: String, service_id: String = "DENTAL-GENERAL", appointment_id: String = "", room_id: String = "dental_room_01") -> Dictionary:
	if not is_department_unlocked():
		return {"ok": false, "error": "Dental Department is currently locked or disabled."}
	if patient_id.is_empty() or visit_id.is_empty():
		return {"ok": false, "error": "Valid patient_id and visit_id are required."}

	# Prevent duplicate active dental encounter for same visit
	for existing in _encounters.values():
		var ex := existing as DentalEncounterData
		if ex.visit_id == visit_id and ex.is_active():
			return {"ok": false, "error": "Active dental encounter already exists for visit %s." % visit_id}

	var svc := service_mgr.get_service(service_id)
	if svc == null:
		return {"ok": false, "error": "Invalid dental service: %s" % service_id}

	var eid := "DEN-ENC-%06d" % next_encounter_number
	next_encounter_number += 1

	var rres := room_mgr.reserve_room_and_chair(room_id, eid)
	if not rres["ok"]:
		return rres

	var enc := DentalEncounterData.new()
	enc.encounter_id = eid
	enc.patient_id = patient_id
	enc.patient_name = patient_name
	enc.visit_id = visit_id
	enc.appointment_id = appointment_id
	enc.room_id = room_id
	enc.chair_id = str(rres["chair_id"])
	enc.service_id = service_id
	enc.supply_sku = svc.required_supply_sku
	enc.supply_qty = svc.required_supply_qty
	enc.created_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	enc.created_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480
	enc.state = DentalEncounterData.EncounterState.ROOM_RESERVED

	_encounters[eid] = enc
	encounter_created.emit(enc)
	encounter_updated.emit(enc)
	return {"ok": true, "error": "", "encounter": enc}


func assign_dentist(encounter_id: String) -> Dictionary:
	var enc := get_encounter(encounter_id)
	if enc == null or not enc.is_active():
		return {"ok": false, "error": "Active dental encounter not found."}
	var dentist := get_available_dentist()
	if dentist == null:
		return {"ok": false, "error": "NO DENTIST AVAILABLE"}

	if _emp_mgr.workstation_mgr != null:
		_emp_mgr.workstation_mgr.assign_employee("DentalWorkstation_01", dentist, int(GameManager.current_stage) if has_node("/root/GameManager") else 1)

	var task := _emp_mgr.task_mgr.create_task("DENTAL_SERVICE", "dentist", Vector3(-1.0, 0.05, -5.2), "DentalWorkstation_01", 2, encounter_id)
	var ares := _emp_mgr.task_mgr.assign_task(str(task["task_id"]), dentist)
	if not ares["ok"]:
		return ares

	enc.dentist_id = dentist.employee_id
	enc.task_id = str(task["task_id"])
	enc.state = DentalEncounterData.EncounterState.DENTIST_ASSIGNED
	encounter_updated.emit(enc)
	return {"ok": true, "error": "", "encounter": enc, "dentist": dentist, "task": task}


func mark_patient_seated(encounter_id: String, patient: PatientNPC = null, seat_marker: Marker3D = null) -> Dictionary:
	var enc := get_encounter(encounter_id)
	if enc == null or not enc.is_active():
		return {"ok": false, "error": "Active dental encounter not found."}
	if patient != null and seat_marker != null:
		patient_anim_ctrl.evaluate_patient(patient)
		patient_anim_ctrl.apply_seated_state(patient, seat_marker)
	room_mgr.set_room_state(enc.room_id, DentalRoomManager.RoomState.PATIENT_SEATED)
	enc.state = DentalEncounterData.EncounterState.PATIENT_SEATED
	encounter_updated.emit(enc)
	return {"ok": true, "error": "", "encounter": enc}


func prepare_room_and_reserve_supplies(encounter_id: String) -> Dictionary:
	var enc := get_encounter(encounter_id)
	if enc == null or not enc.is_active():
		return {"ok": false, "error": "Active dental encounter not found."}

	var has_dentist := (not enc.dentist_id.is_empty()) or (not department_config.require_dentist_on_duty)
	var has_supply := true
	if department_config.require_supply_stock and _inv_mgr != null:
		var item := _inv_mgr.get_item(enc.supply_sku)
		has_supply = (item != null and item.get_available_stock() >= enc.supply_qty) or (not enc.supply_allocations.is_empty())

	var prep := room_mgr.evaluate_preparation(enc.room_id, has_dentist, has_supply)
	if not bool(prep["ready"]):
		if not has_supply:
			stats_mgr.record_shortage()
		return {"ok": false, "error": "Dental room not ready (missing: %s)." % ", ".join(prep["missing"]), "prep": prep}

	# Reserve fictional dental supply from authoritative Phase 6 InventoryManager (only once)
	if department_config.require_supply_stock and _inv_mgr != null and enc.supply_allocations.is_empty():
		var r := _inv_mgr.reserve_stock(enc.supply_sku, enc.supply_qty, enc.encounter_id, enc.dentist_id if not enc.dentist_id.is_empty() else "PLAYER")
		if not r["ok"]:
			stats_mgr.record_shortage()
			return r
		enc.supply_allocations = r["allocations"]

	enc.room_ready = true
	enc.state = DentalEncounterData.EncounterState.READY
	room_mgr.set_room_state(enc.room_id, DentalRoomManager.RoomState.PREPARING)
	encounter_updated.emit(enc)
	return {"ok": true, "error": "", "encounter": enc, "prep": prep}


func start_service(encounter_id: String) -> Dictionary:
	var enc := get_encounter(encounter_id)
	if enc == null or not enc.is_active():
		return {"ok": false, "error": "Active dental encounter not found."}
	if not enc.room_ready:
		return {"ok": false, "error": "Complete dental room preparation before starting service."}
	enc.start_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480
	enc.state = DentalEncounterData.EncounterState.ENCOUNTER_ACTIVE
	room_mgr.set_room_state(enc.room_id, DentalRoomManager.RoomState.IN_SERVICE)
	if _emp_mgr != null and not enc.task_id.is_empty():
		_emp_mgr.task_mgr.set_task_in_progress(enc.task_id)
	encounter_updated.emit(enc)
	return {"ok": true, "error": "", "encounter": enc}


func advance_service_progress(encounter_id: String, delta_pct: float = 25.0) -> Dictionary:
	var enc := get_encounter(encounter_id)
	if enc == null or enc.state not in [DentalEncounterData.EncounterState.ENCOUNTER_ACTIVE, DentalEncounterData.EncounterState.SERVICE_PROGRESS]:
		return {"ok": false, "error": "Dental service must be active to advance progress."}
	enc.service_progress_pct = clampf(enc.service_progress_pct + delta_pct, 0.0, 100.0)
	enc.state = DentalEncounterData.EncounterState.SERVICE_PROGRESS
	encounter_updated.emit(enc)
	return {"ok": true, "error": "", "progress_pct": enc.service_progress_pct, "ready_to_complete": enc.service_progress_pct >= 100.0}


func complete_encounter(encounter_id: String, outcome: DentalEncounterData.DentalOutcome = DentalEncounterData.DentalOutcome.COMPLETED, followup_day: int = 0, followup_minute: int = 540) -> Dictionary:
	var enc := get_encounter(encounter_id)
	if enc == null:
		return {"ok": false, "error": "Dental encounter not found."}
	if not enc.is_active():
		return {"ok": false, "error": "Encounter %s is already %s (double completion blocked)." % [encounter_id, enc.get_state_label()]}
	if enc.state not in [DentalEncounterData.EncounterState.ENCOUNTER_ACTIVE, DentalEncounterData.EncounterState.SERVICE_PROGRESS, DentalEncounterData.EncounterState.OUTCOME_RECORDED]:
		return {"ok": false, "error": "Cannot complete encounter before service starts."}

	# Deduct reserved dental supplies exactly once via Phase 6 InventoryManager
	if _inv_mgr != null and not enc.supply_deducted and not enc.supply_allocations.is_empty():
		var d := _inv_mgr.deduct_reserved_stock(enc.supply_sku, enc.supply_allocations, enc.encounter_id, enc.dentist_id if not enc.dentist_id.is_empty() else "PLAYER")
		enc.supply_deducted = true
		enc.supply_allocations = []
		stats_mgr.record_supply_consumed(int(d.get("deducted", 0)))

	enc.outcome = outcome
	enc.completion_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 500
	enc.service_progress_pct = 100.0

	# Schedule fictional follow-up appointment via Phase 3 AppointmentManager if requested
	if outcome == DentalEncounterData.DentalOutcome.FOLLOWUP_SCHEDULED and _rec_mgr != null and _rec_mgr.appointment_mgr != null:
		var target_day := followup_day if followup_day > 0 else ((TimeManager.current_day if has_node("/root/TimeManager") else 1) + 2)
		var f_res: Dictionary = _rec_mgr.appointment_mgr.book_appointment(enc.patient_id, "dental_visit", target_day, followup_minute)
		if bool(f_res.get("ok", false)):
			enc.followup_appointment_id = (f_res["appointment"] as AppointmentData).appointment_id
		enc.state = DentalEncounterData.EncounterState.FOLLOWUP_REQUIRED
	else:
		enc.state = DentalEncounterData.EncounterState.COMPLETED

	# Release dentist employee & award XP
	if _emp_mgr != null and not enc.dentist_id.is_empty():
		var dent := _emp_mgr.get_employee(enc.dentist_id)
		if not enc.task_id.is_empty():
			_emp_mgr.task_mgr.complete_task(enc.task_id, dent)
		if dent != null and _emp_mgr.performance_mgr != null:
			_emp_mgr.performance_mgr.record_task_completed(dent, 25)

	# Sync linked Phase 3 visit record cleanly to COMPLETED
	if _rec_mgr != null and _rec_mgr.visit_mgr != null and not enc.visit_id.is_empty():
		var v := _rec_mgr.visit_mgr.get_visit(enc.visit_id)
		if v != null and v.status != PatientVisitData.VisitStatus.COMPLETED and v.status != PatientVisitData.VisitStatus.DEPARTED:
			if v.status == PatientVisitData.VisitStatus.WAITING:
				_rec_mgr.visit_mgr.transition_visit(enc.visit_id, PatientVisitData.VisitStatus.CALLED)
			if v.status == PatientVisitData.VisitStatus.CALLED:
				_rec_mgr.visit_mgr.transition_visit(enc.visit_id, PatientVisitData.VisitStatus.IN_SERVICE)
			if v.status == PatientVisitData.VisitStatus.IN_SERVICE:
				_rec_mgr.visit_mgr.transition_visit(enc.visit_id, PatientVisitData.VisitStatus.COMPLETED)

	# Emit Phase 9 financial integration hook & trigger room turnover
	var svc := service_mgr.get_service(enc.service_id)
	if svc != null:
		stats_mgr.dental_service_revenue_event.emit(enc.encounter_id, svc.service_fee_php)

	room_mgr.release_room_for_turnover(enc.room_id, true, _emp_mgr)
	encounter_completed.emit(enc)
	encounter_updated.emit(enc)
	dental_notice.emit("Dental encounter %s completed (%s). Room entering turnover." % [enc.encounter_id, enc.get_outcome_label()])
	return {"ok": true, "error": "", "encounter": enc}


func cancel_encounter(encounter_id: String, reason: String = "Cancelled by player") -> Dictionary:
	var enc := get_encounter(encounter_id)
	if enc == null or not enc.is_active():
		return {"ok": false, "error": "Cannot cancel inactive dental encounter."}

	# Release reserved dental supplies without deducting
	if _inv_mgr != null and not enc.supply_allocations.is_empty():
		_inv_mgr.release_reserved_stock(enc.supply_sku, enc.supply_allocations, enc.encounter_id, "PLAYER")
		enc.supply_allocations = []

	# Release dentist task
	if _emp_mgr != null and not enc.task_id.is_empty():
		var dent := _emp_mgr.get_employee(enc.dentist_id) if not enc.dentist_id.is_empty() else null
		_emp_mgr.task_mgr.cancel_task(enc.task_id, dent)

	enc.cancel_reason = reason
	enc.outcome = DentalEncounterData.DentalOutcome.CANCELLED
	enc.state = DentalEncounterData.EncounterState.CANCELLED
	room_mgr.release_room_for_turnover(enc.room_id, false, _emp_mgr)
	encounter_updated.emit(enc)
	return {"ok": true, "error": "", "encounter": enc}


func get_encounter(encounter_id: String) -> DentalEncounterData:
	return _encounters.get(encounter_id, null) as DentalEncounterData


func get_all_encounters() -> Array[DentalEncounterData]:
	var out: Array[DentalEncounterData] = []
	var keys := _encounters.keys()
	keys.sort()
	for k in keys:
		out.append(_encounters[k] as DentalEncounterData)
	return out


func get_active_encounter_for_room(room_id: String = "dental_room_01") -> DentalEncounterData:
	for e in get_all_encounters():
		if e.room_id == room_id and e.is_active():
			return e
	return null


func clear_all() -> void:
	_encounters.clear()
	next_encounter_number = 1
	stats_mgr.supplies_consumed_total = 0
	stats_mgr.inventory_shortages_count = 0
	room_mgr.register_default_rhu_dental_room()


func save_all_dental_data() -> bool:
	var enc_arr: Array = []
	var res_arr: Array = []
	for e in get_all_encounters():
		enc_arr.append(e.to_dict())
		if not e.supply_allocations.is_empty():
			res_arr.append({"encounter_id": e.encounter_id, "sku": e.supply_sku, "allocations": e.supply_allocations})
	var ok := _write_json("dental_encounters.json", {"schema_version": 1, "next_encounter_number": next_encounter_number, "encounters": enc_arr})
	ok = _write_json("dental_department_settings.json", {"schema_version": 1, "settings": department_config.to_dict()}) and ok
	ok = _write_json("dental_equipment_status.json", room_mgr.serialize()) and ok
	ok = _write_json("dental_statistics.json", stats_mgr.serialize()) and ok
	ok = _write_json("dental_supply_reservations.json", {"schema_version": 1, "reservations": res_arr}) and ok
	return ok


func load_all_dental_data() -> bool:
	var d_enc := _read_json("dental_encounters.json")
	if d_enc.is_empty():
		return false
	clear_all()
	next_encounter_number = maxi(1, int(d_enc.get("next_encounter_number", 1)))
	var d_cfg := _read_json("dental_department_settings.json")
	if d_cfg.has("settings") and typeof(d_cfg["settings"]) == TYPE_DICTIONARY:
		department_config.apply_dict(d_cfg["settings"] as Dictionary)
	room_mgr.deserialize(_read_json("dental_equipment_status.json"))
	stats_mgr.deserialize(_read_json("dental_statistics.json"))

	var arr: Variant = d_enc.get("encounters", [])
	if typeof(arr) == TYPE_ARRAY:
		for raw in arr:
			if typeof(raw) == TYPE_DICTIONARY:
				var e := DentalEncounterData.from_dict(raw as Dictionary)
				if e.encounter_id.is_empty():
					continue
				# Safe recovery for interrupted active encounters: keep valid record without auto-completing
				if e.state == DentalEncounterData.EncounterState.ENCOUNTER_ACTIVE or e.state == DentalEncounterData.EncounterState.SERVICE_PROGRESS:
					e.state = DentalEncounterData.EncounterState.READY
				_encounters[e.encounter_id] = e
	return true


func _write_json(filename: String, payload: Dictionary) -> bool:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))
	var path := SAVE_DIR + filename
	var tmp := path + ".tmp"
	var bak := path + ".bak"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		save_errors += 1
		return false
	f.store_string(JSON.stringify(payload, "\t"))
	f.close()
	var abs_p := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(abs_p, ProjectSettings.globalize_path(bak))
	var err := DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), abs_p)
	if err != OK:
		save_errors += 1
		return false
	return true


func _read_json(filename: String) -> Dictionary:
	var path := SAVE_DIR + filename
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		save_errors += 1
		return {}
	return parsed as Dictionary
