class_name WaitingSeatManager
extends Node3D
## Manages individual waiting room seats (AVAILABLE, RESERVED, OCCUPIED, BLOCKED) with strict single-occupancy guarantees.

signal seats_changed(available_count: int, total_count: int)

enum SeatState {
	AVAILABLE,
	RESERVED,
	OCCUPIED,
	BLOCKED,
}

# seat_id -> { "state": SeatState, "patient_id": String, "seat_marker": Marker3D, "exit_marker": Marker3D }
var _seats: Dictionary = {}


func _ready() -> void:
	_discover_seats()


func _discover_seats() -> void:
	_seats.clear()
	for child in get_children():
		var seat_m := child.get_node_or_null("SeatMarker") as Marker3D
		var exit_m := child.get_node_or_null("ExitMarker") as Marker3D
		if seat_m != null:
			_seats[child.name] = {
				"state": SeatState.AVAILABLE,
				"patient_id": "",
				"seat_marker": seat_m,
				"exit_marker": exit_m if exit_m != null else seat_m,
			}
	seats_changed.emit(get_available_count(), _seats.size())


func get_total_count() -> int:
	return _seats.size()


func get_available_count() -> int:
	var cnt := 0
	for sid in _seats:
		if _seats[sid]["state"] == SeatState.AVAILABLE:
			cnt += 1
	return cnt


func get_occupied_count() -> int:
	var cnt := 0
	for sid in _seats:
		if _seats[sid]["state"] == SeatState.OCCUPIED:
			cnt += 1
	return cnt


func get_seat_state(seat_id: String) -> SeatState:
	if not _seats.has(seat_id):
		return SeatState.BLOCKED
	return _seats[seat_id]["state"]


func get_patient_seat(patient_id: String) -> String:
	for sid in _seats:
		if _seats[sid]["patient_id"] == patient_id:
			return sid
	return ""


func reserve_best_seat(patient_id: String, from_world_pos: Vector3) -> String:
	if patient_id.is_empty():
		return ""
	# Prevent duplicate seat reservation for the same patient
	var existing := get_patient_seat(patient_id)
	if not existing.is_empty():
		return existing

	var best_id: String = ""
	var best_score: float = INF
	var ids := _seats.keys()
	ids.sort()

	for sid in ids:
		var info: Dictionary = _seats[sid]
		if info["state"] != SeatState.AVAILABLE:
			continue
		var marker: Marker3D = info["seat_marker"]
		var dist := from_world_pos.distance_to(marker.global_position)
		if dist < best_score:
			best_score = dist
			best_id = sid

	if best_id.is_empty():
		return ""

	_seats[best_id]["state"] = SeatState.RESERVED
	_seats[best_id]["patient_id"] = patient_id
	seats_changed.emit(get_available_count(), _seats.size())
	return best_id


func reserve_specific_seat(seat_id: String, patient_id: String) -> bool:
	if not _seats.has(seat_id) or patient_id.is_empty():
		return false
	if _seats[seat_id]["state"] != SeatState.AVAILABLE and _seats[seat_id]["patient_id"] != patient_id:
		return false
	release_patient_seat(patient_id)
	_seats[seat_id]["state"] = SeatState.RESERVED
	_seats[seat_id]["patient_id"] = patient_id
	seats_changed.emit(get_available_count(), _seats.size())
	return true


func mark_seat_occupied(seat_id: String, patient_id: String) -> bool:
	if not _seats.has(seat_id):
		return false
	var info: Dictionary = _seats[seat_id]
	if info["patient_id"] != patient_id and info["state"] != SeatState.AVAILABLE:
		return false
	info["state"] = SeatState.OCCUPIED
	info["patient_id"] = patient_id
	seats_changed.emit(get_available_count(), _seats.size())
	return true


func release_patient_seat(patient_id: String) -> bool:
	var sid := get_patient_seat(patient_id)
	if sid.is_empty():
		return false
	_seats[sid]["state"] = SeatState.AVAILABLE
	_seats[sid]["patient_id"] = ""
	seats_changed.emit(get_available_count(), _seats.size())
	return true


func get_seat_transform(seat_id: String) -> Transform3D:
	if not _seats.has(seat_id):
		return Transform3D.IDENTITY
	return (_seats[seat_id]["seat_marker"] as Marker3D).global_transform


func get_exit_position(seat_id: String) -> Vector3:
	if not _seats.has(seat_id):
		return Vector3.ZERO
	return (_seats[seat_id]["exit_marker"] as Marker3D).global_position


func reset_all_seats() -> void:
	for sid in _seats:
		_seats[sid]["state"] = SeatState.AVAILABLE
		_seats[sid]["patient_id"] = ""
	seats_changed.emit(get_available_count(), _seats.size())
