class_name DentalRoomManager
extends Node
## Manages dental room & chair reservations, equipment status, preparation checklist, and cleaning turnover.

signal room_state_changed(room_id: String, new_state: int)
signal equipment_status_changed(equipment_id: String, new_state: int)

enum RoomState {
	AVAILABLE,
	RESERVED,
	PREPARING,
	PATIENT_ENTERING,
	PATIENT_SEATED,
	IN_SERVICE,
	CLEANING,
	UNAVAILABLE,
}

var _rooms: Dictionary = {} # room_id -> Dictionary
var _equipment: Dictionary = {} # equipment_id -> DentalEquipmentData
var invalid_reservation_count: int = 0


func _ready() -> void:
	if _rooms.is_empty():
		register_default_rhu_dental_room()


func register_default_rhu_dental_room() -> void:
	_rooms.clear()
	_equipment.clear()
	_rooms["dental_room_01"] = {
		"room_id": "dental_room_01",
		"display_name": "Dental Room 01",
		"chair_id": "DENTAL-CHAIR-01",
		"workstation_id": "DentalWorkstation_01",
		"state": int(RoomState.AVAILABLE),
		"encounter_id": "",
		"clean": true,
		"cleaning_task_id": "",
	}
	_add_equipment("DENTAL-CHAIR-01", "Dental Patient Chair 01", "chair", "dental_room_01", false)
	_add_equipment("DENTAL-CABINET-01", "Dental Supply Cabinet 01", "storage", "dental_room_01", false)
	_add_equipment("DENTAL-XRAY-01", "Dental X-Ray Unit (Inspect Only)", "xray", "dental_room_01", true)


func _add_equipment(eid: String, dname: String, etype: String, rid: String, inspect_only: bool) -> void:
	var eq := DentalEquipmentData.new()
	eq.equipment_id = eid
	eq.display_name = dname
	eq.equipment_type = etype
	eq.room_id = rid
	eq.state = DentalEquipmentData.EquipmentState.AVAILABLE
	eq.inspect_only = inspect_only
	_equipment[eid] = eq


func get_room(room_id: String) -> Dictionary:
	return _rooms.get(room_id, {})


func get_all_rooms() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in _rooms:
		out.append(_rooms[k])
	return out


func get_equipment(eid: String) -> DentalEquipmentData:
	return _equipment.get(eid, null) as DentalEquipmentData


func get_all_equipment() -> Array[DentalEquipmentData]:
	var out: Array[DentalEquipmentData] = []
	var keys := _equipment.keys()
	keys.sort()
	for k in keys:
		out.append(_equipment[k] as DentalEquipmentData)
	return out


func is_room_available(room_id: String) -> bool:
	if not _rooms.has(room_id):
		return false
	var r: Dictionary = _rooms[room_id]
	var chair := get_equipment(str(r["chair_id"]))
	return int(r["state"]) == int(RoomState.AVAILABLE) and bool(r["clean"]) and (chair != null and chair.is_available())


func reserve_room_and_chair(room_id: String, encounter_id: String) -> Dictionary:
	if not _rooms.has(room_id):
		invalid_reservation_count += 1
		return {"ok": false, "error": "Dental room %s not found." % room_id}
	var r: Dictionary = _rooms[room_id]
	var chair := get_equipment(str(r["chair_id"]))
	if int(r["state"]) != int(RoomState.AVAILABLE) or not str(r["encounter_id"]).is_empty():
		invalid_reservation_count += 1
		return {"ok": false, "error": "Dental room %s is currently %s." % [room_id, RoomState.keys()[int(r["state"])]]}
	if chair == null or not chair.is_available():
		invalid_reservation_count += 1
		return {"ok": false, "error": "Dental chair %s is unavailable or already reserved." % str(r["chair_id"])}

	r["state"] = int(RoomState.RESERVED)
	r["encounter_id"] = encounter_id
	chair.state = DentalEquipmentData.EquipmentState.RESERVED
	chair.reserved_by_encounter_id = encounter_id
	room_state_changed.emit(room_id, int(RoomState.RESERVED))
	equipment_status_changed.emit(chair.equipment_id, int(chair.state))
	return {"ok": true, "error": "", "room_id": room_id, "chair_id": chair.equipment_id}


func set_room_state(room_id: String, new_state: RoomState) -> bool:
	if not _rooms.has(room_id):
		return false
	var r: Dictionary = _rooms[room_id]
	r["state"] = int(new_state)
	var chair := get_equipment(str(r["chair_id"]))
	if chair != null:
		if new_state == RoomState.IN_SERVICE or new_state == RoomState.PATIENT_SEATED:
			chair.state = DentalEquipmentData.EquipmentState.IN_USE
			equipment_status_changed.emit(chair.equipment_id, int(chair.state))
	room_state_changed.emit(room_id, int(new_state))
	return true


func evaluate_preparation(room_id: String, has_dentist: bool, has_supply: bool) -> Dictionary:
	var r := get_room(room_id)
	if r.is_empty():
		return {"ready": false, "checks": {}, "missing": ["Room not found"]}
	var chair := get_equipment(str(r["chair_id"]))
	var checks := {
		"room_exists": true,
		"chair_available": chair != null and chair.state != DentalEquipmentData.EquipmentState.UNAVAILABLE,
		"workstation_ready": true,
		"room_clean": bool(r["clean"]),
		"supplies_available": has_supply,
		"dentist_available": has_dentist,
	}
	var missing: Array[String] = []
	for k in checks:
		if not bool(checks[k]):
			missing.append(k)
	return {"ready": missing.is_empty(), "checks": checks, "missing": missing}


func release_room_for_turnover(room_id: String, needs_cleaning: bool = true, emp_mgr: EmployeeManager = null) -> Dictionary:
	if not _rooms.has(room_id):
		return {"ok": false, "error": "Room not found."}
	var r: Dictionary = _rooms[room_id]
	var chair := get_equipment(str(r["chair_id"]))
	if chair != null:
		chair.reserved_by_encounter_id = ""
		chair.state = DentalEquipmentData.EquipmentState.AVAILABLE
		equipment_status_changed.emit(chair.equipment_id, int(chair.state))
	r["encounter_id"] = ""

	if needs_cleaning:
		r["clean"] = false
		r["state"] = int(RoomState.CLEANING)
		room_state_changed.emit(room_id, int(RoomState.CLEANING))
		# Reuse Phase 5 EmployeeTaskManager for facility attendant turnover if available
		if emp_mgr != null and emp_mgr.task_mgr != null:
			var t := emp_mgr.task_mgr.create_task("ROOM_CLEANING", "cleaner", Vector3(-2.0, 0.05, -4.75), "FacilityCleaningStation_01", 2, room_id)
			r["cleaning_task_id"] = str(t["task_id"])
			for e in emp_mgr.get_all_employees(false):
				if e.role_id == "cleaner" and e.is_available_for_work() and e.current_task_id.is_empty():
					emp_mgr.task_mgr.assign_task(str(t["task_id"]), e)
					break
	else:
		r["clean"] = true
		r["state"] = int(RoomState.AVAILABLE)
		r["cleaning_task_id"] = ""
		room_state_changed.emit(room_id, int(RoomState.AVAILABLE))
	return {"ok": true, "state": int(r["state"])}


func complete_room_cleaning(room_id: String, emp_mgr: EmployeeManager = null) -> Dictionary:
	if not _rooms.has(room_id):
		return {"ok": false, "error": "Room not found."}
	var r: Dictionary = _rooms[room_id]
	var tid := str(r.get("cleaning_task_id", ""))
	if not tid.is_empty() and emp_mgr != null and emp_mgr.task_mgr != null:
		for e in emp_mgr.get_all_employees(false):
			if e.current_task_id == tid:
				emp_mgr.task_mgr.complete_task(tid, e)
				break
	r["clean"] = true
	r["cleaning_task_id"] = ""
	r["state"] = int(RoomState.AVAILABLE)
	room_state_changed.emit(room_id, int(RoomState.AVAILABLE))
	return {"ok": true, "state": int(RoomState.AVAILABLE)}


func serialize() -> Dictionary:
	var eq_arr: Array = []
	for eq in get_all_equipment():
		eq_arr.append(eq.to_dict())
	return {"schema_version": 1, "rooms": _rooms.duplicate(true), "equipment": eq_arr}


func deserialize(d: Dictionary) -> void:
	var raw_rooms: Variant = d.get("rooms", {})
	if typeof(raw_rooms) == TYPE_DICTIONARY and not (raw_rooms as Dictionary).is_empty():
		_rooms = (raw_rooms as Dictionary).duplicate(true)
	else:
		register_default_rhu_dental_room()
	var raw_eq: Variant = d.get("equipment", [])
	if typeof(raw_eq) == TYPE_ARRAY and not (raw_eq as Array).is_empty():
		_equipment.clear()
		for raw in raw_eq:
			if typeof(raw) == TYPE_DICTIONARY:
				var eq := DentalEquipmentData.from_dict(raw as Dictionary)
				if not eq.equipment_id.is_empty():
					_equipment[eq.equipment_id] = eq
