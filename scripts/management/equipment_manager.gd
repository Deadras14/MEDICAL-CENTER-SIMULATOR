class_name EquipmentManager
extends Node
## Single authoritative source of truth for diagnostic & laboratory equipment states,
## facility-stage unlocks, single-capacity reservations, and maintenance flags.

signal equipment_state_changed(equipment_id: String, new_status: int)
signal equipment_notice(message: String)

var _equipment: Dictionary = {} # equipment_id -> DiagnosticEquipmentData
var unlocks_config: DiagnosticUnlocksConfig = null


func _ready() -> void:
	if ResourceLoader.exists("res://resources/departments/diagnostic/diagnostic_unlocks.tres"):
		unlocks_config = load("res://resources/departments/diagnostic/diagnostic_unlocks.tres") as DiagnosticUnlocksConfig
	initialize_default_equipment()


func initialize_default_equipment(current_stage: int = -1) -> void:
	var stage := current_stage if current_stage > 0 else (int(GameManager.current_stage) if has_node("/root/GameManager") else 1)
	var defs: Array[Dictionary] = [
		{"id": "EQ-MONITOR-01", "name": "Hospital Patient Monitor", "scene": "res://scenes/equipment/diagnostic/patient_monitor.tscn", "dept": "diagnostic", "room": "DIAG-ROOM-01", "stage": 1},
		{"id": "EQ-ECG-01", "name": "ECG Machine", "scene": "res://scenes/equipment/diagnostic/ecg_machine.tscn", "dept": "diagnostic", "room": "DIAG-ROOM-01", "stage": 1},
		{"id": "EQ-LAB-BENCH-01", "name": "General Laboratory Bench", "scene": "res://scenes/facilities/rooms/laboratory_room.tscn", "dept": "laboratory", "room": "LAB-ROOM-01", "stage": 1},
		{"id": "EQ-LAB-MICROSCOPE-01", "name": "Optical Microscope", "scene": "res://scenes/equipment/laboratory/microscope.tscn", "dept": "laboratory", "room": "LAB-ROOM-01", "stage": 2},
		{"id": "EQ-LAB-CENTRIFUGE-01", "name": "Laboratory Centrifuge", "scene": "res://scenes/equipment/laboratory/centrifuge.tscn", "dept": "laboratory", "room": "LAB-ROOM-01", "stage": 2},
		{"id": "EQ-ULTRASOUND-01", "name": "Ultrasound Machine", "scene": "res://scenes/equipment/diagnostic/ultrasound_machine.tscn", "dept": "diagnostic", "room": "DIAG-ULTRASOUND-01", "stage": 3},
		{"id": "EQ-XRAY-01", "name": "X-Ray Machine", "scene": "res://scenes/equipment/diagnostic/xray_machine.tscn", "dept": "diagnostic", "room": "DIAG-XRAY-01", "stage": 4},
		{"id": "EQ-CT-01", "name": "CT Scanner", "scene": "res://scenes/equipment/diagnostic/ct_scanner.tscn", "dept": "diagnostic", "room": "DIAG-CT-01", "stage": 5},
	]
	for d in defs:
		var eid := str(d["id"])
		if _equipment.has(eid):
			continue
		var eq := DiagnosticEquipmentData.new()
		eq.equipment_id = eid
		eq.display_name = str(d["name"])
		eq.asset_scene_path = str(d["scene"])
		eq.department_id = str(d["dept"])
		eq.room_id = str(d["room"])
		eq.required_facility_stage = int(d["stage"])
		eq.status = DiagnosticEquipmentData.EquipmentStatus.AVAILABLE if stage >= eq.required_facility_stage else DiagnosticEquipmentData.EquipmentStatus.LOCKED
		_equipment[eid] = eq


func sync_unlocks_for_stage(stage: int) -> void:
	for eid in _equipment:
		var eq: DiagnosticEquipmentData = _equipment[eid]
		if stage >= eq.required_facility_stage and eq.status == DiagnosticEquipmentData.EquipmentStatus.LOCKED:
			eq.status = DiagnosticEquipmentData.EquipmentStatus.AVAILABLE
			equipment_state_changed.emit(eid, int(eq.status))
		elif stage < eq.required_facility_stage and eq.status == DiagnosticEquipmentData.EquipmentStatus.AVAILABLE:
			eq.status = DiagnosticEquipmentData.EquipmentStatus.LOCKED
			equipment_state_changed.emit(eid, int(eq.status))


func get_equipment(equipment_id: String) -> DiagnosticEquipmentData:
	return _equipment.get(equipment_id, null) as DiagnosticEquipmentData


func get_all_equipment(department_filter: String = "") -> Array[DiagnosticEquipmentData]:
	var out: Array[DiagnosticEquipmentData] = []
	var keys := _equipment.keys()
	keys.sort()
	for k in keys:
		var eq: DiagnosticEquipmentData = _equipment[k]
		if department_filter.is_empty() or eq.department_id == department_filter:
			out.append(eq)
	return out


func reserve_equipment(equipment_id: String, order_id: String, current_stage: int = -1) -> Dictionary:
	var eq := get_equipment(equipment_id)
	if eq == null:
		return {"ok": false, "error": "Equipment not found: %s" % equipment_id}
	var stage := current_stage if current_stage > 0 else (int(GameManager.current_stage) if has_node("/root/GameManager") else 1)
	if not eq.is_unlocked(stage) or eq.status == DiagnosticEquipmentData.EquipmentStatus.LOCKED:
		return {"ok": false, "error": "FACILITY UPGRADE REQUIRED (Stage %d) for %s." % [eq.required_facility_stage, eq.display_name]}
	if eq.status == DiagnosticEquipmentData.EquipmentStatus.MAINTENANCE_REQUIRED or eq.status == DiagnosticEquipmentData.EquipmentStatus.MAINTENANCE_IN_PROGRESS:
		return {"ok": false, "error": "EQUIPMENT UNAVAILABLE — MAINTENANCE REQUIRED (%s)." % eq.display_name}
	if eq.status != DiagnosticEquipmentData.EquipmentStatus.AVAILABLE:
		return {"ok": false, "error": "Equipment %s is already %s (order %s)." % [eq.display_name, eq.get_status_label(), eq.reserved_by_order_id]}

	eq.status = DiagnosticEquipmentData.EquipmentStatus.RESERVED
	eq.reserved_by_order_id = order_id
	equipment_state_changed.emit(equipment_id, int(eq.status))
	return {"ok": true, "error": "", "equipment": eq}


func mark_in_use(equipment_id: String, order_id: String) -> Dictionary:
	var eq := get_equipment(equipment_id)
	if eq == null:
		return {"ok": false, "error": "Equipment not found."}
	if eq.reserved_by_order_id != order_id and eq.status != DiagnosticEquipmentData.EquipmentStatus.AVAILABLE:
		return {"ok": false, "error": "Equipment %s is reserved by another order." % equipment_id}
	eq.reserved_by_order_id = order_id
	eq.status = DiagnosticEquipmentData.EquipmentStatus.IN_USE
	equipment_state_changed.emit(equipment_id, int(eq.status))
	return {"ok": true, "error": ""}


func release_equipment(equipment_id: String, order_id: String = "", count_use: bool = false) -> bool:
	var eq := get_equipment(equipment_id)
	if eq == null:
		return false
	if not order_id.is_empty() and not eq.reserved_by_order_id.is_empty() and eq.reserved_by_order_id != order_id:
		return false
	eq.reserved_by_order_id = ""
	if count_use:
		eq.uses_since_maintenance += 1
	if eq.status in [DiagnosticEquipmentData.EquipmentStatus.RESERVED, DiagnosticEquipmentData.EquipmentStatus.IN_USE]:
		if count_use and eq.uses_since_maintenance >= eq.maintenance_interval_uses:
			eq.status = DiagnosticEquipmentData.EquipmentStatus.MAINTENANCE_REQUIRED
		else:
			eq.status = DiagnosticEquipmentData.EquipmentStatus.AVAILABLE
		equipment_state_changed.emit(equipment_id, int(eq.status))
	return true


func set_maintenance_required(equipment_id: String) -> bool:
	var eq := get_equipment(equipment_id)
	if eq == null:
		return false
	eq.reserved_by_order_id = ""
	eq.status = DiagnosticEquipmentData.EquipmentStatus.MAINTENANCE_REQUIRED
	equipment_state_changed.emit(equipment_id, int(eq.status))
	equipment_notice.emit("EQUIPMENT UNAVAILABLE — MAINTENANCE REQUIRED: %s" % eq.display_name)
	return true


func set_maintenance_in_progress(equipment_id: String, task_id: String = "") -> bool:
	var eq := get_equipment(equipment_id)
	if eq == null:
		return false
	eq.maintenance_task_id = task_id
	eq.status = DiagnosticEquipmentData.EquipmentStatus.MAINTENANCE_IN_PROGRESS
	equipment_state_changed.emit(equipment_id, int(eq.status))
	return true


func complete_maintenance(equipment_id: String) -> bool:
	var eq := get_equipment(equipment_id)
	if eq == null:
		return false
	eq.maintenance_task_id = ""
	eq.uses_since_maintenance = 0
	eq.status = DiagnosticEquipmentData.EquipmentStatus.AVAILABLE
	equipment_state_changed.emit(equipment_id, int(eq.status))
	equipment_notice.emit("Maintenance completed: %s is now AVAILABLE." % eq.display_name)
	return true


func to_dict_list() -> Array:
	var out: Array = []
	for eq in get_all_equipment():
		out.append(eq.to_dict())
	return out


func load_from_list(rows: Array) -> void:
	_equipment.clear()
	for raw in rows:
		if raw is Dictionary:
			var eq := DiagnosticEquipmentData.from_dict(raw)
			if not eq.equipment_id.is_empty():
				_equipment[eq.equipment_id] = eq
	if _equipment.is_empty():
		initialize_default_equipment()


func clear_all(stage: int = 1) -> void:
	_equipment.clear()
	initialize_default_equipment(stage)
