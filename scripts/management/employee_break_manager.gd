class_name EmployeeBreakManager
extends Node
## Manages scheduled employee breaks, energy recovery, and safe return to duty without interrupting active encounters.

signal break_started(employee_id: String)
signal break_finished(employee_id: String)

const STAFF_BREAK_AREA_POS: Vector3 = Vector3(6.0, 0.05, -3.5)


func start_break(emp: EmployeeData, task_mgr: EmployeeTaskManager, has_active_encounter: bool = false) -> Dictionary:
	if emp == null or not emp.is_employed():
		return {"ok": false, "error": "Invalid employee."}
	if has_active_encounter:
		return {"ok": false, "error": "Cannot interrupt an active patient encounter for break."}

	if task_mgr != null and not emp.current_task_id.is_empty():
		task_mgr.return_incomplete_tasks_for_employee(emp.employee_id)
		emp.current_task_id = ""

	emp.status = EmployeeData.EmploymentStatus.ON_BREAK
	emp.current_ai_state = "ON_BREAK"
	break_started.emit(emp.employee_id)
	return {"ok": true, "error": "", "break_position": STAFF_BREAK_AREA_POS}


func tick_break_recovery(emp: EmployeeData, delta_minutes: float = 1.0) -> void:
	if emp == null or emp.status != EmployeeData.EmploymentStatus.ON_BREAK:
		return
	emp.energy = clampf(emp.energy + delta_minutes * 1.5, 0.0, 100.0)
	emp.morale = clampf(emp.morale + delta_minutes * 0.25, 0.0, 100.0)


func end_break(emp: EmployeeData) -> bool:
	if emp == null or emp.status != EmployeeData.EmploymentStatus.ON_BREAK:
		return false
	emp.status = EmployeeData.EmploymentStatus.ON_DUTY
	emp.current_ai_state = "RETURNING_FROM_BREAK"
	break_finished.emit(emp.employee_id)
	return true
