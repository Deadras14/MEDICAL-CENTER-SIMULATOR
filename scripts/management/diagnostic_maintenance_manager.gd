class_name DiagnosticMaintenanceManager
extends Node
## Abstract equipment maintenance scheduler reusing EquipmentManager & Phase 5 EmployeeTaskManager.

signal maintenance_scheduled(equipment_id: String, task_id: String)
signal maintenance_completed(equipment_id: String)

var _eq_mgr: EquipmentManager = null
var _emp_mgr: EmployeeManager = null
var _history: Array[Dictionary] = []


func bind_managers(eq_mgr: EquipmentManager, emp_mgr: EmployeeManager) -> void:
	_eq_mgr = eq_mgr
	_emp_mgr = emp_mgr


func flag_maintenance_required(equipment_id: String) -> Dictionary:
	if _eq_mgr == null:
		return {"ok": false, "error": "EquipmentManager not bound."}
	if not _eq_mgr.set_maintenance_required(equipment_id):
		return {"ok": false, "error": "Equipment not found: %s" % equipment_id}
	return {"ok": true, "error": ""}


func schedule_maintenance(equipment_id: String) -> Dictionary:
	if _eq_mgr == null:
		return {"ok": false, "error": "EquipmentManager not bound."}
	var eq := _eq_mgr.get_equipment(equipment_id)
	if eq == null:
		return {"ok": false, "error": "Equipment not found."}
	var tid := "MNT-%s-%d" % [equipment_id, _history.size() + 1]
	if _emp_mgr != null and _emp_mgr.task_mgr != null:
		var t: Dictionary = _emp_mgr.task_mgr.create_task("EQUIPMENT_MAINTENANCE", "", Vector3.ZERO, eq.room_id, 2, equipment_id)
		tid = str(t["task_id"])
	_eq_mgr.set_maintenance_in_progress(equipment_id, tid)
	_history.append({
		"equipment_id": equipment_id,
		"task_id": tid,
		"day": TimeManager.current_day if has_node("/root/TimeManager") else 1,
		"status": "IN_PROGRESS",
	})
	maintenance_scheduled.emit(equipment_id, tid)
	return {"ok": true, "error": "", "task_id": tid}


func complete_maintenance(equipment_id: String) -> Dictionary:
	if _eq_mgr == null:
		return {"ok": false, "error": "EquipmentManager not bound."}
	var eq := _eq_mgr.get_equipment(equipment_id)
	if eq == null:
		return {"ok": false, "error": "Equipment not found."}
	if _emp_mgr != null and _emp_mgr.task_mgr != null and not eq.maintenance_task_id.is_empty():
		_emp_mgr.task_mgr.complete_task(eq.maintenance_task_id, null)
	_eq_mgr.complete_maintenance(equipment_id)
	for row in _history:
		if str(row.get("equipment_id", "")) == equipment_id and str(row.get("status", "")) == "IN_PROGRESS":
			row["status"] = "COMPLETED"
	maintenance_completed.emit(equipment_id)
	return {"ok": true, "error": ""}


func get_maintenance_count() -> int:
	return _history.size()


func to_dict() -> Dictionary:
	return {"history": _history}


func load_from_dict(d: Dictionary) -> void:
	_history.clear()
	var rows: Variant = d.get("history", [])
	if rows is Array:
		for r in rows:
			if r is Dictionary:
				_history.append((r as Dictionary).duplicate(true))


func clear_all() -> void:
	_history.clear()
