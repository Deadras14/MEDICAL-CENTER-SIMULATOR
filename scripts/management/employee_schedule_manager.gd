class_name EmployeeScheduleManager
extends Node
## Manages weekly employee work schedules (SCH-000001+) with operating-hour and conflict validation.

signal schedule_saved(schedule: EmployeeScheduleData)
signal schedule_error(message: String)

var _schedules: Dictionary = {} # employee_id -> EmployeeScheduleData
var next_schedule_number: int = 1
var conflict_count: int = 0


func set_schedule(employee_id: String, working_days: Array[int], shift_start: int, shift_end: int, break_start: int, break_dur: int, department_id: String = "", workstation_id: String = "") -> Dictionary:
	if employee_id.is_empty():
		return _fail("Employee ID required.")
	if shift_end <= shift_start:
		conflict_count += 1
		return _fail("Shift end time must be after shift start time.")
	if shift_start < 0 or shift_end > 1440:
		conflict_count += 1
		return _fail("Shift times out of valid 24-hour range.")
	if break_dur > 0 and (break_start < shift_start or break_start + break_dur > shift_end):
		conflict_count += 1
		return _fail("Break window must fall inside the assigned shift.")

	# Validate against facility operating hours for each working day
	if has_node("/root/TimeManager"):
		for wd in working_days:
			var cfg: Dictionary = TimeManager.operating_hours.get(wd, {"enabled": false, "open": 0, "close": 0})
			if not bool(cfg.get("enabled", false)):
				conflict_count += 1
				return _fail("Cannot schedule shift on closed day (%s)." % TimeManager.WEEKDAY_NAMES[clampi(wd, 0, 6)])
			if shift_start < int(cfg["open"]) or shift_end > int(cfg["close"]):
				conflict_count += 1
				return _fail("Shift extends outside RHU operating hours on %s." % TimeManager.WEEKDAY_NAMES[clampi(wd, 0, 6)])

	# Check workstation overlap conflict with other employees
	if not workstation_id.is_empty():
		for other_emp_id in _schedules:
			if other_emp_id == employee_id:
				continue
			var other: EmployeeScheduleData = _schedules[other_emp_id]
			if other.status == "ACTIVE" and other.workstation_id == workstation_id:
				for wd in working_days:
					if other.is_working_day(wd) and shift_start < other.shift_end_minute and other.shift_start_minute < shift_end:
						conflict_count += 1
						return _fail("Workstation %s conflict with %s on %s." % [workstation_id, other_emp_id, TimeManager.WEEKDAY_NAMES[clampi(wd, 0, 6)]])

	var sch := get_schedule(employee_id)
	if sch == null:
		sch = EmployeeScheduleData.new()
		sch.schedule_id = "SCH-%06d" % next_schedule_number
		next_schedule_number += 1
		sch.employee_id = employee_id
	sch.working_days = working_days.duplicate()
	sch.shift_start_minute = shift_start
	sch.shift_end_minute = shift_end
	sch.break_start_minute = break_start
	sch.break_duration_minutes = break_dur
	sch.department_id = department_id
	sch.workstation_id = workstation_id
	sch.status = "ACTIVE"

	_schedules[employee_id] = sch
	schedule_saved.emit(sch)
	return {"ok": true, "error": "", "schedule": sch}


func get_schedule(employee_id: String) -> EmployeeScheduleData:
	return _schedules.get(employee_id, null) as EmployeeScheduleData


func remove_schedule(employee_id: String) -> void:
	if _schedules.has(employee_id):
		(_schedules[employee_id] as EmployeeScheduleData).status = "INACTIVE"


func clear_all() -> void:
	_schedules.clear()
	next_schedule_number = 1
	conflict_count = 0


func _fail(msg: String) -> Dictionary:
	schedule_error.emit(msg)
	return {"ok": false, "error": msg, "schedule": null}


func serialize() -> Dictionary:
	var list: Array[Dictionary] = []
	for eid in _schedules:
		list.append((_schedules[eid] as EmployeeScheduleData).to_dict())
	return {"schema_version": 1, "next_schedule_number": next_schedule_number, "schedules": list}


func deserialize(d: Dictionary) -> int:
	_schedules.clear()
	next_schedule_number = maxi(1, int(d.get("next_schedule_number", 1)))
	var raw: Variant = d.get("schedules", [])
	if typeof(raw) != TYPE_ARRAY:
		return 0
	var cnt := 0
	for item in raw:
		if typeof(item) == TYPE_DICTIONARY:
			var s := EmployeeScheduleData.from_dict(item)
			if not s.employee_id.is_empty():
				_schedules[s.employee_id] = s
				cnt += 1
	return cnt
