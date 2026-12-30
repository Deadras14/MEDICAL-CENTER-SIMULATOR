class_name ConsultationRoomManager
extends Node
## Manages consultation and treatment room reservations, compatibility, and cleaning turnover.

signal room_state_changed(room_id: String, new_state: RoomState)
signal room_cleaning_completed(room_id: String)

enum RoomState {
	AVAILABLE,
	RESERVED,
	PREPARING,
	IN_USE,
	CLEANING,
	UNAVAILABLE,
}

@export var cleaning_duration_game_minutes: int = 5

# room_id -> Dictionary
var _rooms: Dictionary = {}


func _ready() -> void:
	_register_default_rhu_rooms()
	if has_node("/root/TimeManager"):
		TimeManager.minute_changed.connect(_on_minute_changed)


func _register_default_rhu_rooms() -> void:
	register_room(
		"consultation_room_01",
		"General Consultation Room 01",
		"general_consultation",
		["general_consultation", "preventive_visit", "follow_up_visit"],
		["exam_table_01", "bp_monitor_01"]
	)
	register_room(
		"treatment_room_01",
		"Basic Treatment Room 01",
		"basic_treatment",
		["basic_treatment"],
		["hospital_bed_01", "ecg_machine_01"]
	)
	register_room(
		"dental_room_01",
		"Dental Room 01",
		"dental",
		["dental_visit"],
		["dental_chair_01"]
	)


func register_room(room_id: String, display_name: String, department_id: String, allowed_services: Array[String], equipment_ids: Array[String] = []) -> void:
	_rooms[room_id] = {
		"room_id": room_id,
		"display_name": display_name,
		"department_id": department_id,
		"allowed_services": allowed_services,
		"equipment_ids": equipment_ids,
		"state": RoomState.AVAILABLE,
		"current_encounter_id": "",
		"cleaning_end_minute": 0,
		"cleaning_end_day": 0,
		"is_clean": true,
	}


func get_room(room_id: String) -> Dictionary:
	return _rooms.get(room_id, {})


func get_all_rooms() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var keys := _rooms.keys()
	keys.sort()
	for k in keys:
		out.append(_rooms[k])
	return out


func find_available_room_for_service(service_id: String) -> String:
	var keys := _rooms.keys()
	keys.sort()
	for rid in keys:
		var r: Dictionary = _rooms[rid]
		if r["state"] == RoomState.AVAILABLE and (r["allowed_services"] as Array).has(service_id):
			return rid
	return ""


func reserve_room(room_id: String, encounter_id: String) -> bool:
	if not _rooms.has(room_id) or encounter_id.is_empty():
		return false
	var r: Dictionary = _rooms[room_id]
	if r["state"] != RoomState.AVAILABLE:
		return false
	r["state"] = RoomState.RESERVED
	r["current_encounter_id"] = encounter_id
	room_state_changed.emit(room_id, RoomState.RESERVED)
	return true


func set_room_state(room_id: String, new_state: RoomState) -> bool:
	if not _rooms.has(room_id):
		return false
	var r: Dictionary = _rooms[room_id]
	r["state"] = new_state
	if new_state == RoomState.AVAILABLE:
		r["current_encounter_id"] = ""
		r["is_clean"] = true
	room_state_changed.emit(room_id, new_state)
	return true


func start_room_cleaning(room_id: String) -> bool:
	if not _rooms.has(room_id):
		return false
	var r: Dictionary = _rooms[room_id]
	var cur_day := TimeManager.current_day if has_node("/root/TimeManager") else 1
	var cur_min := TimeManager.current_minute if has_node("/root/TimeManager") else 480
	var end_min := cur_min + cleaning_duration_game_minutes
	var end_day := cur_day
	if end_min >= 1440:
		end_min -= 1440
		end_day += 1

	r["state"] = RoomState.CLEANING
	r["current_encounter_id"] = ""
	r["is_clean"] = false
	r["cleaning_end_day"] = end_day
	r["cleaning_end_minute"] = end_min
	room_state_changed.emit(room_id, RoomState.CLEANING)
	return true


func complete_cleaning_now(room_id: String) -> bool:
	if not _rooms.has(room_id):
		return false
	var r: Dictionary = _rooms[room_id]
	r["state"] = RoomState.AVAILABLE
	r["current_encounter_id"] = ""
	r["is_clean"] = true
	r["cleaning_end_day"] = 0
	r["cleaning_end_minute"] = 0
	room_state_changed.emit(room_id, RoomState.AVAILABLE)
	room_cleaning_completed.emit(room_id)
	return true


func release_room(room_id: String, trigger_cleaning: bool = true) -> void:
	if not _rooms.has(room_id):
		return
	if trigger_cleaning and cleaning_duration_game_minutes > 0:
		start_room_cleaning(room_id)
	else:
		set_room_state(room_id, RoomState.AVAILABLE)


func _on_minute_changed(day: int, minute_of_day: int) -> void:
	for rid in _rooms:
		var r: Dictionary = _rooms[rid]
		if r["state"] == RoomState.CLEANING:
			var done := (day > int(r["cleaning_end_day"])) or (day == int(r["cleaning_end_day"]) and minute_of_day >= int(r["cleaning_end_minute"]))
			if done:
				complete_cleaning_now(rid)


func reset_all_rooms() -> void:
	for rid in _rooms:
		set_room_state(rid, RoomState.AVAILABLE)


static func get_state_label(s: RoomState) -> String:
	return RoomState.keys()[clampi(int(s), 0, RoomState.size() - 1)]


func serialize() -> Dictionary:
	var out: Dictionary = {}
	for rid in _rooms:
		var r: Dictionary = _rooms[rid]
		out[rid] = {
			"state": int(r["state"]),
			"current_encounter_id": r["current_encounter_id"],
			"is_clean": r["is_clean"],
			"cleaning_end_day": r["cleaning_end_day"],
			"cleaning_end_minute": r["cleaning_end_minute"],
		}
	return out


func deserialize(d: Dictionary) -> void:
	for rid in d:
		if not _rooms.has(rid) or typeof(d[rid]) != TYPE_DICTIONARY:
			continue
		var src: Dictionary = d[rid]
		_rooms[rid]["state"] = clampi(int(src.get("state", 0)), 0, RoomState.size() - 1) as RoomState
		_rooms[rid]["current_encounter_id"] = str(src.get("current_encounter_id", ""))
		_rooms[rid]["is_clean"] = bool(src.get("is_clean", true))
		_rooms[rid]["cleaning_end_day"] = int(src.get("cleaning_end_day", 0))
		_rooms[rid]["cleaning_end_minute"] = int(src.get("cleaning_end_minute", 0))
