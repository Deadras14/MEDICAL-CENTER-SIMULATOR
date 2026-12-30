class_name ConsultationManager
extends Node
## Coordinates Phase 4 consultation & treatment encounters, room reservations, preparation checklists,
## dialogue progression, non-clinical outcomes, equipment reservations, visit sync, and persistence.

signal encounter_created(encounter: ConsultationData)
signal encounter_state_changed(encounter: ConsultationData, old_state: ConsultationData.EncounterState, new_state: ConsultationData.EncounterState)
signal encounter_completed(encounter: ConsultationData)
signal consultation_notice(message: String)

const FILE_ENCOUNTERS: String = "consultation_encounters.json"

var room_mgr: ConsultationRoomManager = null
var prep_mgr: RoomPreparationManager = null
var dialogue_mgr: ConsultationDialogueManager = null
var outcome_mgr: ConsultationOutcomeManager = null
var staff_mgr: ServiceStaffAssignment = null
var stats_mgr: ServiceStatisticsManager = null

var _reception: ReceptionManager = null
var _encounters: Dictionary = {} # encounter_id -> ConsultationData
var _encounter_npcs: Dictionary = {} # encounter_id -> PatientNPC
var _equipment_registry: Dictionary = {} # equipment_id -> { "state": int, "encounter_id": String, "room_id": String }
var next_encounter_number: int = 1
var data_dir_override: String = ReceptionPersistence.DATA_DIR
var recovered_interrupted_count: int = 0


func _ready() -> void:
	room_mgr = ConsultationRoomManager.new()
	room_mgr.name = "ConsultationRoomManager"
	add_child(room_mgr)

	prep_mgr = RoomPreparationManager.new()
	prep_mgr.name = "RoomPreparationManager"
	add_child(prep_mgr)

	dialogue_mgr = ConsultationDialogueManager.new()
	dialogue_mgr.name = "ConsultationDialogueManager"
	add_child(dialogue_mgr)

	outcome_mgr = ConsultationOutcomeManager.new()
	outcome_mgr.name = "ConsultationOutcomeManager"
	add_child(outcome_mgr)

	staff_mgr = ServiceStaffAssignment.new()
	staff_mgr.name = "ServiceStaffAssignment"
	add_child(staff_mgr)

	stats_mgr = ServiceStatisticsManager.new()
	stats_mgr.name = "ServiceStatisticsManager"
	add_child(stats_mgr)

	_register_default_equipment()


func _register_default_equipment() -> void:
	register_equipment("exam_table_01", "Examination Table", "consultation_room_01")
	register_equipment("bp_monitor_01", "Blood Pressure Monitor", "consultation_room_01")
	register_equipment("hospital_bed_01", "Adjustable Hospital Bed", "treatment_room_01")
	register_equipment("ecg_machine_01", "ECG Machine", "treatment_room_01")
	register_equipment("dental_chair_01", "Dental Patient Chair", "dental_room_01")


func bind_reception(rec: ReceptionManager) -> void:
	_reception = rec
	outcome_mgr.bind_reception(rec)


# --- Equipment Reservation Registry ---

func register_equipment(eq_id: String, display_name: String, room_id: String) -> void:
	_equipment_registry[eq_id] = {
		"equipment_id": eq_id,
		"display_name": display_name,
		"room_id": room_id,
		"state": 0, # 0=AVAILABLE, 1=RESERVED, 2=IN_USE, 3=NEEDS_MAINTENANCE, 4=UNAVAILABLE
		"encounter_id": "",
	}


func reserve_equipment(eq_id: String, encounter_id: String) -> bool:
	if not _equipment_registry.has(eq_id):
		return false
	var e: Dictionary = _equipment_registry[eq_id]
	if int(e["state"]) != 0:
		return false
	e["state"] = 1
	e["encounter_id"] = encounter_id
	return true


func set_equipment_in_use(eq_id: String, encounter_id: String) -> bool:
	if not _equipment_registry.has(eq_id):
		return false
	var e: Dictionary = _equipment_registry[eq_id]
	if e["encounter_id"] != encounter_id and int(e["state"]) != 0:
		return false
	e["state"] = 2
	e["encounter_id"] = encounter_id
	return true


func release_equipment(eq_id: String) -> void:
	if not _equipment_registry.has(eq_id):
		return
	_equipment_registry[eq_id]["state"] = 0
	_equipment_registry[eq_id]["encounter_id"] = ""


func get_equipment_state(eq_id: String) -> int:
	if not _equipment_registry.has(eq_id):
		return 4
	return int(_equipment_registry[eq_id]["state"])


# --- Encounter Lifecycle ---

func has_active_encounter_for_visit(visit_id: String) -> bool:
	for eid in _encounters:
		var c: ConsultationData = _encounters[eid]
		if c.visit_id == visit_id and c.is_active():
			return true
	return false


func get_encounter(encounter_id: String) -> ConsultationData:
	return _encounters.get(encounter_id, null) as ConsultationData


func get_active_encounter_for_room(room_id: String) -> ConsultationData:
	for eid in _encounters:
		var c: ConsultationData = _encounters[eid]
		if c.assigned_room_id == room_id and c.is_active():
			return c
	return null


func assign_patient_to_room(visit_id: String, npc: PatientNPC = null, preferred_room_id: String = "") -> Dictionary:
	if _reception == null or _reception.visit_mgr == null:
		return _fail("ReceptionManager not bound.")

	var visit := _reception.visit_mgr.get_visit(visit_id)
	if visit == null:
		return _fail("Visit %s not found." % visit_id)
	if not visit.is_active():
		return _fail("Visit %s is not active (%s)." % [visit_id, visit.get_status_label()])
	if has_active_encounter_for_visit(visit_id):
		return _fail("Visit %s already has an active encounter." % visit_id)

	var room_id := preferred_room_id
	if room_id.is_empty():
		room_id = room_mgr.find_available_room_for_service(visit.service_id)
	if room_id.is_empty():
		return _fail("No available compatible room for %s. Patient remains in queue." % visit.service_category)

	var eid := _allocate_unique_id()
	if not room_mgr.reserve_room(room_id, eid):
		return _fail("Room %s is not available for reservation." % room_id)

	var enc := ConsultationData.new()
	enc.encounter_id = eid
	enc.patient_id = visit.patient_id
	enc.visit_id = visit.visit_id
	enc.department_id = visit.department_id
	enc.service_id = visit.service_id
	enc.visit_category = visit.service_category
	enc.assigned_room_id = room_id
	enc.is_treatment_room = (room_id.begins_with("treatment"))
	enc.created_day = TimeManager.current_day if has_node("/root/TimeManager") else 1
	enc.created_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480

	# Assign compatible staff if available
	var staff_id := staff_mgr.find_available_staff_for_department(visit.department_id)
	if not staff_id.is_empty():
		staff_mgr.assign_staff(staff_id, room_id)
		enc.assigned_staff_id = staff_id

	# Reserve room's configured equipment
	var room_info := room_mgr.get_room(room_id)
	var eq_ids: Array = room_info.get("equipment_ids", [])
	var has_eq := true
	for eq_id in eq_ids:
		if not reserve_equipment(str(eq_id), eid):
			has_eq = false

	_encounters[eid] = enc
	if npc != null:
		_encounter_npcs[eid] = npc

	transition_encounter(eid, ConsultationData.EncounterState.PATIENT_ASSIGNED)
	transition_encounter(eid, ConsultationData.EncounterState.ROOM_RESERVED)
	transition_encounter(eid, ConsultationData.EncounterState.ROOM_PREPARATION)
	room_mgr.set_room_state(room_id, ConsultationRoomManager.RoomState.PREPARING)
	prep_mgr.initialize_checklist(room_id, has_eq, bool(room_info.get("is_clean", true)))

	# Update visit to CALLED & route NPC via NavigationAgent3D
	_reception.visit_mgr.transition_visit(visit.visit_id, PatientVisitData.VisitStatus.CALLED)
	if npc != null:
		_route_npc_to_room(npc, room_id)

	encounter_created.emit(enc)
	consultation_notice.emit("Assigned %s to %s (%s)" % [visit.patient_id, room_info.get("display_name", room_id), eid])
	return {"ok": true, "error": "", "encounter": enc}


func mark_room_prepared(encounter_id: String) -> Dictionary:
	var enc := get_encounter(encounter_id)
	if enc == null:
		return _fail("Encounter not found.")
	if not prep_mgr.is_room_ready(enc.assigned_room_id):
		var st := prep_mgr.evaluate_status(enc.assigned_room_id)
		return _fail("Room preparation incomplete: %s" % RoomPreparationManager.get_status_label(st))
	if enc.state in [ConsultationData.EncounterState.ROOM_PREPARATION, ConsultationData.EncounterState.PATIENT_ENTERING, ConsultationData.EncounterState.PATIENT_SEATED]:
		transition_encounter(encounter_id, ConsultationData.EncounterState.ENCOUNTER_READY)
	return {"ok": true, "error": "", "encounter": enc}


func start_consultation(encounter_id: String) -> Dictionary:
	var enc := get_encounter(encounter_id)
	if enc == null:
		return _fail("Encounter not found.")
	if not prep_mgr.is_room_ready(enc.assigned_room_id):
		return _fail("Cannot start consultation: room is not ready (%s)." % RoomPreparationManager.get_status_label(prep_mgr.evaluate_status(enc.assigned_room_id)))
	if enc.state == ConsultationData.EncounterState.ROOM_PREPARATION:
		transition_encounter(encounter_id, ConsultationData.EncounterState.ENCOUNTER_READY)
	if not transition_encounter(encounter_id, ConsultationData.EncounterState.CONSULTATION_ACTIVE):
		return _fail("Encounter %s cannot start from state %s." % [encounter_id, enc.get_state_label()])

	enc.start_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 480
	room_mgr.set_room_state(enc.assigned_room_id, ConsultationRoomManager.RoomState.IN_USE)
	for eq_id in room_mgr.get_room(enc.assigned_room_id).get("equipment_ids", []):
		set_equipment_in_use(str(eq_id), encounter_id)

	if _reception != null and _reception.visit_mgr != null:
		_reception.visit_mgr.transition_visit(enc.visit_id, PatientVisitData.VisitStatus.IN_SERVICE)

	stats_mgr.record_encounter_started(enc)

	var pname := enc.patient_id
	if _reception != null and _reception.registration_mgr != null:
		var prof := _reception.registration_mgr.get_profile(enc.patient_id)
		if prof != null:
			pname = prof.display_name

	transition_encounter(encounter_id, ConsultationData.EncounterState.DIALOGUE_ACTIVE)
	dialogue_mgr.start_dialogue(enc, pname, GameManager.facility_name)
	if has_node("/root/AudioManager"):
		AudioManager.play_ui_confirm()
	return {"ok": true, "error": "", "encounter": enc}


func record_outcome_and_complete(encounter_id: String, outcome: ConsultationOutcome.OutcomeType, params: Dictionary = {}, trigger_cleaning: bool = true) -> Dictionary:
	var enc := get_encounter(encounter_id)
	if enc == null:
		return _fail("Encounter not found.")
	if not enc.is_active():
		return _fail("Encounter %s is already finalized (%s)." % [encounter_id, enc.get_state_label()])

	var ores := outcome_mgr.apply_outcome(enc, outcome, params)
	if not bool(ores["ok"]):
		return _fail(str(ores["error"]))

	enc.completion_minute = TimeManager.current_minute if has_node("/root/TimeManager") else 495
	var is_cancel := (outcome == ConsultationOutcome.OutcomeType.CANCELLED or outcome == ConsultationOutcome.OutcomeType.NO_SERVICE_AVAILABLE)

	if is_cancel:
		transition_encounter(encounter_id, ConsultationData.EncounterState.CANCELLED)
		if _reception != null and _reception.visit_mgr != null:
			_reception.visit_mgr.transition_visit(enc.visit_id, PatientVisitData.VisitStatus.CANCELLED)
	else:
		if enc.state in [ConsultationData.EncounterState.CONSULTATION_ACTIVE, ConsultationData.EncounterState.DIALOGUE_ACTIVE]:
			transition_encounter(encounter_id, ConsultationData.EncounterState.OUTCOME_RECORDED)
			transition_encounter(encounter_id, ConsultationData.EncounterState.SERVICE_COMPLETED)
			transition_encounter(encounter_id, ConsultationData.EncounterState.PATIENT_DEPARTING)
			transition_encounter(encounter_id, ConsultationData.EncounterState.COMPLETED)
		if _reception != null and _reception.visit_mgr != null:
			_reception.visit_mgr.transition_visit(enc.visit_id, PatientVisitData.VisitStatus.COMPLETED)

	# Release equipment, staff, and room (with optional cleaning turnover)
	for eq_id in room_mgr.get_room(enc.assigned_room_id).get("equipment_ids", []):
		release_equipment(str(eq_id))
	if not enc.assigned_staff_id.is_empty():
		staff_mgr.release_staff(enc.assigned_staff_id)
	room_mgr.release_room(enc.assigned_room_id, trigger_cleaning and not is_cancel)

	# Route NPC to exit (or next service workflow)
	var npc: PatientNPC = _encounter_npcs.get(encounter_id, null)
	if is_instance_valid(npc):
		_route_npc_departure(npc, outcome)
	_encounter_npcs.erase(encounter_id)

	stats_mgr.record_encounter_finished(enc)
	dialogue_mgr.reset()
	encounter_completed.emit(enc)
	consultation_notice.emit("Encounter %s finalized: %s" % [encounter_id, ConsultationOutcome.get_label(outcome)])
	return {"ok": true, "error": "", "encounter": enc, "extra": ores.get("extra", {})}


func transition_encounter(encounter_id: String, next_state: ConsultationData.EncounterState) -> bool:
	var enc := get_encounter(encounter_id)
	if enc == null or not enc.can_transition_to(next_state):
		return false
	var prev := enc.state
	enc.state = next_state
	encounter_state_changed.emit(enc, prev, next_state)
	return true


func _route_npc_to_room(npc: PatientNPC, room_id: String) -> void:
	if _reception != null and _reception.seat_mgr != null and not npc.data.reserved_seat_id.is_empty():
		var stand_p := _reception.seat_mgr.get_exit_position(npc.data.reserved_seat_id)
		npc.stand_from_seat(stand_p)
		_reception.seat_mgr.release_patient_seat(npc.data.patient_id)
		npc.data.reserved_seat_id = ""
	if npc.get_current_state() != PatientStateMachine.State.WALKING_TO_CONSULTATION:
		npc.transition_to(PatientStateMachine.State.CALLED)
		npc.transition_to(PatientStateMachine.State.WALKING_TO_CONSULTATION)
	var dest := Vector3(-10.0, 0.05, -2.6) if room_id.begins_with("consultation") else Vector3(-6.0, 0.05, -2.6)
	npc.move_to(dest, 0.0, true, "Walking to " + room_id)


func _route_npc_departure(npc: PatientNPC, outcome: ConsultationOutcome.OutcomeType) -> void:
	if npc.is_departing():
		return
	if npc.get_current_state() == PatientStateMachine.State.WALKING_TO_CONSULTATION:
		npc.transition_to(PatientStateMachine.State.AWAITING_SERVICE)
	if npc.get_current_state() == PatientStateMachine.State.AWAITING_SERVICE:
		npc.transition_to(PatientStateMachine.State.SERVICE_IN_PROGRESS)
	if npc.get_current_state() == PatientStateMachine.State.SERVICE_IN_PROGRESS:
		npc.transition_to(PatientStateMachine.State.SERVICE_COMPLETED)
	npc.data.departure_reason = ConsultationOutcome.get_label(outcome)
	npc.transition_to(PatientStateMachine.State.WALKING_TO_EXIT)
	npc.move_to(Vector3(0.0, 0.05, 17.5), 0.0, false, "Leaving RHU")


# --- Persistence & Interrupted Encounter Recovery ---

func save_encounters() -> bool:
	var list: Array[Dictionary] = []
	var keys := _encounters.keys()
	keys.sort()
	for eid in keys:
		list.append((_encounters[eid] as ConsultationData).to_dict())
	var payload := {
		"schema_version": 1,
		"next_encounter_number": next_encounter_number,
		"encounters": list,
		"rooms": room_mgr.serialize(),
		"statistics": stats_mgr.serialize(),
	}
	return ReceptionPersistence.save_json_file(FILE_ENCOUNTERS, payload, data_dir_override)


func load_encounters() -> Dictionary:
	_encounters.clear()
	_encounter_npcs.clear()
	recovered_interrupted_count = 0
	var data := ReceptionPersistence.load_json_file(FILE_ENCOUNTERS, data_dir_override)
	if data.is_empty():
		return {"loaded": 0, "recovered": 0}

	next_encounter_number = maxi(1, int(data.get("next_encounter_number", 1)))
	if data.has("rooms") and typeof(data["rooms"]) == TYPE_DICTIONARY:
		room_mgr.deserialize(data["rooms"])
	if data.has("statistics") and typeof(data["statistics"]) == TYPE_DICTIONARY:
		stats_mgr.deserialize(data["statistics"])

	var raw: Variant = data.get("encounters", [])
	var loaded := 0
	if typeof(raw) == TYPE_ARRAY:
		for item in raw:
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var enc := ConsultationData.from_dict(item)
			if enc.encounter_id.is_empty() or _encounters.has(enc.encounter_id):
				continue
			# Interrupted-encounter recovery policy: never falsely mark active encounter COMPLETED!
			if enc.is_active():
				enc.state = ConsultationData.EncounterState.CANCELLED
				enc.outcome = ConsultationOutcome.OutcomeType.CANCELLED
				enc.outcome_notes = "Safely recovered after interrupted session"
				room_mgr.set_room_state(enc.assigned_room_id, ConsultationRoomManager.RoomState.AVAILABLE)
				for eq_id in room_mgr.get_room(enc.assigned_room_id).get("equipment_ids", []):
					release_equipment(str(eq_id))
				recovered_interrupted_count += 1
			_encounters[enc.encounter_id] = enc
			loaded += 1
			if enc.encounter_id.begins_with("ENC-"):
				next_encounter_number = maxi(next_encounter_number, int(enc.encounter_id.substr(4)) + 1)

	return {"loaded": loaded, "recovered": recovered_interrupted_count}


func get_all_encounters() -> Array[ConsultationData]:
	var out: Array[ConsultationData] = []
	var keys := _encounters.keys()
	keys.sort()
	for k in keys:
		out.append(_encounters[k] as ConsultationData)
	return out


func clear_all() -> void:
	_encounters.clear()
	_encounter_npcs.clear()
	next_encounter_number = 1
	recovered_interrupted_count = 0
	room_mgr.reset_all_rooms()
	stats_mgr.reset_all()
	staff_mgr.release_all()
	for eq_id in _equipment_registry:
		release_equipment(eq_id)


func _allocate_unique_id() -> String:
	var cand := "ENC-%06d" % next_encounter_number
	while _encounters.has(cand):
		next_encounter_number += 1
		cand = "ENC-%06d" % next_encounter_number
	next_encounter_number += 1
	return cand


func _fail(msg: String) -> Dictionary:
	consultation_notice.emit("ERROR: " + msg)
	return {"ok": false, "error": msg, "encounter": null}
