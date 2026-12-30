class_name EmployeeTaskManager
extends Node
## Manages role-eligible autonomous employee work tasks (TSK-000001+) with validated lifecycle and safe requeuing.

signal task_created(task: Dictionary)
signal task_assigned(task: Dictionary, employee_id: String)
signal task_completed(task: Dictionary)
signal task_cancelled(task: Dictionary)

enum TaskStatus {
	CREATED,
	ASSIGNED,
	TRAVELLING,
	IN_PROGRESS,
	COMPLETED,
	CANCELLED,
	BLOCKED,
}

var _tasks: Dictionary = {} # task_id -> Dictionary
var next_task_number: int = 1


func create_task(task_type: String, required_role: String, target_location: Vector3, workstation_id: String = "", priority: int = 3, ref_id: String = "") -> Dictionary:
	var tid := "TSK-%06d" % next_task_number
	next_task_number += 1
	var task := {
		"task_id": tid,
		"task_type": task_type,
		"required_role": required_role,
		"employee_id": "",
		"workstation_id": workstation_id,
		"target_location": target_location,
		"priority": priority,
		"status": TaskStatus.CREATED,
		"ref_id": ref_id,
		"created_minute": TimeManager.current_minute if has_node("/root/TimeManager") else 480,
	}
	_tasks[tid] = task
	task_created.emit(task)
	return task


func assign_task(task_id: String, emp: EmployeeData) -> Dictionary:
	if not _tasks.has(task_id):
		return {"ok": false, "error": "Task not found."}
	var task: Dictionary = _tasks[task_id]
	if task["status"] != TaskStatus.CREATED:
		return {"ok": false, "error": "Task %s is already %s." % [task_id, TaskStatus.keys()[int(task["status"])]]}
	if emp == null or not emp.is_available_for_work():
		return {"ok": false, "error": "Employee is not on duty or available."}
	if not emp.current_task_id.is_empty():
		return {"ok": false, "error": "Employee %s already has active task %s." % [emp.employee_id, emp.current_task_id]}
	if not str(task["required_role"]).is_empty() and emp.role_id != str(task["required_role"]):
		return {"ok": false, "error": "Role mismatch: task requires %s, employee is %s." % [str(task["required_role"]), emp.role_id]}

	task["employee_id"] = emp.employee_id
	task["status"] = TaskStatus.ASSIGNED
	emp.current_task_id = task_id
	task_assigned.emit(task, emp.employee_id)
	return {"ok": true, "error": "", "task": task}


func set_task_in_progress(task_id: String) -> bool:
	if not _tasks.has(task_id):
		return false
	var t: Dictionary = _tasks[task_id]
	if t["status"] in [TaskStatus.ASSIGNED, TaskStatus.TRAVELLING]:
		t["status"] = TaskStatus.IN_PROGRESS
		return true
	return false


func complete_task(task_id: String, emp: EmployeeData = null) -> bool:
	if not _tasks.has(task_id):
		return false
	var t: Dictionary = _tasks[task_id]
	if t["status"] == TaskStatus.COMPLETED or t["status"] == TaskStatus.CANCELLED:
		return false
	t["status"] = TaskStatus.COMPLETED
	if emp != null and emp.current_task_id == task_id:
		emp.current_task_id = ""
	task_completed.emit(t)
	return true


func cancel_task(task_id: String, emp: EmployeeData = null) -> bool:
	if not _tasks.has(task_id):
		return false
	var t: Dictionary = _tasks[task_id]
	if t["status"] == TaskStatus.COMPLETED or t["status"] == TaskStatus.CANCELLED:
		return false
	t["status"] = TaskStatus.CANCELLED
	if emp != null and emp.current_task_id == task_id:
		emp.current_task_id = ""
	task_cancelled.emit(t)
	return true


func return_incomplete_tasks_for_employee(employee_id: String) -> int:
	var returned := 0
	for tid in _tasks:
		var t: Dictionary = _tasks[tid]
		if str(t["employee_id"]) == employee_id and t["status"] in [TaskStatus.ASSIGNED, TaskStatus.TRAVELLING, TaskStatus.IN_PROGRESS]:
			t["employee_id"] = ""
			t["status"] = TaskStatus.CREATED
			returned += 1
	return returned


func get_task(task_id: String) -> Dictionary:
	return _tasks.get(task_id, {})


func get_active_task_count() -> int:
	var c := 0
	for tid in _tasks:
		if int(_tasks[tid]["status"]) in [TaskStatus.ASSIGNED, TaskStatus.TRAVELLING, TaskStatus.IN_PROGRESS]:
			c += 1
	return c


func get_queued_task_count() -> int:
	var c := 0
	for tid in _tasks:
		if int(_tasks[tid]["status"]) == TaskStatus.CREATED:
			c += 1
	return c


func clear_all() -> void:
	_tasks.clear()
	next_task_number = 1


func serialize() -> Dictionary:
	var list: Array[Dictionary] = []
	for tid in _tasks:
		var t: Dictionary = _tasks[tid].duplicate()
		var pos: Vector3 = t["target_location"]
		t["target_location"] = [pos.x, pos.y, pos.z]
		list.append(t)
	return {"schema_version": 1, "next_task_number": next_task_number, "tasks": list}


func deserialize(d: Dictionary) -> int:
	_tasks.clear()
	next_task_number = maxi(1, int(d.get("next_task_number", 1)))
	var raw: Variant = d.get("tasks", [])
	if typeof(raw) != TYPE_ARRAY:
		return 0
	var cnt := 0
	for item in raw:
		if typeof(item) == TYPE_DICTIONARY:
			var t: Dictionary = (item as Dictionary).duplicate()
			var p: Variant = t.get("target_location", [0, 0, 0])
			if typeof(p) == TYPE_ARRAY and (p as Array).size() == 3:
				t["target_location"] = Vector3(float(p[0]), float(p[1]), float(p[2]))
			# Recovery policy: unfinished tasks do not auto-complete; reset to CREATED
			if int(t.get("status", 0)) in [TaskStatus.ASSIGNED, TaskStatus.TRAVELLING, TaskStatus.IN_PROGRESS]:
				t["status"] = TaskStatus.CREATED
				t["employee_id"] = ""
			_tasks[str(t["task_id"])] = t
			cnt += 1
	return cnt
