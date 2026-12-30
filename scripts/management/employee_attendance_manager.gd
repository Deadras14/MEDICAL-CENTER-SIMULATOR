class_name EmployeeAttendanceManager
extends Node
## Evaluates employee clock-in, break windows, and clock-out strictly from simulation TimeManager.

signal employee_clocked_in(employee_id: String, day: int, minute: int)
signal employee_break_started(employee_id: String)
signal employee_break_ended(employee_id: String)
signal employee_clocked_out(employee_id: String, day: int, minute: int)

enum AttendanceStatus {
	SCHEDULED,
	PRESENT,
	LATE,
	ON_BREAK,
	CLOCKED_OUT,
	ABSENT,
	ON_LEAVE,
}

var _status_by_emp: Dictionary = {} # employee_id -> AttendanceStatus
var _history: Array[Dictionary] = []


func evaluate_employee(emp: EmployeeData, schedule: EmployeeScheduleData, day_num: int, minute_of_day: int) -> AttendanceStatus:
	if emp == null or not emp.is_employed():
		return AttendanceStatus.CLOCKED_OUT
	if schedule == null or schedule.status != "ACTIVE":
		return AttendanceStatus.CLOCKED_OUT

	var wd := (day_num - 1) % 7
	var prev: AttendanceStatus = _status_by_emp.get(emp.employee_id, AttendanceStatus.SCHEDULED)
	var next_st := AttendanceStatus.CLOCKED_OUT

	if schedule.is_working_day(wd) and schedule.is_within_shift(minute_of_day):
		if schedule.is_within_break(minute_of_day):
			next_st = AttendanceStatus.ON_BREAK
		else:
			next_st = AttendanceStatus.PRESENT
	else:
		next_st = AttendanceStatus.CLOCKED_OUT

	if next_st != prev:
		_status_by_emp[emp.employee_id] = next_st
		_history.append({
			"employee_id": emp.employee_id,
			"day": day_num,
			"minute": minute_of_day,
			"status": AttendanceStatus.keys()[next_st],
		})
		match next_st:
			AttendanceStatus.PRESENT:
				if prev == AttendanceStatus.ON_BREAK:
					emp.status = EmployeeData.EmploymentStatus.ON_DUTY
					employee_break_ended.emit(emp.employee_id)
				else:
					emp.status = EmployeeData.EmploymentStatus.ON_DUTY
					employee_clocked_in.emit(emp.employee_id, day_num, minute_of_day)
			AttendanceStatus.ON_BREAK:
				emp.status = EmployeeData.EmploymentStatus.ON_BREAK
				employee_break_started.emit(emp.employee_id)
			AttendanceStatus.CLOCKED_OUT:
				emp.status = EmployeeData.EmploymentStatus.OFF_DUTY
				employee_clocked_out.emit(emp.employee_id, day_num, minute_of_day)

	return next_st


func get_status(employee_id: String) -> AttendanceStatus:
	return _status_by_emp.get(employee_id, AttendanceStatus.SCHEDULED)


func clear_all() -> void:
	_status_by_emp.clear()
	_history.clear()


func serialize() -> Dictionary:
	return {"schema_version": 1, "history": _history.duplicate(true)}


func deserialize(d: Dictionary) -> void:
	_history.clear()
	var raw: Variant = d.get("history", [])
	if typeof(raw) == TYPE_ARRAY:
		for item in raw:
			if typeof(item) == TYPE_DICTIONARY:
				_history.append(item)
