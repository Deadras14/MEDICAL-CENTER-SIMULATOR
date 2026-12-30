class_name LaboratoryWorkstationManager
extends Node
## Manages single-capacity Laboratory workstations (AVAILABLE, RESERVED, IN_USE, NEEDS_MAINTENANCE, UNAVAILABLE).

signal workstation_changed(workstation_id: String, new_state: int)

enum StationState {
	AVAILABLE,
	RESERVED,
	IN_USE,
	NEEDS_MAINTENANCE,
	UNAVAILABLE,
}

var _stations: Dictionary = {} # workstation_id -> Dictionary


func _ready() -> void:
	initialize_default_workstations()


func initialize_default_workstations() -> void:
	var defs: Array[Dictionary] = [
		{"id": "LAB-WS-BENCH-01", "name": "General Laboratory Bench", "type": "bench", "room": "LAB-ROOM-01", "eq": "EQ-LAB-BENCH-01", "services": ["LAB-GENERAL", "LAB-BASIC", "LAB-FOLLOWUP", "LAB-SUPPORT"]},
		{"id": "LAB-WS-MICRO-01", "name": "Microscope Station", "type": "microscope", "room": "LAB-ROOM-01", "eq": "EQ-LAB-MICROSCOPE-01", "services": ["LAB-GENERAL", "LAB-BASIC"]},
		{"id": "LAB-WS-CENT-01", "name": "Centrifuge Station", "type": "centrifuge", "room": "LAB-ROOM-01", "eq": "EQ-LAB-CENTRIFUGE-01", "services": ["LAB-GENERAL", "LAB-SUPPORT"]},
		{"id": "LAB-WS-RESULT-01", "name": "Result Processing Desk", "type": "result_desk", "room": "LAB-ROOM-01", "eq": "", "services": ["LAB-GENERAL", "LAB-BASIC", "LAB-FOLLOWUP", "LAB-SUPPORT"]},
	]
	for d in defs:
		var wid := str(d["id"])
		if _stations.has(wid):
			continue
		_stations[wid] = {
			"workstation_id": wid,
			"display_name": str(d["name"]),
			"station_type": str(d["type"]),
			"room_id": str(d["room"]),
			"equipment_id": str(d["eq"]),
			"state": int(StationState.AVAILABLE),
			"reserved_by_order_id": "",
			"technician_id": "",
			"supported_services": d["services"],
		}


func get_station(workstation_id: String) -> Dictionary:
	return _stations.get(workstation_id, {}) as Dictionary


func get_all_stations() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var keys := _stations.keys()
	keys.sort()
	for k in keys:
		out.append(_stations[k] as Dictionary)
	return out


func find_available_station(service_id: String = "LAB-GENERAL") -> String:
	for st in get_all_stations():
		if int(st["state"]) == int(StationState.AVAILABLE):
			var svcs: Array = st.get("supported_services", [])
			if svcs.is_empty() or service_id in svcs:
				return str(st["workstation_id"])
	return ""


func reserve_station(workstation_id: String, order_id: String, technician_id: String = "") -> Dictionary:
	if not _stations.has(workstation_id):
		return {"ok": false, "error": "Laboratory workstation not found: %s" % workstation_id}
	var st: Dictionary = _stations[workstation_id]
	if int(st["state"]) != int(StationState.AVAILABLE):
		return {"ok": false, "error": "Workstation %s is currently %s." % [workstation_id, StationState.keys()[int(st["state"])]]}
	st["state"] = int(StationState.RESERVED)
	st["reserved_by_order_id"] = order_id
	st["technician_id"] = technician_id
	workstation_changed.emit(workstation_id, int(StationState.RESERVED))
	return {"ok": true, "error": "", "station": st}


func mark_in_use(workstation_id: String, order_id: String) -> bool:
	if not _stations.has(workstation_id):
		return false
	var st: Dictionary = _stations[workstation_id]
	if str(st["reserved_by_order_id"]) != order_id and int(st["state"]) != int(StationState.AVAILABLE):
		return false
	st["reserved_by_order_id"] = order_id
	st["state"] = int(StationState.IN_USE)
	workstation_changed.emit(workstation_id, int(StationState.IN_USE))
	return true


func release_station(workstation_id: String, order_id: String = "") -> bool:
	if not _stations.has(workstation_id):
		return false
	var st: Dictionary = _stations[workstation_id]
	if not order_id.is_empty() and not str(st["reserved_by_order_id"]).is_empty() and str(st["reserved_by_order_id"]) != order_id:
		return false
	st["reserved_by_order_id"] = ""
	st["technician_id"] = ""
	if int(st["state"]) in [int(StationState.RESERVED), int(StationState.IN_USE)]:
		st["state"] = int(StationState.AVAILABLE)
		workstation_changed.emit(workstation_id, int(StationState.AVAILABLE))
	return true


func to_dict_list() -> Array:
	var out: Array = []
	for st in get_all_stations():
		out.append(st.duplicate(true))
	return out


func load_from_list(rows: Array) -> void:
	_stations.clear()
	for raw in rows:
		if raw is Dictionary and not str(raw.get("workstation_id", "")).is_empty():
			_stations[str(raw["workstation_id"])] = (raw as Dictionary).duplicate(true)
	if _stations.is_empty():
		initialize_default_workstations()


func clear_all() -> void:
	_stations.clear()
	initialize_default_workstations()
