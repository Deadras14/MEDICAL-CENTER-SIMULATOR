class_name RoomPreparationManager
extends Node
## Fictional room-management preparation checklist verifying room readiness before starting an encounter.

signal checklist_updated(room_id: String, status: PrepStatus)

enum PrepStatus {
	CLEAN,
	NEEDS_CLEANING,
	READY,
	MISSING_EQUIPMENT,
	UNAVAILABLE,
}

# room_id -> Dictionary of checklist booleans
var _checklists: Dictionary = {}


func initialize_checklist(room_id: String, has_required_equipment: bool = true, is_clean: bool = true) -> Dictionary:
	var cl := {
		"room_available": true,
		"patient_chair_ready": false,
		"station_ready": false,
		"equipment_present": has_required_equipment,
		"cleanliness_ok": is_clean,
		"staff_ready": true,
	}
	_checklists[room_id] = cl
	checklist_updated.emit(room_id, evaluate_status(room_id))
	return cl


func set_check_item(room_id: String, key: String, value: bool) -> PrepStatus:
	if not _checklists.has(room_id):
		initialize_checklist(room_id)
	_checklists[room_id][key] = value
	var st := evaluate_status(room_id)
	checklist_updated.emit(room_id, st)
	return st


func complete_all_valid_tasks(room_id: String) -> PrepStatus:
	if not _checklists.has(room_id):
		initialize_checklist(room_id)
	var cl: Dictionary = _checklists[room_id]
	cl["room_available"] = true
	cl["patient_chair_ready"] = true
	cl["station_ready"] = true
	cl["cleanliness_ok"] = true
	cl["staff_ready"] = true
	var st := evaluate_status(room_id)
	checklist_updated.emit(room_id, st)
	return st


func evaluate_status(room_id: String) -> PrepStatus:
	if not _checklists.has(room_id):
		return PrepStatus.UNAVAILABLE
	var cl: Dictionary = _checklists[room_id]
	if not bool(cl.get("room_available", false)):
		return PrepStatus.UNAVAILABLE
	if not bool(cl.get("equipment_present", false)):
		return PrepStatus.MISSING_EQUIPMENT
	if not bool(cl.get("cleanliness_ok", false)):
		return PrepStatus.NEEDS_CLEANING
	if bool(cl.get("patient_chair_ready", false)) and bool(cl.get("station_ready", false)) and bool(cl.get("staff_ready", false)):
		return PrepStatus.READY
	return PrepStatus.CLEAN


func is_room_ready(room_id: String) -> bool:
	return evaluate_status(room_id) == PrepStatus.READY


func get_checklist(room_id: String) -> Dictionary:
	return _checklists.get(room_id, {})


static func get_status_label(st: PrepStatus) -> String:
	return PrepStatus.keys()[clampi(int(st), 0, PrepStatus.size() - 1)].replace("_", " ")
